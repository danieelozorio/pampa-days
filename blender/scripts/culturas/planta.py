# Oficina de plantas do Pampa Days: folhas curvas, caules, frutos de torno e exportação.
# Usada por culturas.py (lavoura) e pela erva-mate. Tudo por código, sem textura.
#
# Convenção das malhas (o planta_vento.gdshader lê):
#   cor de vértice RGB em sRGB; alfa = quanto o vento mexe (0 na madeira e no pé, 1 na ponta da folha);
#   UV.x = brilho (0 fosco, 1 lustroso); UV.y = flexibilidade (0 pesada e lenta, 1 broto que tremula).
# Medidas em metros, base em z = 0 (Blender, z para cima; vira y no Godot). Um pé cabe em cerca de 1 m.
import math, random
import numpy as np


def cor(h):
    if not isinstance(h, str): return np.array(h, float)
    h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def mist(a, b, t): return cor(a) * (1 - t) + cor(b) * t
def uni(v):
    v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def suave(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def rumo(az, el=0.0): return np.array((math.cos(az) * math.cos(el), math.sin(az) * math.cos(el), math.sin(el)))
CIMA = np.array((0, 0, 1.0))

# Contornos de folha: metade de cima, da base à ponta, como (comprimento, meia largura). A outra metade é o espelho.
FORMAS = {
    'oval': ((0, 0), (.14, .22), (.38, .38), (.64, .32), (.86, .15), (1, 0)),
    'coracao': ((.06, 0), (-.08, .2), (.0, .42), (.2, .52), (.45, .42), (.72, .2), (1, 0)),
    'abobora': ((.12, 0), (-.1, .2), (-.08, .46), (.12, .52), (.24, .47), (.4, .62), (.56, .52), (.6, .38), (.78, .36), (.92, .18), (1, 0)),
    'videira': ((.12, 0), (-.06, .16), (-.04, .42), (.16, .36), (.3, .62), (.46, .42), (.56, .26), (.7, .34), (.8, .16), (1, 0)),
    'foliolo': ((0, 0), (.2, .24), (.3, .22), (.45, .38), (.54, .34), (.7, .36), (.77, .26), (.9, .19), (1, 0)),
    'tomate': ((0, 0), (.14, .16), (.24, .3), (.34, .16), (.5, .3), (.6, .15), (.76, .17), (1, 0)),
    'pena': ((0, 0), (.16, .2), (.24, .07), (.42, .27), (.5, .08), (.68, .2), (.76, .06), (1, 0)),
    'petala': ((0, 0), (.3, .22), (.7, .36), (.95, .2), (1, 0)),
}


class Pe:
    """Malha de um pé: triângulos com normal, cor (sRGB), vento, brilho e flexibilidade por vértice."""
    def __init__(s, nome, semente):
        s.nome = nome; s.r = random.Random(semente); s.v = []; s.n = []; s.c = []; s.uv = []; s.f = []
        s.eixo = np.zeros(3)      # meio da copa: as normais das folhas abrem a partir dele
        s.volume = .55            # quanto a normal é a da massa e não a da folha
        s.sombra_pe = .3          # até que altura o pé é mais escuro
    def u(s, a, b): return s.r.uniform(a, b)
    def soma(s, vs, ns, cs, fs, vento, brilho=0.0, flex=0.0):
        k = len(s.v); vento = vento if hasattr(vento, '__len__') else [vento] * len(vs)
        s.v += [tuple(map(float, v)) for v in vs]; s.n += [tuple(uni(n)) for n in ns]
        s.c += [(*np.clip(c, 0, 1), float(min(1, max(0, w)))) for c, w in zip(cs, vento)]
        s.uv += [(brilho, flex)] * len(vs); s.f += [tuple(i + k for i in f) for f in fs]
    def massa(s, p, n):
        """Normal de folha: mistura a da própria folha com a do volume da copa e um pouco de céu."""
        n = uni(n); n = n if n[2] >= 0 else -n
        return uni(n * (1 - s.volume) + uni(np.asarray(p) - s.eixo + (0, 0, .05)) * s.volume + CIMA * .35)
    def ao(s, p): return .58 + .42 * suave(0, s.sombra_pe, p[2])

    # ---- folhas
    def fita(s, base, az, comp, larg, el=1.2, curva=1.6, seg=5, c0='#3f7a2a', c1='#8dc04e', vento=(0, 1), brilho=.15, flex=.2, dobra=.25, torce=0.0, nervura=1.12, fina=False, perfil=None):
        """Lâmina comprida que sobe e se arqueia (milho, trigo, capim). el: ângulo de saída; curva: quanto cai até a ponta."""
        c0, c1 = cor(c0), cor(c1); P = [np.array(base, float)]; D = []
        for i in range(seg + 1):
            e = el - curva * (i / seg) ** 1.25; D.append(rumo(az + torce * i / seg, e))
            if i < seg: P.append(P[-1] + D[-1] * comp / seg)
        vs = []; ns = []; cs = []; w = []
        for i, p in enumerate(P):
            t = i / seg; lado = np.array((-math.sin(az + torce * t), math.cos(az + torce * t), 0)); u = uni(np.cross(D[i], lado)); u = u if u[2] >= 0 or abs(u[2]) < 1e-6 else -u
            q = larg / 2 * (perfil(t) if perfil else math.sin(math.pi * min(1, .16 + t * .84)) ** .75); q = max(q, larg * .02)
            n = s.massa(p, u); tom = (c0 * (1 - t) + c1 * t) * s.ao(p); wv = vento[0] + (vento[1] - vento[0]) * t ** 1.4
            if fina: vs += [p - lado * q, p + lado * q]; ns += [n, n]; cs += [tom] * 2; w += [wv] * 2
            else: vs += [p - lado * q + u * q * dobra, p, p + lado * q + u * q * dobra]; ns += [uni(n - lado * .35), n, uni(n + lado * .35)]; cs += [tom, tom * nervura, tom * .94]; w += [wv] * 3
        k = 2 if fina else 3; fs = []
        for i in range(seg):
            for j in range(k - 1): a = i * k + j; fs += [(a, a + 1, a + k + 1), (a, a + k + 1, a + k)]
        s.soma(vs, ns, cs, fs, w, brilho, flex); return P[-1]
    def folha(s, base, dire, comp, forma='oval', larg=1.0, up=None, cai=.25, concha=.12, c0='#3f7a2a', c1='#8dc04e', borda=1.08, vento=(.3, 1), brilho=.15, flex=.3, normal=None, nervura=1.0):
        """Folha de contorno recortado, em leque a partir da nervura, com a ponta caída e as abas em concha."""
        d = uni(dire); up = CIMA if up is None else uni(up)
        if abs(np.dot(d, up)) > .96: up = uni(up + rumo(s.r.random() * 6) * .5)
        l = uni(np.cross(up, d)); u = uni(np.cross(d, l)); b = np.array(base, float); c0, c1 = cor(c0), cor(c1); m = FORMAS[forma]
        cont = list(m) + [(x, -y) for x, y in m[-2:0:-1]]
        ponto = lambda x, y: b + (d * x + l * y * larg + u * (-cai * x * x + concha * abs(y) * 1.6)) * comp
        meio = [(.3, 0), (.66, 0)]; pts = cont + meio; n0 = len(cont); vs = [ponto(x, y) for x, y in pts]; cs = []; ns = []; w = []
        for (x, y), p in zip(pts, vs):
            t = min(1, max(0, x)); e = suave(.05, .4, abs(y)); tom = c0 * (1 - t * .85 - .15 * e) + c1 * (t * .85 + .15 * e); tom = tom * (borda if abs(y) > .25 else 1) * (nervura if y == 0 and x < 1 else 1)
            cs.append(tom * s.ao(p)); ns.append((s.massa(p, u) if normal is None else uni(np.array(normal) + u * .3)) + l * y * .5); w.append(vento[0] + (vento[1] - vento[0]) * t)
        a, z = n0, n0 + 1; fs = []; mid = len(m) - 1
        for i in range(n0):
            j = (i + 1) % n0; xm = (cont[i][0] + cont[j][0]) / 2; fs.append((a if xm < .5 else z, i, j))
        # emenda entre os dois leques, dos dois lados
        for ini, fim in ((0, mid), (mid, n0)):
            for i in range(ini, fim):
                j = (i + 1) % n0; g = (i + 2) % n0
                m1 = (cont[i][0] + cont[j][0]) / 2 < .5; m2 = (cont[j][0] + cont[g][0]) / 2 < .5
                if i + 1 < fim and m1 != m2: fs.append((a, j, z) if m1 else (a, z, j))
        s.soma(vs, ns, cs, fs, w, brilho, flex)
    def composta(s, base, az, comp, el, curva, pares, tam, forma, c0, c1, talo='#6f9a3a', vento=(.1, 1), flex=.4, brilho=.1, ponta=True, larg=1.0, cresce=None, aberto=1.05, r_talo=.008):
        """Folha composta: nervura arqueada com pares de folíolos e um na ponta (cenoura, tomate)."""
        P = [np.array(base, float)]; N = pares * 2; D = []
        for i in range(N + 1): e = el - curva * (i / N) ** 1.2; D.append(rumo(az, e)); P.append(P[-1] + D[-1] * comp / N) if i < N else None
        s.tubo(P[::2], [r_talo] * (pares + 1), 3, talo, c0, vento=(vento[0] * .3, vento[1] * .8), flex=flex)
        lado = np.array((-math.sin(az), math.cos(az), 0))
        for k in range(pares):
            t = (k + 1) / (pares + .6); i = min(N, int(t * N)); p = P[i]; d = D[i]; L = tam * (cresce(t) if cresce else (.55 + .6 * math.sin(math.pi * min(1, .25 + t * .7))))
            for sg in (-1, 1): s.folha(p, d * (1.25 - aberto) + lado * sg * aberto + d * .25 + CIMA * s.u(-.05, .15), L * s.u(.88, 1.1), forma, larg, None, .3, .1, c0, mist(c0, c1, .45 + .55 * t), vento=(vento[0] + .5 * t, vento[0] * .5 + .5 + .45 * t), flex=flex, brilho=brilho)
        if ponta: s.folha(P[-1] - D[-1] * tam * .2, D[-1], tam * 1.15, forma, larg, None, .3, .1, c0, c1, vento=(vento[1] * .75, vento[1]), flex=flex, brilho=brilho)
        return P[-1]

    # ---- caules, madeira e frutos
    def tubo(s, pts, raios, lados, c0, c1=None, vento=(0, 0), flex=0.0, brilho=.05, nos=0.0, tampa=False):
        P = [np.array(p, float) for p in pts]; c0 = cor(c0); c1 = c0 if c1 is None else cor(c1); n = len(P); vs = []; ns = []; cs = []; w = []; ref = None
        for i, p in enumerate(P):
            t = uni(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]); a = uni(np.cross(t, (0, 0, 1) if abs(t[2]) < .9 else (1, 0, 0))) if ref is None else uni(ref - t * np.dot(ref, t)); ref = a; b = np.cross(t, a); q = i / (n - 1)
            for k in range(lados):
                g = k / lados * math.tau; o = a * math.cos(g) + b * math.sin(g); vs.append(p + o * raios[i] * (1 + nos * math.sin(i * 2.7 + k * 2.1))); ns.append(o + CIMA * .15); cs.append((c0 * (1 - q) + c1 * q) * (.93 + .14 * ((k + i) % 2)) * s.ao(p)); w.append(vento[0] + (vento[1] - vento[0]) * q ** 1.3)
        fs = []
        for i in range(n - 1):
            for k in range(lados): x, y = i * lados + k, i * lados + (k + 1) % lados; fs += [(x, y, y + lados), (x, y + lados, x + lados)]
        if tampa:
            k0 = len(vs); vs.append(P[-1]); ns.append(uni(P[-1] - P[-2])); cs.append(c1 * 1.12); w.append(vento[1]); fs += [((n - 1) * lados + k, (n - 1) * lados + (k + 1) % lados, k0) for k in range(lados)]
        s.soma(vs, ns, cs, fs, w, brilho, flex)
    def torno(s, base, eixo, perfil, lados, vento=0.0, brilho=.5, flex=0.0, gomos=0, fundo=.0, pinta=None, curva=0.0, ao=False):
        """Fruto de torno. perfil: [(altura, raio, cor)...]. gomos/fundo: sulcos de cima a baixo (abóbora, tomate).
        pinta(i, k): multiplica a cor de cada vértice (grão do milho, semente do morango)."""
        e = uni(eixo); a = uni(np.cross(e, (0, 0, 1) if abs(e[2]) < .9 else (1, 0, 0))); b = np.cross(e, a); B = np.array(base, float); vs = []; cs = []; H = perfil[-1][0] - perfil[0][0]
        for i, (h, r, c) in enumerate(perfil):
            for k in range(lados):
                g = k / lados * math.tau; f = 1 - fundo * (.5 + .5 * math.cos(g * gomos)) ** 1.5 if gomos else 1; o = a * math.cos(g) + b * math.sin(g)
                p = B + e * h + o * r * f + a * curva * math.sin(math.pi * (h - perfil[0][0]) / H); vs.append(p); t = cor(c) * ((.68 + .32 * suave(1 - fundo, 1, f)) if gomos else 1) * (pinta(i, k) if pinta else 1); cs.append(t * s.ao(p) if ao else t)
        fs = []
        for i in range(len(perfil) - 1):
            for k in range(lados): x, y = i * lados + k, i * lados + (k + 1) % lados; fs += [(x, y, y + lados), (x, y + lados, x + lados)]
        V = np.array(vs); N = np.zeros_like(V)
        for f in fs: q = np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]); N[list(f)] += q
        for i in (0, len(perfil) - 1):     # ponta fechada: a normal é a do eixo
            if perfil[i][1] < 1e-3: N[i * lados:(i + 1) * lados] = e * (1 if i else -1)
        fs = [f for f in fs if np.linalg.norm(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])) > 1e-9]
        s.soma(vs, N, cs, fs, vento, brilho, flex)
    def bola(s, c, r, tom, vento=.3, brilho=.6, flex=0.0, esc=(1, 1, 1), luz=.3):
        """Grão, uva ou frutinha: icosaedro de normal macia, mais claro em cima."""
        t = (1 + 5 ** .5) / 2; V = [uni(v) for v in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
        F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        c = np.array(c, float); s.soma([c + v * r * np.array(esc) for v in V], V, [cor(tom) * (1 - luz + luz * 1.6 * (v[2] * .5 + .5)) for v in V], F, vento, brilho, flex)
    def flor(s, p, n, tam, petala, miolo='#f2c230', qtas=5, vento=.6, flex=.8, fundo=.18, brilho=.1):
        n = uni(n); a = uni(np.cross(n, (.3, .9, .2))); b = np.cross(n, a); g0 = s.r.random() * 6; p = np.array(p, float); pt = cor(petala)
        for k in range(qtas):
            g = g0 + k * math.tau / qtas; d = a * math.cos(g) + b * math.sin(g); l = a * -math.sin(g) + b * math.cos(g); L = tam * s.u(.92, 1.08); w = tam * 2.6 / qtas
            s.soma([p, p + d * L * .62 - l * w * .5 + n * L * fundo, p + d * L + n * L * fundo * 1.3, p + d * L * .62 + l * w * .5 + n * L * fundo], [n + d * .2 + CIMA * .4] * 4, [pt * .84, pt, pt * 1.06, pt], [(0, 1, 2), (0, 2, 3)], vento, brilho, flex)
        q = tam * .3; m = cor(miolo); s.soma([p + n * q * .9] + [p + (a * math.cos(k * 1.2566) + b * math.sin(k * 1.2566)) * q + n * q * .35 for k in range(5)], [n] * 6, [m * 1.1] + [m * .88] * 5, [(0, k + 1, (k + 1) % 5 + 1) for k in range(5)], vento, brilho, flex)
    def sepalas(s, p, eixo, tam, c0='#4f8a34', c1='#86b84c', qtas=5, vento=.3, brilho=.1, abre=.9):
        e = uni(eixo); a = uni(np.cross(e, (.2, .9, .3))); b = np.cross(e, a); p = np.array(p, float); g0 = s.r.random() * 6
        for k in range(qtas):
            g = g0 + k * math.tau / qtas; d = a * math.cos(g) + b * math.sin(g); l = np.cross(e, d); q = p + d * tam * .5 * abre + e * tam * .12
            s.soma([p + e * tam * .08, q - l * tam * .2, p + d * tam * abre - e * tam * (.1 if k % 2 else -.18), q + l * tam * .2], [e + d * .4] * 4, [cor(c0), cor(c0) * 1.1, cor(c1), cor(c0) * 1.1], [(0, 1, 2), (0, 2, 3)], vento, brilho)
    def montinho(s, raio=.2, alto=.055, c='#4a2c1b', torroes=5):
        """Terra fofa em volta do pé, com torrões."""
        L = 9; vs = [(0, 0, alto)]; t = cor(c); cs = [t * 1.15]; ns = [CIMA]
        for z, q, e in ((alto * .72, .5, 1.05), (alto * .2, .86, .9), (-.03, 1.12, .7)):
            for k in range(L): g = k / L * math.tau; R = raio * q * s.u(.88, 1.12); vs.append((math.cos(g) * R, math.sin(g) * R, z * s.u(.85, 1.15))); ns.append(uni((math.cos(g) * .5, math.sin(g) * .5, 1))); cs.append(t * e * s.u(.9, 1.1))
        fs = [(0, k + 1, (k + 1) % L + 1) for k in range(L)]
        for i in range(2):
            for k in range(L): x, y = 1 + i * L + k, 1 + i * L + (k + 1) % L; fs += [(x, x + L, y + L), (x, y + L, y)]
        s.soma(vs, ns, cs, fs, 0)
        for _ in range(torroes): g = s.r.random() * 6; q = raio * s.u(.5, 1.15); s.bola((math.cos(g) * q, math.sin(g) * q, .01), s.u(.016, .032), t * s.u(.95, 1.3), 0, 0, esc=(1, .85, .7), luz=.25)

    def cresce(s, e):
        s.v = [(x * e, y * e, z * e) for x, y, z in s.v]; return s
    def assenta(s, fundo=.074):
        """O camalhão da roça corre no x e cai para o sul e o norte: o que é rente ao chão acompanha (roca.gd gira o pé
        só de 180 em 180 graus, com pouca folga)."""
        for i, (x, y, z) in enumerate(s.v):
            q = fundo * (1 - (.5 + .5 * math.cos(max(-.5, min(.5, y)) * math.tau)) ** .8); s.v[i] = (x, y, z - q * (1 - suave(.02, .4, z)))
        return s


def exportar(pecas, arq, material='planta'):
    """Grava uma lista de Pe num .glb, uma malha de uma superfície por peça."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); mt = bpy.data.materials.new(material); mt.use_backface_culling = False; tot = 0
    for m in pecas:
        me = bpy.data.meshes.new(m.nome); me.from_pydata(m.v, [], m.f); me.materials.append(mt)
        ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', np.array(m.c, np.float32).ravel()); me.color_attributes.active_color = ca
        ul = me.uv_layers.new(name='UV'); idx = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', idx); uv = np.array(m.uv, np.float32); uv[:, 1] = 1 - uv[:, 1]; ul.data.foreach_set('uv', uv[idx].ravel())
        me.shade_smooth(); me.normals_split_custom_set_from_vertices(m.n); me.update(); o = bpy.data.objects.new(m.nome, me); bpy.context.scene.collection.objects.link(o); tot += len(m.f); print(f'{m.nome}: {len(m.f)} tri, {max(v[2] for v in m.v):.2f} m, raio {max(math.hypot(v[0], v[1]) for v in m.v):.2f}')
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_yup=True, export_normals=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_materials='EXPORT', export_animations=False)
    print('salvo', arq, tot, 'triângulos')
