# As culturas da roça, uma malha por fase e variação (menos a erva-mate, que tem script próprio).
# uso: python3 culturas.py -- <pasta_saida> [cultura,cultura]    (o jogo usa projeto/assets/modelos/culturas/)
# Sai um .glb por cultura com malhas <cultura>_<fase>_<a|b|c>. Fases (roca.gd: fase_de):
#   0 recém-plantada, 1 broto, 2 jovem, 3 em desenvolvimento, 4 pronta, 5 colhida, 6 rebrotando.
# A forma muda de verdade a cada fase: mais folhas, ramos, flor e fruto verde antes do maduro.
import sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planta import Pe, cor, mist, uni, suave, rumo, CIMA, exportar

TERRA = '#4b2d1c'
OURO = 2.39996   # ângulo de ouro: folhas que não se tapam


def inicio(nome, f, v, sem):
    p = Pe(f'{nome}_{f}_{"abc"[v]}', sem * 100 + f * 10 + v); return p

def semente(p, c, n=5):
    """Fase 0: montinho de terra fofa, sementes à vista e a pontinha verde saindo."""
    p.montinho(.2, .06, TERRA, 7)
    for k in range(n): g = k * OURO + p.u(-.3, .3); q = p.u(.05, .13); p.bola((math.cos(g) * q, math.sin(g) * q, .055 - q * .12), .017, c, 0, .2, esc=(1.3, .8, .7))
    for s in (-1, 1): p.folha((0, 0, .05), rumo(.6 + s * 1.3, .75), .075, 'oval', .9, c0='#7fae45', c1='#b9dd72', vento=(.1, .6), flex=1)

def cotiledones(p, x, y, alto, tam, c0, c1, giro=0.0):
    p.tubo([(x, y, 0), (x, y, alto)], [.011, .008], 4, mist(c0, '#d8e6a0', .4), c0, vento=(0, .3), flex=1)
    for s in (0, 1): p.folha((x, y, alto), rumo(giro + s * math.pi, .45), tam, 'oval', .95, cai=.3, c0=c0, c1=c1, vento=(.3, .8), flex=1)

# ------------------------------------------------------------------ cenoura
def cenoura(f, v):
    p = inicio('cenoura', f, v, 1); p.sombra_pe = .22
    if f == 0: semente(p, '#a9854f', 6); return p
    n, L, alt, pares = {1: (3, .2, .9, 3), 2: (6, .34, .95, 5), 3: (9, .45, 1.0, 5), 4: (10, .5, 1.0, 5)}[f]
    if f <= 2: p.montinho(.15, .035, TERRA, 4)
    topo = 0.0; cy = 0.0
    if f >= 3:   # o ombro da cenoura sai da terra; pronta, um palmo dela aparece
        topo = .06 if f == 3 else .2; R = .062 if f == 3 else .112; o, o2, o3 = '#f08a2c', '#ff9f3d', '#d96f1e'
        per = [(-.3, .012, o3), (-.18, R * .55, o3), (-.06, R * .9, o), (topo * .3, R, o), (topo * .62, R * .98, o2), (topo * .9, R * .72, o2), (topo, R * .3, '#b9a13f')]
        p.torno((0, 0, 0), uni((p.u(-.12, .12), -.22, 1)), per, 10, .02, .35, pinta=lambda i, k: .9 if (i * 5 + k * 3) % 7 == 0 else 1.0)
        for k in range(6): g = k * 1.05 + p.u(-.2, .2); q = R + .035; p.bola((math.cos(g) * q, math.sin(g) * q, .008), p.u(.022, .036), mist(TERRA, '#7a4d30', p.u(0, .5)), 0, 0, esc=(1.2, 1, .7))
        for k in range(7): g = k * .9; p.tubo([(math.cos(g) * .015, cy + math.sin(g) * .015, topo - .02), (math.cos(g) * .035, cy + math.sin(g) * .035, topo + .08)], [.011, .008], 3, '#8fb04a', vento=(0, .1))
    cy = -.2 * topo; p.eixo = np.array((0, cy, topo + .05)); a0 = p.u(0, 6)
    for k in range(n):
        dentro = k / n; az = a0 + k * OURO; sul = max(0, -math.sin(az)) if f == 4 else 0; el = 1.36 - .72 * dentro * (1 - sul) + .2 * sul + p.u(-.1, .1); q = L * (1 - .35 * sul) * (1.0 - .22 * dentro) * p.u(.88, 1.1)
        claro = p.u(0, .35); p.composta((math.cos(az) * .012, cy + math.sin(az) * .012, topo), az, q, el, (alt + dentro * .25) * (1 - .6 * sul), pares, q * .4, 'pena', mist('#3c7f2c', '#5a9a35', claro), mist('#86c04a', '#b2dc68', claro), '#7fa642', flex=.55, larg=.95, aberto=.9)
    return p

# ------------------------------------------------------------------ milho
def espiga(p, base, az, incl, L, madura):
    e = rumo(az, incl); R = L * .165; am, am2 = ('#f3bf35', '#ffd95e') if madura else ('#a9c85c', '#c6dd7a'); N = 9
    per = [(L * (.1 + .86 * i / N), R * (.75 + .3 * math.sin(math.pi * min(1, .2 + i / N * .72))) * (1 if i < N - 1 else .72), am if i % 2 else am2) for i in range(N)] + [(L * 1.0, .0, am2)]
    p.torno(base, e, per, 10, .12, .5, pinta=lambda i, k: 1.1 if (i + k) % 2 else .8)
    for k in range(4 if madura else 5):   # palha: folhas que abraçam a espiga e abrem na ponta
        g = k * math.tau / 4 + .4; a = uni(np.cross(e, CIMA)); b = np.cross(e, a); d = a * math.cos(g) + b * math.sin(g); q = np.array(base, float); P = [q + d * R * .3, q + e * L * .3 + d * R * 1.12, q + e * L * .62 + d * R * (1.2 if madura else 1.08), q + e * L * (.86 if madura else 1.02) + d * R * (1.75 if madura else .5)]
        l = np.cross(e, d); W = (.55, 1.0, .85, .08); vs = []; ns = []; cs = []; w = []
        for i, z in enumerate(P):
            t = i / 3; c = mist('#7fae48', '#cfe08c' if madura else '#a8cc64', t); vs += [z - l * R * W[i] - d * R * .22 * W[i], z + d * R * .06, z + l * R * W[i] - d * R * .22 * W[i]]; ns += [d - l * .5, d, d + l * .5]; cs += [c * .9, c * 1.05, c * .95]; w += [.1 + .12 * t] * 3
        p.soma(vs, ns, cs, [x for i in range(3) for j in (0, 1) for x in ((i * 3 + j, i * 3 + j + 1, i * 3 + j + 4), (i * 3 + j, i * 3 + j + 4, i * 3 + j + 3))], w, .15)
    for k in range(5): p.fita(np.array(base) + e * L * .96, az + p.u(-1.4, 1.4), L * p.u(.28, .42), .014, incl, 1.9, 2, '#d79a4a' if madura else '#e6cf8a', '#8a4b28' if madura else '#f0e2a8', (.15, .6), .2, 1, fina=True)

def pe_milho(p, x, y, f, H, az0, colhido=False):
    B = np.array((x, y, 0.0)); inc = np.array((p.u(-.05, .05), p.u(-.05, .05), 0)); eixo = lambda z: B + inc * (z / max(H, .01)) * H + (0, 0, z); r = .026 * (H / 1.3) ** .5 + .004; p.eixo = B + (0, 0, H * .35)
    ve0, ve1 = ('#4f8a35', '#9bcb55') if f < 4 else ('#437f30', '#93bf4b')
    if colhido: ve0, ve1 = '#5b7d33', '#a5b356'
    if f >= 2:
        nz = 6; p.tubo([eixo(H * i / nz) for i in range(nz + 1)], [r * (1.25 - .75 * i / nz) for i in range(nz + 1)], 6, '#8fae58', '#a9cc68', vento=(0, .5), brilho=.2)
        for k in range(5): g = k * 1.257; p.tubo([B + (0, 0, .07), B + (math.cos(g) * .06, math.sin(g) * .06, -.02)], [.009, .007], 3, '#8a7a48')   # raízes de escora
    n = {1: 3, 2: 5, 3: 8, 4: 9, 5: 7, 6: 8}[f]
    for k in range(n):
        t = (k + .4) / n; az = az0 + k * math.pi + p.u(-.35, .35); z = H * (.08 + .74 * t) if f >= 2 else .01 + .02 * k; L = {1: .24, 2: .42, 3: .6, 4: .68, 5: .58, 6: .55}[f] * (.62 + .6 * math.sin(math.pi * min(1, .22 + t * .7))) * p.u(.92, 1.08)
        p.fita(eixo(z), az, L, L * (.185 if f > 1 else .2), 1.12 + .2 * t, 1.75 - .35 * t + (.4 if colhido and k < 2 else 0), 6 if f > 1 else 4, mist(ve0, '#2f6a28', .3 * (1 - t)), ve1 if not (colhido and k < 2) else '#cdb964', (.05 + .4 * t, .75 + .25 * t), .2, .1, .3, torce=p.u(-.3, .3), nervura=1.22)
    if f in (3, 4, 5, 6):   # pendão
        T = eixo(H); m = f == 3
        c0, c1 = ('#a8b85a', '#d5d98a') if m else ('#c9a24e', '#ecd48c')
        for k in range(8): p.fita(T - (0, 0, .02), k * OURO, (.12 if m else .19) * p.u(.85, 1.15), .024, 1.5 if k == 0 else 1.2, .3 if k == 0 else 1.1, 3, c0, c1, (.55, 1), .05, .4, fina=True, perfil=lambda t: .55 + .45 * math.sin(t * 9) ** 2 if t < .95 else .1)
    return eixo

def milho(f, v):
    p = inicio('milho', f, v, 2); p.volume = .4; p.sombra_pe = .45
    if f == 0: semente(p, '#f0c040', 6); return p
    H = {1: .1, 2: .5, 3: 1.05, 4: 1.34, 5: 1.26, 6: 1.3}[f]
    if f <= 2: p.montinho(.17, .035, TERRA, 4)
    lug = ((-.2, .04), (.2, -.05)); giro = (.35, 1.0, -.4)[v]
    for k, (x, y) in enumerate(lug):
        h = H * p.u(.93, 1.06); az = giro + k * 1.3; e = pe_milho(p, x, y, f, h, az, f == 5)
        if f in (4, 5, 6, 3):
            for j, z in enumerate((.5, .66) if f == 4 else (.56,)):
                a = (0 if (j + k) % 2 else math.pi) - .45 * (1 if (j + k) % 2 else -1) + p.u(-.25, .25)
                if f == 4: espiga(p, e(h * z), a, .95, .37 - .04 * j, True)
                elif f == 3 or f == 6: espiga(p, e(h * z), a, 1.15, .21 if f == 3 else .25, False)
                else: p.tubo([e(h * z), e(h * z) + rumo(a, .9) * .05], [.016, .013], 5, '#a9bd62', '#e2dca0', tampa=True); p.fita(e(h * z), a, .16, .05, .5, 1.6, 3, '#c9b56a', '#e6d69a', (.1, .5))   # palha seca de onde saiu a espiga
    return p

# ------------------------------------------------------------------ trigo
def trigo(f, v):
    p = inicio('trigo', f, v, 3); p.volume = .25; p.sombra_pe = .32
    if f == 0: semente(p, '#d8b060', 8); return p
    n, H = {1: (12, .15), 2: (20, .32), 3: (33, .57), 4: (39, .68)}[f]
    c0, c1 = {1: ('#5f9d3a', '#a5d862'), 2: ('#4d8c36', '#93c955'), 3: ('#5d8f3a', '#a9c65a'), 4: ('#b98d3c', '#e5bf5c')}[f]
    lin = 3
    for k in range(n):   # três fileiras cheias por quadrado, para o campo emendar
        y = ((k % lin) - 1) * .32 + p.u(-.07, .07); x = -.46 + .92 * (k // lin + .5) / math.ceil(n / lin) + p.u(-.05, .05); az = p.u(0, 6.28); h = H * p.u(.86, 1.12); inc = p.u(.02, .13); d = rumo(az); p.eixo = np.array((x, y, 0))
        if f <= 2:
            for j in range(2 if f == 1 else 3): p.fita((x, y, 0), az + j * 2.2, h * p.u(.8, 1.15), .026 if f == 1 else .03, 1.38 - .12 * j, .75 + .25 * j, 3, c0, c1, (0, 1), .1, .6, fina=True)
            continue
        T = np.array((x, y, 0)) + d * h * inc + (0, 0, h); tom = p.u(-.25, .25); a = c0 if tom < 0 else c1; k0 = mist(c0, a, abs(tom)); k1 = mist(c1, '#f8e6a4' if f == 4 else '#c4da74', max(0, tom))
        l = rumo(az + 1.57); q = .011; B = np.array((x, y, 0.0)); M = B * .5 + T * .5 - d * h * inc * .3
        p.soma([B - l * q, B + l * q, M - l * q, M + l * q, T - l * q * .8, T + l * q * .8], [CIMA + d * .3] * 6, [k0 * .5] * 2 + [k0 * .9] * 2 + [k1] * 2, [(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4)], [0, 0, .4, .4, .85, .85], .1, .35)
        for j in range(2): p.fita(B + (T - B) * (.02 if j else p.u(.25, .5)), p.u(0, 6.28), h * (.75 if j else .5), .036 if j else .03, 1.25 if j else .95, 1.7, 3, k0 * (.72 if j else 1), k1 * (.85 if j else 1), (.2, .7), .08, .5, fina=True)
        # espiga: grãos em zigue-zague, arista na ponta
        L = (.21 if f == 4 else .15) * p.u(.9, 1.12); e = uni(d * (.45 if f == 4 else .15) + CIMA); g0, g1 = ('#dcab45', '#fbe59c') if f == 4 else ('#86ab46', '#bfd675'); R = .034 if f == 4 else .021
        p.torno(T, e, [(0, R * .4, g0), (L * .2, R * 1.1, g1), (L * .4, R * .85, g0), (L * .6, R * 1.05, g1), (L * .8, R * .7, g0), (L, 0, g1)], 4, .9, .15, .35, pinta=lambda i, k: 1.1 if (i + k) % 2 else .88)
        for j in range(4):
            t = .35 + .2 * j; b = T + e * L * t; g = j * 1.6; r_ = uni(np.cross(e, rumo(g, .3))); w = np.cross(e, r_) * .005; pt = b + uni(e * 1.0 + r_ * .38) * L * .75; p.soma([b - w, b + w, pt], [CIMA] * 3, [cor(g0), cor(g0), cor(g1) * 1.05], [(0, 1, 2)], [.9, .9, 1], .1, .6)
    return p

# ------------------------------------------------------------------ tomate
def tomatinho(p, c, r, tom):
    t1 = {'verde': ('#6f9e3c', '#9cc653'), 'laranja': ('#dd7a2a', '#f3a73f'), 'verm': ('#c22d1f', '#e8492f')}[tom]
    per = [(-r * .82, 0, t1[0]), (-r * .62, r * .62, t1[0]), (-r * .08, r * 1.02, t1[0]), (r * .5, r * .82, t1[1]), (r * .78, r * .34, t1[1]), (r * .66, 0, t1[0])]
    p.torno(c, (p.u(-.15, .15), p.u(-.15, .15), 1), per, 10, .3, .85, gomos=5, fundo=.045); p.sepalas(np.array(c) + (0, 0, r * .72), CIMA, r * .85)

def tomate(f, v):
    p = inicio('tomate', f, v, 4); p.volume = .6; p.sombra_pe = .4
    if f == 0: semente(p, '#e8d9a0', 6); return p
    if f == 1:
        p.montinho(.15, .035, TERRA, 4); cotiledones(p, 0, 0, .09, .09, '#4d8a3c', '#86bb55'); p.tubo([(0, 0, .08), (0, 0, .15)], [.009, .006], 4, '#6f9a45', vento=(.1, .4), flex=.8)
        for k in range(3): p.composta((0, 0, .13), k * 2.1 + v, .15, .9, 1.1, 2, .075, 'tomate', '#3f7f3a', '#8abf58', flex=.9)
        return p
    H = {2: .42, 3: .82, 4: .95, 5: .88, 6: .92}[f]; colhido = f == 5
    c0, c1 = ('#336f35', '#79ac4d') if not colhido else ('#46703a', '#8d9f4e')
    ex, ey = .1, .07; EH = {2: .62}.get(f, 1.12)
    p.tubo([(ex, ey, -.06), (ex + .012, ey, EH * .5), (ex - .006, ey + .01, EH)], [.026, .024, .022], 6, '#7a5330', '#a97a4a', tampa=True, nos=.08)
    P = [np.array((0, 0, 0.)), np.array((.03, -.01, H * .25)), np.array((.02, .03, H * .5)), np.array((.07, .02, H * .75)), np.array((.05, .05, H))]
    p.tubo(P, [.02, .018, .015, .012, .008], 5, '#6b8a42', '#86ad52', vento=(0, .25))
    for t in ((.55,) if f == 2 else (.3, .56, .82)):   # amarrilho de palha, com as pontas soltas
        z = EH * t; p.torno((ex - .012, ey - .008, z), CIMA, [(-.016, .036, '#d9c48a'), (0, .043, '#efe0ae'), (.016, .036, '#d9c48a')], 7, 0, .1)
        for s in (-1, 1): p.fita((ex - .05, ey - .03, z), -2.4 + s * .5, .07, .012, .2, 1.4, 2, '#e3d29a', '#efe0ae', (.1, .5), 0, .8, fina=True)
    p.eixo = np.array((.03, .02, H * .45)); n = {2: 7, 3: 12, 4: 13, 5: 9, 6: 12}[f]
    for k in range(n):
        t = (k + .6) / n; az = k * OURO + v * .7; z = H * (.12 + .86 * t); i = min(3, int(z / H * 4)); q = z / H * 4 - i; b = P[i] * (1 - q) + P[i + 1] * q; L = (.3 if f > 2 else .24) * (1.12 - .5 * t) * p.u(.9, 1.1); novo = max(0, t - .6)
        p.composta(b, az, L, .75 + .35 * t, 1.35, 3 if t < .8 else 2, L * .5, 'tomate', mist(c0, '#5d9a3f', novo), mist(c1, '#a6d264', novo), '#6b9143', (.15 + .3 * t, .7 + .3 * t), .35, larg=1.15, brilho=.15)
    def cacho(az, z, cores, r):
        d = rumo(az); b = np.array((.03, .02, z)); q = b + d * .15 + (0, 0, .0); p.tubo([b, b + d * .1 + (0, 0, .03), q + d * .03, q + d * .05 - (0, 0, .1)], [.008, .008, .007, .005], 3, '#6f9143', vento=(.1, .3))
        for i, c in enumerate(cores): l = rumo(az + 1.57) * (.055 if i % 2 else -.055); tomatinho(p, q + d * (.06 + .02 * (i % 2)) + l * (1 if i else .3) + (0, 0, -.03 - .075 * i), r * 1.25 * p.u(.92, 1.08), c)
    lug = [(-1.9, .34), (.15, .5), (2.2, .62), (-.9, .74)]
    if f == 4: M = (('verm', 'verm', 'laranja'), ('verm', 'verm', 'verm'), ('verm', 'laranja', 'verde'), ('verm', 'verm')); [cacho(a + v * .5, z, M[(i + v) % 4], .064) for i, (a, z) in enumerate(lug)]
    if f == 3: [cacho(a + v * .5, z, ('verde', 'verde', 'verde')[:2 + i % 2], .045) for i, (a, z) in enumerate(lug[:3])]
    if f == 6: cacho(.2 + v, .48, ('verde', 'laranja'), .05); cacho(2.4 + v, .6, ('verde', 'verde'), .045)
    if f == 5:   # cabinhos vazios dos cachos colhidos
        for a, z in lug: d = rumo(a + v * .5); b = np.array((.03, .02, z)); p.tubo([b, b + d * .13 + (0, 0, .02), b + d * .2 - (0, 0, .05)], [.008, .007, .005], 3, '#93954a', vento=(.1, .4))
    if f in (3, 4, 6):
        for k in range(6 if f != 4 else 4): a = k * 1.9 + v; q = np.array((.03, .02, H * (.5 + .09 * k))) + rumo(a) * p.u(.15, .2); p.flor(q, rumo(a, .5), .034, '#ffd83a', '#e8a91c')
    return p

# ------------------------------------------------------------------ morango
def moranguinho(p, c, az, r, tom):
    a, b = {'verde': ('#c9d68a', '#e4e8b4'), 'rosa': ('#ea8f6a', '#f3cba0'), 'verm': ('#c81f27', '#ee3b35')}[tom]; e = uni(rumo(az) * .75 + np.array((0, 0, -.55))); L = r * 2.15; c = np.array(c, float)
    per = [(0, r * .3, b), (L * .1, r * .88, b), (L * .3, r * 1.02, a), (L * .56, r * .78, a), (L * .82, r * .38, a), (L, 0, a)]
    p.torno(c, e, per, 9, .1, .8); ax = uni(np.cross(e, CIMA)); ay = np.cross(e, ax)
    for i, (h, q) in enumerate(((.24, 1.0), (.46, .9), (.68, .63))):   # sementinhas claras
        for k in range(6 - i): g = (k + i * .5) * math.tau / (6 - i); o = ax * math.cos(g) + ay * math.sin(g); s = c + e * L * h + o * r * (q + .05); t = r * .1; l = np.cross(e, o); p.soma([s - e * t * 1.3, s + l * t, s + e * t * 1.3, s - l * t], [o] * 4, [cor('#ffe08a')] * 4, [(0, 1, 2), (0, 2, 3)], .1, .5)
    p.sepalas(c + e * L * .02, -e, r * 1.15, '#4f9034', '#93c955', 6, .1, abre=1.0)

def morango(f, v):
    p = inicio('morango', f, v, 5); p.volume = .5; p.sombra_pe = .16
    if f == 0: semente(p, '#d9b56a', 6); return p
    n, L, T = {1: (3, .1, .085), 2: (6, .17, .125), 3: (11, .22, .145), 4: (13, .24, .14), 5: (8, .2, .13), 6: (12, .22, .135)}[f]; c0, c1 = ('#285f2b', '#6fae42') if f != 5 else ('#476f35', '#8c9f4c')
    if f == 1: p.montinho(.15, .035, TERRA, 4)
    if f >= 2:   # palha em volta, para o fruto não encostar na terra
        for k in range(16 if f == 2 else 24): g = k * OURO; q = p.u(.1, .34); p.fita((math.cos(g) * q, math.sin(g) * q, .012), g + p.u(-1.4, 1.4), p.u(.12, .2), .016, .18, .4, 2, '#c39c4c', '#ecd08a', (0, 0), .05, 0, fina=True)
    p.tubo([(0, 0, 0), (0, 0, .045)], [.035, .028], 6, '#7d5a3a', '#8a8a48')
    for k in range(n):
        az = k * OURO + v; q = (k + .5) / n; el = 1.35 - .85 * q; b = np.array((0, 0, .035)); q1 = L * (.75 + .4 * q); m = b + rumo(az, el) * q1 * .6; t = m + rumo(az, el - .5) * q1 * .45; p.tubo([b, m, t], [.008, .007, .006], 3, '#8f7a48', '#9cbf58', vento=(0, .5), flex=.5)
        claro = p.u(0, .3)
        for s in (-1, 0, 1): p.folha(t, rumo(az + s * 1.2, .5 - .75 * q - .1 * abs(s) + p.u(-.12, .12)), T * (1.05 if s == 0 else .95) * p.u(.92, 1.08), 'foliolo', 1.2, None, .3, .2, mist(c0, c1, claro * .5), mist(c1, '#a3d060', claro), borda=1.18, vento=(.5, .9), flex=.5, brilho=.25, nervura=.86)
    a0 = v * 1.1
    if f == 4:
        for k in range(7): g = a0 + k * math.tau / 7; q = p.u(.28, .36); c = np.array((math.cos(g) * q, math.sin(g) * q, .15 + .02 * (k % 2))); p.tubo([(0, 0, .05), c * (.6, .6, 1) + (0, 0, .06), c], [.006, .006, .005], 3, '#8ab04e', vento=(0, .1)); moranguinho(p, c, g, .082 * p.u(.92, 1.08), 'verm' if k != 3 else 'rosa')
    if f in (3, 6):
        for k in range(4): g = a0 + k * 1.57 + .5; c = np.array((math.cos(g) * .25, math.sin(g) * .25, .1)); p.tubo([(0, 0, .05), c * (.6, .6, 1) + (0, 0, .05), c], [.006, .006, .005], 3, '#8ab04e', vento=(0, .1)); moranguinho(p, c, g, .042, 'verde' if k % 2 or f == 3 else 'rosa')
    if f in (3, 4, 6, 5):
        for k in range({3: 5, 4: 2, 6: 5, 5: 0}[f]): g = a0 + k * 1.35 + 1.0; c = np.array((math.cos(g) * .2, math.sin(g) * .2, p.u(.2, .25))); p.tubo([(0, 0, .05), c], [.006, .005], 3, '#8ab04e', vento=(0, .5), flex=.6); p.flor(c, uni(rumo(g) * .5 + CIMA), .042, '#fffaf0', '#f2c230', vento=.55)
    return p

# ------------------------------------------------------------------ abóbora
def moranga(p, c, r, madura, giro):
    c = np.array(c, float); a, b = ('#e07a1c', '#f89b35') if madura else ('#6d9440', '#a5bf5c'); h = r * .78
    per = [(0, r * .3, a), (h * .12, r * .74, a), (h * .42, r * 1.0, a), (h * .78, r * 1.0, b), (h * 1.2, r * .78, b), (h * 1.44, r * .44, b), (h * 1.4, r * .16, a), (h * 1.32, 0, a)]
    p.torno(c - (0, 0, .02), (math.cos(giro) * .1, math.sin(giro) * .1, 1), per, 27, 0, .55, gomos=9, fundo=.13)
    t = c + (0, 0, h * 1.3); d = rumo(giro); p.tubo([t, t + (0, 0, r * .22) + d * r * .04, t + (0, 0, r * .4) + d * r * .2, t + (0, 0, r * .46) + d * r * .42], [r * .15, r * .1, r * .085, r * .1], 6, '#6f7d3a', '#9da353', nos=.1, tampa=True)

def gavinha(p, b, az, L):
    P = [np.array(b, float)]
    for i in range(1, 11): t = i / 10; g = t * 11; q = L * .16 * (1 - .4 * t); P.append(np.array(b) + rumo(az) * L * t + np.array((math.cos(g) * q - q, math.sin(g) * q, .06 + .07 * t + .5 * q * math.cos(g))))
    p.tubo(P, [.005] * 11, 3, '#9cc65a', '#c5e07c', vento=(.1, .8), flex=.8)

def abobora(f, v):
    p = inicio('abobora', f, v, 6); p.volume = .4; p.sombra_pe = .2
    if f == 0: semente(p, '#efe3bf', 4); return p
    c0, c1 = ('#285c2b', '#649a40') if f != 5 else ('#44642f', '#8c984a')
    if f == 1: p.montinho(.17, .035, TERRA, 4); cotiledones(p, 0, 0, .07, .12, '#5b9a3c', '#a4d062', v); p.folha((0, 0, .08), rumo(v + 1.5, .9), .13, 'abobora', 1, c0='#4b8a36', c1='#96c754', vento=(.2, .8), flex=.8); return p
    ramas = {2: 2, 3: 3, 4: 4, 5: 4, 6: 4}[f]; R = {2: .3, 3: .46, 4: .56, 5: .54, 6: .56}[f]; giro = v * .9 + .3; fruta = -1.57 + (v - 1) * .55
    for k in range(ramas):   # ramas que serpenteiam rentes ao chão e param dentro do quadrado vizinho
        az = giro + k * math.tau / ramas; P = []; n = 7
        for i in range(n): t = i / (n - 1); a = az + .55 * math.sin(t * 3.4 + k); P.append((math.cos(a) * R * t, math.sin(a) * R * t, .035 + .05 * abs(math.sin(t * 6))))
        p.tubo(P, [.02 - .011 * i / (n - 1) for i in range(n)], 5, '#6f9a41', '#96c257', vento=(0, .12))
        for i in ((2, 4, 6) if f > 2 else (3, 6)):
            b = np.array(P[i]); a = az + (1.3 if i % 4 else -1.3) + p.u(-.3, .3); al = {2: .13, 3: .17, 4: .16, 5: .13, 6: .17}[f] * p.u(.85, 1.2) * (1 - .06 * i); T = b + rumo(a) * al * .5 + (0, 0, al); p.tubo([b, b + rumo(a) * al * .15 + (0, 0, al * .6), T], [.012, .011, .009], 4, '#86ae4c', vento=(0, .35)); s = {2: .22, 3: .31, 4: .33, 5: .27, 6: .31}[f] * (1.05 - .07 * i) * p.u(.9, 1.1)
            p.folha(T - rumo(a) * s * .12, rumo(a, .2), s, 'abobora', 1.0, None, .3, .13, mist(c0, c1, p.u(0, .25)), mist(c1, '#a4cc5c', p.u(0, .5) + i * .05), 1.1, (.35, .8), .1, .15, nervura=1.5)
        if f >= 3 and k % 2 == 0: gavinha(p, P[5], az + .9, .17)
    m = {2: 3, 3: 5, 4: 5, 5: 4, 6: 5}[f]
    for k in range(m):   # folhas grandes do meio, abertas em roda, sem tapar a fruta
        a = fruta + math.pi + (k - (m - 1) / 2) * .95; al = {2: .18, 3: .3, 4: .34, 5: .24, 6: .3}[f] * p.u(.85, 1.12); T = rumo(a) * al * .55 + np.array((0, 0, al)); p.tubo([(0, 0, .03), rumo(a) * al * .2 + np.array((0, 0, al * .6)), T], [.015, .013, .011], 5, '#86ae4c', vento=(0, .4)); s = {2: .28, 3: .37, 4: .4, 5: .3, 6: .36}[f] * p.u(.92, 1.08)
        p.folha(T - rumo(a) * s * .12, rumo(a, .28), s, 'abobora', 1.0, None, .32, .13, mist(c0, c1, p.u(0, .2)), mist(c1, '#9bc757', p.u(0, .4)), 1.1, (.4, .85), .1, .1, nervura=1.5)
    d = rumo(fruta)
    if f == 4: moranga(p, d * .2, .285, True, fruta + 2.2)
    if f == 3: moranga(p, d * .2, .085, False, fruta)
    if f == 6: moranga(p, d * .2, .12, False, fruta)
    if f == 5: p.tubo([d * .1 + (0, 0, .05), d * .17 + (0, 0, .06)], [.02, .017], 6, '#8d9a4c', '#dcd59c', tampa=True)
    for k in range({3: 3, 4: 1, 6: 3}.get(f, 0)):   # flor de campânula
        a = fruta + (1.3, -1.2, 2.6)[k]; q = d * 0 + rumo(a) * .33 + np.array((0, 0, .17)); p.tubo([(q[0] * .8, q[1] * .8, .04), q], [.009, .008], 3, '#86ae4c', vento=(0, .3)); p.flor(q, uni(rumo(a) * .5 + CIMA), .085, '#ffc02a', '#e58a14', 5, .4, .5, .5)
    return p

# ------------------------------------------------------------------ batata-doce
def batata_doce(f, v):
    p = inicio('batata_doce', f, v, 7); p.volume = .45; p.sombra_pe = .14; roxo, roxo2 = '#6d3560', '#9a5a80'
    if f == 0:   # muda de rama: um pedaço de caule com duas folhinhas
        p.montinho(.2, .06, TERRA, 7); p.tubo([(-.06, 0, .03), (0, 0, .08), (.05, 0, .13)], [.012, .011, .008], 5, roxo, roxo2, vento=(0, .3), flex=.8)
        for s in (-1, 1): p.folha((.05, 0, .12), rumo(s * .8, .5), .09, 'coracao', .95, c0='#6a8a4a', c1='#a3cf66', vento=(.2, .7), flex=1)
        return p
    ramas, R, nf, S = {1: (2, .2, 3, .1), 2: (4, .36, 4, .13), 3: (6, .5, 5, .155), 4: (6, .56, 6, .16)}[f]
    if f <= 2: p.montinho(.17, .04, TERRA, 4)
    if f == 4:   # terra rachada com as batatas aparecendo
        p.montinho(.26, .07, TERRA, 8)
        for k in range(4): g = -1.57 + (k - 1.5) * .75 + p.u(-.15, .15); d = rumo(g); c = d * .27 + np.array((0, 0, .035)); L = .29 * p.u(.85, 1.1); r = .078 * p.u(.9, 1.15); a, b = '#9c3f63', '#c96a86'; p.torno(c - rumo(g + .5, .28) * L * .5, rumo(g + .5, .28), [(0, .006, a), (L * .16, r * .62, a), (L * .42, r, b), (L * .68, r * .9, b), (L * .88, r * .5, a), (L, .008, a)], 8, 0, .3, curva=.02, pinta=lambda i, k: .86 if (i * 3 + k * 5) % 7 == 0 else 1.0)
    for k in range(ramas):
        az = v * .8 + k * math.tau / ramas + p.u(-.15, .15); q0 = R * p.u(.88, 1.06); P = [(math.cos(az + .5 * math.sin(t * 4 + k)) * q0 * t, math.sin(az + .5 * math.sin(t * 4 + k)) * q0 * t, .03 + .045 * abs(math.sin(t * 7 + k))) for t in np.linspace(0, 1, 7)]
        p.tubo(P, [.013 - .006 * i / 6 for i in range(7)], 4, roxo, roxo2, vento=(0, .15))
        for i in range(nf):
            t = (i + .8) / nf; j = min(6, int(t * 6)); b = np.array(P[j]); a = az + (1.15 if (i + k) % 2 else -1.15) * (1 - .4 * t) + p.u(-.3, .3); al = .09 * p.u(.8, 1.5) * (S / .15) * (1.25 if t < .5 else 1); T = b + rumo(a) * al * .5 + (0, 0, al); p.tubo([b, T], [.006, .005], 3, roxo2, '#8a7a5a', vento=(0, .4), flex=.4); novo = max(0, t - .55) * 1.6; s = S * p.u(.85, 1.15) * (1.08 - .2 * t)
            p.folha(T - rumo(a) * s * .1, rumo(a, .22), s, 'coracao', .95, None, .3, .13, mist(mist('#35702f', roxo, .12), '#6f8f40', novo), mist('#7db04a', '#b0d46a', novo), 1.06, (.4, .9), .22, .35, nervura=.8)
    n = {1: 3, 2: 6, 3: 11, 4: 9}[f]
    for k in range(n):
        a = k * OURO + v; a = a if f < 4 else (a % math.tau) * .72 - .45; q = (.05 + .17 * math.sqrt(k / n)) * (R / .55) + (.05 if f == 4 else 0); al = {1: .1, 2: .14, 3: .2, 4: .22}[f] * p.u(.8, 1.1); T = rumo(a) * q + np.array((0, 0, al)); p.tubo([rumo(a) * q * .3 + (0, 0, .02), T], [.007, .005], 3, roxo2, '#8a7a5a', vento=(0, .45), flex=.4); s = S * p.u(.95, 1.2)
        p.folha(T - rumo(a) * s * .1, rumo(a, .3), s, 'coracao', .95, None, .3, .13, '#35702f', mist('#74a846', '#93c456', p.u(0, 1)), 1.06, (.45, .9), .22, .35, nervura=.8)
    if f == 3:
        for k in range(2): a = v + 1 + k * 2.6; q = rumo(a) * .3 + np.array((0, 0, .16)); p.tubo([q * (1, 1, .2), q], [.006, .005], 3, roxo2, vento=(0, .4)); p.flor(q, uni(rumo(a) * .5 + CIMA), .05, '#e6c3e0', '#9a4a86', 5, .5, .6, .4)
    return p

# ------------------------------------------------------------------ uva (parreira de leste a oeste: x)
FIO = (.62, 1.0)
def poste(p, x):
    p.tubo([(x, 0, -.08), (x + .008, .004, .5), (x, 0, 1.14)], [.047, .043, .04], 7, '#6e4c30', '#94704a', tampa=True, nos=.07)
    for z in FIO: p.torno((x, 0, z), CIMA, [(-.012, .047, '#8d8f8c'), (0, .052, '#b7b9b4'), (.012, .047, '#8d8f8c')], 7, 0, .7)
def uva(f, v):
    p = inicio('uva', f, v, 8); p.volume = .5; p.sombra_pe = .35
    poste(p, -.5)
    for z in FIO: p.tubo([(-.5, 0, z), (0, 0, z - .012), (.5, 0, z)], [.0065] * 3, 3, '#9fa19c', brilho=.8)
    if f == 0:
        p.montinho(.2, .06, TERRA, 7); p.tubo([(0, 0, 0), (.01, 0, .1), (0, .01, .19)], [.018, .016, .013], 6, '#6b4a32', '#8a6a48', tampa=True, nos=.1); p.folha((0, .01, .17), rumo(.6, .8), .07, 'videira', 1, c0='#7fae45', c1='#c2e07a', vento=(.2, .7), flex=1); return p
    T = lambda k: [(0, 0, -.02), (.025, .02, .16), (-.02, .012, .33), (.02, -.012, .5), (.0, 0, k)]
    alt = {1: .34, 2: .62}.get(f, 1.0); g = {1: .5, 2: .7}.get(f, 1)
    p.tubo(T(alt), [.046 * g, .034 * g, .031 * g, .028 * g, .022 * g], 7, '#5f4330', '#80604a', nos=.14, vento=(0, .03))
    c0, c1 = ('#3c7430', '#8fbe4c') if f != 5 else ('#5c7434', '#b0a04a'); fio = {1: 0, 2: 1}.get(f, 2)
    for z in FIO[:fio]:   # cordões: braços da videira amarrados no arame
        for s in (-1, 1): L = .32 if f == 2 else .5; p.tubo([(0, 0, z - .06), (s * L * .4, .012, z + .012), (s * L * .75, -.012, z + .004), (s * L, 0, z)], [.02, .017, .014, .011], 5, '#6b4c36', '#8a6a4a', nos=.12)
    p.eixo = np.array((0, 0, .75)); n = {1: 5, 2: 12, 3: 26, 4: 27, 5: 14, 6: 24}[f]
    for k in range(n):
        q = (k + .5) / n
        if f == 1: x = p.u(-.05, .05); z = .16 + .18 * q
        else: x = -.46 + .92 * ((k * .618 + v * .21) % 1) if fio == 2 else p.u(-.32, .32); z = (FIO[k % fio] + (p.u(.0, .18) if fio == 1 or k % 2 else p.u(-.13, .13)))
        s = 1 if (k // max(1, fio)) % 2 else -1; tam = {1: .13, 2: .17}.get(f, .215) * p.u(.82, 1.12) * (.85 if f == 5 else 1); a = s * 1.57 + p.u(-.7, .7); b = np.array((x, s * .03, z)); t = b + rumo(a, .35) * tam * .4; novo = p.u(0, .45) if z > .95 else p.u(0, .15)
        p.tubo([b, t], [.007, .005], 3, '#8a7a48', '#9cb558', vento=(.05, .4), flex=.3); p.folha(t, rumo(a, .05), tam, 'videira', 1.02, uni(rumo(a) * .5 + CIMA), .45, .12, mist(c0, c1, novo * .6), mist(c1, '#c5e070', novo), 1.1, (.4, .95), .2, .3, nervura=1.18)
    if f >= 3 and f != 5: [gavinha(p, (x, s * .03, 1.03), s * 1.57 + .4, .13) for x, s in ((-.3 + v * .1, 1), (.22, -1))]
    def cacho(x, y, z, e, tons):
        p.tubo([(x, y * .3, z + .07), (x, y, z)], [.008, .007], 3, '#8a7a48', vento=(0, .1)); cam = ((4, .052), (4, .058), (3, .042), (2, .022), (1, 0))
        for i, (m, q) in enumerate(cam):
            for j in range(m): g = j * math.tau / m + i * .8; p.bola((x + math.cos(g) * q * e, y + math.sin(g) * q * e, z - .012 - i * .043 * e), .035 * e * p.u(.92, 1.08), tons[int(p.u(0, len(tons) - .01))], .12, .75, luz=.42)
    lug = ((-.33, 1, .9), (-.06, 1, .82), (.24, 1, .9), (.38, -1, .84), (-.2, -1, .86)); mad = ('#5a2a6a', '#6f3a86', '#4a2560', '#84508f')
    if f == 4: [cacho(x, s * .13, z - .02, 1.12, mad) for x, s, z in lug]
    if f == 3: [cacho(x, s * .11, z, .72, ('#8fb84e', '#a7cb62')) for x, s, z in lug[:4]]
    if f == 6: [cacho(x, s * .11, z, .78, ('#8fb84e', '#a7cb62', '#8a5a86') if i % 2 else ('#9cc25a', '#b4d470')) for i, (x, s, z) in enumerate(lug[:4])]
    if f == 5: [p.tubo([(x, s * .03, z + .07), (x, s * .1, z)], [.008, .006], 3, '#9a8a50', '#c9b87a', vento=(0, .2)) for x, s, z in lug]
    return p
def uva_fim(v):
    """Poste da ponta leste da fileira: roca.gd põe quando não há parreira vizinha."""
    p = Pe('uva_fim', 899); p.sombra_pe = .35; poste(p, .5); return p

def detalhes():
    """Miudezas soltas da lavoura: torrão, folha seca e palha (roca.gd espalha)."""
    t = Pe('terra_torrao', 901)
    for k in range(4): g = k * 1.9; t.bola((math.cos(g) * .055, math.sin(g) * .05, .012), t.u(.022, .042), mist(TERRA, '#7d5034', t.u(.1, .7)), 0, 0, esc=(1.2, 1, .75), luz=.35)
    f = Pe('terra_folha', 902)
    for k, c in enumerate(('#b5702e', '#c9963c', '#94552b')): g = k * 2.2; f.folha((math.cos(g) * .07, math.sin(g) * .06, .022), rumo(g + 1, .1), .1, 'oval', .8, None, .35, .3, mist(c, '#6b3f20', .4), c, vento=(0, .12), flex=.3)
    p = Pe('terra_palha', 903)
    for k in range(7): g = k * OURO; p.fita((math.cos(g) * .05, math.sin(g) * .05, .014), g * 1.7, p.u(.09, .16), .012, .12, .2, 2, '#b8954e', '#e2c880', (0, 0), .05, 0, fina=True)
    return [t, f, p]

FASES = {'cenoura': 5, 'milho': 7, 'trigo': 5, 'tomate': 7, 'morango': 7, 'abobora': 7, 'batata_doce': 5, 'uva': 7, 'terra': 0}
# tamanho final: miúdas maiores que na vida, para lerem bem na câmera do jogo
TAM = {'cenoura': 1.3, 'tomate': 1.25, 'morango': 1.27, 'batata_doce': 1.16, 'abobora': 1.1, 'milho': 1.08}
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; quais = a[1].split(',') if len(a) > 1 else list(FASES)
    for c in quais:
        l = detalhes() if c == 'terra' else [globals()[c](f, v).cresce(TAM.get(c, 1)).assenta() for f in range(FASES[c]) for v in range(1 if f == 0 else 3)]
        if c == 'uva': l.append(uva_fim(0))
        exportar(l, os.path.join(a[0], c + '.glb'))
