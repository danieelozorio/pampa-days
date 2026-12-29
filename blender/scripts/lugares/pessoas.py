# Moradores da vila, do CTG e dos outros lugares, feitos a partir do próprio Juca:
# a roupa, a pele e o cabelo são repintados na textura (separados por cor e por posição
# no corpo) e cada um ganha peças próprias (cabelo, barba, vestido de prenda, avental, boina...).
# Todos usam o esqueleto do Juca: no jogo tocam as mesmas animações (scripts/lugares.gd).
# uso: python3 pessoas.py -- <pasta_saida> [nome ...] [--previa pasta]
import bpy, bmesh, sys, os, math, random
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
import matplotlib.colors as mc
from mathutils import Vector, Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import rosto_pintado as rp
import pala as pl
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))
ARQ = os.path.join(RAIZ, 'blender', 'modelos', 'juca.blend')
TEX = os.path.join(RAIZ, 'blender', 'modelos', 'juca_cor.png')
args = sys.argv[sys.argv.index('--') + 1:]
PREVIA = None
if '--previa' in args:
    i = args.index('--previa'); PREVIA = args[i + 1]; del args[i:i + 2]
SAIDA = args[0]; SO = args[1:]
TAM = 512

def hexa(c): return np.array(mc.to_rgb(c))

# ------------------------------------------------------------ classes da textura
def posicoes(me):
    """Posição 3D de cada pixel da textura (pelo UV)."""
    N = 1024
    me.calc_loop_triangles()
    v = np.array([p.co[:] for p in me.vertices]); uv = np.array([p.uv[:] for p in me.uv_layers.active.data])
    tl = np.array([t.loops[:] for t in me.loop_triangles]); tv = np.array([t.vertices[:] for t in me.loop_triangles])
    P = np.full((N, N, 3), np.nan)
    U = uv[tl] * N; U[..., 1] = N - U[..., 1]
    for t in range(len(tl)):
        a, b, c = U[t]
        x0, y0 = np.floor(U[t].min(0)).astype(int) - 1; x1, y1 = np.ceil(U[t].max(0)).astype(int) + 1
        xs, ys = np.meshgrid(np.arange(max(x0, 0), min(x1, N - 1) + 1), np.arange(max(y0, 0), min(y1, N - 1) + 1))
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if xs.size == 0 or abs(den) < 1e-9: continue
        px, py = xs + .5, ys + .5
        w0 = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / den
        w1 = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / den
        w2 = 1 - w0 - w1
        m = (w0 > -.08) & (w1 > -.08) & (w2 > -.08); q = v[tv[t]]
        P[ys[m], xs[m]] = w0[m][:, None] * q[0] + w1[m][:, None] * q[1] + w2[m][:, None] * q[2]
    i = ndimage.distance_transform_edt(np.isnan(P[..., 0]), return_distances=False, return_indices=True)
    return P[i[0], i[1]]

PELE, CAMISA, LENCO, CALCA, BOTA, CINTO, CABELO, CHAPEU, TIRA, OLHO = range(1, 11)
def plano_chapeu(y): return 1.215 - .27 * y

def classes(P, T):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    H = mc.rgb_to_hsv(T); h, s, v = H[..., 0] * 360, H[..., 1], H[..., 2]
    C = np.zeros(T.shape[:2], int)
    C[(h > 8) & (h < 32) & (v > .72) & (s > .25) & (s < .62)] = PELE
    C[(h > 26) & (h < 62) & (s < .36) & (v > .55) & (z > .45) & (z < .95)] = CAMISA
    C[((h < 9) | (h > 335)) & (s > .45) & (v < .8) & (z > .6) & (z < 1.0)] = LENCO
    bota = (z < .33) & (h < 33) & (s > .5)
    C[(C == 0) & bota] = BOTA
    C[(C == 0) & (z < .53)] = CALCA
    C[(C == 0) & (z < .66) & (h > 36) & (s < .56)] = CALCA
    C[(C == 0) & (z < .75)] = CINTO
    C[(C == 0) & (z < .93) & (np.abs(x) > .16)] = CAMISA
    C[C == 0] = CABELO
    C[(z > plano_chapeu(y)) & (z > 1.05)] = CHAPEU
    # olhos ficam como estão; a tira do chapéu no rosto vira pele em quem não usa o chapéu
    olho = (y < -.08) & (np.abs(x) > .03) & (np.abs(x) < .155) & (z > 1.075) & (z < 1.178)
    C[olho & (C != PELE)] = OLHO
    C[(C == CABELO) & (y < .03) & (z < 1.10) & (np.abs(x) < .2)] = TIRA
    # tira os pontinhos soltos (menos no rosto)
    fil = np.zeros((11,) + C.shape)
    for k in range(1, 11): fil[k] = ndimage.uniform_filter((C == k).astype(float), 9)
    M = fil.argmax(0); rosto = z > .9
    return np.where(rosto, C, M)

def pintar(T, C, cores):
    """Troca a cor média de cada classe pela nova, guardando a sombra pintada."""
    R = T.copy()
    lum = T @ np.array([.3, .59, .11])
    for k, cor in cores.items():
        m = C == k
        if cor is None or not m.any(): continue
        base = np.median(lum[m]); f = np.clip(lum[m] / base, .45, 1.45) ** .9
        R[m] = np.clip(hexa(cor)[None] * f[:, None], 0, 1)
    return R

def pano_creme(R, C):
    """Pano branco chapado vira creme de lã com trama suave (só roupa: cabelo branco e pele ficam como estão)."""
    mn, mx = R.min(2), R.max(2); y, x = np.mgrid[:R.shape[0], :R.shape[1]]
    m = np.isin(C, (CAMISA, LENCO, CALCA, BOTA)) & (mn > .72) & (mx - mn < .16)
    g = np.where((x // 4 + y // 4) % 2 == 0, .95, 1.0) * np.where((x % 48 < 6) | (y % 48 < 6), .93, 1.0)
    R = R.copy(); R[m] = np.array([.9, .84, .72])[None] * g[m][:, None]
    return R

# ------------------------------------------------------------ peças soltas
class Pecas:
    """Junta as peças de uma pessoa: malha com cor de vértice e pesos por osso."""
    def __init__(s): s.v = []; s.f = []; s.c = []; s.w = []; s.pelos = []
    def soma(s, vs, fs, cor, pesos, var=0.0):
        n = len(s.v); cor = hexa(cor) if isinstance(cor, str) else cor
        s.v += [tuple(p) for p in vs]; s.f += [[i + n for i in f] for f in fs]
        for i, p in enumerate(vs):
            c = cor[i] if isinstance(cor, list) else cor
            s.c.append(tuple(np.clip(c, 0, 1))); s.w.append(pesos(p) if callable(pesos) else pesos)
    def bola(s, c, r, cor, osso='head', seg=14, an=9, corta=None, onda=0, rot=None, freq=9, seed=0):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=an, radius=1)
        if rot is not None: R = Matrix.Rotation(rot[1], 3, rot[0])
        vs = []; cs = []
        base = hexa(cor)
        for v in bm.verts:
            p = v.co.copy(); a = math.atan2(p.y, p.x)
            k = 1 + onda * (math.sin(a * freq + 3 * p.z + seed) * .6 + math.sin(a * freq * 2.3 + 1.7) * .4) * (1 - abs(p.z) ** 3)
            q = Vector((p.x * r[0] * k, p.y * r[1] * k, p.z * r[2]))
            if rot is not None: q = R @ q
            vs.append(Vector(c) + q); cs.append(base * (1 + (k - 1) * 4) * (.88 + .12 * p.z + .06))
        fs = [[v.index for v in f.verts] for f in bm.faces]
        if corta: fs = [f for f in fs if not corta(sum((vs[i] for i in f), Vector()) / len(f))]
        bm.free()
        s.soma(vs, fs, cs, {osso: 1.0} if isinstance(osso, str) else osso)
    def loft(s, aneis, cor, pesos, lados=28, fecha=False, bainha=None, babados=None, dentro=True):
        """aneis: [(z, rx, ry, y0, onda)] de cima para baixo."""
        vs = []; cs = []; base = hexa(cor)
        for k, (z, rx, ry, y0, onda) in enumerate(aneis):
            for i in range(lados):
                a = i / lados * math.tau
                o = 1 + onda * math.sin(a * 9)
                vs.append((math.cos(a) * rx * o, y0 + math.sin(a) * ry * o, z))
                c = base * (1.0 + onda * 1.6 * math.sin(a * 9)) * (.92 + .1 * (1 - k / len(aneis)))
                if babados and k in babados: c = hexa(babados[k])
                cs.append(c)
        fs = []
        for k in range(len(aneis) - 1):
            for i in range(lados):
                j = (i + 1) % lados
                fs.append([k * lados + i, (k + 1) * lados + i, (k + 1) * lados + j, k * lados + j])
        s.soma(vs, fs, cs, pesos)
        if dentro: s.soma([(x * .97, y * .97, z) for x, y, z in vs], [f[::-1] for f in fs], [c * .6 for c in cs], pesos)

def pesos_saia(p):
    z = p[2]; t = min(1, max(0, (.6 - z) / .45)); lado = min(1, max(0, .5 + p[0] / .22))
    return {'hips': 1 - .55 * t, 'upperleg.l': .55 * t * lado, 'upperleg.r': .55 * t * (1 - lado)}

def saia(p, cor, z1=.09, r=.31, bab=None, r0=.135):
    zs = [.655 - (.655 - z1) * k / 8 for k in range(9)]
    an = []
    for z in zs:
        t = (.655 - z) / (.655 - z1); rr = r0 + (r - r0) * t ** .75
        an.append((z, rr, rr * .92, .0, .015 + .05 * t))
    p.loft(an, cor, pesos_saia, lados=36, babados=bab)

def babado(p, cor, z, r, h=.05):
    p.loft([(z + h, r, r * .92, 0, .03), (z + h * .4, r + .022, r * .92 + .022, 0, .09), (z, r + .03, r * .92 + .03, 0, .10)], cor, pesos_saia, lados=36)

def touca_cabelo(p, cor, vol=1.0, onda=.03):
    p.bola((0, .022, 1.195), (.212 * vol, .222 * vol, .205 * vol), cor, seg=30, an=16, onda=onda,
           corta=lambda c: c.z < plano_chapeu(c.y) - .035 or (c.y < -.12 and c.z < 1.235))

def tubo(p, pontos, cor, osso='head', lados=9, chato=1.0, var=.1):
    """Mecha lisa: pontos [(centro, raio)] numa curva; `chato` achata a mecha contra a cabeça."""
    vs = []; cs = []; pes = []; n = len(pontos); base = hexa(cor); cen = Vector((0, .022, 1.15))
    for k, (c, r) in enumerate(pontos):
        c = Vector(c); a = (Vector(pontos[min(k + 1, n - 1)][0]) - Vector(pontos[max(k - 1, 0)][0])).normalized()
        fora = c - cen; fora = (fora - a * fora.dot(a)).normalized(); lado = a.cross(fora)
        for i in range(lados):
            t = i / lados * math.tau
            vs.append(c + lado * math.cos(t) * r + fora * math.sin(t) * r * chato); cs.append(base * (1 + var * math.sin(t) - var * .5 * k / n))
            pes.append(osso(k / (n - 1)) if callable(osso) else {osso: 1.0})
    fs = [[k * lados + i, k * lados + (i + 1) % lados, (k + 1) * lados + (i + 1) % lados, (k + 1) * lados + i] for k in range(n - 1) for i in range(lados)]
    fs += [list(range(lados))[::-1], [(n - 1) * lados + i for i in range(lados)]]
    m = len(p.v); p.soma(vs, fs, cs, {}); p.w[m:] = pes

def franja(p, cor, risca=.06):
    """Franja penteada de lado: mechas que saem da risca e acompanham a testa."""
    cen = Vector((0, .022, 1.195)); R = Vector((.214, .224, .207))
    def na_cabeca(q, k=1.0): d = Vector(((q[0] - cen.x) / R.x, (q[1] - cen.y) / R.y, (q[2] - cen.z) / R.z)).normalized(); return cen + Vector((d.x * R.x, d.y * R.y, d.z * R.z)) * k
    topo = na_cabeca((risca, -.06, 1.4))
    fins = [(-.2, -.03, 1.17), (-.19, -.09, 1.2), (-.155, -.15, 1.222), (-.105, -.19, 1.236), (-.05, -.21, 1.246), (.0, -.215, 1.254), (.05, -.21, 1.258), (.1, -.19, 1.25), (.145, -.155, 1.235), (.182, -.1, 1.21), (.2, -.03, 1.17)]
    for j, f in enumerate(fins):
        f = na_cabeca(f); pts = []
        for k in range(8):
            t = k / 7; pts.append((na_cabeca(topo.lerp(f, t), 1.0 + .012 * (j % 2)), (.02 + .026 * math.sin(math.pi * min(1, t * 1.15)) ** .8) * (1 if t < .8 else 1 - (t - .8) * 3.6)))
        tubo(p, pts, cor, chato=.45)

def coque(p, cor, z=1.33, y=.1, r=.075): p.bola((0, y, z), (r, r, r * .9), cor, onda=.05, freq=5)

def gomos(p, cor, pontos, r0, r1, osso):
    """Trança: gomos inclinados que se alternam ao longo da linha de pontos."""
    n = len(pontos)
    for k, c in enumerate(pontos):
        t = k / (n - 1); r = r0 + (r1 - r0) * t; l = 1 if k % 2 else -1
        p.bola((c[0] + l * r * .3, c[1], c[2]), (r * .85, r * .8, r * 1.15), cor, rot=('Y', l * .55), osso=osso(t), seg=10, an=7)

def tranca(p, cor, lado, laco, fora=0):
    # fora: quanto a ponta vai para a frente, para cair por cima do pala
    pts = [(lado * (.178 + .016 * math.sin(k / 9 * 2)), .05 - .024 * k + .0006 * k * k - fora * k / 9, 1.075 - k * .036) for k in range(10)]
    gomos(p, cor, pts, .042, .028, lambda t: {'head': 1 - t * .6, 'chest': t * .6})
    p.bola((lado * .18, -.13 - fora, .72), (.03, .02, .022), laco, osso={'head': .4, 'chest': .6}, seg=8, an=6)
    tubo(p, [((lado * .18, -.13 - fora, .715), .014), ((lado * .18, -.13 - fora, .69), .024), ((lado * .18, -.13 - fora, .655), .004)], cor, lambda t: {'head': .4, 'chest': .6})

def longo(p, cor):
    p.bola((0, .115, 1.02), (.185, .095, .2), cor, onda=.06, freq=7, osso={'head': .8, 'chest': .2}, seg=20, an=12)

def bigode(p, cor, g=1.0): p.pelos.append(('bigode', cor, g))
def barba(p, cor, comp=1.0): p.pelos.append(('barba', cor, comp))

def mechas(p, cor, fim=.99, g=1.0):
    """Duas mechas que descem na frente das orelhas e emolduram o rosto."""
    for l in (-1, 1):
        for dx, dz, r in ((0, 0, .03), (.012, .045, .024)):
            tubo(p, [((l * (.176 + dx + .02 * math.sin(t * 2.6)), -.075 + .03 * dx * 40 + .02 * t, 1.25 - (1.25 - fim - dz) * t), r * g * (.55 + .6 * math.sin(math.pi * min(1, t + .22))) * (1 - t ** 4 * .92)) for t in [k / 9 for k in range(10)]], cor, chato=.6)

def rabo(p, cor, laco):
    p.bola((0, .235, 1.2), (.045, .035, .045), laco, seg=12, an=8)
    for dx in (-.025, .025, 0):
        tubo(p, [((dx * (1 + t), .24 + .075 * math.sin(t * 2.4) + (.02 if dx == 0 else 0), 1.21 - .42 * t), .012 + .052 * math.sin(math.pi * min(.97, .12 + t * .88))) for t in [k / 11 for k in range(12)]], cor, lambda t: {'head': 1 - t * .5, 'chest': t * .5}, lados=12)

def tranca_unica(p, cor, laco):
    gomos(p, cor, [(0, .2 + .006 * k, 1.08 - k * .042) for k in range(13)], .056, .034, lambda t: {'head': max(.1, 1 - t * 1.1), 'chest': min(.9, t * 1.1)})
    p.bola((0, .275, .54), (.034, .03, .03), laco, osso={'head': .1, 'chest': .9}, seg=8, an=6)

def chanel(p, cor):
    """Cabelo curto e reto na altura do queixo, aberto na frente."""
    p.bola((0, .035, 1.12), (.232, .215, .2), cor, seg=36, an=22, onda=.012, freq=16, osso={'head': 1.0},
           corta=lambda c: c.z < .985 or (c.y < -.035 and c.z < 1.3))
    p.bola((0, .035, 1.12), (.224, .207, .19), cor, seg=36, an=22, corta=lambda c: c.z < .985 or (c.y < -.03 and c.z < 1.3))

def ondas(p, cor):
    longo(p, cor)
    for l in (-1, 1):
        for x, y, r, f in ((.178, .0, .04, .93), (.165, .06, .05, .9), (.12, .12, .055, .86)):
            tubo(p, [((l * (x + .014 * math.sin(t * 9 + x * 40)), y + .02 * t, 1.2 - (1.2 - f) * t), r * (.6 + .5 * math.sin(math.pi * min(1, t + .15))) * (1 - t ** 5 * .9)) for t in [k / 11 for k in range(12)]], cor, chato=.75)

def bolsa(p, cor):
    p.bola((.2, .0, .5), (.035, .07, .06), cor, osso='hips', seg=12, an=8)
    p.bola((.225, .0, .515), (.018, .05, .035), '#6e4526', osso='hips', seg=10, an=6)

def oculos(p, cor='#3a2a22'):
    """Aros redondos na altura dos olhos, um pouco virados para fora, com ponte e hastes até a orelha."""
    for l in (-1, 1):
        n = 28; vs = []; fs = []
        for i in range(n):
            a = i / n * math.tau
            for r in (.046, .053): vs.append((l * .087 + math.cos(a) * r, -.193 + .3 * l * math.cos(a) * r, 1.143 + math.sin(a) * r))
        for i in range(n):
            j = (i + 1) % n; q = [i * 2, j * 2, j * 2 + 1, i * 2 + 1]; fs += [q, q[::-1]]
        p.soma(vs, fs, cor, {'head': 1})
        tubo(p, [((l * .138, -.176, 1.15), .0045), ((l * .178, -.11, 1.155), .0045), ((l * .2, -.01, 1.155), .0045)], cor, lados=6)
    p.bola((0, -.207, 1.15), (.038, .005, .005), cor, seg=6, an=4)

def boina(p, cor):
    p.bola((.012, .03, 1.315), (.26, .265, .062), cor, seg=26, an=10, rot=('X', -.12))
    p.bola((0, .02, 1.268), (.212, .215, .045), cor, seg=26, an=8, rot=('X', -.2))
    p.bola((.012, .03, 1.378), (.014, .014, .02), cor, seg=6, an=4)

def quepe(p, cor, emblema):
    p.bola((0, .01, 1.335), (.25, .25, .07), cor, seg=26, an=10, rot=('X', .1))
    p.loft([(1.33, .212, .215, .01, 0), (1.25, .208, .212, .01, 0)], '#20252f', {'head': 1}, dentro=False)
    vs = []; fs = []; n = 12
    for i in range(n + 1):
        a = -math.pi * (.18 + .64 * i / n)
        for r, dz in ((.205, 1.26), (.285, 1.225)): vs.append((math.cos(a) * r, .01 + math.sin(a) * r, dz))
    for i in range(n): q = [i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]; fs += [q, q[::-1]]
    p.soma(vs, fs, '#15181f', {'head': 1})
    p.bola((0, -.238, 1.325), (.028, .012, .032), emblema, seg=8, an=6)

def enfermeira(p):
    p.loft([(1.45, .165, .145, .02, 0), (1.335, .2, .2, .0, 0)], '#f6f3ea', {'head': 1}, dentro=True)
    p.bola((0, .02, 1.45), (.165, .145, .012), '#f6f3ea', seg=20, an=6)
    for d in ((.03, .009), (.009, .03)): p.bola((0, -.172, 1.395), (d[0], .008, d[1]), '#d0342c', seg=8, an=6)

def touca_chef(p):
    p.loft([(1.37, .215, .215, .02, 0), (1.235, .222, .226, .012, 0)], '#f4efe2', {'head': 1}, dentro=False)
    p.bola((0, .02, 1.40), (.24, .24, .09), '#f8f4ea', seg=24, an=12, onda=.05, freq=7)

def flor(p, cor):
    for k in range(5):
        a = k / 5 * math.tau
        p.bola((.205, -.085 + math.sin(a) * .028, 1.27 + math.cos(a) * .028), (.016, .02, .02), cor, seg=6, an=5)
    p.bola((.216, -.085, 1.27), (.014, .013, .013), '#f2c14e', seg=6, an=5)

# ------------------------------------------------------------ gente
GENTE = {
 # vila
 'farmaceutica': dict(pele='#f0bf9a', cam='#f2f2ea', lenco='#5fa58c', calca='#5b6b70', bota='#5b4334', cab='#cfc9c0', p=lambda p: (touca_cabelo(p, '#cfc9c0'), franja(p, '#cfc9c0'), coque(p, '#c4beb4'), oculos(p), jaleco(p, '#f4f4ee')), solto=1),
 'bolicheiro': dict(pele='#e8ae86', cam='#c9b27c', lenco='#7a2a22', calca='#4a4238', bota='#3d2a1e', cab='#54402f', barriga=.05, avental='#7c3b2c', p=lambda p: (boina(p, '#33302c'), bigode(p, '#4a3728', 1.25)), solto=1),
 'padeira': dict(pele='#f3c4a4', cam='#e9b8a8', lenco='#f4efe2', calca='#8a6a58', bota='#5e4030', cab='#b5652f', barriga=.0, saia_r=.25, avental='#f4efe2', p=lambda p: (touca_cabelo(p, '#b5652f'), longo(p, '#a85c2a'), franja(p, '#b5652f'), touca_chef(p), saia(p, '#c98672', .17, .25)), solto=1),
 'ferreiro': dict(pele='#8d5a3b', cam='#8f8a80', lenco='#3a3a3c', calca='#3f3b36', bota='#2c221c', cab='#2a211c', barriga=.02, avental='#6b4327', p=lambda p: (touca_cabelo(p, '#2a211c', .97, .015), barba(p, '#2a211c', 1.15), bigode(p, '#2a211c')), solto=1),
 'pecuarista': dict(pele='#d99b72', cam='#5f7f9e', lenco='#f0ead9', calca='#5a4a38', bota='#4a2f1f', cab='#8a8178', chap='#c9a86a', barriga=.04, p=lambda p: (bigode(p, '#a39a90', 1.3),)),
 'medica': dict(pele='#a86f4c', cam='#f2f2ea', lenco='#4f93a8', calca='#3f5f70', bota='#2f3438', cab='#2b1d18', p=lambda p: (touca_cabelo(p, '#2b1d18'), longo(p, '#2b1d18'), franja(p, '#2b1d18'), jaleco(p, '#f6f6f1')), solto=1),
 'enfermeira': dict(pele='#f2c3a0', cam='#dfeeee', lenco='#dfeeee', calca='#dfeeee', bota='#f0f0ea', cab='#d9a84e', p=lambda p: (touca_cabelo(p, '#d9a84e'), franja(p, '#d9a84e'), coque(p, '#cf9d45', 1.18, .23, .07), enfermeira(p), saia(p, '#dfeeee', .2, .24)), solto=1),
 'delegado': dict(pele='#e0a57c', cam='#5d7391', lenco='#22304a', calca='#2b3a54', bota='#1e1e22', cab='#2c2420', barriga=.03, p=lambda p: (quepe(p, '#2b3a54', '#e2b23c'), bigode(p, '#2c2420', 1.1), p.bola((.085, -.145, .8), (.022, .012, .026), '#e2b23c', osso='chest', seg=8, an=6)), solto=1),
 'guarda': dict(pele='#94603f', cam='#6f86a3', lenco='#22304a', calca='#2b3a54', bota='#1e1e22', cab='#1f1815', p=lambda p: (quepe(p, '#2b3a54', '#e2b23c'), coque(p, '#1f1815', 1.13, .24, .065), p.bola((.085, -.14, .8), (.022, .012, .026), '#e2b23c', osso='chest', seg=8, an=6)), solto=1),
 'professora': dict(pele='#e6b088', cam='#d9c46a', lenco='#a8436a', calca='#6a4a6a', bota='#6a3a34', cab='#5a3322', p=lambda p: (touca_cabelo(p, '#5a3322'), longo(p, '#5a3322'), franja(p, '#5a3322'), oculos(p), saia(p, '#7d5580', .15, .25)), solto=1),
 'padre': dict(pele='#edbb95', cam='#2d2b2e', lenco='#efece4', calca='#2d2b2e', bota='#1f1c1b', cab='#a8a29a', p=lambda p: (touca_cabelo(p, '#a8a29a', .96, .015), saia(p, '#2d2b2e', .08, .2)), solto=1),
 'guri': dict(pele='#e8b48c', cam='#d2573f', lenco='#d2573f', calca='#4f6f94', bota='#7a4a2c', cab='#c78a3c', p=lambda p: (touca_cabelo(p, '#c78a3c', 1.0, .07), franja(p, '#c78a3c')), solto=1),
 'guria': dict(pele='#9a6644', cam='#f0d27a', lenco='#f0d27a', calca='#c96a7e', bota='#a8485c', cab='#2a1c16', p=lambda p: (touca_cabelo(p, '#2a1c16'), franja(p, '#2a1c16'), p.bola((-.2, .06, 1.2), (.075, .075, .09), '#2a1c16', onda=.06), p.bola((.2, .06, 1.2), (.075, .075, .09), '#2a1c16', onda=.06), saia(p, '#c96a7e', .24, .24)), solto=1),
 'vovo': dict(pele='#e9b792', cam='#8a9a78', lenco='#c9b58f', calca='#6b5d4c', bota='#4a3426', cab='#e2ded6', p=lambda p: (boina(p, '#6b5a44'), barba(p, '#e2ded6', 1.1), bigode(p, '#e8e5de', 1.2)), solto=1),
 # CTG
 'patrao': dict(pele='#d99a72', cam='#f2ead6', lenco='#b8241f', calca='#33383f', bota='#2a1c14', cab='#9a948c', chap='#2b2622', barriga=.045, p=lambda p: (barba(p, '#a8a29a', .95), bigode(p, '#a8a29a', 1.2))),
 'prenda_azul': dict(pele='#f1c09c', cam='#4f82b8', lenco='#f4efe2', calca='#4f82b8', bota='#f0ead9', cab='#6a3d22', p=lambda p: (touca_cabelo(p, '#6a3d22'), franja(p, '#6a3d22'), tranca(p, '#6a3d22', 1, '#f4efe2'), tranca(p, '#6a3d22', -1, '#f4efe2'), flor(p, '#f4efe2'), vestido(p, '#4f82b8', '#f4efe2')), solto=1),
 'prenda_rosa': dict(pele='#8f5b3d', cam='#c9486a', lenco='#f6dbe0', calca='#c9486a', bota='#f0ead9', cab='#221713', p=lambda p: (touca_cabelo(p, '#221713'), franja(p, '#221713'), longo(p, '#221713'), flor(p, '#f2c14e'), vestido(p, '#c9486a', '#f6dbe0')), solto=1),
 'peao': dict(pele='#c98a60', cam='#7fa0b8', lenco='#f0ead9', calca='#3f4a3a', bota='#4a2a1a', cab='#2a1f1a', chap='#4a3a2c', p=lambda p: ()),
 'gaiteiro': dict(pele='#eab38a', cam='#f0e6cf', lenco='#2f7a4a', calca='#5a2f26', bota='#2f1f16', cab='#7a4a26', p=lambda p: (boina(p, '#7a2520'), barba(p, '#7a4a26', 1.0), bigode(p, '#7a4a26', 1.1)), solto=1),
 'assador': dict(pele='#d8976a', cam='#b8452f', lenco='#2b2622', calca='#4a4238', bota='#3a261a', cab='#3a2a20', chap='#6b4a30', barriga=.055, avental='#efe6d0', p=lambda p: (bigode(p, '#3a2a20', 1.3),)),
 # outros lugares
 'pescador': dict(pele='#cf8f66', cam='#e0a83c', lenco='#3f6f8a', calca='#3f5a6a', bota='#e0a83c', cab='#d8d4cc', p=lambda p: (boina(p, '#2f4a63'), barba(p, '#d8d4cc', 1.2), bigode(p, '#d8d4cc')), solto=1),
 'erveira': dict(pele='#b87c54', cam='#8a5a8c', lenco='#e2b23c', calca='#5a6a3a', bota='#6a4028', cab='#8f8a84', p=lambda p: (touca_cabelo(p, '#8f8a84'), franja(p, '#8f8a84'), tranca(p, '#8f8a84', 1, '#e2b23c'), tranca(p, '#8f8a84', -1, '#e2b23c'), saia(p, '#6a7a42', .13, .26)), solto=1),
 'dona_cida': dict(pele='#c98d66', cam='#ece2c8', lenco='#c8352e', calca='#2f6f73', bota='#6a4028', cab='#b4b0aa', p=lambda p: (touca_cabelo(p, '#b4b0aa'), franja(p, '#b4b0aa'), tranca(p, '#b4b0aa', 1, '#c8352e', .05), tranca(p, '#b4b0aa', -1, '#c8352e', .05), saia(p, '#2f6f73', .13, .26)), solto=1),
 'aparicio': dict(pele='#b47a55', cam='#8792a3', lenco='#22304a', calca='#2b3a54', bota='#1e1e22', cab='#a39c94', p=lambda p: (quepe(p, '#2b3a54', '#e2b23c'), bigode(p, '#cfcac2', 1.2), p.bola((.085, -.14, .8), (.022, .012, .026), '#e2b23c', osso='chest', seg=8, an=6)), solto=1),
 'guia': dict(pele='#a8693f', cam='#c98a4a', lenco='#4a6a3a', calca='#7a6a4a', bota='#5a3a24', cab='#1c1411', p=lambda p: (touca_cabelo(p, '#1c1411', 1.0, .015), franja(p, '#1c1411'), longo(p, '#1c1411')), solto=1),
}

# As seis moças com quem o Juca pode casar: mesmo corpo e mesma cabeça dos moradores, com o cabelo, a roupa e as cores de cada uma.
GENTE.update({
 'moca_helena': dict(cinto='#ece0c2', pele='#c08a68', cam='#ece0c2', lenco='#c97b4a', calca='#2f5d63', bota='#4a2f22', cab='#3a2318', saia_r=.25, avental='#f2e9d2', p=lambda p: (touca_cabelo(p, '#3a2318'), franja(p, '#3a2318'), coque(p, '#3a2318', 1.4, .06, .085), mechas(p, '#3a2318'), saia(p, '#2f5d63', .13, .25)), solto=1),
 'moca_anita': dict(cinto='#4e8fd4', pele='#f0c8ac', cam='#4e8fd4', lenco='#f5f0e6', calca='#4e8fd4', bota='#f1ead8', cab='#a04f28', p=lambda p: (touca_cabelo(p, '#a04f28'), franja(p, '#a04f28'), tranca(p, '#a04f28', 1, '#f5f0e6'), tranca(p, '#a04f28', -1, '#f5f0e6'), vestido(p, '#4e8fd4', '#d9e3f1')), solto=1),
 'moca_lucia': dict(cinto='#e8eef0', pele='#e0b08e', cam='#e8eef0', lenco='#4fb2a8', calca='#3b4a5c', bota='#3a2a22', cab='#5a3826', p=lambda p: (touca_cabelo(p, '#5a3826'), franja(p, '#5a3826'), chanel(p, '#5a3826'), oculos(p, '#3f9d94'), jaleco(p, '#eef3f4'), saia(p, '#3b4a5c', .1, .27)), solto=1),
 'moca_jandira': dict(cinto='#e0a247', pele='#a8714d', cam='#e0a247', lenco='#8a3a24', calca='#35552f', bota='#5a3b28', cab='#1a1210', chap='#3b2b22', p=lambda p: (tranca_unica(p, '#1a1210', '#c4503a'), mechas(p, '#1a1210'), saia(p, '#35552f', .12, .27), babado(p, '#c4503a', .16, .27 * .93, .03))),
 'moca_ligia': dict(cinto='#f0e6b4', pele='#dfb092', cam='#f0e6b4', lenco='#3fb7c4', calca='#6e2a44', bota='#7a4a42', cab='#4a2a1c', chap='#b79a62', p=lambda p: (ondas(p, '#4a2a1c'), saia(p, '#6e2a44', .16, .24), bolsa(p, '#8a5a34'))),
 'moca_isadora': dict(cinto='#5f87bd', pele='#d2a486', cam='#5f87bd', lenco='#1f2c4a', calca='#2f4268', bota='#20252f', cab='#b8803e', p=lambda p: (quepe(p, '#2f4268', '#c9a24a'), rabo(p, '#b8803e', '#1f2c4a'), mechas(p, '#b8803e', 1.02), saia(p, '#2f4268', .12, .26), p.bola((.085, -.14, .8), (.022, .012, .026), '#e2b23c', osso='chest', seg=8, an=6)), solto=1),
})

# Pala de quem usa: cor do pano, cor das listras e da franja, e se é curto (xale).
PALAS = {'peao': ('#b8322a', '#2a1a16'), 'patrao': ('#27406f', '#d9c08a'), 'pecuarista': ('#7a5230', '#dcc79a'), 'pescador': ('#4f6b3a', '#e4d9a8'),
         'gaiteiro': ('#7a2440', '#e2cc98'), 'guia': ('#d09a30', '#3a2418'), 'vovo': ('#7d6a9a', '#efe6e4', True), 'dona_cida': ('#8f1f28', '#ecd6a4', True)}

def vestido(p, cor, renda):
    """Vestido de prenda: saia rodada até o tornozelo, com três babados e renda."""
    saia(p, cor, .07, .36)
    babado(p, renda, .30, .285, .045); babado(p, renda, .19, .325, .045); babado(p, renda, .055, .36, .05)
    p.loft([(.675, .128, .115, 0, 0), (.635, .142, .128, 0, 0)], renda, {'hips': .5, 'spine': .5}, dentro=False)

def jaleco(p, cor):
    p.loft([(.7, .16, .15, .0, 0), (.6, .175, .162, .0, .01), (.45, .185, .165, 0, .015), (.33, .2, .175, 0, .02)], cor, pesos_saia, lados=30)

def avental(p, cor, me, saia_r=0):
    """Pano liso na frente do corpo, do peito ao joelho, um dedo para fora da roupa."""
    from mathutils.bvhtree import BVHTree
    bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [f.vertices[:] for f in me.polygons])
    nx, nz = 13, 18; Y = np.zeros((nz, nx)); X = np.zeros((nz, nx)); Z = np.zeros((nz, nx))
    for j in range(nz):
        z = .8 - (.8 - .3) * j / (nz - 1); meia = .085 if z > .68 else (.085 + .05 * min(1, (.68 - z) / .05))
        for i in range(nx):
            x = meia * (i / (nx - 1) * 2 - 1); h = bvh.ray_cast(Vector((x, -1, max(z, .4))), Vector((0, 1, 0)))
            X[j, i], Z[j, i] = x, z; Y[j, i] = min(h[0].y if h[0] else 0, -.02)
    Y = ndimage.minimum_filter(Y, 3); Y = ndimage.gaussian_filter(Y, 1.3) - .016
    if saia_r: Y = np.where(Z < .655, np.minimum(Y, -np.sqrt(np.maximum((.135 + (saia_r - .135) * np.clip((.655 - Z) / .485, 0, 1) ** .75) ** 2 - X ** 2, 0)) - .012), Y)
    vs = [(X[j, i], Y[j, i], Z[j, i]) for j in range(nz) for i in range(nx)]
    base = hexa(cor); cs = [base * ((.8 if j in (0, nz - 1) or i in (0, nx - 1) else 1.0) * (.9 + .12 * (1 - j / nz))) for j in range(nz) for i in range(nx)]
    fs = [[j * nx + i, (j + 1) * nx + i, (j + 1) * nx + i + 1, j * nx + i + 1] for j in range(nz - 1) for i in range(nx - 1)]
    def pes(q):
        z = q[2]
        if z > .66: return {'chest': min(1, (z - .66) / .1), 'spine': 1 - min(1, (z - .66) / .1)}
        return pesos_saia(q)
    p.soma(vs, fs, cs, pes); p.soma([(a, b + .006, c) for a, b, c in vs], [f[::-1] for f in fs], [c * .7 for c in cs], pes)
    p.loft([(.665, .152, .14, 0, 0), (.64, .155, .143, 0, 0)], '#%02x%02x%02x' % tuple(int(c * 200) for c in base), {'hips': .5, 'spine': .5}, dentro=False)

def na_classe(C, quais):
    N = C.shape[0]
    return lambda u, v: C[min(N - 1, max(0, int((1 - v) * N))), min(N - 1, max(0, int(u * N)))] in quais

def tirar_cordao(me, C):
    """O chapéu do Juca tem um cordão que desce pela bochecha e dá um laço na frente do pescoço. Nos moradores ele sai: o laço é
    apagado, o buraco do queixo é fechado e o relevo da bochecha é alisado pelos pontos em volta."""
    tira = na_classe(C, (TIRA,)); bm = bmesh.new(); bm.from_mesh(me); uv = bm.loops.layers.uv.active; dw = bm.verts.layers.deform.active
    meio = lambda f: sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    # o laço fica pendurado no queixo: das pontas para cima, só pelas faces ligadas (a gola logo atrás não entra)
    caixa = {f for f in bm.faces if (lambda c: .904 < c.z < .983 and abs(c.x) < .045 and c.y < -.075)(f.calc_center_median())}
    laco = {f for f in caixa if .925 < f.calc_center_median().z < .955 and f.calc_center_median().y < -.095 and tira(*meio(f))}; fila = list(laco)
    while fila:
        for e in fila.pop().edges:
            for g in e.link_faces:
                if g in caixa and g not in laco: laco.add(g); fila.append(g)
    antes = {e for e in bm.edges if e.is_boundary}
    bmesh.ops.delete(bm, geom=list(laco), context='FACES')
    borda = {e for e in bm.edges if e.is_boundary and e not in antes}; novas = set()
    while borda:      # cada buraco fecha com um leque de triângulos na cor da pele em volta
        fila = [borda.pop()]; anel = list(fila)
        while fila:
            for v in fila.pop().verts:
                for e in v.link_edges:
                    if e in borda: borda.discard(e); anel.append(e); fila.append(e)
        pts = {v for e in anel for v in e.verts}; c = bm.verts.new(sum((v.co for v in pts), Vector()) / len(pts))
        for g, w in anel[0].verts[0][dw].items(): c[dw][g] = w
        cores = [meio(f) for v in pts for f in v.link_faces if not tira(*meio(f))]
        for e in anel:
            l = e.link_loops[0]; f = bm.faces.new((l.link_loop_next.vert, l.vert, c)); f.smooth = True; novas.add(f)
            for x in f.loops: x[uv].uv = cores[0] if cores else l[uv].uv
    def cordao(f):
        m = f.calc_center_median()
        return .965 < m.z < 1.12 and m.y < -.055 and tira(*meio(f))
    pts = {v for f in bm.faces if f in novas or cordao(f) for v in f.verts}
    for _ in range(80):
        novo = {v: sum((e.other_vert(v).co for e in v.link_edges), Vector()) / len(v.link_edges) for v in pts if v.link_edges}
        for v, c in novo.items(): v.co = c
    bm.normal_update(); bm.to_mesh(me); bm.free()

def montar(nome, d, base, P, T, C):
    ob = base.copy(); ob.data = base.data.copy(); ob.name = 'Pessoa'; bpy.context.collection.objects.link(ob)
    me = ob.data
    tirar_cordao(me, C)
    b = d.get('barriga', 0)
    if b:
        for v in me.vertices:
            x, y, z = v.co
            if abs(x) < .2 and .5 < z < .86:
                k = math.exp(-((z - .67) / .085) ** 2) * max(0, 1 - (abs(x) / .2) ** 2)
                v.co.y -= b * k * (1.0 if y < 0 else -.35); v.co.x += math.copysign(b * .5 * k, x) if abs(x) > .04 else 0
    if d.get('solto'):
        if rp.ROSTOS[nome]['cilio']:      # mulheres: os tufos do cabelo do Juca ficam rentes à cabeça
            eh_cab = na_classe(C, (CABELO,)); uvs = me.uv_layers.active.data
            for i in {l.vertex_index for l in me.loops if eh_cab(*uvs[l.index].uv)}:
                c = me.vertices[i].co; r = math.hypot(c.x, c.y - .02)
                if 1.0 < c.z < 1.26 and r > .195: c.x *= .195 / r; c.y = .02 + (c.y - .02) * .195 / r
        for v in me.vertices:      # o topo da cabeça encolhe para caber no quepe, na boina e na touca
            if v.co.z > 1.235:
                r = math.hypot(v.co.x, v.co.y - .01); k = min(1, (v.co.z - 1.235) / .02); lim = .182
                if r > lim: f_ = 1 - k * (1 - lim / r); v.co.x *= f_; v.co.y = .01 + (v.co.y - .01) * f_
        bm = bmesh.new(); bm.from_mesh(me)
        fora = [f for f in bm.faces if (lambda c: c.z > plano_chapeu(c.y) + .012 and c.z > 1.05)(f.calc_center_median())]
        bmesh.ops.delete(bm, geom=fora, context='FACES'); bm.to_mesh(me); bm.free()
    # a frente da cabeça fica inteira (rosto liso como o do Juca); o resto do corpo é simplificado
    face = lambda c: .935 < c.z < 1.27 and c.y < .02 and abs(c.x) < .19
    g = ob.vertex_groups.new(name='leve_g'); g.add([v.index for v in me.vertices if not face(v.co)], 1.0, 'REPLACE')
    inteiras = sum(face(f.center) for f in me.polygons); total = len(me.polygons)
    m = ob.modifiers.new('leve', 'DECIMATE'); m.vertex_group = 'leve_g'; m.ratio = (inteiras + .4 * (total - inteiras)) / total
    bpy.context.view_layer.objects.active = ob
    with bpy.context.temp_override(object=ob, active_object=ob): 
        while ob.modifiers.find('leve') > 0: bpy.ops.object.modifier_move_up(modifier='leve')
        bpy.ops.object.modifier_apply(modifier='leve')
    ob.vertex_groups.remove(ob.vertex_groups['leve_g'])
    # textura
    cab = d['cab']
    cores = {PELE: d['pele'], CAMISA: d['cam'], LENCO: d['lenco'], CALCA: d['calca'], BOTA: d['bota'], CABELO: cab, CHAPEU: d.get('chap', cab), CINTO: d.get('cinto')}
    R = pintar(T, C, cores)
    m_ = C == TIRA; R[m_] = hexa(d['pele'])      # a tira do chapéu do Juca some do rosto
    m_ &= P[..., 2] < .965; R[m_] = hexa(d['cam'])      # e o laço dela no pescoço vira gola
    R = pano_creme(R, C)
    im = Image.fromarray((R * 255).astype(np.uint8)).resize((TAM, TAM), Image.LANCZOS)
    os.makedirs('/tmp/pessoas_tex', exist_ok=True); arq = f'/tmp/pessoas_tex/{nome}.jpg'; im.save(arq, quality=88)
    mat = bpy.data.materials.new('pele_' + nome); mat.use_nodes = True
    tx = mat.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arq)
    bs = mat.node_tree.nodes['Principled BSDF']; mat.node_tree.links.new(tx.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .85
    me.materials.clear(); me.materials.append(mat)
    ext = bpy.data.materials.get('peca') or bpy.data.materials.new('peca'); ext.use_nodes = True
    if not ext.node_tree.nodes.get('vc'):
        vc = ext.node_tree.nodes.new('ShaderNodeVertexColor'); vc.name = 'vc'; vc.layer_name = 'Col'
        ga = ext.node_tree.nodes.new('ShaderNodeGamma'); ga.inputs[1].default_value = 2.2
        eb = ext.node_tree.nodes['Principled BSDF']; eb.inputs['Roughness'].default_value = .85
        ext.node_tree.links.new(vc.outputs[0], ga.inputs[0]); ext.node_tree.links.new(ga.outputs[0], eb.inputs['Base Color'])
    me.materials.append(ext)
    face_arq = f'/tmp/pessoas_tex/{nome}_rosto.jpg'; rp.pintar(FRENTE, d['pele'], cab, rp.ROSTOS[nome], face_arq)
    mr = bpy.data.materials.new('rosto_' + nome); mr.use_nodes = True
    tr = mr.node_tree.nodes.new('ShaderNodeTexImage'); tr.image = bpy.data.images.load(face_arq)
    br = mr.node_tree.nodes['Principled BSDF']; mr.node_tree.links.new(tr.outputs[0], br.inputs['Base Color']); br.inputs['Roughness'].default_value = .85
    me.materials.append(mr); rp.separar_rosto(ob, FRENTE, 2, na_classe(C, (CAMISA, LENCO)))
    col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    for c in col.data: c.color = (1, 1, 1, 1)
    # peças
    p = Pecas(); d['p'](p)
    na_pele, na_tira = na_classe(C, (PELE,)), na_classe(C, (TIRA,))
    pele = lambda u, v, z: na_pele(u, v) or z > .965 and na_tira(u, v)      # abaixo do queixo a tira é o laço do pescoço
    for tipo, cor, g in p.pelos:
        if tipo == 'bigode': rp.pelo(p, ob, lambda v, g=g: rp.forma_bigode(v.x, v.z, g) if v.y < -.08 else 0, cor, .013, pele, 2)
        else: rp.pelo(p, ob, lambda v: rp.forma_barba(v.x, v.z, v.y) if v.z > .975 else 0, cor, .02, pele, 0, .03 * g)
    if d.get('avental'): avental(p, d['avental'], me, d.get('saia_r', 0))
    if p.v:
        mp = bpy.data.meshes.new('pecas'); mp.from_pydata(p.v, [], p.f); mp.update()
        for f in mp.polygons: f.use_smooth = True; f.material_index = 0
        cp = mp.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); mp.uv_layers.new(name=me.uv_layers.active.name)
        for l in mp.loops: cp.data[l.index].color = (*p.c[l.vertex_index], 1)
        mp.materials.append(ext)
        op = bpy.data.objects.new('pecas', mp); bpy.context.collection.objects.link(op)
        for g in ob.vertex_groups: op.vertex_groups.new(name=g.name)
        for i, w in enumerate(p.w):
            for o_, k in w.items(): op.vertex_groups[o_].add([i], k, 'REPLACE')
        bpy.ops.object.select_all(action='DESELECT'); op.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()
    if nome in PALAS:
        c = PALAS[nome]
        op = pl.fazer(ob, POSES, c[:2], f'/tmp/pessoas_tex/{nome}_pala.jpg', na_classe(C, (LENCO,)), na_classe(C, (CAMISA,)), len(c) > 2)
        op.data.materials[0].name = 'pala_' + nome
        bpy.ops.object.select_all(action='DESELECT'); op.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()
    ob.data.validate()
    for x in list(me.attributes):
        if x.name == 'av': me.attributes.remove(x)
    return ob

def main():
    bpy.ops.wm.open_mainfile(filepath=ARQ)
    base = bpy.data.objects['Juca']; arm = bpy.data.objects['Esqueleto']
    T = np.asarray(Image.open(TEX).convert('RGB')).astype(float) / 255
    P = posicoes(base.data); C = classes(P, T)
    global FRENTE; FRENTE = rp.Frente(base.data, T, C, plano_chapeu, CABELO, PELE, CHAPEU)
    os.makedirs(SAIDA, exist_ok=True)
    global POSES; POSES = pl.poses(arm)
    feitos = []
    for nome, d in GENTE.items():
        if SO and nome not in SO: continue
        ob = montar(nome, d, base, P, T, C)
        bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
        bpy.ops.export_scene.gltf(filepath=f'{SAIDA}/{nome}.glb', export_format='GLB', use_selection=True, export_animations=False,
                                  export_vertex_color='ACTIVE', export_image_format='JPEG', export_jpeg_quality=88, export_yup=True)
        print('PESSOA', nome, len(ob.data.vertices), os.path.getsize(f'{SAIDA}/{nome}.glb') // 1024, 'KB', flush=True)
        ob.hide_render = True; feitos.append(ob)
    if PREVIA:
        previa(feitos, arm, base)

def previa(obs, arm, base):
    sc = bpy.context.scene; base.hide_render = True
    for o in list(bpy.data.objects):
        if o.type in ('LIGHT', 'CAMERA'): bpy.data.objects.remove(o)
    n = len(obs); cols = 8
    for i, o in enumerate(obs):
        o.hide_render = False
        for m in list(o.modifiers): o.modifiers.remove(m)
        o.parent = None
        # abaixa os braços só na prévia
        o.location = ((i % cols) * 1.25, (i // cols) * -.0, -(i // cols) * 1.75)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 14; sc.cycles.use_denoising = True
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.75, .85, .95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sc.collection.objects.link(s); s.data.energy = 3; s.rotation_euler = (.8, -.3, -.4)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'
    lin = (n - 1) // cols + 1; c.data.ortho_scale = max(cols * 1.25, lin * 1.75)
    c.location = ((cols - 1) * .625, -8, .75 - (lin - 1) * .875 + .6); c.rotation_euler = (math.radians(86), 0, 0)
    sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = 1800; sc.render.resolution_y = int(1800 * lin * 1.75 / (cols * 1.25))
    sc.render.filepath = f'{PREVIA}/pessoas.png'; sc.render.film_transparent = False; bpy.ops.render.render(write_still=True)

main()
