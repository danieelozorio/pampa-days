# Galinheiro, chiqueiro e estábulo da fazenda no kit da Vila (kit_lugares), cada um com a sua cara.
# Uso: python3 -I fazenda_vila.py -- <pasta_saida> [nome ...] [--previa arquivo.png]
# Nomes: galinheiro galinheiro_ok galinheiro_n2 chiqueiro chiqueiro_ok chiqueiro_n2 estabulo estabulo_ok estabulo_n2
# Sem sufixo = largado; _ok = consertado; _n2 = ampliado. Medidas e portas iguais às dos modelos antigos
# (origem no x central e no z do nó em Mundo.tscn; frente = -Y; mundo z = z do nó - y).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M
from vila import rodar

TEL = ('telha', 'telha2', 'telha3', 'telha', 'telha')
TEL_VELHA = ('#8a5a40', '#7a4c36', '#6a4330', '#8a5a40', '#7d5039')
TEL_ESC = ('#7a6c66', '#6c5f5a', '#84766f', '#675a55', '#6c5f5a')   # estábulo: telha cinza-ardósia (o celeiro é de telha vermelha)


def cerca(m, x1, y1, x2, y2, velha=False):
    L = math.hypot(x2 - x1, y2 - y1); n = max(1, round(L / 1.2)); ang = math.degrees(math.atan2(y2 - y1, x2 - x1))
    for k in range(n + 1):
        t = k / n; m.caixa('madeira_e', (.13, .13, 1.05), (x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, .52), var=.06)
    for zz in (.38, .82):
        m.caixa('#7a6a58' if velha else 'madeira', (L, .06, .09), ((x1 + x2) / 2, (y1 + y2) / 2, zz), (0, 0, ang), var=.06)


def tabuas(m, w, d, h, cy, cores, z0=0, sy=.46):
    """Parede de tábua em pé: caixa + mata-juntas nos quatro lados."""
    m.caixa(cores[0], (w, d, h), (0, cy, z0 + h / 2), var=.04, sub=.7)
    n = int(w / sy)
    for k in range(n):
        x = -w / 2 + w * (k + .5) / n
        for yy in (cy - d / 2 - .025, cy + d / 2 + .025): m.caixa(cores[k % len(cores)], (.07, .05, h - .06), (x, yy, z0 + h / 2), var=.07, bevel=0)
    n = int(d / sy)
    for k in range(n):
        y = cy - d / 2 + d * (k + .5) / n
        for xx in (-w / 2 - .025, w / 2 + .025): m.caixa(cores[(k + 1) % len(cores)], (.05, .07, h - .06), (xx, y, z0 + h / 2), var=.07, bevel=0)


def mato(m, rd, x, y, n=8, r=.3):
    for k in range(n):
        m.esf(rd.choice(['folha', 'folha_c', 'verde_e']), rd.uniform(.08, .18), (x + rd.uniform(-r, r), y + rd.uniform(-r, r), rd.uniform(.1, .5)), (1, 1, .9), seg=6, an=5, var=.1)


def buraco(m, x, y, z, w=.9, l=.8, rot=(0, 0, 0)):
    """Rombo escuro com caibros à mostra, em cima do telhado."""
    m.caixa('#1d1712', (w, l, .05), (x, y, z), rot, mat='pintado', bevel=0)
    for k in range(3): m.caixa('madeira_e', (.07, l + .3, .08), (x + (k - 1) * w / 3, y, z + .05), rot, var=.05)


# ------------------------------------------------------------------ galinheiro: casinha amarela sobre pés, com rampa
def galinheiro(estado):
    velho, n2 = estado == 'velho', estado == 'n2'
    m = M('galinheiro_' + estado, 31); rd = random.Random(3)
    cor = ['#c9b98a', '#bfae7d', '#b5a574'] if velho else ['#e2b85a', '#e9c46b', '#d9aa4c']
    ver = '#8a8f78' if velho else 'verde_e'; br = '#cfc6b0' if velho else 'branco'
    w, d = (4.0, 3.0) if n2 else (3.8, 3.2)
    y0 = .2 if n2 else -1.6
    cy = y0 + d / 2; pe = .55; h = 1.7; base = pe + .1
    for sx in (-1, 1):
        for sy in (-1, 1): m.caixa('pedra_e', (.3, .3, pe), (sx * (w / 2 - .25), cy + sy * (d / 2 - .25), pe / 2), mat='pedra', var=.05)
    m.caixa('madeira_e', (w + .1, d + .1, .1), (0, cy, pe + .05))
    tabuas(m, w, d, h, cy, cor, base)
    zb = base + h
    for yy in (y0 - .03, y0 + d + .03): m.prisma(cor[0], [(-w / 2, 0), (w / 2, 0), (0, .8)], .06, (0, yy, zb), 'madeira', var=.04)
    m.telhado2(-w / 2, w / 2, y0, y0 + d, zb - .02, zb + .8, 'y', .35, None, cores=TEL_VELHA if velho else TEL, galbo=0 if velho else None, testeira='madeira_e' if velho else 'branco')
    dx = 0.0 if n2 else .55
    m.caixa('#241c18', (.95, .08, 1.35), (dx, y0 - .03, base + .68), mat='pintado', bevel=0)
    if velho: m.caixa(ver, (.85, .06, 1.3), (dx + .3, y0 - .3, base + .62), (0, 24, 0), var=.04)   # porta caída
    else: m.caixa(ver, (.85, .06, 1.3), (dx, y0 - .08, base + .66), var=.04)
    m.caixa(br, (1.15, .1, .1), (dx, y0 - .08, base + 1.38))
    m.janela(-1.1, base + 1.0, .6, .55, y0, ver, br, folhas=not velho, floreira=not velho)
    L = 1.9; ang = math.degrees(math.atan2(base, L))
    m.caixa('madeira', (.8, math.hypot(L, base), .06), (dx, y0 - L / 2 - .05, base / 2), (ang, 0, 0), var=.05)
    for k in range(5):
        t = (k + .5) / 5; m.caixa('madeira_e', (.7, .05, .04), (dx, y0 - .05 - L * t, base * (1 - t) + .05), var=.05, bevel=0)
    for k in range(3):   # ninhos com tampa no lado leste
        m.caixa('madeira', (.36, .3, .34), (w / 2 + .18, cy - .6 + k * .6, base + .75), var=.05)
        m.caixa('madeira_e', (.4, .34, .04), (w / 2 + .18, cy - .6 + k * .6, base + .94), (0, -12, 0), bevel=0)
    m.caixa('#5d5a54' if velho else '#9a9ea2', (.04, 1.2, .8), (-w / 2 - .04, cy, base + .9), mat='metal', bevel=0)   # tela
    if velho:
        for k in range(6): m.caixa('#6f5c4b', (1.0, .12, .04), (rd.uniform(-1.6, 1.6), y0 - 2.1 - rd.random(), .03), (0, 0, rd.uniform(-40, 40)), var=.1)
        mato(m, rd, -1.4, y0 - .6, 10, .5); mato(m, rd, 1.6, cy + 1.2, 8, .4)
        buraco(m, -.7, cy, zb + .56, .8, .6, (0, 0, 0))
    else:
        m.caixa('madeira', (.6, .3, .18), (1.3, y0 - 1.2, .09)); m.saco(1.9, y0 - 1.6, 0, '#e4d6b0', .6)
    if n2:
        cerca(m, -2.1, .2, -2.1, -3.85); cerca(m, 2.1, .2, 2.1, -3.85); cerca(m, -2.1, -3.85, -.7, -3.85); cerca(m, .7, -3.85, 2.1, -3.85)
        m.caixa('madeira', (1.3, .08, .06), (0, -3.85, 1.0), var=.04)
    return m


# ------------------------------------------------------------------ chiqueiro: abrigo baixo de pedra, telhado de uma água, cocho
def chiqueiro(estado):
    velho, n2 = estado == 'velho', estado == 'n2'
    m = M('chiqueiro_' + estado, 32); rd = random.Random(4)
    h = 1.55
    pe = ['#7d786b', '#8a8578', '#6d695e', '#767164'] if velho else ['#8f897b', '#a09a8a', '#7b766a', '#9a9486']
    def abrigo(cx, ww, dd, cyy, falta_canto=False, sombra=True):
        for fz in range(4):
            hz = h / 4; off = .5 if fz % 2 else 0
            for lado in (0, 1):
                L = ww if lado == 0 else dd; n = max(2, int(L / .7))
                for k in range(n):
                    for sg in (-1, 1):
                        if lado == 0:
                            x = cx - ww / 2 + ww * (k + .5 + off * .0) / n; y = cyy + sg * dd / 2
                            if falta_canto and sg == -1 and x > cx + ww / 2 - 1.6 and fz >= 2: continue
                            tam = (ww / n * .96, .4, hz * .94)
                        else:
                            y = cyy - dd / 2 + dd * (k + .5) / n; x = cx + sg * ww / 2; tam = (.4, dd / n * .96, hz * .94)
                        m.caixa(rd.choice(pe), tam, (x, y, hz * (fz + .5)), mat='pedra', var=.08, bevel=.03)
        ov = .4; yf = cyy - dd / 2 - ov; yb = cyy + dd / 2 + ov
        za, zb = h + .45, h + 1.25
        m.agua((cx - ww / 2 - ov, yf, za), (cx + ww / 2 + ov, yf, za), (cx - ww / 2 - ov, yb, zb), (cx + ww / 2 + ov, yb, zb), cores=TEL_VELHA if velho else TEL)
        for q in (-.45, 0, .45):
            m.caixa('madeira_e', (.16, .16, .8), (cx + q * ww, cyy - dd / 2 + .1, h + .4)); m.caixa('madeira_e', (.16, .16, 1.5), (cx + q * ww, cyy + dd / 2 - .1, h + .7))
    abrigo(0, 6.0, 5.0, 0, velho)
    y0 = -2.5
    m.caixa('#241c18', (1.1, .1, 1.1), (0, y0 - .1, .55), mat='pintado', bevel=0)
    m.caixa('#6f5c4b' if velho else 'madeira_c', (1.0, .09, .6), (0, y0 - .16, .32), var=.05)
    m.caixa('#cfc6b0' if velho else 'branco', (1.2, .08, .1), (0, y0 - .14, 1.18))
    m.caixa('madeira_e', (1.6, .5, .26), (1.9, y0 - .75, .13)); m.caixa('#4d4a44' if velho else '#3f6b8a', (1.4, .3, .08), (1.9, y0 - .75, .27), mat='pintado', bevel=0)
    m.esf('#6d4d33', .8, (-1.8, y0 - 1.1, .05), (1.4, 1, .12), mat='pintado', seg=10, an=6)   # lamaçal
    if velho:
        for k in range(6): m.pedra(rd.choice(pe), (rd.uniform(.3, .6), rd.uniform(.3, .5), rd.uniform(.2, .35)), (2.3 + rd.uniform(-.3, 1.0), y0 - rd.uniform(.3, 1.0), .15), rz=rd.uniform(0, 90))
        mato(m, rd, -2.0, y0 - .3, 12, .6); mato(m, rd, 2.8, -.5, 8, .4)
        buraco(m, 1.2, 0.4, h + .95, 1.2, 1.0, (-14, 0, 0))
    if n2:
        abrigo(-4.2, 2.4, 2.0, 1.4)
        cerca(m, -5.6, 2.4, -5.6, -2.4); cerca(m, -5.6, -2.4, -3.0, -2.4)
        m.caixa('madeira', (1.2, .08, .06), (-4.3, -2.4, 1.0), var=.04)
    return m


# ------------------------------------------------------------------ estábulo: tábua verde-sálvia, portas holandesas, palheiro
def estabulo(estado):
    velho, n2 = estado == 'velho', estado == 'n2'
    m = M('estabulo_' + estado, 33); rd = random.Random(6)
    cor = ['#7a7f6d', '#6c705f', '#85887a', '#666a58'] if velho else ['#7b8a74', '#6f7f69', '#83917b', '#748370']
    br = '#cfc6b0' if velho else 'branco'
    d, he, zp, cy = 4.5, 2.6, 3.6, -.35

    def corpo(cx, ww, portas, tel):
        with m.em((cx, 0, 0)):
            m.caixa('pedra_e', (ww + .12, d + .12, .35), (0, cy, .17), mat='pedra', sub=.6)
            tabuas(m, ww, d, he - .3, cy, cor, .3)
            for yy in (cy - d / 2 - .03, cy + d / 2 + .03): m.prisma(cor[0], [(-ww / 2, 0), (ww / 2, 0), (0, zp - he)], .07, (0, yy, he), 'madeira', var=.04)
            m.telhado2(-ww / 2, ww / 2, cy - d / 2, cy + d / 2, he - .05, zp, 'y', .4, None, cores=tel, galbo=0 if velho else None, testeira='madeira_e' if velho else 'branco')
            if not velho and ww > 4: m.lanternim(0, cy + .3, zp - .12, .95, .95, .55, cor[0], br, cores=tel)
            for sx in (-1, 1): m.caixa(br, (.18, .18, he - .3), (sx * (ww / 2 + .02), cy - d / 2 - .02, .3 + (he - .3) / 2))
            for x in portas:
                m.caixa('#241c18', (1.0, .1, 2.0), (x, cy - d / 2 - .02, 1.0), mat='pintado', bevel=0)
                m.caixa('#5d4637' if velho else '#a8754a', (1.0, .08, 1.0), (x, cy - d / 2 - .08, .55), var=.04)
                m.caixa(br, (1.18, .08, .1), (x, cy - d / 2 - .1, 2.05))
                for q in (-.55, .55): m.caixa(br, (.1, .08, 2.0), (x + q, cy - d / 2 - .1, 1.0))
    corpo(0, 5.0, (-1.0, 1.0), TEL_VELHA if velho else TEL_ESC)
    # palheiro e viga na empena
    m.caixa('#241c18', (.9, .08, .8), (0, cy - d / 2 - .02, he + .25), mat='pintado', bevel=0)
    m.caixa('palha', (.8, .06, .7), (0, cy - d / 2 - .06, he + .25), mat='palha', var=.05)
    m.caixa(br, (1.1, .08, .09), (0, cy - d / 2 - .08, he + .7))
    m.caixa('ferro', (.05, .2, .05), (2.0, cy - d / 2 - .12, 1.9), mat='metal'); m.esf('ouro', .09, (2.0, cy - d / 2 - .25, 1.78), mat='janela', seg=7, an=5)
    m.torno('#8b8e90', [(.16, 0), (.2, .02), (.22, .28), (.2, .3), (.16, .3), (.14, .04)], (2.2, cy - d / 2 - .7, 0), 'metal', 12)
    for k in range(3): m.caixa('palha', (.8, .5, .38), (-2.2 + (k % 2) * .5, cy - d / 2 - .7 - (k // 2) * .5, .2 + (k // 2) * .38), mat='palha', var=.05)
    if velho:
        for k in range(5): m.caixa('#6f6a58', (1.3, .15, .05), (rd.uniform(-2, 2), cy - d / 2 - 1.2 - rd.random(), .03), (0, 0, rd.uniform(-40, 40)), var=.1)
        mato(m, rd, -2.4, cy - d / 2 - .3, 10, .6)
        buraco(m, -1.5, cy + .4, he + .55, 1.0, .9, (0, -18, 0))
    if n2:
        corpo(4.3, 3.6, (0,), TEL_ESC)
        cerca(m, 2.5, -6.6, 6.3, -6.6); cerca(m, 6.3, -6.6, 6.3, -2.9)
        m.caixa('madeira', (1.3, .08, .06), (4.3, -6.6, 1.0), var=.04)
    return m


TODOS = {}
for nome, fn, est in (('galinheiro', galinheiro, 'velho'), ('galinheiro_ok', galinheiro, 'ok'), ('galinheiro_n2', galinheiro, 'n2'),
                      ('chiqueiro', chiqueiro, 'velho'), ('chiqueiro_ok', chiqueiro, 'ok'), ('chiqueiro_n2', chiqueiro, 'n2'),
                      ('estabulo', estabulo, 'velho'), ('estabulo_ok', estabulo, 'ok'), ('estabulo_n2', estabulo, 'n2')):
    TODOS[nome] = (lambda f=fn, e=est: f(e))

if __name__ == '__main__':
    rodar(TODOS, cols=3, passo=12)
