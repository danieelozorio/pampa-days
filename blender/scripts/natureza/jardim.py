# Horta da avó, vasos, canteiro de enfeite e marcela, com a mesma oficina das culturas (culturas/planta.py).
# uso: python3 jardim.py -- ../../../projeto/assets/modelos/natureza/jardim.glb
# As malhas da horta saem do tamanho das antigas dividido pela escala das cópias no mapa (ESC), para o mapa não mudar.
import sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'culturas'))
import numpy as np
from planta import Pe, exportar, rumo, uni, cor, mist, CIMA
import culturas
OURO = 2.39996

def couve(v):
    """Couve de folha azulada e crespa, em roseta, com o miolo fechado."""
    p = Pe('couve', 11 + v); p.sombra_pe = .16; p.volume = .5; n = (12, 13)[v]
    p.tubo([(0, 0, -.02), (0, 0, .09)], [.028, .024], 6, '#9aa877', '#b4c08a')
    for k in range(n):
        q = (k + .5) / n; a = k * OURO + v; el = 1.3 - 1.15 * q; L = (.115 + .12 * q) * p.u(.92, 1.08); t = p.u(0, .3); b = rumo(a) * .02 + CIMA * (.1 - .06 * q); m = b + rumo(a, el) * L * .3
        p.tubo([b, m], [.011, .008], 3, '#c3cf9d', '#b2c68c', vento=(0, .2))
        p.folha(m, rumo(a, el - .15), L, 'abobora', .95, None, .4 + .3 * q, .28, mist('#3f7050', '#4e8250', t), mist('#86b277', '#a3c876', t), 1.2, (.2, .7), .04, .1, nervura=1.3)
    p.bola((0, 0, .13), .05, '#a9cf8c', .05, .25, esc=(1, 1, .9)); return p
def cenourinha(v):
    p = culturas.cenoura(3 + v, v); p.cresce(.72); return p
def tomatinho(v):
    p = culturas.tomate(4, v); p.cresce(.62); return p

def pote(p, R, H, c0='#a8532f', c1='#cf7a4c'):
    """Vaso de barro com lábio e terra."""
    p.torno((0, 0, 0), CIMA, [(0, R * .62, c0), (H * .06, R * .66, c0), (H * .72, R * .9, c1), (H * .74, R * 1.04, c1), (H * .97, R * 1.08, '#dc8d5e'), (H, R * 1.0, '#e29a6c'), (H * .9, R * .88, '#6b3a22'), (H * .88, 0, '#4a3020')], 14, 0, .12)
def vaso(v):
    """Vaso grande da varanda: folhagem de costela larga e umas flores."""
    p = Pe('vaso', 21 + v); p.sombra_pe = .1; p.volume = .5; H = .27; pote(p, .19, H); p.eixo = np.array((0, 0, H)); n = 15
    for k in range(n):
        q = (k + .5) / n; a = k * OURO; el = 1.42 - 1.05 * q; L = (.42 - .12 * q) * p.u(.9, 1.1); b = rumo(a) * .05 + CIMA * (H - .02); m = b + rumo(a, el) * L * .5
        p.tubo([b, m], [.008, .006], 3, '#5d8a42', '#86ad58', vento=(0, .3)); t = p.u(0, .4); p.folha(m, rumo(a, el - .5), L * .62, 'coracao', .8, None, .45, .15, mist('#2f6b3a', '#47803c', t), mist('#6fb04f', '#95c661', t), 1.12, (.3, .9), .3, .3, nervura=1.25)
    for k in range(4): a = k * 1.7 + .6; t = rumo(a) * .1 + CIMA * (H + .36 + .05 * (k % 2)); p.tubo([(0, 0, H), t], [.006, .005], 3, '#6f9548', vento=(0, .6)); p.flor(t, uni(rumo(a) * .5 + CIMA), .06, ('#f3ece0', '#f0a7bd')[k % 2], '#f2c230', 6, .7)
    return p
def vasinho(v):
    """Vasinho de janela: violetas e folha redonda."""
    p = Pe('vasinho', 31 + v); p.sombra_pe = .05; p.volume = .5; H = .1; pote(p, .072, H); p.eixo = np.array((0, 0, H))
    for k in range(11): q = (k + .5) / 11; a = k * OURO; p.folha(rumo(a) * .015 + CIMA * (H - .01), rumo(a, 1.1 - 1.0 * q), .06 + .03 * q, 'coracao', 1.0, None, .4, .15, '#3d7438', '#84b957', 1.1, (.1, .6), .25, .3)
    for k in range(6): a = k * OURO + 1; q = .015 + .02 * (k % 3); p.flor((math.cos(a) * q, math.sin(a) * q, H + .055 + .012 * (k % 2)), uni(rumo(a) * .5 + CIMA), .026, ('#8c62cf', '#a882e0')[k % 2], '#ffd84a', 5, .5)
    return p
def canteiro(v):
    """Canteiro de enfeite: caixa de tábua com terra e flores misturadas (1,2 x 0,5 m)."""
    p = Pe('canteiro_caixa', 41); p.sombra_pe = .3; p.volume = .5
    def tabua(x0, x1, y0, y1, z0, z1, c):
        c = cor(c)
        for n, q in (((0, -1, 0), ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))), ((0, 1, 0), ((x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1))), ((-1, 0, 0), ((x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1))), ((1, 0, 0), ((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1))), ((0, 0, 1), ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)))):
            p.soma(q, [n] * 4, [c * (.7 if z == z0 else 1.08) for _, _, z in q], [(0, 1, 2), (0, 2, 3)], 0, 0)
    for s in (-1, 1):
        for j in range(2): tabua(-.6, .6, s * .24 - .015, s * .24 + .015, .11 * j + .004, .11 * j + .108, ('#8a5d3a', '#a0714a')[(j + (s > 0)) % 2]); tabua(s * .585 - .015, s * .585 + .015, -.225, .225, .11 * j + .004, .11 * j + .108, '#8f6340')
        for t in (-1, 1): tabua(s * .6 - .03, s * .6 + .03, t * .24 - .03, t * .24 + .03, 0, .25, '#75502f')
    p.soma([(-.57, -.225, .19), (.57, -.225, .19), (.57, .225, .19), (-.57, .225, .19)], [CIMA] * 4, [cor('#4f3221')] * 4, [(0, 1, 2), (0, 2, 3)], 0)
    cs = ('#ffd23f', '#f0604f', '#fff7ea', '#b57be0', '#f59ab8')
    for k in range(24):
        x = -.5 + 1.0 * (k + .5) / 24; y = (-.14, .02, .15)[k % 3] + p.u(-.03, .03); h = p.u(.13, .27); b = np.array((x, y, .185)); a = k * OURO; t = b + rumo(a) * .03 + CIMA * h
        p.tubo([b, t], [.006, .004], 3, '#4f8238', '#8ab857', vento=(0, .7)); p.flor(t, uni(rumo(a) * .35 + CIMA), .055 * p.u(.85, 1.1), cs[(k * 3 + k // 5) % 5], '#f2b42a' if (k * 3 + k // 5) % 5 else '#a8641e', 6, .8)
        for j in range(2): p.folha(b, rumo(a + 1 + j * 2.6, .75), .13, 'oval', .7, None, .4, .12, '#3f7a35', '#86b953', 1.1, (.1, .7), .1, .4)
    return p
def marcela(v):
    """Marcela de colher: moita prateada com cachos dourados."""
    p = Pe('marcela', 51 + v); p.sombra_pe = .25; p.volume = .5
    for k in range(18): a = k * OURO; q = .11 * math.sqrt((k + .5) / 18); p.fita((math.cos(a) * q, math.sin(a) * q, 0), a, p.u(.24, .36), .034, 1.35 - .5 * k / 18, .8, 3, '#64855a', '#b3c69a', (0, .8), .1, .4, fina=True)
    for k in range(11):
        a = k * OURO + .4; q = .26 * math.sqrt((k + .5) / 11); h = p.u(.44, .66); t = np.array((math.cos(a) * q, math.sin(a) * q, h)); p.tubo([t * (.25, .25, 0), t * (.6, .6, .55), t], [.009, .008, .006], 3, '#7f9a68', '#b9c496', vento=(0, .7))
        for j in range(5): g = j * OURO; r = .06 * math.sqrt((j + .3) / 5); p.bola(t + (math.cos(g) * r, math.sin(g) * r, .015 - r * .4), .042, ('#ffd552', '#f7bd35', '#ffe486')[j % 3], .75, .3, .5)
    return p

# nome -> (função, variações, escala das cópias)
PECAS = {'couve': (couve, 2, .6), 'cenourinha': (cenourinha, 2, .59), 'tomatinho': (tomatinho, 2, .8), 'vaso': (vaso, 1, 2.25), 'vasinho': (vasinho, 1, 1.6), 'canteiro_caixa': (canteiro, 1, 1), 'marcela': (marcela, 1, 1)}
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; l = []
    for nome, (fn, n, esc) in PECAS.items():
        for v in range(n): p = fn(v).cresce(1 / esc); p.nome = f'{nome}_{v + 1}'; l.append(p)
    exportar(l, a[0], 'jardim')
