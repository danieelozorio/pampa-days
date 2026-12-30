# Vegetação rasteira do Pampa: capins, trevos, flores do campo, samambaias, gravatá, plantas do banhado, cogumelos
# e capim-dos-pampas, cada família com variações. Usa a oficina de plantas das culturas (culturas/planta.py).
# uso: python3 rasteira.py -- ../../../projeto/assets/modelos/natureza/rasteira.glb
#
# O capim_vento.gdshader lê a malha assim:
#   alfa da cor = altura na planta (0 no pé, 1 na ponta): é quanto o vento e o pisão mexem;
#   UV.x = cor própria: 0 = capim, que pega a cor do chão de onde nasce (a cor do vértice só clareia ou escurece,
#          com #808080 neutro); 1 = a cor do vértice vale inteira (flor, pluma, cogumelo, folha larga);
#   UV.y = flexibilidade; a partir de 0,95 é pétala, que some fora da estação das flores.
# As malhas saem do tamanho das que substituem (ESC é a escala média das cópias no mapa), para o mapa não mudar.
import sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'culturas'))
import numpy as np
from planta import Pe, exportar, rumo, uni, cor, mist, CIMA

N0, N1 = '#6c6c6c', '#8c8c8c'     # capim: tom neutro, base e ponta
OURO = 2.39996
PETALA = 1.0

def novo(nome, sem, sombra=.16):
    p = Pe(nome, sem); p.sombra_pe = sombra; p.volume = .5; return p
def lamina(p, b, az, comp, larg, el, curva, seg=3, c0=N0, c1=N1, propria=0.0, flex=.3):
    return p.fita((b[0], b[1], -.015), az, comp, larg, el, curva, seg, c0, c1, (0, 1), propria, flex, fina=True, torce=p.u(-.35, .35))
def espiga(p, topo, az, L, larg, c0, c1, flex=.6, caida=.6):
    """Espiguinha de capim: três folhinhas cruzadas em cima do colmo."""
    for k in range(3): p.fita(topo, az + k * 2.1, L, larg, 1.45 - .12 * k, caida, 2, c0, c1, (.85, 1), .85, flex, fina=True)
def haste(p, b, az, alto, incl, r=.006, c0='#5f8038', c1='#8aa651', topo_v=.9, seg=2):
    d = rumo(az); P = [np.array((b[0], b[1], -.01)) + d * incl * alto * (k / seg) ** 1.6 + CIMA * alto * k / seg for k in range(seg + 1)]
    p.tubo(P, [r * (1 - .35 * k / seg) for k in range(seg + 1)], 3, c0, c1, (0, topo_v), .6, .75); return P[-1]

# ------------------------------------------------------------------ capins
def capim_curto(v):
    """Grama de potreiro, em tufinhos fechados. v=1 deita mais; v=2 traz espiguinhas."""
    p = novo('capim_curto', 11 + v); n = (11, 10, 9)[v]
    for k in range(n):
        q = .13 * math.sqrt((k + .4) / n); a = k * OURO + v; b = (math.cos(a) * q, math.sin(a) * q); L = p.u(.3, .48) * (1.1 - .5 * q / .13 * .5)
        lamina(p, b, a + p.u(-.5, .5), L, .042 * p.u(.85, 1.15), 1.5 - .55 * q / .13 - (.25 if v == 1 else 0), p.u(.7, 1.3), 2 if k % 3 else 3)
    if v == 2:
        for k in range(3): a = k * 2.2 + .5; t = haste(p, (math.cos(a) * .04, math.sin(a) * .04), a, p.u(.42, .54), .22); espiga(p, t, a, .1, .022, '#a99c57', '#dccb86')
    return p
def capim_medio(v):
    """Capim que arqueia: lâminas largas saindo do meio."""
    p = novo('capim_medio', 21 + v, .22); n = (13, 12, 14)[v]
    for k in range(n):
        q = (k + .5) / n; a = k * OURO + v * .8; b = (math.cos(a) * .05, math.sin(a) * .05)
        lamina(p, b, a, (.78 - .22 * q) * p.u(.88, 1.12), .05 * p.u(.85, 1.15), 1.48 - .75 * q, 1.0 + .75 * q * p.u(.8, 1.2), 3, N0, '#949494')
    if v:
        for k in range(3 + v): a = k * 1.7 + .5; t = haste(p, (math.cos(a) * .03, math.sin(a) * .03), a, p.u(.66, .84), .3, .006, '#7b8a45', '#b6aa66', seg=3); espiga(p, t, a, .16, .03, '#b39e58', '#e6d391', caida=1.1)
    return p
def capim_alto(v):
    """Capim alto da beira da cerca, com panícula solta na ponta."""
    p = novo('capim_alto', 31 + v, .3); n = 15
    for k in range(n):
        q = (k + .5) / n; a = k * OURO + v; b = (math.cos(a) * .07, math.sin(a) * .07)
        lamina(p, b, a, (1.08 - .35 * q) * p.u(.88, 1.1), .052, 1.5 - .6 * q, .85 + .8 * q, 3 if q > .4 else 4, N0, '#969696')
    for k in range(4 + v):
        a = k * 1.9 + .3; t = haste(p, (math.cos(a) * .05, math.sin(a) * .05), a, p.u(.95, 1.2), .24, .007, '#84894a', '#bfae6c', seg=3)
        for j in range(4): e = t - CIMA * .055 * j; p.fita(e, a + j * 2.3, .15 + .02 * j, .026, 1.0, 1.4, 2, '#b8a45f', '#ead89a', (.8, 1), .85, .8, fina=True)
    return p
def barba_de_bode(v):
    """Touceira de folha fininha, redonda e densa, do campo pobre."""
    p = novo('touceira_fina', 41 + v, .2); n = 26
    for k in range(n):
        q = math.sqrt((k + .5) / n); a = k * OURO + v; b = (math.cos(a) * .09 * q, math.sin(a) * .09 * q)
        lamina(p, b, a, p.u(.5, .66), .024, 1.5 - .72 * q, .7 + 1.0 * q, 3, '#6e6a55', '#a8a284' if k % 3 else '#c2b68c', 0 if k % 4 else .5)
    return p
def capim_seco(v):
    """Capim passado: palha dourada, quebrada, com semente."""
    p = novo('capim_seco', 46 + v, .2); n = 11
    for k in range(n): a = k * OURO; q = (k + .5) / n; lamina(p, (math.cos(a) * .05, math.sin(a) * .05), a, p.u(.42, .62), .036, 1.45 - .7 * q, .9 + q, 3, '#8d7a45', '#dcc689' if k % 3 else '#c9ab66', .72)
    for k in range(4): a = k * 1.6 + .4; t = haste(p, (0, 0), a, p.u(.55, .8), .3, .006, '#94804a', '#cdb478', seg=3); espiga(p, t, a, .13, .03, '#b08f4d', '#e4cb8c')
    return p

# ------------------------------------------------------------------ folhas do chão
def trevo(v):
    p = novo('trevo', 51 + v, .1); n = 13
    for k in range(n):
        q = .19 * math.sqrt((k + .5) / n); a = k * OURO + v; h = p.u(.1, .2) * (1.15 - q); t = np.array((math.cos(a) * q * 1.15, math.sin(a) * q * 1.15, h)); g = p.r.random() * 6; s = p.u(.075, .1); inc = rumo(a) * .25
        for j in range(3):
            d = uni(rumo(g + j * 2.0944) + CIMA * .12 + inc * .4); l = uni(np.cross(CIMA, d)); c0, c1 = cor('#4f8f3c') * p.u(.9, 1.1), cor('#8cc558')
            p.soma([t, t + d * s * .72 - l * s * .46 + CIMA * s * .1, t + d * s * .9, t + d * s * .72 + l * s * .46 + CIMA * s * .1], [CIMA + d * .3] * 4, [c0 * .75, c1, mist(c0, c1, .5), c1 * .95], [(0, 1, 2), (0, 2, 3)], (.55, .8, .8, .8), .62, .3)
        if k % 3 == 0: p.fita((t[0], t[1], -.01), a, h + .01, .012, 1.57, .05, 1, '#5d8a40', '#7aa850', (0, .5), .5, 0, fina=True)
    if v:
        c = ('#ffffff', '#fbf3f0', '#f0b9cf')[v]
        for k in range(4 + v): a = k * 1.9 + .6; q = p.u(.06, .16); t = haste(p, (math.cos(a) * q, math.sin(a) * q), a, p.u(.2, .27), .15, .005); p.bola(t, .032, c, .9, 1, PETALA, (1, 1, .85), .22)
    return p
def folhagem_larga(v):
    """Língua-de-vaca: roseta de folha larga e ondulada."""
    p = novo('folha_larga', 61 + v, .16); n = 11
    for k in range(n):
        q = (k + .5) / n; a = k * OURO; el = 1.15 - .85 * q; L = (.3 + .12 * q) * p.u(.9, 1.1); t = p.u(0, .35)
        p.folha((math.cos(a) * .02, math.sin(a) * .02, .0), rumo(a, el), L, 'oval', .85, None, .45, .16, mist('#3f7a35', '#5c8a34', t), mist('#7fb74a', '#a3c95a', t), 1.12, (.05, .85), .75, .25, nervura=1.22)
    if v == 1:
        for k in range(2): a = k * 2.6 + 1; t = haste(p, (0, 0), a, .5, .14, .009, '#7c7440', '#a5683f', seg=3); [p.fita(t - CIMA * .05 * j, a + j * 2.2, .09, .03, .9, .9, 1, '#9a5a38', '#c98a58', (.8, 1), 1, .6, fina=True) for j in range(5)]
    return p
def gravata(v):
    """Gravatá do campo: roseta dura de folha espinhuda, com o coração vermelho quando floresce."""
    p = novo('gravata', 71 + v, .14); n = 17
    for k in range(n):
        q = (k + .5) / n; a = k * OURO; c1 = '#a9bf72' if k % 3 else '#c4c784'
        p.fita((math.cos(a) * .03, math.sin(a) * .03, 0), a, (.3 + .16 * q) * p.u(.92, 1.08), .062, 1.45 - 1.0 * q, .35 + .75 * q, 3, mist('#b0432f', '#4e7a45', min(1, .15 + q * 1.7)) if v else '#4e7a45', c1, (0, .45), .85, .05, dobra=.5, nervura=.86, perfil=lambda t: (1 - t) ** .7 + .02)
    if v: p.bola((0, 0, .09), .05, '#e56a4a', .1, 1, .2, (1, 1, .8))
    return p
def fronde(p, b, az, L, el, curva, larg, c0, c1, pares=7, propria=.72):
    P = [np.array(b, float)]; D = []
    for i in range(pares + 1): D.append(rumo(az, el - curva * (i / pares) ** 1.15)); P.append(P[-1] + D[-1] * L / pares)
    lado = np.array((-math.sin(az), math.cos(az), 0)); c0, c1 = cor(c0), cor(c1)
    for i in range(pares):
        t = i / pares; w = larg * math.sin(math.pi * min(1, .2 + t * .8)) ** .8; tom = c0 * (1 - t) + c1 * t; n = uni(np.cross(D[i], lado)); n = n if n[2] > 0 else -n
        for s in (-1, 1): p.soma([P[i], P[i + 1], P[i + 1] + D[i] * w * .35 + lado * s * w - CIMA * w * .22], [p.massa(P[i], n), p.massa(P[i + 1], n), p.massa(P[i + 1], n) + lado * s * .4], [tom * .78 * p.ao(P[i]), tom * .92, tom * 1.18], [(0, 1, 2)], (.1 + .7 * t, .1 + .8 * t, .3 + .7 * t), propria, .35)
    p.soma([P[-2] - lado * .012, P[-2] + lado * .012, P[-1] + D[-1] * L * .05], [CIMA] * 3, [c1, c1, c1 * 1.1], [(0, 1, 2)], (.8, .8, 1), propria, .4)
def samambaia(v):
    p = novo('samambaia', 81 + v, .18); n = (10, 9, 11)[v]
    for k in range(n):
        q = (k + .5) / n; a = k * OURO; t = p.u(0, .4); fronde(p, (math.cos(a) * .03, math.sin(a) * .03, .0), a, (.62 + .14 * q) * p.u(.88, 1.1), 1.3 - .55 * q, 1.35 + .35 * q, .155, mist('#2f6a34', '#48803a', t), mist('#78b04c', '#9cc95c', t))
    if v == 2:   # brotos enrolados
        for k in range(3):
            a = k * 2 + .7; c = np.array((math.cos(a) * .05, math.sin(a) * .05, 0)); d = rumo(a); P = [c, c + CIMA * .16, c + CIMA * .25 + d * .02]
            for j in range(5): g = 1.9 - j * 1.15; P.append(c + CIMA * (.25 + math.sin(g) * .035) + d * (.055 + math.cos(g) * .035))
            p.tubo(P, [.011, .009] + [.009] * 6, 4, '#7c9a4a', '#b9c96e', (0, .6), .4, .9)
    return p

# ------------------------------------------------------------------ flores do campo
def margarida(p, t, n, r, c, miolo, qtas=8): p.flor(t, n, r, c, miolo, qtas, .9, PETALA, .1, 1)
def pe_de_flor(p, n, alto, c0='#4d7d38', c1='#86b354', folha=.13, larg=.032):
    for k in range(n): a = k * OURO + .4; lamina(p, (math.cos(a) * .05, math.sin(a) * .05), a, p.u(.8, 1.2) * folha, larg, 1.2 - .5 * k / n, 1.0, 2, c0, c1, .6)
def flor_baixa(v):
    """Margaridinha branca, malmequer, verbena roxa e azedinha rosa: uma espécie por variação."""
    p = novo('flor_baixa', 91 + v, .12); pe_de_flor(p, 9, .3, folha=.2)
    if v in (0, 1):
        for k in range(6): a = k * OURO + v; q = p.u(.04, .15); t = haste(p, (math.cos(a) * q * .5, math.sin(a) * q * .5), a, p.u(.24, .38), .3); margarida(p, t, uni(rumo(a) * .45 + CIMA), .062, ('#fdf8ec', '#ffc928')[v], ('#f4b52a', '#a8641e')[v], 8 if v == 0 else 6)
    elif v == 2:
        for k in range(5):
            a = k * OURO; t = haste(p, (math.cos(a) * .05, math.sin(a) * .05), a, p.u(.24, .36), .35); c = ('#8c5cc8', '#a679de', '#7a4fc0')[k % 3]
            for j in range(6): g = j * OURO; q = .045 * math.sqrt(j / 6); p.flor(t + (math.cos(g) * q, math.sin(g) * q, .012 - q * .3), uni((math.cos(g) * q * 9, math.sin(g) * q * 9, 1)), .032, c, '#e9d6ff', 4, .9, PETALA, .1, 1)
    else:
        for k in range(7): a = k * OURO; q = p.u(.05, .14); t = haste(p, (math.cos(a) * q, math.sin(a) * q), a, p.u(.16, .25), .2); p.flor(t, uni(rumo(a) * .4 + CIMA), .045, ('#ee7ba6', '#f59dbd')[k % 2], '#f6e08a', 5, .9, PETALA, .35, 1)
    return p
def flor_alta(v):
    """Marcela dourada, tremoço azul e lírio vermelho do campo."""
    p = novo('flor_alta', 101 + v, .16); pe_de_flor(p, 10, .4, folha=.27, larg=.036)
    if v == 0:
        for k in range(5):
            a = k * OURO; t = haste(p, (math.cos(a) * .04, math.sin(a) * .04), a, p.u(.4, .54), .28, .007, '#76915a', '#a9b57c', seg=3)
            for j in range(4): g = j * 1.7 + k; p.bola(t + (math.cos(g) * .035, math.sin(g) * .035, p.u(-.02, .02)), .026, ('#ffd75e', '#f5b93a')[j % 2], .9, 1, PETALA, luz=.3)
    elif v == 1:
        for k in range(4):
            a = k * OURO + .5; t = haste(p, (math.cos(a) * .05, math.sin(a) * .05), a, p.u(.36, .46), .18, .008, seg=3)
            for j in range(9): g = j * OURO; z = j * .019; r = .034 * (1 - j / 11); p.fita(t + (0, 0, z), g, r + .014, r * 1.1, .7, .5, 1, mist('#5566c8', '#c0a6ee', j / 9), mist('#7f8fe6', '#efe0ff', j / 9), (.85, .95), 1, PETALA, fina=True, perfil=lambda t: 1 - .4 * t)
    else:
        for k in range(4):
            a = k * OURO + 1; t = haste(p, (math.cos(a) * .04, math.sin(a) * .04), a, p.u(.36, .5), .25, .008, seg=3); d = uni(rumo(a) + CIMA * .7); p.flor(t, d, .085, ('#e2452f', '#ef6a3a')[k % 2], '#ffd76a', 6, .9, PETALA, .55, 1)
    return p

# ------------------------------------------------------------------ banhado
def banhado(v):
    """Planta da beira d'água: folha em espada; com flor branca (v=1) ou taboa nova (v=2)."""
    p = novo('banhado', 111 + v, .25); n = 11
    for k in range(n): a = k * OURO; q = (k + .5) / n; p.fita((math.cos(a) * .06, math.sin(a) * .06, -.02), a, p.u(.5, .72), .062, 1.5 - .5 * q, .25 + .75 * q, 3, '#2f6b3a', '#7dbb58', (0, .9), .7, .15, dobra=.3)
    if v == 1:
        for k in range(3): a = k * 2.1; t = haste(p, (0, 0), a, p.u(.55, .68), .2, .01, seg=3); p.fita(t, a, .13, .1, 1.2, .9, 2, '#fbfaf0', '#ffffff', (.9, 1), 1, PETALA, dobra=.6); p.bola(t + CIMA * .045, .017, '#f2c63c', .9, 1, PETALA, (1, 1, 2))
    if v == 2:
        for k in range(3): a = k * 2.1 + .4; t = haste(p, (0, 0), a, p.u(.66, .85), .12, .009, seg=3); p.torno(t - CIMA * .12, CIMA, [(0, .012, '#6b4326'), (.02, .025, '#7c4d2b'), (.11, .025, '#8a5833'), (.13, .008, '#c9a868')], 5, .9, 1, .2)
    return p
def junco(v):
    """Juncal em pé dentro d'água: colmos altos, folhas em espada e taboas."""
    p = novo('junco', 121 + v, .4); n = 16
    for k in range(n):
        q = math.sqrt((k + .5) / n); a = k * OURO + v; b = (math.cos(a) * .3 * q, math.sin(a) * .3 * q, -.25)
        p.fita(b, a + p.u(-.6, .6), p.u(1.2, 1.7), .055, 1.52 - .22 * q, .25 + .5 * p.r.random(), 4, '#3c6d3a', '#a2c063' if k % 4 else '#cdbd74', (0, 1), .75, .25, fina=True)
    for k in range(5 + v):
        a = k * OURO + 1; q = .22 * math.sqrt((k + .5) / 6); t = haste(p, (math.cos(a) * q, math.sin(a) * q), a, p.u(1.25, 1.62), .08, .013, '#5f8038', '#a5a55c', seg=3)
        p.torno(t - CIMA * .2, CIMA, [(0, .014, '#5a3720'), (.02, .036, '#6d4327'), (.19, .037, '#83532f'), (.22, .012, '#a5773f'), (.33, .004, '#d6bd7a')], 6, .95, 1, .2)
    return p

# ------------------------------------------------------------------ capim-dos-pampas
def pluma(p, b, d, L, larg, c0, c1):
    """Penacho macio: fiapos que saem do eixo e caem para o lado do vento."""
    d = uni(d); lado = uni(np.cross(d, (.2, .3, 1))); out = np.cross(d, lado); N = 8
    for i in range(N):
        t = i / (N - 1); c = np.array(b) + d * L * t + rumo(.4) * L * .2 * t * t - CIMA * L * .06 * t * t; w = larg * (math.sin(math.pi * (.13 + .77 * t)) ** .7)
        for k in range(4):
            g = k * 1.5708 + i * .8; o = lado * math.cos(g) + out * math.sin(g); s = uni(np.cross(o, d)); e = c + o * w + d * w * 1.5 + rumo(.4) * w * .3; m = (c + e) / 2 + o * w * .18; tom = mist(c0, c1, .25 + .75 * t)
            p.soma([c, m - s * w * .42, e, m + s * w * .42], [o + CIMA * .6] * 4, [tom * .8, tom, tom * 1.1, tom * .97], [(0, 1, 2), (0, 2, 3)], (.75, .85, 1, .85), 1, .5)
def capim_pampas(v):
    H = (1.1, 1.5, 1.3)[v]; p = novo('capim_pampas', 131 + v, .55); n = 44
    for k in range(n):
        q = math.sqrt((k + .5) / n); a = k * OURO + v; b = (math.cos(a) * .16 * q, math.sin(a) * .16 * q); c1 = ('#a9b76b', '#93a85c', '#c4bd7a', '#8aa35a')[k % 4]
        p.fita((b[0], b[1], -.05), a + p.u(-.25, .25), H * p.u(1.0, 1.3), .05 * H, 1.52 - .55 * q, 1.35 + .9 * q, 5, '#4c6b38', c1, (0, .9), .6, .3, fina=True, perfil=lambda t: (1 - t) ** .55 * (.55 + .45 * min(1, t * 5)) + .03)
    for k in range((7, 10, 8)[v]):
        a = k * OURO + .7; q = .05 + .035 * k / 3; inc = .1 + .05 * (k % 4); h = H * p.u(1.35, 1.75); d = uni(CIMA + rumo(a) * inc); b = np.array((math.cos(a) * q, math.sin(a) * q, 0)); t = b + d * h
        p.tubo([b, b + d * h * .6, t], [.018, .014, .01], 4, '#8b9354', '#cdbb82', (0, .75), .7, .2); pluma(p, t - d * .05, d, H * .5, .105 * H, *(('#c4a26c', '#f2dcae') if k % 3 else ('#c39478', '#efcdb4')))
    return p
def touceira(v):
    """Obstáculo da lavoura: touceira grande e fechada."""
    p = novo('touceira', 141 + v, .3); n = 34
    for k in range(n):
        q = math.sqrt((k + .5) / n); a = k * OURO; b = (math.cos(a) * .2 * q, math.sin(a) * .2 * q)
        lamina(p, b, a, p.u(.7, .95), .055, 1.52 - .7 * q, .9 + .95 * q, 4, '#5c7a38', ('#a8bf62', '#8fae55', '#cbbf78')[k % 3], .7)
    for k in range(5): a = k * 1.4; t = haste(p, (math.cos(a) * .08, math.sin(a) * .08), a, p.u(.75, .9), .25, .008, '#84894a', '#bfae6c', seg=3); espiga(p, t, a, .17, .035, '#b39e58', '#e6d391', caida=1.1)
    return p
def cogumelo(v):
    p = novo('cogumelo', 151 + v, .03); ch = (('#c23a2c', '#e0563e'), ('#b98a5a', '#dcb584'), ('#d9a441', '#f0c869'))[v]
    for k in range(4):
        a = k * OURO; q = (0, .085, .1, .12)[k]; s = (1, .66, .5, .38)[k]; b = np.array((math.cos(a) * q, math.sin(a) * q, -.01)); e = uni(CIMA + rumo(a) * .18); h = .085 * s
        p.torno(b, e, [(0, .02 * s, '#d9ccb0'), (h * .5, .015 * s, '#f1e8d2'), (h, .016 * s, '#f6eedb')], 5, 0, 1)
        p.torno(b + e * h * .82, e, [(0, .012 * s, '#e9d9bd'), (.002, .056 * s, ch[0]), (.018 * s, .054 * s, ch[1]), (.038 * s, .032 * s, ch[1]), (.047 * s, 0, ch[1])], 8, 0, 1)
        if v == 0:
            for j in range(5): g = j * OURO; r = (.02 + .02 * (j % 2)) * s; o = np.array((math.cos(g) * r, math.sin(g) * r, 0)); c = b + e * (h * .82 + (.047 - .4 * r / max(s, .1)) * s) + o; p.soma([c + (.009 * s, 0, 0), c + (0, .009 * s, .001), c - (.009 * s, 0, 0), c - (0, .009 * s, 0)], [CIMA] * 4, [cor('#fff6e6')] * 4, [(0, 1, 2), (0, 2, 3)], 0, 1)
    return p

# família -> (função, variações, escala média das cópias da malha antiga no mapa)
FAMILIAS = {'capim_curto': (capim_curto, 3, .44), 'capim_medio': (capim_medio, 3, .65), 'trevo': (trevo, 3, .29), 'folha_larga': (folhagem_larga, 2, .19), 'gravata': (gravata, 2, .19),
            'flor_baixa': (flor_baixa, 4, .19), 'flor_alta': (flor_alta, 3, .195), 'samambaia': (samambaia, 3, .5), 'cogumelo': (cogumelo, 3, .27),
            'capim_alto': (capim_alto, 2, 1), 'touceira_fina': (barba_de_bode, 2, 1), 'capim_seco': (capim_seco, 2, 1), 'banhado': (banhado, 3, 1), 'junco': (junco, 3, 1), 'capim_pampas': (capim_pampas, 3, 1), 'touceira': (touceira, 2, 1)}
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; l = []
    for nome, (fn, n, esc) in FAMILIAS.items():
        for v in range(n): p = fn(v).cresce(1 / esc); p.nome = f'{nome}_{v + 1}'; l.append(p)
    exportar(l, a[0], 'rasteira')
