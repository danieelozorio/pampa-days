# Árvores e moitas do sítio e dos lugares: butiazeiro, espinilho, salgueiro, figueira, as cinco árvores de copa
# redonda (tronco e copa) e a moita florida, com tronco que se divide, raízes no pé e copa em camadas de folhas.
# Usa a oficina da natureza (graficos/natureza.py): miolo escuro, folhas soltas por fora, normal da massa.
# uso: python3 arvores.py -- ../../../projeto/assets/modelos/natureza/arvores.glb [nome,nome]
#
# folha_g = folha que fica verde o ano todo; folha_c = folha que doura no outono e rareia no inverno
# (folhagem.gdshader). UV.x das folhas soltas é um sorteio por folha: diz quais caem primeiro e o tom de cada uma.
import sys, os, math, json, random
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'graficos'))
import numpy as np
import natureza as N
from natureza import lin, srgb, uni, suave, copa, esfera_fib

class Arvore(N.Peca):
    caduca = False
    def __init__(s, nome, semente): super().__init__(nome, semente); s.q = random.Random(semente * 7 + 1)
    def soma(s, vs, ns, cs, fs, mat, uvs=None):
        if mat == 'folha_g' and uvs is None and len(vs) <= 4: uvs = [(s.q.uniform(.03, 1), 0)] * len(vs)
        super().soma(vs, ns, cs, fs, mat, uvs)
N.Peca = Arvore
CIMA = np.array((0, 0, 1.0)); OURO = 2.39996
def rumo(a, z=0.0): return np.array((math.cos(a), math.sin(a), z))
def F(*h): return [lin(x) for x in h]
def galho(m, P, r0, r1, c0, c1, lados=6, torto=.0):
    """Galho em curva: passa pelos pontos, afina e ondula um pouco."""
    P = [np.array(p, float) for p in P]; Q = [P[0]]
    for i in range(len(P) - 1):
        a = P[max(0, i - 1)]; b, c = P[i], P[i + 1]; d = P[min(len(P) - 1, i + 2)]
        for t in (.5, 1.0): q = .5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3); Q.append(q + (rumo(m.r.random() * 6) * torto if t < 1 else 0))
    n = len(Q) - 1; m.tubo(Q, [r0 + (r1 - r0) * (i / n) ** .85 for i in range(n + 1)], lados, c0, c1); return Q
def tronco(m, H, R, topo, c0, c1, raizes=5, abre=1.0, lados=10, incl=(0, 0), alto_r=.35, no=.05):
    """Tronco com o pé que se abre em raízes, nós e uma leve torção. Devolve a ponta."""
    fase = m.r.random() * 6; zs = (-.15, .05, alto_r * .45, alto_r, H * .4, H * .7, H); gs = (1.9, 1.55, 1.2, 1.02, .9, .8, topo / R); P = []
    for z in zs: t = max(0, z / H); P.append((incl[0] * t ** 1.5 + .05 * R * math.sin(t * 5 + fase), incl[1] * t ** 1.5 + .05 * R * math.cos(t * 4 + fase), z))
    G = (.42, .34, .2, .09, .04, .03, .0)
    m.tubo(P, [R * (1 + (g - 1) * abre) if g > 1 else R * g for g in gs], lados, c0 * .82, c1, lobo=lambda i, a: 1 + G[i] * abre * math.cos(a * raizes + fase + i * .12) + no * math.sin(a * 3 + i * 2.1))
    for k in range(raizes):   # raízes que entram na terra
        a = (k * math.tau - fase) / raizes; L = R * m.r.uniform(2.6, 3.6) * abre; w = m.r.uniform(-.35, .35)
        m.tubo([rumo(a) * R * .9 + CIMA * R * .75, rumo(a + w * .4) * L * .55 + CIMA * R * .3, rumo(a + w) * L - CIMA * .1], [R * .42, R * .27, R * .08], 5, c0 * .85, c0 * .66)
    return np.array(P[-1])
def sombreia(m, H, musgo=None):
    """Escurece o pé e o alto (debaixo da copa) da madeira; musgo do lado da sombra."""
    for i, (x, y, z) in enumerate(m.v):
        if m.uv[i] == (0, 0) and m.c[i][3] == 0: continue
        if m.c[i][3] != 1.0: continue
        q = np.array(m.c[i][:3]) * (.68 + .32 * suave(0, .5, z)) * (1 - .3 * suave(H * .75, H * 1.15, z))
        if musgo is not None: t = .55 * suave(.2, .9, -m.n[i][1] * .8 + .4 * math.sin(x * 5 + z * 3)) * suave(H * .7, .1, z); q = q * (1 - t) + musgo * t
        m.c[i] = (*np.clip(q, 0, 1), 1.0)

# ------------------------------------------------------------------ butiazeiro
def butia(v):
    H = (2.4, 3.2, 2.8)[v]; m = Arvore(f'butia_{v + 1}', 201 + v * 7); r = m.r; inc = (r.uniform(-.25, .25), r.uniform(-.2, .2)); c0, c1 = srgb('#7d6248'), srgb('#a08767')
    eixo = lambda z: np.array((inc[0] * (z / H) ** 2, inc[1] * (z / H) ** 2, z)); n = 13
    m.tubo([eixo(z) for z in [-.12, .06, .3] + [.3 + (H - .3) * k / n for k in range(1, n + 1)]], [.34, .29, .21] + [.19 + (.03 if k % 2 else -.012) + .05 * (k / n) ** 3 for k in range(1, n + 1)], 9, c0 * .8, c1, lobo=lambda i, a: 1 + (.09 if i > 2 else .16) * math.sin(a * 5 + (i % 2) * 3.14))
    for k in range(30):   # tocos das folhas velhas, em espiral, mais perto da coroa
        t = .3 + .68 * (k + .5) / 30; a = k * OURO; o = rumo(a); p = eixo(H * t) + o * .17; m.tubo([p, p + o * .09 + CIMA * .13], [.055, .028], 4, c1 * .8, srgb('#b9a27c') * r.uniform(.85, 1.05))
    topo = eixo(H); m.miolo(topo + CIMA * .1, np.array((.24, .24, .3)), lin('#4c6b3a') * .5, -1, 0, (), .4); FO = F('#6f9a68', '#7fa56c', '#5f8a60', '#8fb070'); nf = 21
    for k in range(nf):
        q = (k + .5) / nf; a = k * OURO + v; el = 1.35 - 1.35 * q; L = (1.75 + .45 * math.sin(q * 3.1)) * r.uniform(.92, 1.08) * (.88 + .05 * H); d = rumo(a); l = np.array((-d[1], d[0], 0)); K = 12; P = [topo + CIMA * .12 + d * .1]; D = []
        for i in range(K + 1): e = el - (1.55 + .35 * q) * (i / K) ** 1.5; D.append(d * math.cos(e) + CIMA * math.sin(e)); P.append(P[-1] + D[-1] * L / K)
        tom = FO[r.randrange(4)] * r.uniform(.9, 1.1) * (1.08 - .38 * q); fora = uni(d * .5 + CIMA)
        m.tubo([P[0], P[4], P[8]], [.034, .024, .012], 3, srgb('#8d9a5c'), srgb('#93a866'))
        for i in range(2, K + 1):   # folíolos em V, que caem para a ponta
            t = i / K; w = L * .3 * math.sin(math.pi * min(1, .2 + t * .74)) ** .7
            for s in (-1, 1):
                dire = uni(l * s * .85 + D[i] * (.5 + .6 * t) + CIMA * (.32 - .55 * t)); m.folha(P[i], dire, uni(np.cross(D[i], l) * (1 if np.cross(D[i], l)[2] > 0 else -1) + l * s * .3), w * r.uniform(.9, 1.1), w * .17, tom * (.5 + .25 * t), tom * (1.05 + .35 * t), uni(fora + l * s * .35 + D[i] * .2), .15, .35)
    for k in range(3):   # cachos de coquinho
        a = k * 2.1 + .5 + v; o = rumo(a); p = topo + o * .2 - CIMA * .02; e = p + o * .28 - CIMA * .38; m.tubo([p, p + o * .2, e], [.03, .022, .012], 4, srgb('#a9a05c'), srgb('#c2a550'))
        for j in range(15): u = j / 15; g = j * OURO; c = p + (e - p) * u + o * .08 * math.sin(u * 3) + np.array((math.cos(g), math.sin(g), .2 * math.sin(g * 2))) * .075 * (1.15 - .5 * u); m.miolo(c, np.array((.047, .047, .054)), lin(('#f0a62f', '#f7c04a', '#e98a2a')[j % 3]) * 1.05, -2, 0, (), .3, 0)
    return m

# ------------------------------------------------------------------ espinilho
def espinilho(v):
    H = (2.6, 3.4, 3.0)[v]; m0 = Arvore('x', 301 + v * 5); r = m0.r; B = []; pontas = []; n = 5 + v % 2
    for k in range(n): a = k * math.tau / n + r.uniform(-.25, .25); q = r.uniform(1.0, 1.35); z = H * r.uniform(.88, 1.0); pontas.append(rumo(a) * q + CIMA * z); B.append((*(rumo(a) * q)[:2], z + .12, r.uniform(.85, 1.05), r.uniform(.8, 1.0), .3))
    for k in range(3): a = k * 2.1 + .6; q = .45; z = H * r.uniform(1.06, 1.16); pontas.append(rumo(a) * q + CIMA * z); B.append((*(rumo(a) * q)[:2], z + .12, .78, .75, .27))
    m = copa(f'espinilho_{v + 1}', 311 + v, B, 1300, .23, .1, F('#8ba64a', '#9bb856', '#7a9843', '#adc566'), lin('#7f9c48'), (F('#f8c83a', '#ffd95e', '#f2b52c'), 44, .06), sub=1, nucleo=.62, fundo=(.55, 1.08), zmin=-.6)
    c0, c1 = srgb('#57463a'), srgb('#7a6552'); t = tronco(m, H * .42, .15, .12, c0, c1, 4, .85, 8, (r.uniform(-.2, .2), r.uniform(-.2, .2)), .3, .1)
    forks = [t + rumo(k * 2.1 + .3) * .35 + CIMA * H * .2 for k in range(3)]
    for k, f in enumerate(forks): galho(m, [t - CIMA * .15, t + (f - t) * .4 + rumo(k * 2.5) * .08, f], .1, .07, c0, c1, 6, .03)
    for p in pontas: f = min(forks, key=lambda q: np.linalg.norm(q - p)); galho(m, [f, f + (p - f) * .5 + CIMA * .12, p], .06, .018, c0, c1, 5, .07)
    sombreia(m, H); return m

# ------------------------------------------------------------------ salgueiro-chorão
def salgueiro(v):
    H = (4.0, 5.0, 4.4)[v]; r = random.Random(401 + v * 3); B = [(0, 0, H * .98, 1.1, 1.05, .62)]
    for k in range(6): a = k * math.tau / 6 + r.uniform(-.2, .2); q = r.uniform(.95, 1.15); B.append((math.cos(a) * q, math.sin(a) * q, H * r.uniform(.84, .92), .8, .78, .52))
    T = F('#86ad4e', '#97bd59', '#76a047', '#a9cb66'); m = copa(f'salgueiro_{v + 1}', 411 + v, B, 560, .34, .13, T, lin('#55762f'), sub=1, nucleo=.8, fundo=(.75, 1.0)); r = m.r; m.caduca = True
    for k in range(92):   # ramos que pendem: cada um é um fio de folhas em lança
        a = k * OURO; q = .75 + 1.05 * math.sqrt((k % 23 + .5) / 23); o = rumo(a); z0 = H * (1.02 - .13 * q) - .1; fim = r.uniform(.45, 1.25) if q > 1.15 else r.uniform(1.3, 2.0); L = max(.8, z0 - fim); tom = T[r.randrange(4)] * r.uniform(.88, 1.1) * (.72 + .28 * suave(.7, 1.6, q)); N_ = 6; l = np.array((-o[1], o[0], 0)); tor = r.uniform(-.25, .25); g = L / N_
        P = [o * (q + .28 * math.sin(min(1, i / N_ * 1.6) * 1.57) * (1 - .25 * i / N_)) + l * tor * (i / N_) ** 2 + CIMA * (z0 - L * (i / N_) ** 1.12) for i in range(N_ + 1)]
        for i in range(N_):
            t = i / N_; d = uni(P[i + 1] - P[i]); w = .15 * (1.1 - .45 * t); n = uni(o + CIMA * .35)
            vs = [P[i], P[i] + d * g * .62 + l * w, P[i] + d * g * 1.35, P[i] + d * g * .62 - l * w]; c = tom * (.72 + .5 * t); m.soma(vs, [n, n + l * .6, n, n - l * .6], [(*(c * .72), .25 + .55 * t), (*c, .4 + .55 * t), (*(c * 1.18), .5 + .5 * t), (*c, .4 + .55 * t)], [(0, 1, 2), (0, 2, 3)], 'folha_g')
    c0, c1 = srgb('#5f4f3d'), srgb('#8a765c'); t = tronco(m, H * .5, .24, .19, c0, c1, 5, 1.0, 10, (r.uniform(-.25, .25), r.uniform(-.2, .2)), .4, .07)
    for b in B[1:]: p = np.array(b[:3]); galho(m, [t - CIMA * .25, t + (p - t) * .45 + CIMA * .3, p], .13, .035, c0, c1, 6, .05)
    sombreia(m, H * .8, srgb('#7d9350')); return m

# ------------------------------------------------------------------ figueira
def figueira(v):
    H = (5.5, 7.0, 6.2)[v]; r = random.Random(501 + v * 9); B = [(0, .1, H * 1.0, 1.6, 1.5, .95)]
    for k in range(6): a = k * math.tau / 6 + r.uniform(-.2, .2); q = r.uniform(1.55, 1.8); B.append((math.cos(a) * q, math.sin(a) * q, H * r.uniform(.88, .94), 1.25, 1.2, .8))
    for k in range(7): a = k * math.tau / 7 + .4; q = r.uniform(2.35, 2.65); B.append((math.cos(a) * q, math.sin(a) * q, H * r.uniform(.72, .8), .95, .92, .62))
    m = copa(f'figueira_{v + 1}', 511 + v, B, 1500, .42, .24, F('#4c7d38', '#5a8c3d', '#42703a', '#6b9b45'), lin('#2f5128'), sub=1, nucleo=.76, fundo=(.7, 1.0)); r = m.r
    c0, c1 = srgb('#7d6b5a'), srgb('#a8957f'); t = tronco(m, H * .34, .55, .46, c0, c1, 7, 1.15, 18, (.1, .05), .9, .05)
    for k in range(7):   # raízes em tábua
        a = k * .898 + r.uniform(-.1, .1); L = r.uniform(1.25, 1.75); o = rumo(a); l = np.array((-o[1], o[0], 0)); m.tubo([o * .3 + CIMA * 1.15, o * .62 + CIMA * .5, o * L * .75 + l * .1 + CIMA * .2, o * L + l * .2 - CIMA * .12], [.2, .2, .13, .05], 6, c0, c0 * .75)
    for k, b in enumerate(B[1:]):
        p = np.array(b[:3]); s = t - CIMA * .3 * (k % 3); galho(m, [s, s + (p - s) * .45 + CIMA * .25, p - CIMA * .15], .3 if k < 6 else .2, .07, c0, c1, 7, .1)
    for k in range(6):   # raízes que descem dos galhos
        a = k * 1.05 + .5; q = r.uniform(.75, 1.35); p = rumo(a) * q; z = H * r.uniform(.5, .58); m.tubo([p * .9 + CIMA * z, p + CIMA * z * .5, p * 1.05 - CIMA * .05], [.045, .035, .06], 4, c1 * .8, c0 * .8)
    for k in range(34):  # barba-de-pau
        b = B[1 + k % 13]; a = r.random() * 6; p = np.array(b[:3]) + rumo(a) * b[3] * r.uniform(.5, .95) - CIMA * b[5] * .45; L = r.uniform(.5, .95); l = rumo(a + 1.57) * .07; c = lin('#a9b795') * r.uniform(.85, 1.1); n = uni(rumo(a) + CIMA * .4)
        m.soma([p - l, p + l, p + l * .8 - CIMA * L * .55, p - CIMA * L, p - l * .8 - CIMA * L * .55][:4], [n] * 4, [(*(c * .7), .1), (*(c * .7), .1), (*c, .7), (*(c * 1.1), 1)], [(0, 1, 2), (0, 2, 3)], 'folha_g')
    sombreia(m, H * .7, srgb('#7f9455')); return m

# ------------------------------------------------------------------ as cinco árvores de copa redonda (camboatá, cinamomo...)
TONS = {1: F('#5f8f33', '#6f9d3a', '#568531', '#83ac45'), 2: F('#4f8038', '#447535', '#5c8f3e', '#74a349'), 3: F('#6b9a35', '#7ba83c', '#5f8d32', '#93b849'), 4: F('#5d8c35', '#6c9a3c', '#527f31', '#80a846'), 5: F('#7a9f38', '#8bae41', '#688f34', '#a2bd50')}
CASCA = {1: ('#5f4838', '#86694f'), 2: ('#54463b', '#78675a'), 3: ('#6d5a48', '#9a8468'), 4: ('#5a4a3e', '#837060'), 5: ('#6a4f3a', '#95745a')}
FOLHA = {1: (820, .42, .24), 2: (900, .38, .2), 3: (920, .4, .18), 4: (700, .42, .25), 5: (860, .36, .24)}
COPAS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(N.__file__)), 'copas.json')))
def copa_comum(k):
    n, c, l = FOLHA[k]; m = copa(f'commontree_{k}_2', 3 + k * 5, [(*b[:3], b[3] * 1.32, b[4] * 1.32, b[5] * 1.12) for b in COPAS[f'commontree_{k}_2']], n, c, l, TONS[k], lin('#3f6430') * (.9 if k == 2 else 1), nucleo=.68, fundo=(.66, 1.0)); m.caduca = k in (1, 3, 5); return m
def tronco_comum(k):
    B = COPAS[f'commontree_{k}_2']; m = Arvore(f'commontree_{k}', 601 + k * 3); c0, c1 = srgb(CASCA[k][0]), srgb(CASCA[k][1]); base = min(b[2] - b[5] * .6 for b in B); cx, cy = np.mean([b[0] for b in B]), np.mean([b[1] for b in B]); H = max(1.5, base * .92); R = (.27, .25, .24, .27, .25)[k - 1]
    t = tronco(m, H, R, R * .72, c0, c1, 5 if k % 2 else 4, 1.05, 11, (cx * .35, cy * .35), .42, .06); alvos = sorted(B, key=lambda b: b[2])[:7]
    alto = max(B, key=lambda b: b[2]); eixo = galho(m, [t - CIMA * .12, t + (np.array(alto[:3]) - t) * .5, np.array(alto[:3])], R * .72, .05, c0, c1, 7, .05)
    for i, b in enumerate(alvos): p = np.array(b[:3]); s = eixo[min(len(eixo) - 2, i % 3)]; galho(m, [s, s + (p - s) * .5 + CIMA * .12, p], R * .42, .035, c0, c1, 5, .06)
    a = 1.2 * k; p = np.array((0, 0, H * .62)) + rumo(a) * R * .7; m.tubo([p, p + rumo(a, .5) * .2], [.07, .055], 6, c0, c1); sombreia(m, H * 1.4, srgb('#7f9150') if k in (2, 4) else None); return m

# ------------------------------------------------------------------ moita florida
def moita(v):
    cs = (('#f6d7e4', '#ef9fc0', '#fff3f7'), ('#ffd45e', '#fff0c2', '#ffb93d'), ('#b99be0', '#e4d5f7', '#9a78cf'))[v]; r = random.Random(701 + v); B = [(0, 0, .62, .72, .7, .62)]
    for k in range(5): a = k * 1.257 + r.uniform(-.2, .2); B.append((math.cos(a) * .5, math.sin(a) * .5, r.uniform(.36, .5), .46, .46, .42))
    return copa(f'moita_{v + 1}', 711 + v, B, 330, .27, .16, F('#5b8c3a', '#6b9b42', '#4d7c35', '#7dab4c'), lin('#335629'), (F(*cs), 42, .1), sub=0, zmin=-.6)

def lista():
    s = {}
    for v in range(3):
        for nome, fn in (('butia', butia), ('espinilho', espinilho), ('salgueiro', salgueiro), ('figueira', figueira), ('moita', moita)): s[f'{nome}_{v + 1}'] = lambda fn=fn, v=v: fn(v)
    for k in range(1, 6): s[f'commontree_{k}_2'] = lambda k=k: copa_comum(k); s[f'commontree_{k}'] = lambda k=k: tronco_comum(k)
    return s
def pronta(fn):
    def f():
        m = fn()
        if m.caduca: m.m = ['folha_c' if x == 'folha_g' else x for x in m.m]
        return m
    return f
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; l = lista(); quais = a[1].split(',') if len(a) > 1 else list(l); N.MATERIAIS = ('folha_g', 'folha_c', 'casca')
    N.exportar({k: pronta(l[k]) for k in quais}, a[0])
