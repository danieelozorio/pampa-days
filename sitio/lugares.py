"""Mapas de fora do sítio: Vila, CTG, Mata da Cascata, Lagoa, Ruínas das Missões e Acampamento Farroupilha.

Desenha cada lugar uma vez só e grava as duas metades que o jogo lê (projeto/scripts/lugares.gd):
  projeto/dados/lugar_<id>.json                      colisão, relevo, peças, plantas, gente e pontos de uso
  projeto/assets/texturas/lugares/mascara_<id>.png   chão (R trilha, G calçamento, B terra batida, A água)
Uso: python3 sitio/lugares.py [id ...] [--previa pasta]     (determinístico: mesma semente, mesmo mapa)

Medidas em metros; x para leste, z para o sul (a câmera olha do sul). Peças: blender/scripts/lugares.
Colisão em células de 0,5 m: 0 livre, 1 sólido, 2 água.
"""
import sys, os, json, math, random, base64
import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'projeto')
PPM = 8        # pixels da máscara por metro

# Pegada das peças (Godot, frente para +z): retângulos sólidos [x0, z0, x1, z1] e altura para a transparência.
PRED = {'farmacia': (7.2, 5.6, 5.0), 'armazem': (8.6, 6.0, 5.0), 'padaria': (6.4, 5.0, 5.6), 'ferraria': (9.4, 5.6, 5.0), 'pecuaria': (9.0, 6.4, 5.8),
        'hospital': (10.5, 6.6, 5.4), 'delegacia': (7.6, 5.8, 4.8), 'igreja': (6.2, 10.0, 8.0), 'escola': (9.6, 5.8, 5.2), 'casa_rosa': (5.6, 5.0, 5.3),
        'casa_azul': (5.6, 5.0, 5.3), 'casa_amarela': (5.6, 5.0, 5.3), 'casa_enxaimel': (5.6, 5.0, 5.5), 'galpao_ctg': (12.5, 7.6, 6.2),
        'casa_pesca': (6.4, 4.8, 4.4), 'cabana': (5.4, 4.6, 4.5), 'museu': (7.0, 5.0, 4.6),
        'piquete_a': (6.4, 5.9, 4.0), 'piquete_b': (6.4, 5.9, 4.2), 'piquete_c': (6.4, 5.9, 4.2), 'piquete_d': (6.4, 5.9, 4.8), 'estancia': (9.6, 7.2, 5.0), 'palco_acamp': (12.0, 5.8, 6.6), 'pavilhao': (12.0, 6.6, 4.6), 'gasometro': (14.0, 7.0, 7.0)}
PIQUETE = [[-3.2, -2.95, 3.2, 1.15], [-3.2, 2.6, -2.95, 2.9], [2.95, 2.6, 3.2, 2.9], [-3.0, 1.15, -2.4, 1.9], [2.0, 1.15, 3.1, 2.1]]
SOLIDO = {'igreja': [[-3.1, -5.0, 3.1, 6.6]], 'hospital': [[-5.25, -3.3, 5.25, 3.3], [-2.0, 3.3, 2.0, 5.0]], 'armazem': [[-4.3, -3, 4.3, 3], [-4.3, 3.0, -2.9, 4.4]],
          'ferraria': [[-4.75, -2.8, 1.45, 2.8], [1.45, -2.8, 4.75, 1.2]], 'padaria': [[-3.2, -2.5, 3.2, 2.5], [3.2, -1.4, 4.9, 1.4]], 'galpao_ctg': [[-6.25, -3.8, 6.25, 3.8], [-2.7, 5.5, -2.2, 6.1], [2.2, 5.5, 2.7, 6.1]],
          'museu': [[-3.5, -2.5, 3.5, 2.5]], 'cabana': [[-2.7, -2.3, 2.7, 2.3], [2.7, -1, 3.4, .4], [.6, 2.5, 2.4, 3.4]], 'casa_pesca': [[-3.2, -2.4, 3.2, 2.4], [.3, 2.4, 2.5, 3.6]],
          'coreto': [[-2.7, -2.7, 2.7, 2.7]], 'chafariz': [[-1.8, -1.8, 1.8, 1.8]], 'poste': [[-.2, -.2, .2, .2]], 'banco': [[-.9, -.3, .9, .3]], 'mural': [[-1.1, -.3, 1.1, .3]],
          'carroca': [[-1.3, -.8, 2.4, .8]], 'cerca': [[-1, -.15, 1, .15]], 'canteiro': [[-1.2, -1.2, 1.2, 1.2]], 'hortensia': [[-.55, -.55, .55, .55]],
          'fogo_chao': [[-1.4, -1.4, 1.4, 1.4]], 'arquibancada': [[-3, -2.1, 3, .4]], 'palanque': [[-1.5, -1, 2.2, 1]], 'cerca_rodeio': [[-1.5, -.2, 1.5, .2]], 'vaquinha': [[-.9, -.4, 1.1, .4]],
          'bandeirinhas': [[-3.1, -.15, -2.9, .15], [2.9, -.15, 3.1, .15]], 'mesa_campo': [[-1.2, -.95, 1.2, .95]], 'mastro_rs': [[-.35, -.35, .35, .35]], 'mastro_br': [[-.35, -.35, .35, .35]],
          'porteira_ctg': [[-2.5, -.35, -1.7, .35], [1.7, -.35, 2.5, .35]], 'farol': [[-2.1, -2.1, 2.1, 2.1]], 'barco_a': [], 'barco_b': [], 'trapiche': [], 'rede': [[-1.5, -.1, 1.5, .1]], 'junco': [],
          'guarda_sol': [[-.2, -.2, .2, .2]], 'araucaria_a': [[-.45, -.45, .45, .45]], 'araucaria_b': [[-.4, -.4, .4, .4]], 'xaxim': [[-.3, -.3, .3, .3]], 'basalto_a': [[-2.1, -1.4, 2.1, .7]],
          'basalto_b': [[-2.1, -1.4, 2.1, .7]], 'rochedo_a': [[-1.1, -.8, 1.1, .8]], 'rochedo_b': [[-.65, -.5, .65, .5]], 'pinguela': [], 'pinhao': [], 'marcela': [],
          'igreja_missoes': [[-7.5, -.5, -4.3, .8], [-2.7, -.5, -1.2, .8], [1.2, -.5, 2.7, .8], [4.3, -.5, 7.6, .8], [7.4, -2.3, 10.9, 1.1], [-7.4, -10.2, -6.5, 0], [6.5, -10.2, 7.4, 0]] + [[s * 3.4 - .5, -y - .5, s * 3.4 + .5, -y + .5] for s in (-1, 1) for y in (3.0, 5.6, 8.2)],
          'cruz_missioneira': [[-.95, -.95, .95, .95]], 'muro_a': [[-3, -.4, 3, .4]], 'muro_b': [[-2, -.4, 2, .4]], 'arcada': [[x - .4, -.4, x + .4, .4] for x in (-4.5, -1.5, 1.5, 4.5)],
          'piquete_a': PIQUETE, 'piquete_b': PIQUETE, 'piquete_c': PIQUETE, 'piquete_d': PIQUETE, 'estancia': [[-4.8, -3.1, 4.8, 2.0], [-2.2, 3.4, -1.8, 3.8], [1.8, 3.4, 2.2, 3.8], [-4.6, 2, -3.8, 2.8], [3.8, 2, 4.6, 2.8]],
          'pira': [[-1.6, -1.6, 1.6, 1.6]], 'cuia_gigante': [[-1.15, -1.15, 1.15, 1.15]], 'costelao': [[-3.2, -1.1, 3.2, 1.1]], 'barraca_cuia': [[-1.9, -1.2, 2.2, 1.4]], 'barraca_doce': [[-1.9, -1.2, 2.2, 1.4]], 'barraca_pilcha': [[-1.8, -1.2, 1.8, 1.4]],
          'portico': [[-4.95, -.8, -3.05, .8], [3.05, -.8, 4.95, .8]], 'roda_base': [[-3.2, -1.5, 3.2, 1.5], [-4.8, .4, -3.4, 1.6]], 'cancha_osso': [], 'banco_toco': [[-.28, -.28, .28, .28]],
          'reliquia': [], 'estatua': [[-.5, -.5, .5, .5]], 'placa_estrada': [[-.25, -.25, .25, .25]]}

BAIXAS = ('capim1', 'capim2', 'trevo', 'planta', 'flor3', 'seixo2', 'samambaia', 'cogumelo')

class Lugar:
    def __init__(s, id, w, d, m, sem, **meta):
        s.id, s.w, s.d, s.m = id, w, d, m; s.r = random.Random(sem); s.np = np.random.RandomState(sem); s.meta = meta
        ys, xs = np.mgrid[0:d * PPM, 0:w * PPM]; s.X = (xs + .5) / PPM; s.Z = (ys + .5) / PPM
        s.R, s.G, s.B, s.A = [np.zeros((d * PPM, w * PPM)) for _ in range(4)]
        s.cel = np.zeros((d * 2, w * 2), np.uint8); s.occ = np.zeros((d * PPM, w * PPM), bool); s.plano = np.zeros((d * PPM, w * PPM))
        s.pecas, s.plantas, s.gente, s.coisas, s.luzes, s.aguas, s.pisos, s.portas, s.bichos, s.coleta, s.saidas = [], {}, [], [], [], [], [], [], [], [], []
        s.alt_extra = np.zeros((d * PPM, w * PPM))
        s.relevo = .14; s.varanda = np.zeros((d * PPM, w * PPM), bool); s.arena = s.varanda.copy()   # sem planta / quase sem capim
        s.aberto = s.varanda.copy()   # só planta baixinha (perto das saídas)
    # ---- formas (distância com sinal, negativa dentro)
    def ret(s, x0, z0, x1, z1): return np.maximum(np.maximum(x0 - s.X, s.X - x1), np.maximum(z0 - s.Z, s.Z - z1))
    def elipse(s, cx, cz, rx, rz): q = np.hypot((s.X - cx) / rx, (s.Z - cz) / rz); return (q - 1) * min(rx, rz)
    def linha(s, pts, larg, suave=6):
        pts = curva(pts, suave) if len(pts) > 2 else pts; D = np.full(s.X.shape, 1e9)
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az; t = np.clip(((s.X - ax) * dx + (s.Z - az) * dz) / max(dx * dx + dz * dz, 1e-9), 0, 1); D = np.minimum(D, np.hypot(s.X - ax - dx * t, s.Z - az - dz * t))
        return D - larg / 2
    def pinta(s, canal, sd, ramp=.9, forca=1.0):
        c = getattr(s, canal); np.maximum(c, np.clip(.5 - sd / ramp, 0, 1) * forca, out=c)
        if canal in 'RG': s.occ |= sd < .25; s.plano = np.maximum(s.plano, np.clip(1 - sd / 1.5, 0, 1))
    def trilha(s, pts, larg=1.7, ramp=1.3): s.pinta('R', s.linha(pts, larg), ramp)
    def agua(s, sd, fundo=.8, y=-.35, ret=None, corre=(0, 0), funda_em=2.2):
        """sd: margem (negativa dentro). O chão afunda e a lâmina d'água fica em y."""
        s.A = np.maximum(s.A, np.clip(.25 - sd / funda_em, 0, 1) * (sd < .55)); s.alt_extra = np.where(sd < .9, np.minimum(s.alt_extra, s.alt_extra * 0 - fundo * suave((.9 - sd) / 1.9)), s.alt_extra)
        s.occ |= sd < .9; s.plano = np.maximum(s.plano, np.clip(1 - sd / 1.5, 0, 1)); s.marca(sd < .05, 2)
        zs, xs = np.where(sd < 1.0); r = ret or [xs.min() / PPM, zs.min() / PPM, (xs.max() + 1) / PPM, (zs.max() + 1) / PPM]; s.aguas.append({'ret': [round(float(v), 2) for v in r], 'y': y, 'corre': list(corre)})
    def marca(s, masc, v):
        m = masc.reshape(s.d * 2, PPM // 2, s.w * 2, PPM // 2).mean((1, 3)) > .45; s.cel[m] = v
    def peca(s, nome, x, z, rot=0, esc=1.0, y=0.0, solido=None, **k):
        p = {'n': nome, 'x': round(x, 2), 'z': round(z, 2)}
        if rot: p['r'] = rot
        if esc != 1: p['e'] = round(esc, 2)
        if y: p['y'] = y
        p.update(k); c, sn = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        rs = SOLIDO.get(nome) if solido is None else solido
        if rs is None: w, d, _ = PRED[nome]; rs = [[-w / 2, -d / 2, w / 2, d / 2]]
        LX = ((s.X - x) * c - (s.Z - z) * sn) / esc; LZ = ((s.X - x) * sn + (s.Z - z) * c) / esc
        for a in rs:
            sd = np.maximum(np.maximum(a[0] - LX, LX - a[2]), np.maximum(a[1] - LZ, LZ - a[3])); s.marca_min(sd < 0, 1); s.occ |= sd < .35
            if nome in PRED or nome in ('coreto', 'chafariz', 'farol', 'igreja_missoes'): s.plano = np.maximum(s.plano, np.clip(1 - sd / 2.2, 0, 1)); s.B = np.maximum(s.B, np.clip(.62 - sd / 1.1, 0, .62) * (s.G < .5))
        if nome in PRED:
            w, d, h = PRED[nome]
            if nome in ('armazem', 'ferraria', 'galpao_ctg'): s.varanda |= np.maximum(np.abs(LX) - w / 2 - .2, np.maximum(-LZ, LZ - d / 2 - 2.6)) < 0
            if nome.startswith('piquete') or nome == 'estancia': s.varanda |= np.maximum(np.abs(LX) - w / 2 - .1, np.abs(LZ) - d / 2 - .2) < 0   # assoalho da varanda sem capim
            if rot in (90, -90, 270): w, d = d, w
            p['predio'] = [round(x - w / 2, 2), round(z - d / 2, 2), w, d, h]
        s.pecas.append(p); return p
    def marca_min(s, masc, v):
        m = masc.reshape(s.d * 2, PPM // 2, s.w * 2, PPM // 2).mean((1, 3)) > .3; s.cel[m] = v
    def cercado(s, x0, z0, x1, z1, peca='cerca', passo=2.0, vaos=()):
        """Cerca em volta do retângulo; vaos: [(x, z)] onde fica sem o módulo."""
        def m(x, z, r):
            if not any(math.hypot(x - a, z - b) < passo * .55 for a, b in vaos): s.peca(peca, x, z, r)
        for i in range(int(round((x1 - x0) / passo))): m(x0 + (i + .5) * passo, z0, 0); m(x0 + (i + .5) * passo, z1, 0)
        for i in range(int(round((z1 - z0) / passo))): m(x0, z0 + (i + .5) * passo, 90); m(x1, z0 + (i + .5) * passo, 90)
    def fecha(s):
        """Beirada do mapa: sólida (fora do campo de andar)."""
        m = int(s.m * 2); s.cel[:m] = np.where(s.cel[:m] == 2, 2, 1); s.cel[-m:] = np.where(s.cel[-m:] == 2, 2, 1); s.cel[:, :m] = np.where(s.cel[:, :m] == 2, 2, 1); s.cel[:, -m:] = np.where(s.cel[:, -m:] == 2, 2, 1); s.abre()
    def abre(s):
        """Vão das saídas na beirada (norte, leste e oeste vão até o fim do desenho; no sul a troca é antes da margem)."""
        for q in s.saidas:
            if q['lado'] != 'sul': x0, z0, x1, z1 = [int(round(v * 2)) for v in q['vao']]; a = s.cel[max(z0, 0):z1, max(x0, 0):x1]; a[a == 1] = 0
    # ---- plantas
    def dist_livre(s): return ndimage.distance_transform_edt(~s.occ) / PPM
    def semeia(s, nomes, n, esc, folga, onde=None, entre=0.0, solido=0.0, tent=14):
        D = s.dist_livre(); pts = []; k = 0
        for _ in range(n * tent):
            if k >= n: break
            x, z = s.r.uniform(.3, s.w - .3), s.r.uniform(.3, s.d - .3); i, j = int(z * PPM), int(x * PPM)
            if s.varanda[i, j] or (s.arena[i, j] and (not nomes[0].startswith('capim') or s.r.random() > .1)): continue
            if s.aberto[i, j] and nomes[0] not in BAIXAS: continue
            if D[i, j] < folga or (onde is not None and s.r.random() > onde(x, z)): continue
            if entre and any((x - a) ** 2 + (z - b) ** 2 < entre * entre for a, b in pts): continue
            pts.append((x, z)); k += 1; nm = s.r.choice(nomes); s.plantas.setdefault(nm, []).extend([round(x, 2), round(z, 2), round(s.r.uniform(0, 6.28), 2), round(s.r.uniform(*esc), 2)])
            if solido:
                sd = np.hypot(s.X - x, s.Z - z) - solido; s.occ |= sd < .3; s.marca_min(sd < 0, 1)
        return pts
    def capim(s, denso=1.0, flores=1.0, onde=None):
        a = s.w * s.d * denso; dentro = onde or (lambda x, z: 1.0); tufo = ruido(s.np, s.w, s.d, 7)
        f = lambda x, z: dentro(x, z) * (.25 + 1.1 * tufo[min(int(z * 2), s.d * 2 - 1), min(int(x * 2), s.w * 2 - 1)])
        s.semeia(['capim1'], int(a * .55), (.25, .62), .25, f); s.semeia(['capim2'], int(a * .5), (.35, .95), .3, f); s.semeia(['trevo'], int(a * .08), (.22, .36), .2, f); s.semeia(['planta'], int(a * .03), (.16, .22), .2, f)
        s.semeia(['flor3', 'flor4'], int(a * .07 * flores), (.15, .24), .2, f); s.semeia(['seixo2', 'seixo3'], int(a * .03), (.25, .6), .15)
    def beirada(s, nomes, n, esc, sul=3.0, entre=2.3):
        """Mata em volta do mapa. No sul só recuada: árvore alta na frente tapa o Juca."""
        m = s.m
        s.semeia(nomes, n, esc, .5, lambda x, z: 1.0 if (x < m - .7 or x > s.w - m + .7 or z < m - .5 or z > s.d - m + sul) else 0.0, entre, tent=60)
    # ---- gravar
    def grava(s, previa=None):
        H = s.alt_extra.copy(); n1 = ruido(s.np, s.w, s.d, 11, PPM) - .5; n2 = ruido(s.np, s.w, s.d, 4, PPM) - .5
        borda = np.minimum(np.minimum(s.X, s.w - s.X), np.minimum(s.Z, s.d - s.Z)); H += s.relevo * (n1 * 2 + n2 * .8) * (1 - s.plano); H *= suave(borda / 1.2) if not s.meta.get('borda_livre') else 1
        H = np.where(s.alt_extra >= 0, np.maximum(H, -.2), H)   # baixada do relevo não desce até a lâmina d'água
        ix = np.linspace(0, s.w * PPM - 1, s.w * 2 + 1); iz = np.linspace(0, s.d * PPM - 1, s.d * 2 + 1); g = ndimage.map_coordinates(ndimage.gaussian_filter(H, 1.6), np.meshgrid(iz, ix, indexing='ij'), order=1)
        cm = np.clip(np.round(g * 100), -32000, 32000).astype('<i2')   # centímetros
        for p in s.pecas: p['y'] = round(p.get('y', 0) + (float(g[int(round(p['z'] * 2)), int(round(p['x'] * 2))]) if not p.pop('solto', 0) else 0), 2)
        img = np.stack([s.R, s.G, s.B, s.A], -1); Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), 'RGBA').save(f'{RAIZ}/assets/texturas/lugares/mascara_{s.id}.png')
        d = dict(id=s.id, largura=s.w, altura=s.d, margem=s.m, colisao=''.join(map(str, s.cel.ravel())), relevo=base64.b64encode(cm.tobytes()).decode(), pecas=s.pecas, plantas=s.plantas, gente=s.gente, coisas=s.coisas,
                 luzes=s.luzes, aguas=s.aguas, pisos=s.pisos, portas=s.portas, bichos=s.bichos, coleta=s.coleta, saidas=[{k: v for k, v in q.items() if k != 'vao'} for q in s.saidas], **s.meta)
        json.dump(d, open(f'{RAIZ}/dados/lugar_{s.id}.json', 'w'), ensure_ascii=False, separators=(',', ':'))
        # confere: todo ponto de uso alcançável a pé desde a chegada
        ch = s.meta['chegada']; ru, _ = ndimage.label(ndimage.binary_erosion(s.cel == 0, np.ones((2, 2)))); alvo = ru[int(ch[1] * 2), int(ch[0] * 2)]; ruins = []
        for o in s.gente + s.coisas + s.portas + s.coleta:
            q = int(max(o.get('raio', 1.3), 1.0) * 2); i, j = int(o['z'] * 2), int(o['x'] * 2)
            if not (ru[max(i - q, 0):i + q + 1, max(j - q, 0):j + q + 1] == alvo).any(): ruins.append(o.get('nome', o.get('id', '?')))
        print(s.id, f'{s.w}x{s.d}', 'peças', len(s.pecas), 'plantas', sum(len(v) // 4 for v in s.plantas.values()), 'json', os.path.getsize(f'{RAIZ}/dados/lugar_{s.id}.json') // 1024, 'KB', 'chegada', alvo > 0, 'SEM CAMINHO: ' + str(ruins) if ruins or not alvo else 'tudo alcançável')
        if previa: s.desenha(previa)
        return not ruins and alvo > 0
    def desenha(s, pasta):
        c = np.zeros(s.X.shape + (3,)); c[:] = (.5, .6, .25)
        for k, cor in (('B', (.7, .62, .4)), ('R', (.82, .69, .48)), ('G', (.6, .58, .55)), ('A', (.27, .5, .6))): a = np.clip((getattr(s, k) - .3) * 3, 0, 1)[..., None]; c = c * (1 - a) + np.array(cor) * a
        c[np.kron(s.cel == 1, np.ones((PPM // 2, PPM // 2))) > 0] *= .6
        im = Image.fromarray((c * 255).astype(np.uint8)); from PIL import ImageDraw; dr = ImageDraw.Draw(im)
        for p in s.pecas:
            if 'predio' in p: x, z, w, d, _ = p['predio']; dr.rectangle([x * PPM, z * PPM, (x + w) * PPM, (z + d) * PPM], outline='red'); dr.text((x * PPM, z * PPM), p['n'])
        for nm, l in s.plantas.items():
            if nm[:3] in ('arv', 'pin', 'umb', 'ara'):
                for i in range(0, len(l), 4): dr.ellipse([l[i] * PPM - 8, l[i + 1] * PPM - 8, l[i] * PPM + 8, l[i + 1] * PPM + 8], outline='darkgreen')
        for g in s.gente: dr.ellipse([g['x'] * PPM - 4, g['z'] * PPM - 4, g['x'] * PPM + 4, g['z'] * PPM + 4], fill='yellow')
        for g in s.coisas + s.coleta: dr.ellipse([g['x'] * PPM - 3, g['z'] * PPM - 3, g['x'] * PPM + 3, g['z'] * PPM + 3], fill='magenta')
        for g in s.portas: dr.ellipse([g['x'] * PPM - 4, g['z'] * PPM - 4, g['x'] * PPM + 4, g['z'] * PPM + 4], fill='white')
        im.save(f'{pasta}/mapa_{s.id}.png')

def suave(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)
def curva(p, n=6):
    p = [p[0]] + list(p) + [p[-1]]; o = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for k in range(n): t = k / n; o.append(tuple(.5 * (2 * b[i] + (c[i] - a[i]) * t + (2 * a[i] - 5 * b[i] + 4 * c[i] - d[i]) * t * t + (3 * b[i] - a[i] - 3 * c[i] + d[i]) * t ** 3) for i in (0, 1)))
    return o + [tuple(p[-1])]
def ruido(rs, w, d, passo, res=2):
    g = rs.rand(int(d / passo) + 4, int(w / passo) + 4); zz, xx = np.mgrid[0:d * res, 0:w * res]; return np.clip(ndimage.map_coordinates(g, [zz / res / passo + 1, xx / res / passo + 1], order=3), 0, 1)

ARV = ['arv1', 'arv2', 'arv3', 'arv4', 'arv5']
def pessoa(L, id, nome, x, z, f, falas, anim='parado', h=(7, 19), **k): L.gente.append(dict(id=id, nome=nome, x=x, z=z, f=f, falas=falas, anim=anim, h=list(h), **k))
def coisa(L, nome, x, z, raio, desc, jogo, **k): L.coisas.append(dict(nome=nome, x=x, z=z, raio=raio, desc=desc, jogo=jogo, **k))
def saida(L, lado, p, trilha=None):
    """Saída a pé na beirada: o Juca passa dela e aparece no lugar vizinho daquele lado (LADOS, em lugares.gd).
    lado: 'norte', 'sul', 'leste' ou 'oeste'; p: posição ao longo do lado (z no leste/oeste, x no norte/sul).
    trilha: pontos do caminho até a beirada. A primeira saída do lugar é também a chegada padrão."""
    if trilha: L.trilha(trilha, 2.6)
    f0 = {'norte': 7.0, 'sul': L.m + 1.4, 'oeste': 5.0, 'leste': 2.4}[lado]   # onde troca de mapa: longe da barra de itens (sul) e das placas do alto (norte e oeste)
    def em(a, b=0.0): return {'oeste': (a, p + b), 'leste': (L.w - a, p + b), 'norte': (p + b, a), 'sul': (p + b, L.d - a)}[lado]
    def caixa(a0, a1, b0, b1): (x0, z0), (x1, z1) = em(a0, b0), em(a1, b1); return [round(v, 2) for v in (min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1))]
    ang = {'oeste': 0.0, 'leste': 3.14, 'norte': -1.57, 'sul': 1.57}[lado]
    x, z = em(f0 + .7); cx, cz = em(f0 + 4.8)
    L.saidas.append(dict(lado=lado, ret=caixa(-1, f0, -2, 2), vao=caixa(0, max(L.m, f0) + .5, -2, 2), chega=[round(cx, 2), round(cz, 2), ang]))
    L.meta.setdefault('chegada', L.saidas[0]['chega'])
    L.aberto |= (L.ret(*caixa(-1, 14, -3, 9)) if lado in ('oeste', 'leste') else L.ret(*caixa(-1, f0 + 6, -3.5, 3.5))) < 0   # nada alto tapando a saída
    L.peca('placa_estrada', *em(f0 + 1.6, -2.7)); L.peca('poste', *em(f0 + 4.4, -2.7)); px, pz = em(f0 + 4.4, -2.7); L.luzes.append([px, 2.9, pz, 7.5])
    coisa(L, 'Saída ' + lado, x, z, 1.9, 'O caminho segue daqui para o lugar vizinho.', 'Seguir (F)', acao='sair:' + lado, marco=[x, z, 1.9])

# ================================================================== Vila
def vila():
    L = Lugar('vila', 78, 72, 7, 11, nome='Vila do Pampa', relevo_tom='normal'); o = 7
    # ruas de paralelepípedo: a da igreja (norte), a do comércio (meio) e a de baixo
    for sd in (L.ret(o + 1, 20.4, 71, 23.8), L.ret(o + 1, 37.6, 71, 41.0), L.ret(o + 1, 53.4, 71, 56.2), L.ret(26.6, 20.4, 29.4, 41), L.ret(48.6, 20.4, 51.4, 41), L.ret(37.4, 41, 40.6, 53.6)): L.pinta('G', sd, .5)
    L.pinta('G', L.ret(29.2, 23.6, 48.8, 37.8), .5); L.meta['praca'] = [29.4, 23.8, 48.6, 37.6]
    saida(L, 'oeste', 39.3, [(9, 39.3), (-1, 39.3)]); saida(L, 'leste', 39.3, [(70, 39.3), (79, 39.3)])
    saida(L, 'norte', 32.2, [(32.3, 21), (32.4, 12), (32.2, -1)]); saida(L, 'sul', 39.3); L.trilha([(39, 56), (39, 60), (39.6, 72)], 3.0)
    # rua da igreja
    L.peca('escola', 14.5, 16.6); L.peca('delegacia', 25.3, 16.7); L.peca('igreja', 39, 13.0); L.peca('hospital', 53.0, 15.0); L.peca('casa_enxaimel', 65.5, 17.0)
    # quadra do comércio, dos dois lados da praça
    L.peca('farmacia', 12.6, 34.3); L.peca('armazem', 21.6, 32.8); L.peca('padaria', 55.6, 34.6); L.peca('casa_azul', 65.6, 34.6)
    # rua de baixo
    L.peca('ferraria', 14.2, 50.0); L.peca('casa_rosa', 24.2, 50.3); L.peca('casa_amarela', 32.6, 50.3); L.peca('pecuaria', 47.6, 49.6); L.cercado(54.5, 44.4, 66.5, 52.4, vaos=[(61.5, 52.4)])
    L.pinta('B', L.ret(55, 45, 66, 52), 2.0, .55)
    # praça: coreto, chafariz, canteiros, bancos e mural
    L.peca('coreto', 39, 28.0); L.peca('chafariz', 39, 34.4)
    for x, z in ((32.2, 26.6), (45.8, 26.6), (32.2, 34.8), (45.8, 34.8)): L.peca('canteiro', x, z)
    for x, z, r in ((32.2, 28.9, 0), (45.8, 28.9, 0), (32.2, 32.4, 180), (45.8, 32.4, 180), (35.2, 36.4, 180), (42.8, 36.4, 180)): L.peca('banco', x, z, r)
    L.peca('mural', 34.4, 24.9)
    coisa(L, 'Mural de encomendas', 34.4, 25.6, 1.5, 'Os vizinhos deixam aqui bilhetes do que precisam. Quem entrega ganha mais do que na caixa de remessa.', 'Ver as encomendas do dia (F)', acao='encomendas')
    coisa(L, 'Coreto', 39, 31.0, 1.6, 'O coreto de 1912. Aos domingos a banda da vila toca aqui.', 'Ouvir a banda no domingo (F)', acao='coreto')
    coisa(L, 'Chafariz', 39, 36.4, 1.4, 'Dizem que quem joga uma pila e pensa na lavoura colhe melhor.', 'Jogar uma pila (F)', acao='chafariz')
    for x, z in ((30.2, 24.6), (47.8, 24.6), (30.2, 37.0), (47.8, 37.0), (11, 24.4), (21, 24.4), (57, 24.4), (67, 24.4), (17, 41.6), (57, 41.6), (28, 57.0), (50, 57.0), (18, 57.0), (66, 41.6)): L.peca('poste', x, z); L.luzes.append([x, 2.9, z, 7.5])
    L.peca('carroca', 27.8, 58.9, 12)
    for x, z in ((35.0, 19.4), (43.0, 19.4), (62.0, 19.7), (69.0, 19.7), (62.1, 37.2), (69.2, 37.2), (20.7, 52.9), (29.0, 52.9), (36.0, 52.8), (9.0, 36.6), (60.0, 19.6), (8.9, 19.4)): L.peca('hortensia', x, z, L.r.randrange(360))
    for q, x, z in (('farmacia', 12.6, 37.6), ('armazem', 21.6, 37.7), ('padaria', 53.9, 37.6), ('ferraria', 12.3, 53.3), ('pecuaria', 47.6, 53.3), ('hospital', 53.0, 20.4), ('delegacia', 25.3, 20.1)): L.portas.append(dict(id=q, x=x, z=z))
    coisa(L, 'Igreja de Santo Antônio', 39, 20.3, 1.6, 'A igrejinha branca da vila. O sino toca às seis da tarde.', 'Acender uma vela (F)', acao='igreja')
    coisa(L, 'Escola', 14.5, 20.2, 1.6, 'A escola rural onde o Juca aprendeu a ler.', 'Responder a pergunta da professora (F)', acao='escola')
    coisa(L, 'Curral da pecuária', 60.5, 53.0, 1.6, 'Os bichos à venda ficam aqui até alguém levar.', 'Comprar bichos dentro da loja', acao='')
    coisa(L, 'Casa amarela', 32.05, 53.4, 1.1, 'Casa do vô Zeca. Sempre tem cheiro de bolo de fubá.', 'Conversar com ele na praça', acao='')
    coisa(L, 'Casa rosa', 23.65, 53.4, 1.1, 'A família do Ataliba mora aqui.', 'Só olhar', acao='')
    coisa(L, 'Casa azul', 65.05, 37.7, 1.1, 'A casa do gaiteiro. De noite dá para ouvir a gaita da rua.', 'Só olhar', acao='')
    coisa(L, 'Casa enxaimel', 64.95, 20.1, 1.1, 'Casa de imigrantes alemães, com as madeiras à vista.', 'Só olhar', acao='')
    pessoa(L, 'professora', 'Professora Marlene', 17.6, 20.6, -1.2, ['Bom dia, Juca! Todo dia tenho uma pergunta nova sobre o Rio Grande.', 'Quem estuda a terra planta melhor, sabia?'], h=(7.5, 17.5), acao='escola')
    pessoa(L, 'padre', 'Padre Anselmo', 41.6, 20.9, -1.6, ['Que a chuva venha na hora certa, meu filho.', 'O sino é de 1898. Veio de carreta lá de Pelotas.', 'Teu avô ajudou a pintar esta igreja, sabia?'], h=(7, 19))
    pessoa(L, 'vovo', 'Vô Zeca', 45.8, 32.9, -1.57, ['Senta aqui, guri. Na praça a vida passa mais devagar.', 'Marcela boa é a colhida na Sexta-feira Santa, antes do sol nascer.', 'Na mata da cascata ainda tem pinhão do tempo do meu avô.'], 'sentado_cadeira', h=(8, 18), y=.12)
    pessoa(L, 'guri', 'Nico', 36.5, 32.0, -.5, ['Tu já viu a cascata? É da altura da igreja!', 'Quando eu crescer vou laçar que nem o patrão do CTG.', 'Aposto que chego no chafariz antes de ti!'], h=(9, 18.5), esc=.74, rota=[[36.5, 32.0], [37.4, 34.6], [41.8, 34.9], [41.9, 31.9]])
    pessoa(L, 'guria', 'Bel', 42.4, 31.6, 3.6, ['Eu dou comida para as pombas do coreto.', 'A minha vó faz a melhor cuca da vila.', 'No farol da lagoa dá para ver o mundo inteiro!'], h=(9, 18.5), esc=.72, rota=[[42.4, 31.6], [35.9, 31.6], [35.6, 25.9], [42.6, 25.2]])
    pessoa(L, 'gaiteiro', 'Tio Nestor', 39, 28.6, -1.57, ['A gaita chora, mas quem dança ri!', 'Sábado de noite eu toco no CTG. Aparece lá!'], 'segurando', h=(15, 20), y=.86, livre=True, raio=3.4)
    pessoa(L, 'guarda', 'Guarda Moacir', 28.0, 25.0, -1.4, ['Tudo tranquilo na vila, como sempre.', 'Perdeu alguma coisa? O delegado Peixoto guarda os achados.'], h=(6, 22), rota=[[28, 25], [28, 39.3], [50, 39.3], [50, 22.1], [28, 22.1]])
    pessoa(L, 'peao', 'Amâncio', 57.8, 54.2, 1.57, ['Bicho bom se conhece pelo olho.', 'Lá no CTG o tiro de laço paga prêmio para quem acerta as três.'], h=(7, 18))
    for t, x, z in (('vaca', 58, 47), ('ovelha', 62.5, 49.8), ('ovelha', 64, 47.2), ('cavalo', 57.4, 50.2)): L.bichos.append(dict(tipo=t, x=x, z=z, area=[55.4, 45.4, 65.6, 51.6]))
    for t, x, z in (('galinha', 23, 46.0), ('galinha', 30.5, 45.6)): L.bichos.append(dict(tipo=t, x=x, z=z, area=[x - 2.5, z - 1.2, x + 2.5, z + 1.0]))
    L.fecha(); L.beirada(ARV + ['pin1', 'pin2'], 150, (.45, .8))
    L.semeia(ARV, 16, (.5, .72), 1.7, lambda x, z: 1.0 if z < 49 else 0, 4.0, .45); L.semeia(['arb1', 'arb2', 'arbflor', 'arbfruta'], 46, (.75, 1.1), .6, None, 1.5, .4); L.semeia(['moita'], 26, (.36, .5), .5, None, 1.5); L.capim(.75, 1.5); return L

# ================================================================== CTG
def ctg():
    L = Lugar('ctg', 68, 66, 7, 23, nome='CTG Porteira do Pampa'); L.relevo = .2
    L.pinta('B', L.ret(12, 20.4, 40, 27.6), 3.2, .85); L.trilha([(17, 66), (17, 50), (17.4, 40), (19, 30), (22, 24)], 2.8); L.trilha([(18.6, 33), (26, 31), (34, 30.4), (42, 29)], 2.2); saida(L, 'sul', 17); saida(L, 'oeste', 41.6, [(17.2, 42), (10, 41.4), (-1, 41.6)])
    L.peca('galpao_ctg', 22, 15.4); L.portas.append(dict(id='ctg', x=22, z=20.2)); L.peca('porteira_ctg', 17, 46.6)
    L.peca('fogo_chao', 34.4, 21.6); coisa(L, 'Fogo de chão', 34.4, 21.6, 2.3, 'Costela assando devagar desde a madrugada. O cheiro chega na estrada.', 'Comer churrasco (F)', acao='churrasco'); L.luzes.append([34.4, 1.2, 21.6, 8.0])
    for x, z, r in ((38.6, 24.6, 0), (30.6, 25.8, 0), (40.2, 20.6, 90)): L.peca('mesa_campo', x, z, r)
    for x, z, r in ((22, 26.8, 0), (28.6, 23.2, 90), (13.6, 23.4, 90)): L.peca('bandeirinhas', x, z, r)
    L.peca('mastro_br', 13.0, 21.4); L.peca('mastro_rs', 14.8, 21.4)
    # cancha de laço: areia, cerca, palanque e arquibancada do lado norte
    L.pinta('B', L.ret(30, 36, 60, 51), 1.2, 1.0); L.arena |= L.ret(30, 36, 60, 51) < 0; L.cercado(30, 36, 60, 51, 'cerca_rodeio', 3.0, vaos=[(34.5, 36)]); L.peca('palanque', 39.4, 33.6); L.peca('arquibancada', 47.2, 34.0); L.peca('arquibancada', 54.2, 34.0); L.peca('vaquinha', 50, 43.6); L.meta['laco'] = [42.5, 43.6]
    coisa(L, 'Cancha de laço', 42.5, 43.6, 3.2, 'Areia fofa, vaquinha parada e o laço de doze braças. Acertar as guampas é questão de tempo certo.', 'Tiro de laço (F)', acao='laco')
    # potreiro dos cavalos
    L.aberto |= L.ret(8, 28, 16, 38) < 0; L.cercado(8, 28, 16, 38); [L.bichos.append(dict(tipo='cavalo', x=x, z=z, area=[8.9, 28.9, 15, 37])) for x, z in ((10.5, 31), (13.4, 35))]
    coisa(L, 'Cavalos do CTG', 16.7, 33, 1.8, 'Os crioulos da cavalgada do 20 de Setembro.', 'Só admirar', acao='')
    pessoa(L, 'patrao', 'Patrão Valdomiro', 25.4, 21.4, -1.2, ['Buenas! A porteira do CTG está sempre aberta para o neto do teu avô.', 'Sábado tem baile a partir das sete da noite. Vem pilchado!', 'Tradição não é guardar cinza, é manter o fogo aceso.'], h=(8, 24), anim='parado_pe')
    pessoa(L, 'prenda_azul', 'Anita', 18.6, 22.6, -1.0, ['A chula é dança de homem, mas eu ganho de todos.', 'Bah, tu dança o xote ou só pisa no pé?'], h=(9, 24), acao='dancar')
    pessoa(L, 'assador', 'Seu Gaudério', 36.7, 21.0, 2.9, ['Costela é doze horas de fogo baixo. Pressa estraga a carne.', 'Sal grosso, fogo e paciência. O resto é conversa.'], h=(8, 24), acao='churrasco', anim='trabalhando')
    pessoa(L, 'peao', 'Laurindo', 40.6, 42.4, 0.0, ['O segredo é soltar quando a armada abre bem em cima da guampa.', 'Três rodeios, três armadas. Quem acerta as três leva o prêmio.'], h=(8, 19), acao='laco')
    pessoa(L, 'guri', 'Piazinho', 47.5, 34.7, -1.57, ['Vai, tchê! Laça ela!', 'Meu pai já laçou quarenta sem errar!'], 'sentado_cadeira', h=(9, 18.5), esc=.74, y=.32, livre=True)
    pessoa(L, 'gaiteiro', 'Tio Nestor', 30.2, 21.0, -.6, ['No sábado o baile vai até o galo cantar.', 'Vaneira, xote, rancheira... escolhe que eu toco.'], 'segurando', h=(20, 24))
    for x, z in ((17, 28.6), (27.6, 28.4), (37, 29.2), (12.6, 45), (45, 31.0), (57, 31.5)): L.peca('poste', x, z); L.luzes.append([x, 2.9, z, 7.5])
    L.peca('carroca', 27.4, 48.0, -20); L.peca('hortensia', 30.2, 17.2); L.peca('hortensia', 13.6, 17.6, 60)
    L.plantas['umbu'] = [45.0, 18.0, 1.2, 1.0]; sd = np.hypot(L.X - 45, L.Z - 18) - 1.3; L.occ |= sd < 2; L.marca_min(sd < 0, 1); L.peca('banco', 45.0, 20.6)
    L.fecha(); L.beirada(ARV + ['ara_a', 'ara_b'], 130, (.5, .85)); L.semeia(ARV + ['ara_b'], 26, (.5, .8), 1.9, lambda x, z: 1.0 if z < 34 or x < 30 else 0, 4.5, .45)
    L.semeia(['arb1', 'arb2', 'arbflor', 'touceira', 'pedra1', 'pedra4'], 50, (.7, 1.1), .7, None, 1.6, .4); L.capim(.95, .8); return L

# ================================================================== Mata da Cascata
def mata():
    L = Lugar('mata', 66, 78, 7, 37, nome='Mata da Cascata', tom_mata=1); L.relevo = .34; cx = 33.0
    lin = 18.4 + 1.6 * np.sin(L.X * .23) - 1.2 * np.exp(-((L.X - cx) / 4.0) ** 2)   # linha do paredão
    H = 4.0; topo = suave((lin - .2 - L.Z) / .8); L.alt_extra += H * topo; L.occ |= L.Z < lin + 1.0; L.marca(L.Z < lin + .4, 1); L.plano = np.maximum(L.plano, np.clip(1 - np.abs(L.Z - lin) / 1.5, 0, 1))
    # arroio de cima, queda, poço e o arroio que desce para o oeste
    alto = L.linha([(35, -1), (34.4, 8), (cx, 13), (cx, 19)], 3.0); leito = suave((.5 - alto) / 1.0) * (L.Z < lin + .2); L.alt_extra -= .7 * leito; L.A = np.maximum(L.A, np.clip(.5 - alto / 1.8, 0, 1) * (L.Z < lin - .1)); L.occ |= alto < 1.2
    L.aguas.append(dict(ret=[28.5, 0, 38.5, 17.6], y=H - .32, corre=[0, .9])); L.meta['queda'] = [cx, 17.1, 3.1, H - .32, -.38, 1.7]
    poco = L.elipse(cx, 22.8, 7.0, 4.6) + .5 * np.sin(L.X * 1.1) * np.cos(L.Z * .9); baixo = L.linha([(29, 25), (25.5, 28.5), (22, 33), (21.4, 38), (21.6, 43), (18, 49), (9, 54), (-2, 56)], 2.9)
    L.agua(np.minimum(poco, baixo) + (L.Z < lin + .1) * 9, 1.0, -.38, corre=(0, .35)); L.marca_min((L.Z < lin + .4), 1)
    for k in range(17):
        x = 1.6 + k * 4.05
        if abs(x - cx) > 2.9: L.peca('basalto_a' if k % 2 else 'basalto_b', x, float(18.4 + 1.6 * math.sin(x * .23) - 1.2 * math.exp(-((x - cx) / 4) ** 2)) + .25, L.r.uniform(-6, 6), 1.12, -.1, solto=1)
    L.peca('basalto_a', 37.4, float(18.4 + 1.6 * math.sin(37.4 * .23) - 1.2 * math.exp(-((37.4 - cx) / 4) ** 2)) + .25, 15, 1.12, -.1, solto=1)
    for x, z, n, r in ((29.9, 18.6, 'rochedo_a', 20), (36.3, 18.7, 'rochedo_a', 200), (31.0, 20.0, 'rochedo_b', 60), (35.4, 20.2, 'rochedo_b', 10), (27.2, 24.2, 'rochedo_a', 80), (39.6, 24.6, 'rochedo_b', 100), (36.0, 26.6, 'rochedo_b', 30), (24.4, 36, 'rochedo_b', 40), (19.0, 46.5, 'rochedo_a', 0)): L.peca(n, x, z, r)
    # trilhas e pinguela
    saida(L, 'leste', 58.6); L.trilha([(67, 58.6), (58, 58.9), (48, 60.4), (41, 58.6), (37, 53), (33, 46), (33, 38), (34.6, 31), (34, 28.4)], 1.7); L.trilha([(33, 40.6), (28, 40.4), (25, 40.3), (18, 40.3), (13, 38), (12, 31), (15, 27)], 1.4); L.trilha([(33.6, 43), (40, 42), (46, 41.4), (49, 42)], 1.6)
    L.peca('pinguela', 21.5, 40.3, 0, 1.0, .0, solto=1); L.pisos.append([18.3, 39.55, 24.7, 41.05, .46]); L.marca(L.ret(17.9, 39.5, 25.1, 41.1) < 0, 0)
    L.peca('cabana', 48.8, 37.4); coisa(L, 'Cabana da Iara', 48.0, 40.6, 1.9, 'A casa da erveira. O varal cheira a marcela, guaco e erva-mate.', 'Comprar e vender ervas (F)', acao='ervas')
    coisa(L, 'Cascata do Avô', 34.0, 28.0, 2.4, 'A água desce quatro metros pelo basalto. O avô dizia que aqui se lava o cansaço.', 'Refrescar as mãos (F)', acao='cascata')
    pessoa(L, 'erveira', 'Dona Iara', 46.6, 41.0, -1.3, ['Marcela para o estômago, guaco para a tosse e mate para a prosa.', 'A mata dá tudo todo dia, mas só para quem colhe com respeito.', 'Pinhão eu compro. Marcela também. E a erva-mate, então, nem se fala!'], h=(7, 19), acao='ervas')
    pessoa(L, 'guia', 'Jandira', 37.0, 30.0, 2.3, ['Escuta só: isso é barulho de água caindo no basalto.', 'Do outro lado da pinguela tem pinhão que ninguém junta.', 'As araucárias são mais velhas que a vila inteira.'], h=(8, 18))
    # coleta do dia: some quando o Juca pega e volta no dia seguinte
    for t, l in (('pinhao', [(12.2, 34.2), (14.6, 29.0), (10.4, 38.4), (16.0, 36.4), (42.4, 47.6), (52.6, 45.0), (28.2, 45.4)]), ('marcela', [(41.4, 34.4), (44.0, 31.4), (30.0, 33.2), (15.8, 43.6), (43.6, 53.4), (28.0, 52.2)]), ('erva', [(53.4, 34.0), (55.0, 38.6), (53.0, 41.4), (11.0, 28.6), (47.2, 48.6)])):
        for x, z in l: L.coleta.append(dict(tipo=t, x=x, z=z)); L.occ |= np.hypot(L.X - x, L.Z - z) < .8
    L.fecha(); nome = ['ara_a', 'ara_b', 'ara_a', 'pin1', 'arv2', 'arv5']; L.beirada(nome, 190, (.75, 1.1), 3.5, 2.2)
    L.semeia(['ara_a', 'ara_b'], 26, (.8, 1.15), 1.4, lambda x, z: 1.0 if z > 23 else .0, 4.2, .45); L.semeia(['arv2', 'arv5', 'pin2'], 22, (.5, .75), 1.3, lambda x, z: 1.0 if z > 23 else 0, 3.6, .45); L.semeia(['ara_a', 'arv1', 'pin1'], 34, (.6, 1.0), .9, lambda x, z: 1.0 if z < 16 else 0, 3.0)
    L.semeia(['xaxim'], 26, (.7, 1.1), .6, lambda x, z: 1.0 if z > 21 else 0, 2.4, .3); L.semeia(['arb1', 'arb2', 'pedra1', 'pedra4', 'tora', 'toco'], 60, (.7, 1.1), .6, lambda x, z: 1.0 if z > 21 else 0, 1.7, .4); L.semeia(['samambaia'], 420, (.35, .65), .3); L.semeia(['cogumelo'], 90, (.22, .32), .3); L.capim(.55, .5); return L

# ================================================================== Lagoa
def lagoa():
    L = Lugar('lagoa', 80, 64, 7, 53, nome='Lagoa dos Barros', areia=1.0, borda_livre=1); L.relevo = .22
    prat = 37.0 + 1.7 * np.sin(L.X * .16 + .5) + .8 * np.sin(L.X * .41) - 7.5 * np.exp(-((L.X - 12) / 7.0) ** 2) + 9.0 * np.exp(-((L.X - 64) / 6.5) ** 2)
    L.pinta('B', prat * 0 - 9 + np.abs(L.Z - prat + 2.6) * 1 + 5.6, 2.0, 1.0); L.agua(prat - L.Z, 1.5, -.3, corre=(.12, -.1), funda_em=7.0, ret=[-60, 26, 140, 130]); L.meta['agua_funda'] = 7.0
    fr = np.clip((2.0 - L.X) / 2.0, 0, 1) + np.clip((L.X - L.w + 2) / 2, 0, 1); L.meta['sem_fora'] = 'sul'
    saida(L, 'norte', 20); L.trilha([(20, -1), (20, 8), (20.6, 16), (24, 23), (30, 29)], 2.4); L.trilha([(24, 22.6), (36, 21), (48, 23), (58, 29), (63, 34)], 1.8); L.trilha([(29.5, 28.6), (31, 33)], 2.0)
    L.peca('casa_pesca', 36.4, 27.0); coisa(L, 'Peixaria do Seu Lauro', 37.8, 30.8, 1.7, 'Peixe fresco no gelo. Ele paga melhor que a caixa de remessa.', 'Vender e comprar peixe (F)', acao='peixaria')
    # trapiche: 8 módulos de 2 m para dentro da lagoa, com a ponta larga
    zi = 35.0
    for k in range(8): L.peca('trapiche', 31, zi + k * 2 + 1, 0, 1, -.12, solto=1)
    for x in (29.1, 32.9): L.peca('trapiche', x, zi + 15, 0, 1, -.12, solto=1)
    L.pisos += [[30.05, zi - .1, 31.95, zi + 16, .41], [28.15, zi + 14, 33.85, zi + 16, .41]]; L.marca(L.ret(30.0, zi - 1, 32.0, zi + 16) < 0, 0); L.marca(L.ret(28.0, zi + 14, 34, zi + 16) < 0, 0)
    coisa(L, 'Ponta do trapiche', 31, zi + 14.8, 2.0, 'Aqui a lagoa é funda: é onde moram os peixes grandes.', 'Pescar com a vara na mão (F)', acao='pesca_funda')
    for n, x, z, r in (('barco_a', 34.4, 42.4, 84), ('barco_b', 27.7, 45.8, 97), ('barco_a', 46.5, 36.0, 24), ('barco_b', 49.6, 35.4, -12)): L.peca(n, x, z, r, 1, -.42 if z > 40 else .0, solto=1 if z > 40 else 0, solido=[] if z > 40 else [[-1.7, -.5, 1.7, .5]])
    for x, z, r in ((42.6, 30.6, 6), (45.8, 31.3, 10)): L.peca('rede', x, z, r)
    L.peca('farol', 64, 34.6); coisa(L, 'Farol da Lagoa', 64, 37.4, 1.7, 'O farol de 1931. Guiava as barcaças de arroz de volta para o porto.', 'Subir e olhar a paisagem (F)', acao='farol'); L.luzes.append([64, 8.0, 34.6, 14.0])
    for x, z, n, r in ((59.6, 42.0, 'rochedo_a', 0), (68.6, 41.8, 'rochedo_a', 140), (64.2, 45.6, 'rochedo_a', 60), (61.6, 44.4, 'rochedo_b', 20), (67.0, 44.2, 'rochedo_b', 80), (71.0, 38.0, 'rochedo_b', 0), (57.4, 39.6, 'rochedo_b', 50)): L.peca(n, x, z, r)
    for x, z, r in ((22.6, 33.6, 20), (18.4, 32.4, -30), (52.6, 33.4, 60)): L.peca('guarda_sol', x, z, r)
    for x, z, r in ((40.8, 24.8, 0), (61, 31.0, 0)): L.peca('banco', x, z, r)
    for x, z in ((23, 18), (33, 23.2), (45, 24.8), (57, 26.4), (29.2, 33.6)): L.peca('poste', x, z); L.luzes.append([x, 2.9, z, 7.5])
    pessoa(L, 'pescador', 'Seu Lauro Filho', 34.9, 31.0, -1.0, ['O pai ficou no arroio do teu sítio, eu vim para a lagoa grande.', 'Tainha entra de tardinha. Na ponta do trapiche, vara firme!', 'Vento norte, pescador que não se importe.'], h=(6, 20), acao='peixaria')
    pessoa(L, 'guia', 'Faroleira Rosa', 61.4, 37.6, -1.0, ['Oitenta e dois degraus. Eu subo todo dia, faz trinta anos.', 'Quando a luz acende, os biguás voltam para a margem.'], h=(7, 23))
    pessoa(L, 'guria', 'Luana', 20.4, 33.4, -1.2, ['A água está geladinha! Entra tu primeiro!', 'Achei uma concha que parece um coração.'], h=(9, 18), esc=.72, rota=[[20.4, 33.4], [24.4, 32.4], [26.0, 34.0]])
    pessoa(L, 'vovo', 'Vô Onofre', 40.8, 25.1, -1.57, ['Venho ver o pôr do sol desde guri. Nenhum é igual ao outro.'], 'sentado_cadeira', h=(14, 20), y=.12)
    for x, z in ((12.4, 27.4), (54.6, 32.6), (47.4, 33.2), (69.4, 34.6)): L.coleta.append(dict(tipo='concha', x=x, z=z)); L.occ |= np.hypot(L.X - x, L.Z - z) < .7
    m = int(L.m * 2); L.cel[:m] = 1; L.cel[:, :m] = np.where(L.cel[:, :m] == 2, 2, 1); L.cel[:, -m:] = np.where(L.cel[:, -m:] == 2, 2, 1); L.abre()
    # juncos na água rasa
    ok = 0
    for _ in range(4000):
        x, z = L.r.uniform(1, 79), L.r.uniform(28, 48); i, j = int(z * PPM), int(x * PPM); q = L.Z[i, j] - prat[i, j]
        if .2 < q < 1.6 and (x < 26 or 38 < x < 58) and L.r.random() < (.9 if math.sin(x * .9) > .2 else .05): L.plantas.setdefault('junco', []).extend([round(x, 2), round(z, 2), round(L.r.uniform(0, 6), 2), round(L.r.uniform(.7, 1.1), 2)]); ok += 1
        if ok > 130: break
    praia = lambda x, z: 1.0 if z < 30 - 7.5 * math.exp(-((x - 12) / 7) ** 2) + 5 * math.exp(-((x - 64) / 6.5) ** 2) else .04
    L.beirada(ARV + ['pin1', 'pin2'], 110, (.5, .85), 99); L.semeia(ARV + ['pin2'], 30, (.5, .75), 1.7, praia, 4.0, .45); L.semeia(['arb1', 'arb2', 'touceira', 'touceira', 'pedra1', 'arbflor'], 64, (.7, 1.1), .6, lambda x, z: max(praia(x, z), .25), 1.6, .4); L.capim(.85, .9, praia); return L

# ================================================================== Ruínas das Missões
def missoes():
    L = Lugar('missoes', 70, 72, 7, 71, nome='Ruínas das Missões', terra_vermelha=1.0); L.relevo = .24
    L.trilha([(34, 30), (34, 44), (34.6, 52), (37.4, 57), (42, 58.3)], 2.2); L.trilha([(34, 38), (46, 38.6), (54, 39.4)], 1.8); saida(L, 'oeste', 38.6, [(33.6, 40), (24, 38), (16, 37.8), (8, 38.6), (-1, 38.6)]); L.trilha([(18, 37.6), (14, 32), (13, 27)], 1.6); L.trilha([(34, 30), (34, 24), (34, 18)], 1.9)
    L.pinta('B', L.ret(26.5, 25.6, 45, 30.5), 2.4, .8); L.pinta('B', L.ret(27.5, 16, 40.4, 25), 1.6, .7)
    L.peca('igreja_missoes', 34, 25.0); L.meta['ruina'] = 1
    L.peca('cruz_missioneira', 34, 40.6); L.pinta('R', L.elipse(34, 40.6, 2.8, 2.8), 1.2)
    L.peca('museu', 54.6, 37.4); L.portas.append(dict(id='museu', x=54.6, z=39.8)); L.peca('estatua', 49.4, 40.6); L.peca('estatua', 59.8, 40.6)
    L.peca('arcada', 14.4, 24.0); L.peca('arcada', 13.0, 17.2, 0)
    for n, x, z, r in (('muro_a', 20.4, 20.6, 90), ('muro_b', 10.0, 33.2, 12), ('muro_a', 24.0, 33.6, -4), ('muro_b', 49.0, 27.0, 80), ('muro_a', 55.4, 24.2, 5), ('muro_b', 60.4, 28.4, 100), ('muro_a', 16.6, 44.8, 8), ('muro_b', 24.6, 49.0, -20), ('muro_b', 47.8, 49.4, 14), ('muro_a', 48.0, 16.6, 0)): L.peca(n, x, z, r)
    pessoa(L, 'guia', 'Guia Tainá', 37.6, 31.6, 2.2, ['Esta igreja é de 1745. Os guaranis ergueram pedra por pedra, sem cimento.', 'Dizem que há cinco relíquias de cerâmica perdidas nas ruínas. O museu dá prêmio a quem achar.', 'No fim da tarde a pedra fica cor de fogo.'], h=(8, 19))
    pessoa(L, 'professora', 'Arqueóloga Lígia', 21.8, 35.6, 1.2, ['Cuidado onde pisa: ainda tem caco de cerâmica por tudo.', 'Olha atrás dos muros, dentro da nave e perto da arcada velha.'], h=(8, 18), anim='cavando')
    pessoa(L, 'guarda', 'Seu Aparício', 45.6, 33.0, -2.2, ['Quarenta anos cuidando destas pedras. Elas falam, sabia?', 'De noite, quando venta, parece coral.'], h=(6, 23), rota=[[45.6, 33], [28.6, 32.6], [28.4, 29], [45.4, 29]])
    coisa(L, 'Cruz Missioneira', 34, 42.2, 1.6, 'A cruz de dois braços, símbolo das Missões. Um braço pela fé, outro pela fé redobrada.', 'Só admirar', acao='')
    coisa(L, 'Fachada da igreja', 34, 27.4, 2.0, 'Arenito vermelho, três arcos e a torre do sino. É patrimônio da humanidade.', 'Entrar nas ruínas', acao='')
    for i, (x, z) in enumerate(((30.0, 17.4), (13.2, 20.0), (57.6, 22.6), (22.4, 47.4), (49.8, 47.4))): L.coleta.append(dict(tipo='reliquia', i=i, x=x, z=z)); L.occ |= np.hypot(L.X - x, L.Z - z) < .9
    for x, z in ((29.2, 32), (39.6, 32), (31.4, 46), (36.6, 50), (49.6, 42.6), (59.4, 42.6)): L.peca('poste', x, z); L.luzes.append([x, 2.9, z, 7.5])
    L.luzes += [[34, 2.2, 28.0, 9.0], [34, 2.5, 20.0, 9.0]]
    for x, z in ((12, 49), (18, 53), (59, 48), (61, 51)): L.bichos.append(dict(tipo='ovelha', x=x, z=z, area=[x - 3.0, z - 3.0, x + 3.0, z + 3.0]))
    L.plantas['umbu'] = [24.6, 41.8, .4, .95]; sd = np.hypot(L.X - 24.6, L.Z - 41.8) - 1.2; L.occ |= sd < 1.8; L.marca_min(sd < 0, 1)
    L.fecha(); L.beirada(ARV + ['ara_a', 'pin2'], 140, (.5, .85)); L.semeia(ARV, 16, (.5, .8), 2.6, lambda x, z: 1.0 if (z < 20 or x < 14 or x > 58) else .15, 5.0, .45)
    L.semeia(['arb1', 'touceira', 'pedra1', 'pedra4', 'arbflor'], 46, (.7, 1.1), .8, None, 1.8, .4); L.capim(1.0, .6); return L

# ================================================================== Acampamento Farroupilha
# Parque Harmonia, em Porto Alegre, no mês de setembro: avenida de chão batido, ruas de piquetes, palco com a
# Chama Crioula na frente, pavilhão da agricultura familiar, parque de diversões e o Guaíba a oeste, com a usina do Gasômetro.
# Os piquetes são inventados; [nome da placa, modelo, x, z, o que se vê].
PIQUETES = [
    ('1', 'piquete_a', 63.6, 29.6, 'O assador vira a costela desde as quatro da manhã. Ninguém mexe no fogo dele.'),
    ('2', 'piquete_d', 72.4, 29.6, 'Laços de couro trançado pendurados na parede. O mais velho tem oitenta anos.'),
    ('3', 'piquete_b', 81.0, 29.6, 'Três gerações da mesma família acampam aqui todo setembro.'),
    ('4', 'piquete_b', 55.4, 43.4, 'A chaleira nunca sai do fogo. Quem chega ganha a próxima cuia.'),
    ('5', 'piquete_a', 64.0, 43.4, 'O pealo é o laço nas patas do boi. O patrão explica com uma cadeira no lugar do boi.'),
    ('6', 'piquete_c', 72.6, 43.4, 'Vestidos de prenda no varal e bolinho de chuva na panela.'),
    ('7', 'piquete_d', 81.2, 43.4, 'Bruacas de couro, sinos de mula e histórias da estrada das tropas.'),
    ('8', 'piquete_c', 55.4, 57.2, 'Um painel conta dos Lanceiros Negros, que lutaram na Revolução Farroupilha pela promessa de liberdade.'),
    ('9', 'piquete_a', 64.0, 57.2, 'O tropeiro põe uma brasa dentro da cambona e o pó assenta no fundo. Nada de coador.'),
    ('10', 'piquete_b', 72.6, 57.2, 'Dois trovadores se desafiam em verso, de improviso, até um rir primeiro.'),
    ('11', 'piquete_d', 22.6, 57.2, 'Cestos de taquara, bichinhos de madeira e a lembrança de quem já tomava mate antes de todos.'),
    ('12', 'piquete_c', 31.4, 57.2, 'Gaita de botão, gaita piano e uma roda de cadeiras que nunca esvazia.')]
def acampamento():
    L = Lugar('acampamento', 92, 80, 7, 1835, nome='Acampamento Farroupilha', borda_livre=1, sem_fora='oeste'); L.relevo = .1
    prat = 12.4 + .8 * np.sin(L.Z * .13) + .4 * np.sin(L.Z * .37 + 1); L.agua(L.X - prat, 1.3, -.3, corre=(.03, .1), funda_em=6.0, ret=[-60, -60, 24, 140]); L.meta['agua_funda'] = 6.0
    # calçadão da orla, avenida de chão batido, ruas dos piquetes e o pátio do palco
    L.pinta('G', L.ret(15.2, 9, 18.0, 71), .5)
    saida(L, 'sul', 46); saida(L, 'leste', 48.6, [(84, 48.6), (93, 48.6)]); L.trilha([(46, 80), (46, 36)], 4.2); L.trilha([(18, 48.6), (85, 48.6)], 2.8); L.trilha([(18, 62.4), (77, 62.4)], 2.8); L.trilha([(18, 35.0), (85, 35.0)], 2.8); L.trilha([(56, 25.0), (84, 24.4)], 2.4); L.trilha([(84, 24.4), (85.4, 30), (85, 48.6)], 1.8)
    L.trilha([(18, 21.6), (35, 22.4)], 2.0); L.pinta('B', L.elipse(46.5, 29.6, 13.0, 7.6), 2.2, 1.0); L.arena |= L.elipse(46.5, 29.6, 12.4, 7.0) < 0
    for z in (35.0, 48.6, 62.4): L.pinta('B', L.ret(19, z - 2.4, 84 if z < 60 else 76, z + 1.8), 1.6, .62)
    # entrada
    L.peca('portico', 46, 62.8, letreiros=[['ACAMPAMENTO FARROUPILHA', 4.05, .34, 4.8, 1.3], ['BEM-VINDOS', 2.95, .49, 2.3, .7]]); L.peca('mastro_br', 39.4, 63.4); L.peca('mastro_rs', 37.6, 63.4)
    # palco, Chama Crioula, costelão e roda de chimarrão
    L.peca('palco_acamp', 46, 19.2); coisa(L, 'Palco', 46, 24.0, 2.6, 'Trova, chula, declamação e baile. Os shows vão das quatro da tarde à meia-noite.', 'Assistir ao show (F)', acao='show')
    L.luzes += [[42.4, 4.4, 21.4, 9.0], [49.6, 4.4, 21.4, 9.0], [27.2, 3.4, 32.6, 8.0], [30.0, 3.0, 47.0, 7.0]]
    L.peca('pira', 46, 32.6); L.luzes.append([46, 2.6, 32.6, 9.0]); coisa(L, 'Chama Crioula', 46, 34.9, 1.8, 'A centelha chega a cavalo no 7 de setembro e fica acesa até o dia 20.', 'Fazer um pedido à chama (F)', acao='chama')
    L.peca('costelao', 55.4, 29.2); L.luzes.append([55.4, 1.2, 29.2, 8.0]); coisa(L, 'Costelão', 55.4, 30.9, 2.0, 'Doze costelas inteiras em volta da vala de fogo. O cheiro atravessa o parque.', 'Comer costelão (F)', acao='costelao')
    for x, z, r in ((51.8, 32.3, 0), (58.8, 32.6, 0)): L.peca('mesa_campo', x, z, r)
    L.peca('cuia_gigante', 38.4, 28.6); coisa(L, 'Chimarrão', 38.4, 30.6, 2.0, 'Uma cuia do tamanho de um guri e lugar para todo mundo sentar.', 'Oficina de chimarrão (F)', acao='oficina_mate')
    for k in range(8): a = math.radians(k * 45 + 22.5); L.peca('banco_toco', 38.4 + math.cos(a) * 2.6, 28.6 + math.sin(a) * 2.3)
    # lado do Guaíba: usina, pavilhão, Galpão da Hospitalidade
    L.peca('gasometro', 27.0, 15.6); coisa(L, 'Usina', 27.0, 20.4, 1.9, 'A usina de 1928. A chaminé se vê de longe, na beira do rio.', 'Só olhar', acao='')
    L.peca('pavilhao', 27.2, 29.6, letreiros=[['FEIRA', 2.95, 3.64, 5.0, 1.15]]); coisa(L, 'Feira', 27.2, 33.7, 2.4, 'Queijo, salame, cuca e rapadura de todo canto do estado. Compram a colheita do Juca 20% acima da caixa de remessa.', 'Comprar e vender (F)', acao='feira')
    L.peca('estancia', 30.0, 42.6, letreiros=[['GALPÃO', 2.72, 4.14, 4.6, 1.0]]); L.portas.append(dict(id='hospitalidade', x=30.0, z=45.2))
    for k in range(4): L.peca('trapiche', 13.2 - k * 2, 40.0, 90, 1, -.1, solto=1)
    L.pisos.append([6.1, 39.05, 14.8, 40.95, .42]); L.marca(L.ret(6.6, 39.0, 15.4, 41.0) < 0, 0); coisa(L, 'Trapiche', 8.0, 40.0, 1.8, 'O sol entra na água atrás das ilhas. No fim da tarde, todo mundo para.', 'Olhar o pôr do sol (F)', acao='por_do_sol')
    for z in (26.0, 31.4, 46.6, 53.0, 59.4): L.peca('banco', 18.7, z, -90)
    # feira e parque de diversões
    for n, x, z, t, d in (('barraca_cuia', 38.6, 43.6, 'Cuias', 'Cuias, bombas e mateiras. Tem cuia do tamanho de um dedal.'), ('barraca_doce', 38.8, 57.6, 'Doces', 'Rapadura, pé de moleque e doce de leite de tacho.'), ('barraca_pilcha', 58.8, 20.6, 'Pilchas', 'Bombacha, lenço, guaiaca e vestido de prenda.')):
        L.peca(n, x, z); coisa(L, t, x, z + 1.9, 1.3, d, {'barraca_doce': 'Comprar doces (F)'}.get(n, 'Só olhar'), acao={'barraca_doce': 'doces'}.get(n, ''))
    L.peca('roda_base', 72.4, 17.6); L.luzes.append([72.4, 4.5, 20.0, 11.0]); coisa(L, 'Roda-gigante', 70.0, 20.2, 2.6, 'Lá de cima dá para ver o parque inteiro, o rio e a usina.', 'Dar uma volta (F)', acao='roda_gigante')
    L.varanda |= L.ret(64.3, 64.9, 71.7, 67.1) < 0; L.peca('cancha_osso', 68.0, 66.0); coisa(L, 'Jogo do osso', 68.0, 66.0, 2.0, 'O osso do garrão do boi voa e cai de pé ou deitado. De pé é suerte, tchê!', 'Jogar o osso (F)', acao='osso')
    # potreiro dos cavalarianos
    L.cercado(79, 54, 85, 62); [L.bichos.append(dict(tipo='cavalo', x=x, z=z, area=[79.9, 54.9, 84.1, 61])) for x, z in ((81, 56.5), (83, 60))]
    coisa(L, 'Cavalos', 78.3, 58, 1.5, 'Os cavalos que trouxeram a centelha da Chama Crioula pela estrada.', 'Só admirar', acao='')
    # os piquetes: placa com o nome e carimbo do passaporte
    for i, (nome, mod, x, z, d) in enumerate(PIQUETES):
        L.peca(mod, x, z, placa='PIQUETE ' + nome); coisa(L, 'Piquete ' + nome, x, z + 2.7, 1.7, d, 'Visitar e carimbar o passaporte (F)', acao='piquete:%d' % i)
    for x, z, r in ((46, 40.6, 0), (46, 54.6, 0), (59.7, 48.6, 90), (68.3, 48.6, 90), (76.9, 48.6, 90), (59.7, 62.4, 90), (68.3, 61.8, 90), (68.0, 35.0, 90), (76.7, 35.0, 90), (27.0, 62.4, 90), (35.8, 48.6, 90)): L.peca('bandeirinhas', x, z, r)
    for x, z in ((42.6, 37.6), (49.6, 37.6), (42.6, 50.8), (49.6, 50.8), (42.4, 60.2), (49.8, 60.2), (18.8, 23.6), (18.8, 37.6), (18.8, 50.8), (18.8, 64.4), (59.7, 38.0), (76.8, 38.2), (59.7, 52.0), (76.6, 52.2), (64.6, 23.0), (80.4, 22.0), (27.0, 66.0), (61.4, 65.6)): L.peca('poste', x, z); L.luzes.append([x, 2.9, z, 7.5])
    L.peca('carroca', 33.6, 66.4, -12); L.peca('carroca', 78.6, 66.0, 160)
    # gente
    pessoa(L, 'patrao', 'Patrão Honório', 42.8, 35.6, -1.2, ['Bem-vindo ao Acampamento Farroupilha, tchê! São duzentos e tantos piquetes no parque de verdade; aqui a gente juntou os melhores.', 'A Chama Crioula não apaga até o 20 de Setembro. Eu durmo do lado dela.', 'Pega o passaporte no Galpão da Hospitalidade e visita os piquetes. Quem completa os doze ganha prêmio.'], h=(8, 24), anim='parado_pe')
    pessoa(L, 'assador', 'Seu Ramão', 59.4, 29.4, 2.9, ['Costela de janela, doze horas de fogo. Quem tem pressa come lanche.', 'O segredo é a distância: a mão tem que aguentar dez segundos.'], h=(8, 24), acao='costelao', anim='trabalhando')
    pessoa(L, 'padeira', 'Dona Iolanda', 31.8, 34.2, -1.4, ['Vim de Estrela com quarenta cucas. Voltar com cuca eu não volto!', 'Aqui quem planta é quem vende. Traz a tua colheita também.'], h=(8, 23), acao='feira')
    pessoa(L, 'vovo', 'Seu Pedroca', 36.0, 30.9, -.6, ['Mate não se agradece antes de terminar: quem diz obrigado não quer mais.', 'Senta, guri. Cevar mate se aprende olhando.'], h=(8, 23), acao='oficina_mate', anim='parado_pe')
    pessoa(L, 'peao', 'Osório', 64.0, 67.6, 1.2, ['Osso bem jogado dá volta e meia no ar.', 'Já perdi um chapéu neste jogo. Ganhei dois.'], h=(9, 24), acao='osso')
    pessoa(L, 'guarda', 'Guarda Valério', 46, 52, 1.57, ['Movimento bom hoje. Só achei um guri perdido, e ele não queria ir embora.', 'Perdeu alguma coisa? Às vezes o delegado da tua vila liga para cá.'], h=(7, 24), rota=[[46, 52], [46, 46.8], [54, 49.6], [76, 49.6], [54, 49.6], [46, 46.8]])
    pessoa(L, 'guri', 'Guto', 49, 36, -.5, ['Já fui na roda-gigante três vezes! A mãe disse que era uma só.', 'Quando eu crescer vou ter um piquete com piscina.'], h=(9, 22), esc=.74, rota=[[49, 36], [61, 34.6], [70, 34.6], [61, 34.6]])
    pessoa(L, 'guria', 'Nina', 40, 49, 3.6, ['Meu vestido de prenda gira assim, ó!', 'Eu danço a chimarrita com o pé esquerdo primeiro.'], h=(9, 22), esc=.72, rota=[[40, 49], [22, 49], [21, 47.6], [38, 48]])
    pessoa(L, 'prenda_rosa', 'Rosaura', 44.8, 19.6, -1.57, ['Boa noite, gauchada!'], 'parado_pe', h=(16, 24), y=1.1, livre=True, raio=3.9)
    pessoa(L, 'gaiteiro', 'Chico da Gaita', 46.3, 19.4, -1.57, ['Essa é pra dançar juntinho!'], 'segurando', h=(16, 24), y=1.1, livre=True, raio=3.9)
    pessoa(L, 'peao', 'Bento do Violão', 47.6, 19.6, -1.57, ['Mais uma, mais uma!'], 'segurando', h=(16, 24), y=1.1, livre=True, raio=3.9)
    for i, (q, nm, x, z, f) in enumerate((('prenda_azul', 'Clarice', 42.6, 26.4, 1.57), ('peao', 'Tadeu', 43.7, 26.8, 1.57), ('guia', 'Turista do Uruguai', 48.4, 27.0, 1.57), ('bolicheiro', 'Seu Adão', 50.0, 26.2, 1.57))):
        pessoa(L, q, nm, x, z, f, [('Eu venho pelo baile e fico pelo carreteiro.', 'Dancei tanto que a sola da bota abriu.', 'Qué lindo! Lá em Rivera a gente também toma mate.', 'Acampo aqui desde o tempo em que o piquete era de lona.')[i]], 'parado', h=(16, 24), alterna=['comemorar', 'parado', 'parado_pe'])
    for x, z in ((82.6, 34.4), (21.4, 24.0), (35.6, 65.0)): L.occ |= np.hypot(L.X - x, L.Z - z) < .8   # achados do delegado
    # árvores do parque: nos fundos dos piquetes e na orla, nunca na frente deles
    m = int(L.m * 2); L.fecha(); L.beirada(ARV, 150, (.45, .75), 3.4); fundo = lambda x, z: 1.0 if (z < 24 or 37.0 < z < 40.0 or 51 < z < 54 or x > 84) and not 34 < x < 58 else .0
    L.semeia(ARV, 16, (.42, .6), 1.2, fundo, 3.6, .4); L.semeia(['arb1', 'arb2', 'arbflor', 'touceira'], 46, (.6, .95), .6, None, 1.8, .35); L.capim(.7, .9)
    for _ in range(3000):   # junco na água rasa
        x, z = L.r.uniform(8, 13), L.r.uniform(1, 79); q = prat[int(z * PPM), int(x * PPM)] - x
        if .2 < q < 1.4 and abs(z - 40) > 3 and math.sin(z * .8) > .35 and L.r.random() < .5: L.plantas.setdefault('junco', []).extend([round(x, 2), round(z, 2), round(L.r.uniform(0, 6), 2), round(L.r.uniform(.6, 1.0), 2)])
        if len(L.plantas.get('junco', [])) > 400: break
    return L

LUGARES = dict(vila=vila, ctg=ctg, mata=mata, lagoa=lagoa, missoes=missoes, acampamento=acampamento)
if __name__ == '__main__':
    a = sys.argv[1:]; prev = None
    if '--previa' in a: i = a.index('--previa'); prev = a[i + 1]; del a[i:i + 2]
    ok = True
    for n in (a or LUGARES): ok &= LUGARES[n]().grava(prev)
    sys.exit(0 if ok else 1)
