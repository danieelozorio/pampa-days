# Acampamento Farroupilha (Parque Harmonia, Porto Alegre). uso: python3 acampamento.py -- <pasta_saida> [nome ...] [--previa arquivo.png]
# Os piquetes nascem com a placa em branco, sempre no mesmo lugar (0, PLACA_Y, PLACA_Z, deitada PLACA_RX graus):
# o jogo escreve o nome de cada um (lugares.gd, campo "placa" da peça). Pórtico, pavilhão e galpão também têm
# a placa em branco; o lugar do letreiro deles vai no campo "letreiros" (sitio/lugares.py).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M, rgb
from vila import roda, rodar, RS
from outros import tora

COST = ['#8a5f3c', '#7e5535', '#946843', '#855a38']
PALHA = dict(cores=('#b98d58', '#c49a62', '#a87e4c', '#b98d58'), passo=.3, fila=.5, alto=.05, mat='palha')
ZINCO = dict(cores=('zinco', '#98a0a3', '#8f9698', 'zinco', '#a08c78'), passo=.2, alto=.035, mat='metal')
TABUA = dict(cores=('#6e4c33', '#7a5638', '#62432d', '#83603f'), passo=.24, fila=.46, alto=.02, mat='madeira')
PLACA_Y, PLACA_Z, PLACA_RX = -2.98, 2.72, -24
F, T = -1.15, 2.95          # parede da frente e do fundo dos piquetes

def placa_vazia(m, y, z, w, h, rx, cor='#3c2616', mold='ouro'):
    with m.em((0, y, z), 0, rx): m.caixa(mold, (w + .12, .06, h + .12), (0, .03, 0), var=.02); m.caixa(cor, (w, .08, h), (0, 0, 0), var=.02)

def costaneira(m, w, h, f, t, cores, vao=1.0):
    """Quatro paredes de tábua em pé, com o vão da porta na frente."""
    d = t - f; cy = (f + t) / 2; m.caixa('#4e3524', (w - .1, d - .1, h), (0, cy, h / 2), bevel=0, sub=.8); m.caixa('pedra_e', (w + .2, d + .2, .25), (0, cy, .12), mat='pedra', sub=.8); n = int(w / .34); nd = int(d / .34)
    for k in range(n):
        x = -w / 2 + w * (k + .5) / n
        if abs(x) > vao: m.caixa(cores[k % len(cores)], (w / n * .95, .09, h - .15 + m.r.uniform(-.05, .05)), (x, f - .03, h / 2 + .1), var=.09)
    for sx in (-1, 1):
        for k in range(nd): m.caixa(cores[k % len(cores)], (.09, d / nd * .95, h - .1), (sx * (w / 2 + .02), f + d * (k + .5) / nd, h / 2 + .08), var=.09)

def varanda(m, w, zt, telha, cor='#6b472b', y=-2.75):
    """Esteios, viga e a água da varanda, da parede F até y."""
    for x in (-w / 2 + .12, -w / 6 - .35, w / 6 + .35, w / 2 - .12): m.cil(cor, .1, zt - .1, (x, y, 0), lados=8)
    tora(m, w + .3, 0, y, zt - .12, 'x', .1, cor); m.agua((-w / 2 - .3, y - .25, zt - .02), (w / 2 + .3, y - .25, zt - .02), (-w / 2 - .3, F + .1, zt + .55), (w / 2 + .3, F + .1, zt + .55), **telha)
    m.caixa('#8a7358', (w + .1, 1.9, .1), (0, (F + y) / 2 - .05, .05), sub=.7)

def enfeites(m, w, sem):
    """O que todo piquete tem na varanda: barril, lenha, cambona, pelego, bandeirinha."""
    m.barril(-w / 2 + .5, F - .45); m.lampiao(1.15, 2.05, F - .06); m.lampiao(-1.15, 2.05, F - .06)
    for k in range(6): m.cil('madeira', .08, .75, (w / 2 - 1.15 + (k % 3) * .02, F - .28 - (k % 3) * .17, .16 + (k // 3) * .16), (0, 90, 0), lados=7)
    if sem % 2: m.caixa('#efe6d2', (.75, .06, .95), (-2.05, F - .12, 1.45), mat='reboco', bevel=.03); m.caixa('#a8332a', (.5, .05, .3), (-2.05, F - .16, 1.5), mat='pintado')
    else:
        with m.em((-2.05, F - .14, 1.55)): roda(m, .46)
    m.banco(1.6, F - .35 - .5, 0, 1.2) if sem % 3 == 0 else m.saco(w / 2 - .5, F - .95)

def piquete_a():   # costaneira com telha de zinco
    m = M('piquete_a', 101); w, h = 6.4, 2.7; costaneira(m, w, h, F, T, COST); m.telhado2(-w / 2, w / 2, F, T, h, h + 1.25, 'x', .3, **ZINCO)
    for sx in (-1, 1): m.prisma('#7e5535', [(F, 0), (T, 0), ((F + T) / 2, 1.2)], .1, (sx * (w / 2 - .02), 0, h), 'madeira', 0, 90)
    varanda(m, w, 2.45, ZINCO); m.porta(0, .12, 1.7, 2.05, F - .02, '#5b3922', '#6b472b', dupla=True, degrau=False); enfeites(m, w, 1); placa_vazia(m, PLACA_Y - .1, PLACA_Z, 4.3, .72, PLACA_RX); return m
def piquete_b():   # toras deitadas e quincha
    m = M('piquete_b', 102); w, h = 6.4, 2.6; cy = (F + T) / 2; m.caixa('#4e3524', (w - .2, T - F - .2, h), (0, cy, h / 2), bevel=0)
    for k in range(11):
        z = .13 + k * .245
        for x0, x1 in ((-w / 2 - .2, -.95), (.95, w / 2 + .2)): tora(m, x1 - x0, (x0 + x1) / 2, F, z, 'x', .125)
        tora(m, w + .4, 0, T, z, 'x', .125)
        for sx in (-1, 1): tora(m, T - F + .4, sx * w / 2, cy, z + .12, 'y', .125)
    m.telhado2(-w / 2, w / 2, F, T, h + .1, h + 1.7, 'x', .4, **PALHA)
    for sx in (-1, 1): m.prisma('#7e5535', [(F, 0), (T, 0), (cy, 1.6)], .1, (sx * (w / 2 - .05), 0, h + .05), 'madeira', 0, 90)
    varanda(m, w, 2.45, PALHA); m.porta(0, .12, 1.7, 2.0, F - .1, '#4a2f1b', '#6b472b', dupla=True, degrau=False); enfeites(m, w, 2); placa_vazia(m, PLACA_Y - .1, PLACA_Z, 4.3, .72, PLACA_RX, '#2c3f22'); return m
def piquete_c():   # galpão de frente aberta: mesa, bandeira do Rio Grande e panela no fogo
    m = M('piquete_c', 103); w, h = 6.4, 2.8; cy = (F + T) / 2; m.caixa('#7a5a3e', (w, T - F, .12), (0, cy, .06), sub=.7)
    n = int(w / .34); nd = int((T - F) / .34)
    for k in range(n): m.caixa(COST[k % 4], (w / n * .96, .1, h), (-w / 2 + w * (k + .5) / n, T, h / 2), var=.09)
    for sx in (-1, 1):
        for k in range(nd): m.caixa(COST[k % 4], (.1, (T - F) / nd * .96, h), (sx * w / 2, F + (T - F) * (k + .5) / nd, h / 2), var=.09)
        m.prisma('#7e5535', [(F, 0), (T, 0), (cy, 1.35)], .1, (sx * (w / 2 - .02), 0, h), 'madeira', 0, 90)
    m.telhado2(-w / 2, w / 2, F, T, h, h + 1.4, 'x', .3); varanda(m, w, 2.5, {})
    with m.em((-.9, F + 2.5, 2.35)): m.bandeira((0, 0, 0), 1.8, RS)
    m.caixa('madeira_c', (3.4, .8, .08), (-1.0, F + .9, .8), sub=.6)
    for x in (-2.4, .4): m.caixa('madeira', (.1, .7, .74), (x, F + .9, .42))
    for x in (-2.2, -1.2, -.2): m.torno('#e8e2d2', [(0, .85), (.18, .86), (.2, .89)], (x, F + .8, 0), 'pintado', 10)
    m.torno('#2f2f33', [(.0, .3), (.3, .32), (.38, .55), (.33, .75), (.36, .78), (0, .76)], (2.1, F + 1.0, 0), 'metal', 14)
    for k in range(9): m.pedra('#ff8a2a' if k % 2 else '#e2461a', (.2, .18, .14), (2.1 + m.r.uniform(-.3, .3), F + 1.0 + m.r.uniform(-.3, .3), .2), mat='janela')
    enfeites(m, w, 3); placa_vazia(m, PLACA_Y - .1, PLACA_Z, 4.3, .72, PLACA_RX, '#7d2620'); return m
def piquete_d():   # chalé de tábua com frontão alto virado para a rua
    m = M('piquete_d', 104); w, h = 6.4, 2.6; costaneira(m, w, h, F, T, ['#a8794c', '#9c6f44', '#b38453']); m.telhado2(-w / 2, w / 2, F - .1, T, h, h + 2.3, 'y', .35, **TABUA)
    m.prisma('#9c6f44', [(-w / 2, 0), (w / 2, 0), (0, 2.25)], .12, (0, F + .02, h), 'madeira'); m.prisma('#9c6f44', [(-w / 2, 0), (w / 2, 0), (0, 2.25)], .12, (0, T, h), 'madeira')
    m.janela(0, h + .95, .8, .75, F - .06, '#a8332a', '#e6d2a8'); varanda(m, w, 2.4, TABUA, '#7a5436'); m.porta(0, .12, 1.7, 2.0, F - .02, '#a8332a', '#e6d2a8', dupla=True, degrau=False); enfeites(m, w, 5); placa_vazia(m, PLACA_Y - .1, PLACA_Z, 4.3, .72, PLACA_RX, '#1f4a30'); return m

def estancia():   # Galpão da Hospitalidade
    m = M('estancia', 105); w, h = 9.6, 3.0; f, t = -2.0, 3.1; costaneira(m, w, h, f, t, COST, 1.15); m.telhado2(-w / 2, w / 2, f, t, h, h + 2.0, 'x', .4, **PALHA)
    for sx in (-1, 1): m.prisma('#7e5535', [(f, 0), (t, 0), ((f + t) / 2, 1.95)], .1, (sx * (w / 2 - .02), 0, h), 'madeira', 0, 90)
    m.telhado2(-2.3, 2.3, f - 1.7, f + 1.2, 2.7, 4.2, 'y', .3, **PALHA); m.prisma('#8a5f3c', [(-2.2, 0), (2.2, 0), (0, 1.4)], .12, (0, f - 1.6, 2.7), 'madeira')
    with m.em((0, f - 1.72, 3.25)): roda(m, .4)
    for sx in (-1, 1): m.cil('#6b472b', .14, 2.7, (sx * 2.0, f - 1.6, 0), lados=9); m.lampiao(sx * 1.4, 2.3, f - .06); m.barril(sx * 4.2, f - .45); m.janela(sx * 3.3, 1.7, 1.0, 1.0, f - .08, '#6b2f24', '#c9a878', floreira=True)
    m.caixa('pedra', (4.8, 1.9, .14), (0, f - .95, .07), mat='pedra', sub=.6); m.porta(0, .14, 1.9, 2.2, f - .02, '#5b3922', '#6b472b', dupla=True, degrau=False)
    placa_vazia(m, f - 2.1, 2.72, 5.0, .74, PLACA_RX)
    return m

def palco():
    m = M('palco', 106); w, d = 12.0, 5.6; f = -d / 2
    m.caixa('#3a3f46', (w, d, 1.0), (0, 0, .5), mat='pintado', sub=.8, bevel=0); m.caixa('madeira', (w + .1, d + .1, .1), (0, 0, 1.05), sub=.7)
    for k in range(24): m.caixa(['#2f7d46', '#d3322b', '#f0c02f'][k % 3], (w / 24, .05, .95), (-w / 2 + w * (k + .5) / 24, f - .04, .5), mat='pintado', bevel=0)
    # treliça de alumínio
    for sx in (-1, 1):
        for y in (f + .25, -f - .25):
            for a, b in ((-.14, -.14), (.14, -.14), (-.14, .14), (.14, .14)): m.cil('metal', .03, 5.0, (sx * (w / 2 - .3) + a, y + b, 1.0), mat='metal', lados=5)
            for k in range(9): m.caixa('metal', (.4, .03, .03), (sx * (w / 2 - .3), y - .14, 1.35 + k * .55), (0, 45 if k % 2 else -45, 0), 'metal', 0)
    for y in (f + .25, -f - .25):
        for z in (5.75, 6.05): m.cil('metal', .035, w - .4, (-w / 2 + .2, y, z), (0, 90, 0), 'metal', 5)
        for k in range(22): m.caixa('metal', (.55, .03, .03), (-w / 2 + .5 + k * .52, y, 5.9), (0, 32 if k % 2 else -32, 0), 'metal', 0)
    # cobertura de lona em arco, só na metade de trás: a câmera vê os músicos
    n = 12; vs = []; fs = []; cs = []
    for k in range(n + 1):
        a = math.pi * k / n; x = -math.cos(a) * w / 2; z = 5.95 + math.sin(a) * 1.0
        for y in (.3, -f + .35): vs.append((x, y, z)); cs.append(rgb(['#2f7d46', '#d3322b', '#f0c02f'][min(2, k * 3 // n)]))
    for k in range(n): q = [k * 2, k * 2 + 2, k * 2 + 3, k * 2 + 1]; fs += [q, q[::-1]]
    m.bruto(vs, fs, [[(0, 0)] * 4] * len(fs), 'branco', 'pintado', 0, True, cs)
    # pano de fundo e letreiro
    m.caixa('#24303a', (w - 1.0, .08, 4.4), (0, -f - .35, 3.3), mat='pintado', bevel=0); m.caixa('#7d2620', (9.4, .06, 1.7), (0, -f - .41, 3.5), mat='pintado'); m.texto('ACAMPAMENTO', .78, '#ffd23c', (0, -f - .47, 3.9), larg=8.4); m.texto('FARROUPILHA', .66, 'branco', (0, -f - .47, 3.18), larg=8.4)
    for sx in (-1, 1): m.prisma('#f5f1e6', [(-.5, 0), (.5, 0), (.3, .9), (-.3, .9)], .05, (sx * 5.0, -f - .45, 3.0), 'pintado')
    for k in range(9): m.cil('#26282c', .11, .3, (-4.4 + k * 1.1, f + .25, 5.5), (35, 0, 0), 'metal', 8); m.esf(['#ffe3a0', '#ffb070', '#fff0c8'][k % 3], .1, (-4.4 + k * 1.1, f + .15, 5.45), mat='janela', seg=7, an=5)
    for sx in (-1, 1):      # caixas de som, bumbo e cadeiras
        for k in range(3): m.caixa('#1f2124', (1.0, .75, .85), (sx * (w / 2 - 1.1), f + .55, 1.55 + k * .87), mat='pintado', bevel=.03); m.cil('#55585e', .28, .03, (sx * (w / 2 - 1.1), f + .17, 1.55 + k * .87), (90, 0, 0), 'metal', 12)
        m.caixa('#1f2124', (.8, .4, .35), (sx * 1.7, f + .4, 1.25), (-25, 0, 0), 'pintado')
    m.cil('#a8332a', .42, .5, (2.6, 1.2, 1.5), (90, 0, 0), 'pintado', 16); m.cil('#efe6d0', .4, .52, (2.6, 1.21, 1.5), (90, 0, 0), 'pintado', 16)
    for x in (-1.2, .3, 1.5): m.cil('ferro', .02, 1.35, (x, -1.0, 1.1), mat='metal', lados=5); m.esf('#55575c', .07, (x, -1.0, 2.48), mat='metal', seg=8, an=6); m.cil('ferro', .16, .03, (x, -1.0, 1.1), mat='metal', lados=10)
    return m

def pira():
    m = M('pira', 107)
    for k in range(3): m.cil(['pedra_c', 'pedra', 'pedra_c'][k], 1.7 - k * .42, .26, (0, 0, k * .26), mat='pedra', lados=8, suave=False)
    m.torno('pedra_c', [(.5, .78), (.38, .9), (.3, 1.5), (.42, 1.62)], mat='pedra', lados=12); m.torno('#6b4a2c', [(.3, 1.6), (.6, 1.78), (.72, 2.02), (.66, 2.04), (.5, 1.88), (0, 1.86)], mat='metal', lados=16)
    for k in range(14): m.pedra(['#ff7a1f', '#ffae35', '#e2461a'][k % 3], (.2, .2, .16), (m.r.uniform(-.36, .36), m.r.uniform(-.36, .36), 1.95), mat='janela')
    for a, c in ((-1, '#2f7d46'), (0, '#d3322b'), (1, '#f0c02f')): m.caixa(c, (.2, .04, .46), (a * .21, -.36, 1.2), mat='pintado')
    m.placa('CHAMA CRIOULA', 0, .62, 1.7, .26, '#3c2616', '#f0c02f', -1.22, .19); return m

def cuia_gigante():
    m = M('cuia_gigante', 108); m.cil('pedra', 1.15, .3, (0, 0, 0), mat='pedra', lados=10, suave=False)
    for k in range(3): a = k * math.tau / 3 + .5; m.cil('ferro', .06, 1.0, (math.cos(a) * .62, math.sin(a) * .62, .25), (0, -18, math.degrees(a)), 'metal', 7)
    m.torno('#7a4526', [(0, .55), (.35, .6), (.72, .95), (.86, 1.4), (.78, 1.85), (.6, 2.2), (.62, 2.45), (.74, 2.62)], mat='telha', lados=24); m.torno('metal', [(.75, 2.5), (.8, 2.56), (.8, 2.7), (.68, 2.7), (.66, 2.56)], mat='metal', lados=24)
    m.torno('#7f9a45', [(.68, 2.6), (.4, 2.72), (0, 2.76)], mat='palha', lados=18); m.esf('#8fae4a', .42, (-.22, .1, 2.68), (1, 1, .55), 'palha', 12, 7, ruga=.05)
    with m.em((.2, -.1, 2.5), 0, 0, 22): m.cil('metal', .055, 1.35, (0, 0, 0), mat='metal', lados=9); m.torno('ouro', [(.06, .8), (.1, .84), (.1, .92), (.06, .96)], mat='metal', lados=10); m.caixa('metal', (.34, .1, .07), (.12, 0, 1.36), (0, 14, 0), 'metal')
    return m

def costelao():   # vala de fogo com costelas inteiras em pé
    m = M('costelao', 109); L = 6.0; m.caixa('#2c2622', (L, 1.0, .08), (0, 0, .04), mat='pedra', bevel=0)
    for k in range(18):
        for sy in (-1, 1): m.pedra(m.r.choice(['pedra', 'pedra_e', 'pedra_c']), (.38, .3, .3), (-L / 2 + L * (k + .5) / 18, sy * .6, .11), k * 31)
    for k in range(12): m.cil(['#4a3324', '#2c211b'][k % 2], .08, .9, (-L / 2 + .3 + k * .46, -.25 + (k % 3) * .2, .14), (0, 84, m.r.uniform(-40, 40)), lados=7)
    for k in range(46): m.pedra(m.r.choice(['#ff7a1f', '#ffae35', '#e2461a', '#ffd05a']), (.17, .16, .12), (m.r.uniform(-L / 2 + .2, L / 2 - .2), m.r.uniform(-.36, .36), .15), mat='janela', var=.1)
    for sy in (-1, 1):
        for k in range(6):
            with m.em((-L / 2 + .5 + k * 1.0 + (.25 if sy > 0 else 0), sy * .95, 0), 0 if sy < 0 else 180, -12):
                m.caixa('#8f9296', (.05, .03, 2.0), (0, 0, .95), mat='metal', bevel=0)
                for z in (.7, 1.6): m.caixa('#8f9296', (.72, .03, .05), (0, 0, z), mat='metal', bevel=0)
                m.caixa(['#7a3a22', '#8a4526', '#6e321e'][k % 3], (.7, .12, .98), (0, -.05, 1.15), mat='telha', bevel=.05)
                for q in range(7): m.caixa('#e0c49a', (.035, .03, .9), (-.28 + q * .093, -.12, 1.15), mat='pintado', bevel=.008)
    return m

def barraca(nome, sem, c1, c2, tipo):
    def fn():
        m = M(nome, sem); w, d = 3.4, 2.4
        for sx in (-1, 1):
            for y, h in ((-d / 2, 2.1), (d / 2, 2.6)): m.cil('madeira', .06, h, (sx * w / 2, y, 0), lados=7)
        m.toldo(0, 2.72, w + .4, d + .5, c1, c2, d / 2 + .1, .55); m.caixa(c1, (w, .05, 1.5), (0, d / 2, .75), mat='pintado', bevel=0)
        m.caixa('madeira_c', (w, .9, .07), (0, -d / 2 + .3, .92), sub=.6); m.caixa(c2, (w, .05, .8), (0, -d / 2 - .12, .48), mat='pintado', bevel=0)
        for k in range(6): m.caixa(c1, (w / 12, .055, .8), (-w / 2 + w * (k * 2 + .5) / 12, -d / 2 - .125, .48), mat='pintado', bevel=0)
        y = -d / 2 + .3
        for k in range(8):
            x = -w / 2 + .3 + k * .4
            if tipo == 'cuia': m.torno(['#7a4526', '#5b3520', '#a8703f'][k % 3], [(0, .96), (.09, .98), (.14, 1.1), (.1, 1.24), (.12, 1.3), (.1, 1.29), (0, 1.27)], (x, y + (k % 2) * .25 - .1, 0), 'telha', 10); m.cil('metal', .012, .2, (x, y + (k % 2) * .25 - .1, 1.25), (0, 20, 0), 'metal', 5)
            elif tipo == 'doce': m.esf(['#c98a45', '#8a4a26', '#e8c98a', '#7d3b4a'][k % 4], .16, (x, y + (k % 2) * .28 - .12, 1.02), (1.1, .8, .55), 'telha', 9, 6)
            else: m.caixa(['#a8332a', '#24506a', '#2f6b3c', '#e0b24c', '#efe6d2'][k % 5], (.32, .5, .12 + .06 * (k % 3)), (x, y, 1.02), mat='pintado')
        if tipo == 'pilcha':
            for k in range(5): m.caixa(['#d98f78', '#36618a', '#7d2620', '#3f6b4c', '#c9a24a'][k], (.42, .08, .85), (-1.3 + k * .65, d / 2 - .15, 1.75), mat='pintado', bevel=.03); m.prisma(['#d98f78', '#36618a', '#7d2620', '#3f6b4c', '#c9a24a'][k], [(-.38, 0), (.38, 0), (.18, .55), (-.18, .55)], .1, (-1.3 + k * .65, d / 2 - .16, .95), 'pintado')
        else: m.barril(w / 2 + .35, 0); m.saco(-w / 2 - .4, .2)
        return m
    return fn

def pavilhao():   # três tendas brancas em pico, com as bancas dentro
    m = M('pavilhao', 113); w, d = 12.0, 6.6
    m.caixa('#a08a68', (w, d, .08), (0, 0, .04), sub=.8)
    for k in range(3):
        cx = -4.0 + k * 4.0
        for sy in (-1, 1): m.cil('branco', .07, 2.6, (cx - 2, sy * d / 2, 0), mat='metal', lados=7); m.cil('branco', .07, 2.6, (cx + 2, sy * d / 2, 0), mat='metal', lados=7)
        # lona: quatro faces curvas até o pico
        n = 7; borda = []
        for a, b in (((-2.05, -d / 2 - .1), (2.05, -d / 2 - .1)), ((2.05, -d / 2 - .1), (2.05, d / 2 + .1)), ((2.05, d / 2 + .1), (-2.05, d / 2 + .1)), ((-2.05, d / 2 + .1), (-2.05, -d / 2 - .1))): borda += [(a[0] + (b[0] - a[0]) * i / 6, a[1] + (b[1] - a[1]) * i / 6) for i in range(6)]
        vs = []; cs = []; fs = []; B = len(borda)
        for j in range(n + 1):
            t = j / n; q = (1 - t) ** 1.0
            for i, (x, y) in enumerate(borda): vs.append((cx + x * q, y * q, 2.55 + 2.0 * t ** 1.8 + .0)); cs.append(rgb('#f7f3e8') * (.93 + .07 * ((i // 3) % 2)))
        for j in range(n):
            for i in range(B): i2 = (i + 1) % B; q = [j * B + i, j * B + i2, (j + 1) * B + i2, (j + 1) * B + i]; fs += [q, q[::-1]]
        m.bruto(vs, fs, [[(0, 0)] * 4] * len(fs), 'branco', 'pintado', 0, True, cs); m.cil('metal', .04, .9, (cx, 0, 4.4), mat='metal', lados=6); m.prisma(['#2f7d46', '#d3322b', '#f0c02f'][k], [(0, 0), (.7, .17), (0, .34)], .02, (cx, 0, 4.92), 'pintado')
        for i in range(8): m.prisma(['#2f7d46', '#d3322b', '#f0c02f'][i % 3], [(-.25, 0), (.25, 0), (0, -.3)], .02, (cx - 1.78 + i * .51, -d / 2 - .12, 2.55), 'pintado')
        # banca da frente e do fundo
        for y in (-d / 2 + .7, d / 2 - .8):
            m.caixa('madeira_c', (3.2, .8, .08), (cx, y, .88), sub=.6); m.caixa(['#3f6b4c', '#7d2620', '#c08a45'][k], (3.2, .05, .8), (cx, y - .4, .45), mat='pintado', bevel=0)
        y = -d / 2 + .7
        for i in range(7):
            x = cx - 1.3 + i * .43
            if k == 0: m.torno(['#e8c96a', '#f0dca0'][i % 2], [(.17, .92), (.18, 1.02), (.16, 1.05), (0, 1.05)], (x, y, 0), 'telha', 12); m.cil('#8a3a26', .05, .3, (x - .1, y + .28, .96), (0, 90, 0), 'telha', 7)
            elif k == 1: m.esf(['#d9822b', '#c23b2e', '#6f9a3a', '#e8b84a'][i % 4], .16, (x, y, 1.02), seg=8, an=6); m.esf(['#c23b2e', '#e8b84a'][i % 2], .12, (x + .15, y + .25, 1.0), seg=7, an=5)
            else: m.caixa(['#c98a45', '#b8733a'][i % 2], (.34, .5, .16), (x, y, 1.0), mat='telha', bevel=.05); m.torno('#d99a2b', [(.08, .92), (.08, 1.12), (0, 1.13)], (x, y + .33, 0), 'pintado', 8)
        m.caixote(cx - 1.5, d / 2 - 1.5, .08, cheio=['#d9822b', '#6f9a3a', '#c23b2e'][k]); m.saco(cx + 1.4, d / 2 - 1.6, .08)
    placa_vazia(m, -d / 2 - .3, 2.95, 5.4, .8, PLACA_RX, '#2f6b3c')
    return m

def portico():
    m = M('portico', 114)
    for sx in (-1, 1):
        for x in (-.75, .75):
            for y in (-.6, .6): m.cil('#6b472b', .15, 4.3, (sx * 4.0 + x, y, 0), lados=9)
        for k in range(8):
            z = .15 + k * .27; tora(m, 1.8, sx * 4.0, -.6, z, 'x', .13); tora(m, 1.8, sx * 4.0, .6, z, 'x', .13)
            for x in (-.75, .75): tora(m, 1.5, sx * 4.0 + x, 0, z + .13, 'y', .13)
        m.telhado4(sx * 4.0 - 1.0, sx * 4.0 + 1.0, -.9, .9, 4.3, 5.4, .35, **PALHA); m.lampiao(sx * 4.0, 3.0, -.78)
        with m.em((sx * 4.0, -.8, 1.35)): roda(m, .55)
        with m.em((sx * 4.0 - .55, -.82, 3.95)): m.bandeira((0, 0, 0), 1.1, RS)
    for z in (3.35, 4.45): tora(m, 6.6, 0, 0, z, 'x', .15, '#6b472b')
    placa_vazia(m, -.3, 4.05, 5.1, .9, PLACA_RX); placa_vazia(m, -.45, 2.95, 2.6, .55, PLACA_RX, '#7d2620')
    for sx in (-1, 1): m.prisma('#efe6d0', [(0, 0), (.9, .35), (1.15, .85), (1.0, .9), (.75, .5), (0, .2)] if sx > 0 else [(0, 0), (-.9, .35), (-1.15, .85), (-1.0, .9), (-.75, .5), (0, .2)], .14, (sx * .25, 0, 4.6), 'pintado')
    m.esf('#8a5a34', .3, (0, 0, 4.8), (1, .7, 1.1), 'pintado'); return m

def gasometro():   # a usina na beira do Guaíba, com a chaminé
    m = M('gasometro', 115); w, d, h = 14.0, 7.0, 6.2; f = -d / 2; bege = '#d8c3a0'; m.corpo(w, d, h, bege, hb=.5); m.caixa('#b89a72', (w + .3, d + .3, .3), (0, 0, h + .05), mat='reboco', var=0, sub=.8); m.caixa('#a89878', (w - .4, d - .4, .2), (0, 0, h + .2), mat='pedra', sub=.8)
    for k in range(8): x = -w / 2 + .5 + k * (w - 1) / 7; m.caixa('#c9b08a', (.42, .3, h - .1), (x, f - .08, h / 2), mat='reboco', var=0, sub=.8)
    for k in range(7):
        x = -w / 2 + .5 + (k + .5) * (w - 1) / 7
        for z, hh in ((3.9, 2.6), (1.4, 1.3)):
            if k == 3 and z < 2: continue
            m.caixa('vidro', (1.05, .06, hh), (x, f - .02, z), mat='janela', bevel=0)
            for q in (-.17, .17): m.caixa('branco', (.05, .08, hh), (x + q * 1.5, f - .04, z), mat='pintado', bevel=0)
            for q in range(int(hh / .5)): m.caixa('branco', (1.05, .08, .05), (x, f - .04, z - hh / 2 + (q + .5) * .5), mat='pintado', bevel=0)
    m.porta(0, .2, 1.6, 2.0, f, '#6b472b', 'branco', dupla=True)
    m.caixa('#c9b08a', (4.2, 3.2, 1.5), (-3.6, .8, h + 1.0), mat='reboco', sub=.7); m.caixa('#a89878', (4.5, 3.5, .15), (-3.6, .8, h + 1.8), mat='pedra')
    m.torno('#cdb48c', [(1.05, h), (1.0, h + .7), (.86, h + .75), (.7, h + 8.2), (.8, h + 8.3), (.8, h + 8.7), (.6, h + 8.7), (.55, h + 8.2)], (4.4, .8, 0), 'reboco', 20)
    for z in (2.5, 5.0, 7.2): r = .86 - .16 * (z - .75) / 7.4; m.torno('#a8804f', [(r, h + z), (r + .05, h + z + .05), (r + .05, h + z + .2), (r, h + z + .25)], (4.4, .8, 0), 'reboco', 20)
    return m

CUBO = 5.8   # altura do eixo da roda-gigante
def roda_base():
    m = M('roda_base', 116)
    for sy in (-1, 1):
        for sx in (-1, 1): L = math.hypot(2.6, CUBO); m.caixa('#a8332a', (.26, .2, L), (sx * 1.3, sy * 1.0, CUBO / 2), (0, -sx * math.degrees(math.atan2(2.6, CUBO)), 0), 'metal')
        m.caixa('#f0c02f', (2.5, .16, .16), (0, sy * 1.0, CUBO * .5), mat='metal')
    m.cil('metal', .2, 2.3, (0, 1.15, CUBO), (90, 0, 0), 'metal', 12); m.caixa('#5a5d62', (6.4, 3.0, .22), (0, 0, .11), mat='metal', sub=.8); m.caixa('#2f7d46', (6.5, .1, .24), (0, -1.5, .14), mat='pintado')
    m.caixa('#d3322b', (1.2, 1.0, 1.9), (-4.1, -.9, .95), mat='pintado'); m.caixa('vidro', (.8, .05, .7), (-4.1, -1.42, 1.3), mat='janela', bevel=0); m.toldo(-4.1, 2.15, 1.5, .8, '#d3322b', '#f5f1e6', -1.3, .25); m.placa('BILHETES', -4.1, 2.35, 1.4, .34, '#f0c02f', '#7d2620', -1.35, .24, '#7d2620')
    return m
def roda_aro():   # gira no eixo Y do Blender (Z no jogo); origem no cubo
    m = M('roda_aro', 117); R = 4.2
    for sy in (-1, 1):
        with m.em((0, sy * .55, 0)):
            m.arco('#f5f1e6', R - .08, R + .08, .1, (0, 0, 0), 'metal', 0, 360, 40, var=0); m.arco('#f0c02f', R * .55, R * .55 + .09, .08, (0, 0, 0), 'metal', 0, 360, 28, var=0); m.cil('#a8332a', .42, .14, (0, .07, 0), (90, 0, 0), 'metal', 16)
            for k in range(10): a = k * 36; m.caixa(['#d3322b', '#2f7d46'][k % 2], (R, .07, .1), (math.cos(math.radians(a)) * R / 2, 0, math.sin(math.radians(a)) * R / 2), (0, -a, 0), 'metal', 0)
            for k in range(40): a = math.radians(k * 9 + 4.5); m.esf(['#ffe3a0', '#ffb070', '#fff0c8'][k % 3], .07, (math.cos(a) * R, sy * .09, math.sin(a) * R), mat='janela', seg=6, an=4)
    for k in range(10): a = math.radians(k * 36); m.cil('metal', .05, 1.1, (math.cos(a) * R, .55, math.sin(a) * R), (90, 0, 0), 'metal', 6)
    return m
def roda_cabine(nome, sem, c):
    def fn():
        m = M(nome, sem); m.torno(c, [(0, -1.25), (.42, -1.22), (.52, -1.0), (.52, -.72), (.47, -.72), (.45, -1.0), (0, -1.12)], mat='pintado', lados=14); m.torno('#f5f1e6', [(.53, -.8), (.55, -.76), (.53, -.72)], mat='pintado', lados=14)
        for k in range(4): a = k * math.pi / 2 + .78; m.cil('metal', .025, .62, (math.cos(a) * .47, math.sin(a) * .47, -.75), mat='metal', lados=5)
        m.torno(c, [(.62, -.18), (.3, .02), (0, .1)], mat='pintado', lados=14); m.torno('#8a3a30', [(0, -.18), (.6, -.19)], mat='pintado', lados=14); return m
    return fn

def cancha_osso():
    m = M('cancha_osso', 121); L = 7.0; m.caixa('#cdb182', (L, 1.7, .05), (0, 0, .025), mat='reboco', bevel=0, sub=.6)
    for sy in (-1, 1): tora(m, L + .3, 0, sy * .92, .1, 'x', .1)
    for sx in (-1, 1): tora(m, 1.9, sx * L / 2, 0, .1, 'y', .1)
    m.caixa('#f5f1e6', (.08, 1.6, .012), (1.4, 0, .056), mat='pintado', bevel=0); m.caixa('#f5f1e6', (.08, 1.6, .012), (2.9, 0, .056), mat='pintado', bevel=0); m.esf('#efe6d0', .12, (2.1, .15, .13), (1.3, .8, .7), 'pintado', 9, 6); return m
def banco_toco():
    m = M('banco_toco', 122); m.cil('#6e4c33', .27, .46, (0, 0, 0), lados=11); m.cil('#c9a06a', .24, .02, (0, 0, .455), lados=11); m.torno('#efe6d2', [(.29, .4), (.28, .5), (.16, .53), (0, .53)], mat='reboco', lados=12); return m

def no_ar(fn):   # peça que não encosta no chão: a sombra de canto não conta o chão
    def f(): m = fn(); malha = m.malha; m.malha = lambda: malha(chao=False); return m
    return f

TODOS = dict(piquete_a=piquete_a, piquete_b=piquete_b, piquete_c=piquete_c, piquete_d=piquete_d, estancia=estancia, palco_acamp=palco, pira=pira, cuia_gigante=cuia_gigante, costelao=costelao,
    barraca_cuia=barraca('barraca_cuia', 110, '#2f7d46', '#f5f1e6', 'cuia'), barraca_doce=barraca('barraca_doce', 111, '#d3322b', '#f5f1e6', 'doce'), barraca_pilcha=barraca('barraca_pilcha', 112, '#e0a92c', '#f5f1e6', 'pilcha'),
    pavilhao=pavilhao, portico=portico, gasometro=gasometro, roda_base=roda_base, roda_aro=no_ar(roda_aro), cabine_a=no_ar(roda_cabine('cabine_a', 118, '#d3322b')), cabine_b=no_ar(roda_cabine('cabine_b', 119, '#f0c02f')), cabine_c=no_ar(roda_cabine('cabine_c', 120, '#2f7d46')),
    cancha_osso=cancha_osso, banco_toco=banco_toco)
if __name__ == '__main__': rodar(TODOS)
