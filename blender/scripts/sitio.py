# Construções do sítio no Dia 1 (layout do croqui de 2026-12-09).
# Tudo pequeno e malcuidado: tábuas faltando, telhas quebradas, cercas caídas.
# Gera um .glb por construção. Origem = centro da pegada (largura X × fundo Y),
# frente olhando para -Y (vira +Z no Godot, de frente para a câmera).
# uso: python sitio.py -- <pasta_saida> [nome ...]
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *
from pecas import *

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SAIDA = args[0] if args else '/home/claude/sitio/saida'
SO = set(args[1:])
P = dict(PAL)
P.update({
    'velha_luz': '#A39079', 'velha': '#8A7560', 'velha_sombra': '#5E5246', 'velha_escura': '#40372F',
    'celeiro_luz': '#7A4A3A', 'celeiro': '#6E3A2A', 'celeiro_sombra': '#563025',
    'cal': '#B3A28F', 'cal_suja': '#9F927F', 'barro': '#6C4127', 'escuro': '#2A2420',
    'ferrugem': '#7E5D3A', 'palha': '#B7A86D', 'palha_sombra': '#938752',
})

# CONSERTADO: versão depois do conserto (sem buracos, tábuas no lugar, portas fechadas).
CONSERTADO = False
# NIVEL: 1 = como foi construída; 2 = reformada e ampliada; 3 = casa com sobrado.
# (2026-12-12, pedido do Ozório: casa amplia 2 vezes, as outras 1 vez.)
NIVEL = 1

def cerca_nova(pts, h=1.05, cor=None):
    """Cerca de tábua nova (mourão + 2 ripas) ligando os pontos (x, y) em sequência."""
    cor = cor or P['madeira']
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        L = math.hypot(xb - xa, yb - ya); ang = math.degrees(math.atan2(yb - ya, xb - xa))
        n = max(1, round(L / 2.0))
        for k in range(n + 1):
            t = k / n
            caixa(P['madeira_casa_sombra'], (.13, .13, h + .05), (xa + (xb - xa) * t, ya + (yb - ya) * t, (h + .05) / 2), bevel=.02, var=.05)
        for z in (.45, .9):
            caixa(cor, (L, .05, .14), ((xa + xb) / 2, (ya + yb) / 2, z), rot=(0, 0, ang), bevel=.012, var=.05)

def novo():
    limpar()
    lib._mats.clear()
    lib._pecas.clear()

def chao_mato(rnd, xs, ys, n=14):
    """Tufos de capim encostados na construção (escondem a base)."""
    for _ in range(n):
        x = rnd.uniform(*xs); y = rnd.uniform(*ys)
        h = rnd.uniform(0.25, 0.5)
        for k in range(5):
            a = k * 1.25 + rnd.uniform(-.3, .3)
            caixa(rnd.choice(['#7F9831', '#637B2C', '#96AF3E']), (0.05, 0.02, h),
                  (x + math.cos(a) * .05, y + math.sin(a) * .05, h / 2),
                  rot=(math.cos(a) * 18, math.sin(a) * 18, a * 57), bevel=0, var=0.1)

def tabuas_v(x0, x1, z0, z1, y, frente, eixo, cores, rnd, falta=0.0, tab=0.3, perfil=None, buraco=None):
    """Tábuas verticais com tons sorteados; algumas faltam (deixa ver o escuro)."""
    x = x0
    while x < x1 - 1e-3:
        w = min(tab * rnd.uniform(.85, 1.15), x1 - x)
        xm = x + w / 2
        top = perfil(xm) if perfil else z1
        if buraco and buraco(xm):
            top = z0 + (top - z0) * rnd.uniform(.25, .6)
        if rnd.random() >= falta and top - z0 > 0.03:
            h = (top - z0) * rnd.uniform(.97, 1.0)
            c = rnd.choice(cores)
            ang = rnd.uniform(-1.5, 1.5)
            if eixo == 'x':
                caixa(c, (w * .93, .06, h), (xm, y + frente * .03, z0 + h / 2), rot=(0, ang, 0), bevel=.012, var=.06)
            else:
                caixa(c, (.06, w * .93, h), (y + frente * .03, xm, z0 + h / 2), rot=(ang, 0, 0), bevel=.012, var=.06)
        x += w

def telhado_velho(x0, x1, yb, zb, zc, yc, cores, rnd, falta=0.06, fileiras=6, telha=.5, esp=.08, lados=(-1, 1)):
    """Telhado de duas águas com forro escuro por baixo e telhas faltando."""
    for s in lados:
        y0 = yc + s * abs(yb - yc)
        dy, dz = yc - y0, zc - zb
        comp = math.hypot(dy, dz)
        ang = math.degrees(math.atan2(dz, abs(dy)))
        caixa(P['escuro'], (x1 - x0 - .1, comp, .04), ((x0 + x1) / 2, (y0 + yc) / 2, (zb + zc) / 2 - .02),
              rot=(-s * ang, 0, 0), bevel=0, var=0)
        passo = comp / fileiras
        for r in range(fileiras):
            t = (r + .5) / fileiras
            yy = y0 + dy * t
            zz = zb + dz * t + esp * .6
            x = x0
            while x < x1 - 1e-3:
                w = min(telha * rnd.uniform(.85, 1.15), x1 - x)
                if rnd.random() >= falta:
                    caixa(rnd.choice(cores), (w * .97, passo * 1.25, esp), (x + w / 2, yy, zz),
                          rot=(-s * (ang + 3) + rnd.uniform(-2, 2), rnd.uniform(-2, 2), 0), bevel=.012, var=.08)
                x += w

def telhado_canal(x0, x1, yb, zb, zc, yc, rnd, cor=None, fileiras=7, buracos=2, lados=(-1, 1), cap=.34):
    """Telhado de barro calmo: fileiras contínuas com capas arredondadas a cada
    ~0,34 m (ritmo de telha colonial), tom quase uniforme e poucos buracos."""
    cor = cor or P['telhado']
    alt = [P['telhado_luz'], P['telhado_sombra']]
    for s in lados:
        y0 = yc + s * abs(yb - yc)
        dy, dz = yc - y0, zc - zb
        comp = math.hypot(dy, dz)
        ang = math.degrees(math.atan2(dz, abs(dy)))
        caixa(P['escuro'], (x1 - x0 - .1, comp, .04), ((x0 + x1) / 2, (y0 + yc) / 2, (zb + zc) / 2 - .02),
              rot=(-s * ang, 0, 0), bevel=0, var=0)
        passo = comp / fileiras
        furos = set((rnd.randrange(1, fileiras - 1), rnd.randrange(1, int((x1 - x0) / cap) - 1)) for _ in range(buracos))
        for r in range(fileiras):
            t = (r + .5) / fileiras
            yy = y0 + dy * t
            zz = zb + dz * t + .05
            rot = (-s * (ang + 2.5), 0, 0)
            n = int((x1 - x0) / cap)
            w = (x1 - x0) / n
            for k in range(n):
                if (r, k) in furos:
                    continue
                c = cor if rnd.random() > .12 else rnd.choice(alt)
                x = x0 + (k + .5) * w
                caixa(c, (w * .98, passo * 1.22, .05), (x, yy, zz), rot=rot, bevel=.01, var=.035)
                caixa(c, (w * .5, passo * 1.18, .07), (x, yy, zz + .045), rot=rot, bevel=.03, seg=1, var=.035)

def agua_canal(x0, x1, y0, z0, y1, z1, rnd, cor=None, alt=None, fileiras=6, buracos=1, cap=.34, onda=.07, forro=True):
    """Uma água de telhado calmo, do beiral (y0, z0) até o alto (y1, z1).
    cap = passo das ondas (0,34 telha colonial; 0,16 chapa de zinco)."""
    cor = cor or P['telhado']
    alt = alt or [P['telhado_luz'], P['telhado_sombra']]
    dy, dz = y1 - y0, z1 - z0
    comp = math.hypot(dy, dz)
    ang = math.degrees(math.atan2(dz, abs(dy)))
    sg = 1 if dy > 0 else -1
    rot = ((ang + 2.5) * sg, 0, 0)
    if forro:
        caixa(P['escuro'], (x1 - x0 - .1, comp, .04), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2 - .02),
              rot=(ang * sg, 0, 0), bevel=0, var=0)
    passo = comp / fileiras
    n = max(1, int((x1 - x0) / cap))
    w = (x1 - x0) / n
    furos = set((rnd.randrange(0, fileiras), rnd.randrange(1, max(2, n - 1))) for _ in range(buracos))
    for r in range(fileiras):
        t = (r + .5) / fileiras
        yy = y0 + dy * t
        zz = z0 + dz * t + .04
        for k in range(n):
            if (r, k) in furos:
                continue
            c = cor if rnd.random() > .12 else rnd.choice(alt)
            x = x0 + (k + .5) * w
            caixa(c, (w * .98, passo * 1.2, .04), (x, yy, zz), rot=rot, bevel=.008, var=.03)
            caixa(c, (w * .5, passo * 1.16, onda), (x, yy, zz + onda * .55), rot=rot, bevel=min(.03, onda * .4), seg=1, var=.03)

ZINCO = dict(cor='#8A8C8E', alt=['#909294', '#848688', '#8A8478'], cap=.2, onda=.04)

def paredes_kit(cor, x0, x1, y0, y1, z0, frente, fundo, esq, dir_, esc_z=1.0, sem=0):
    """Paredes do Kenney em volta do retângulo; cada lista tem os nomes dos
    módulos, do canto esquerdo para o direito olhando de fora."""
    import kit
    W, D = x1 - x0, y1 - y0
    def lado(lista, larg):
        n = max(1, len(lista)); return larg / n / 2   # escala do módulo de 2 m
    e = lado(frente, W)
    for i, n in enumerate(frente):
        kit.peca(n, (x0 + (2 * i + 1) * e, y0 + .05, z0), 90, cor, esc=(1, e, esc_z), semente=sem + i)
    e = lado(fundo, W)
    for i, n in enumerate(fundo):
        kit.peca(n, (x1 - (2 * i + 1) * e, y1 - .05, z0), -90, cor, esc=(1, e, esc_z), semente=sem + 10 + i)
    e = lado(esq, D)
    for i, n in enumerate(esq):
        kit.peca(n, (x0 + .05, y1 - (2 * i + 1) * e, z0), 0, cor, esc=(1, e, esc_z), semente=sem + 20 + i)
    e = lado(dir_, D)
    for i, n in enumerate(dir_):
        kit.peca(n, (x1 - .05, y0 + (2 * i + 1) * e, z0), 180, cor, esc=(1, e, esc_z), semente=sem + 30 + i)

def oitao(cor, x, y0, y1, z0, z_y0, z_y1, zc=None, esp=.1):
    """Preenche o topo inclinado de uma parede lateral (meia-água ou empena)."""
    if zc is None:
        vs = [(x, y0, z0), (x, y1, z0), (x, y1, z_y1), (x, y0, z_y0)]
        vs += [(a + esp, b, c) for (a, b, c) in vs]
        fs = [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
    else:
        ym = (y0 + y1) / 2
        vs = [(x, y0, z0), (x, y1, z0), (x, ym, zc)]
        vs += [(a + esp, b, c) for (a, b, c) in vs]
        fs = [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]]
    o = malha(cor, vs, fs, var=.02)
    import bmesh as _bm
    b_ = _bm.new(); b_.from_mesh(o.data); _bm.ops.recalc_face_normals(b_, faces=b_.faces); b_.to_mesh(o.data); b_.free()
    return o

def uma_agua(x0, x1, y_baixo, y_alto, z_baixo, z_alto, cores, rnd, falta=0.05, telha=.5, fil=4, esp=.07):
    prof = abs(y_alto - y_baixo)
    ang = math.degrees(math.atan2(z_alto - z_baixo, prof))
    sg = 1 if y_alto > y_baixo else -1
    caixa(P['escuro'], (x1 - x0 - .1, math.hypot(prof, z_alto - z_baixo), .04),
          ((x0 + x1) / 2, (y_baixo + y_alto) / 2, (z_baixo + z_alto) / 2 - .03), rot=(sg * ang, 0, 0), bevel=0, var=0)
    for r in range(fil):
        t = (r + .5) / fil
        y = y_baixo + (y_alto - y_baixo) * t
        z = z_baixo + (z_alto - z_baixo) * t + .05
        x = x0
        while x < x1 - 1e-3:
            w = min(telha * rnd.uniform(.85, 1.15), x1 - x)
            if rnd.random() >= falta:
                caixa(rnd.choice(cores), (w * .97, prof / fil * 1.3, esp), (x + w / 2, y, z),
                      rot=(sg * (ang + 3) + rnd.uniform(-2, 2), rnd.uniform(-2, 2), 0), bevel=.012, var=.08)
            x += w

def empena(x, y0, y1, z0, zc, cor, sx):
    vs = [(x, y0, z0), (x, y1, z0), (x, (y0 + y1) / 2, zc), (x + sx * .08, y0, z0), (x + sx * .08, y1, z0), (x + sx * .08, (y0 + y1) / 2, zc)]
    malha(cor, vs, [[0, 2, 1], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], var=.02)

def janela_velha(cx, y, cz, rnd, w=.7, h=.85, frente=-1, eixo='x', quebrada=False, tabua=False):
    # vidro, moldura gasta e (às vezes) uma veneziana caída ou tábua pregada
    def b(cor, tam, d, z, dx=0.0, rot=(0, 0, 0), mat='pintado', var=.05, bevel=.015):
        if eixo == 'x':
            return caixa(cor, tam, (cx + dx, y + frente * d, z), rot=rot, mat=mat, var=var, bevel=bevel)
        return caixa(cor, (tam[1], tam[0], tam[2]), (y + frente * d, cx + dx, z), rot=(rot[1], rot[0], rot[2]), mat=mat, var=var, bevel=bevel)
    b(P['escuro'] if quebrada else P['vidro'], (w, .04, h), 0, cz, mat='pintado' if quebrada else 'janela', var=.02)
    m = P['cal_suja']; e = .08
    b(m, (w + 2 * e, .09, e), .04, cz + h / 2 + e / 2)
    b(m, (w + 2 * e + .1, .12, e), .05, cz - h / 2 - e / 2)
    b(m, (e, .09, h), .04, cz, dx=-w / 2 - e / 2)
    b(m, (e, .09, h), .04, cz, dx=w / 2 + e / 2)
    b(m, (.05, .05, h), .03, cz)
    b(P['velha'], (w * .5, .05, h), .06, cz, dx=-(w / 2 + e + w * .27), var=.05)
    # a veneziana da direita pendurada por uma dobradiça só
    b(P['velha_luz'], (w * .5, .05, h), .09, cz - .12, dx=(w / 2 + e + w * .3), rot=(0, 14, 0), var=.05)
    if tabua:
        b(P['velha_luz'], (w + .3, .05, .16), .1, cz + .1, rot=(0, -12, 0))
        b(P['velha'], (w + .3, .05, .16), .11, cz - .2, rot=(0, 9, 0))

# ======================================================================= casa
def casa():
    """Casa pequena de madeira (7 × 6 com a varanda), onde mora a avó."""
    novo(); rnd = random.Random(31)
    W = 6.6; hw = W / 2
    YF, YB = -1.3, 3.0          # frente e fundos do corpo
    BASE, TOPO, CUME = .22, 2.45, 4.25
    yc = (YF + YB) / 2
    caixa(P['pedra'], (W + .15, YB - YF + .15, BASE), (0, yc, BASE / 2), bevel=.04, var=.03)
    pedras_muro(-hw - .07, hw + .07, 0, BASE, YF - .07, frente=-1, eixo='x', rnd=rnd, tam=.24, prof=.05)
    caixa(P['cal'], (W - .1, YB - YF - .1, TOPO - BASE), (0, yc, (TOPO + BASE) / 2), bevel=0, var=0)
    tab = dict(cor='creme')
    for (a, b_, y, fr, ei) in [(-hw, hw, YF, -1, 'x'), (-hw, hw, YB, 1, 'x'), (YF, YB, -hw, -1, 'y'), (YF, YB, hw, 1, 'y')]:
        z = BASE; i = 0
        while z < TOPO - 1e-3:
            h = min(.26, TOPO - z)
            c = rnd.choice([P['cal'], P['cal'], P['cal_suja'], P['velha_luz']])
            if not (fr == -1 and ei == 'x' and i == 4 and rnd.random() < 1):
                if ei == 'x':
                    caixa(c, (b_ - a, .05, h * 1.08), ((a + b_) / 2, y + fr * .03, z + h / 2), rot=(fr * -6, 0, 0), bevel=.01, var=.05)
                else:
                    caixa(c, (.05, b_ - a, h * 1.08), (y + fr * .03, (a + b_) / 2, z + h / 2), rot=(0, fr * 6, 0), bevel=.01, var=.05)
            z += h; i += 1
    for sx in (-1, 1):
        for y in (YF, YB):
            caixa(P['velha'], (.2, .2, TOPO - BASE + .05), (sx * (hw + .02), y, (TOPO + BASE) / 2), bevel=.03, var=.05)
    caixa(P['velha'], (W + .12, YB - YF + .12, .14), (0, yc, TOPO - .04), bevel=.02, var=.03)
    for sx in (-1, 1):
        empena(sx * (hw - .05), YF, YB, TOPO, CUME - .05, P['cal'], sx)
        yy = YF + .15
        while yy < YB - .1:
            top = TOPO + (CUME - TOPO) * (1 - abs(yy - yc) / ((YB - YF) / 2)) - .1
            if top - TOPO > .12:
                caixa(rnd.choice([P['cal'], P['cal_suja']]), (.05, .26, top - TOPO), (sx * (hw + .07), yy, (top + TOPO) / 2), bevel=.01, var=.05)
            yy += .29
    rc = [P['telhado']] * 4 + [P['telhado_luz'], P['telhado_sombra'], P['telha_cinza']]
    telhado_velho(-hw - .4, hw + .4, YF - .4, TOPO - .3, CUME, yc, rc, rnd, falta=.05, fileiras=6)
    caixa(P['telhado_sombra'], (W + .9, .3, .18), (0, yc, CUME + .08), bevel=.05, seg=2, var=.02)
    # chaminé de tijolo nos fundos (topo ≈ 4,9)
    cx, cy = 1.9, 1.6
    for k in range(6):
        z = 3.55 + k * .22
        for (ox, oy, w, d) in [(0, -.22, .62, .2), (0, .22, .62, .2), (-.22, 0, .2, .3), (.22, 0, .2, .3)]:
            caixa(rnd.choice([P['tijolo'], P['tijolo_luz'], P['tijolo_sombra']]), (w, d, .21),
                  (cx + ox + (.015 if k % 2 else -.015), cy + oy, z + .11), bevel=.035, seg=2, var=.05)
    caixa(P['pedra_escura'], (.7, .7, .1), (cx, cy, 3.55 + 6 * .22 + .05), bevel=.02)
    # janelas e porta
    janela_velha(-2.1, YF - .06, BASE + 1.25, rnd)
    janela_velha(2.1, YF - .06, BASE + 1.25, rnd, tabua=True)
    janela_velha(.8, hw + .06, BASE + 1.25, rnd, frente=1, eixo='y')
    janela_velha(.8, -hw - .06, BASE + 1.25, rnd, frente=-1, eixo='y', quebrada=True)
    caixa(P['escuro'], (.95, .08, 1.95), (0, YF - .03, BASE + .98), bevel=0)
    caixa(P['velha'], (.9, .1, 1.88), (.05, YF - .08, BASE + .95), rot=(0, 0, 4), bevel=.02, var=.05)
    for z in (.5, 1.25):
        caixa(P['velha_luz'], (.6, .04, .5), (.05, YF - .14, BASE + z), rot=(0, 0, 4), bevel=.02, var=.05)
    for (w, h, x, z) in [(.09, 2.1, -.52, 1.02), (.09, 2.1, .52, 1.02), (1.13, .1, 0, 2.05)]:
        caixa(P['cal_suja'], (w, .12, h), (x, YF - .05, BASE + z), bevel=.02)
    # varanda: deck com tábuas faltando, pilares (um torto), guarda-corpo quebrado
    V0, V1 = YF, -2.7
    caixa(P['escuro'], (W - .2, V0 - V1, .1), (0, (V0 + V1) / 2, .07), bevel=0, var=0)
    x = -hw + .1
    while x < hw - .1:
        if rnd.random() > .08:
            caixa(rnd.choice([P['velha'], P['velha_luz'], P['madeira']]), (.3, V0 - V1, .05),
                  (x + .15, (V0 + V1) / 2, BASE - .02), rot=(rnd.uniform(-1, 1), 0, 0), bevel=.01, var=.08)
        x += .31
    caixa(P['velha'], (1.2, .38, .1), (0, V1 - .2, .05), rot=(0, 3, 0), bevel=.02, var=.05)
    pil = [-hw + .15, -1.1, 1.1, hw - .15]
    for i, px in enumerate(pil):
        inc = 5 if i == 3 else 0
        caixa(P['cal'], (.15, .15, 2.15), (px, V1 + .12, BASE + 1.07), rot=(inc, 0, 0), bevel=.03, var=.03)
    for a, b_ in zip(pil[:-1], pil[1:]):
        if a == -1.1:
            continue
        caixa(P['cal'], (b_ - a, .09, .08), ((a + b_) / 2, V1 + .12, BASE + .8), rot=(0, rnd.uniform(-3, 3), 0), bevel=.015)
        n = int((b_ - a) / .24)
        for k in range(1, n):
            if rnd.random() > .3:
                caixa(P['cal_suja'], (.05, .05, .55), (a + k * (b_ - a) / n, V1 + .12, BASE + .5), rot=(0, rnd.uniform(-6, 6), 0), bevel=0, var=.04)
    caixa(P['velha'], (W, .18, .16), (0, V1 + .12, BASE + 2.2), bevel=.02)
    uma_agua(-hw - .1, hw + .1, V1 - .3, V0 + .05, BASE + 2.3, TOPO - .35, rc, rnd, falta=.07, fil=3)
    # banco, caixote de ferramentas, vaso
    caixa(P['velha'], (1.3, .4, .06), (-2.1, V0 - .32, BASE + .42), bevel=.02)
    for sx in (-1, 1):
        caixa(P['velha_sombra'], (.06, .36, .42), (-2.1 + sx * .58, V0 - .32, BASE + .2), bevel=.01)
    caixa(P['madeira'], (.9, .5, .45), (2.2, V0 - .4, BASE + .23), bevel=.03, var=.05)
    caixa(P['madeira_luz'], (.95, .55, .06), (2.2, V0 - .4, BASE + .48), rot=(0, 4, 0), bevel=.02, var=.04)
    caixa(P['velha_sombra'], (.04, .04, 1.2), (2.0, V0 - .25, BASE + .75), rot=(10, -14, 0), bevel=0)   # cabo da enxada
    caixa(P['metal_sombra'], (.22, .05, .16), (1.86, V0 - .35, BASE + 1.32), rot=(10, -14, 0), bevel=.01)
    cilindro('#B55A3A', .18, .3, (-.9, V1 + .4, BASE + .15), lados=10, r2=.23)
    esfera(P['copa'], .26, (-.9, V1 + .4, BASE + .45), seg=8, anel=6, var=.1)
    # lampião
    caixa('#3E3A36', (.16, .16, .05), (.75, YF - .3, BASE + 2.0), bevel=.01)
    caixa('#FFD36B', (.12, .12, .2), (.75, YF - .3, BASE + 1.86), bevel=.01, mat='janela')
    chao_mato(rnd, (-hw - .3, hw + .3), (YB + .05, YB + .4), 8)
    chao_mato(rnd, (-hw - .4, -hw - .1), (YF, YB), 5)
    chao_mato(rnd, (hw + .1, hw + .4), (YF, YB), 5)
    return finalizar('Casa', escurece_base=.2), dict(alvo=(0, -.5, 1.8), dist=17, orto=10)

# =================================================================== galinheiro
def galinheiro():
    """Casinha sobre pés + cercado com tela rasgada (4,5 × 5)."""
    novo(); rnd = random.Random(41)
    X0, X1, Y0, Y1 = -1.4, 1.4, .2, 2.3
    PE = .5; TOPO = 1.75; ALTO = 2.5
    for x in (X0 + .1, X1 - .1):
        for y in (Y0 + .1, Y1 - .1):
            caixa(P['velha_sombra'], (.12, .12, PE + .1), (x, y, (PE + .1) / 2), bevel=.02)
    caixa(P['velha'], (X1 - X0 + .1, Y1 - Y0 + .1, .1), (0, (Y0 + Y1) / 2, PE + .05), bevel=.02)
    cores = [P['velha'], P['velha_luz'], P['velha_sombra'], P['madeira']]
    alt = lambda y: TOPO + (ALTO - TOPO) * (y - Y0) / (Y1 - Y0)
    tabuas_v(X0, X1, PE + .1, TOPO, Y0, -1, 'x', cores, rnd, falta=.12, tab=.28, buraco=lambda x: abs(x - .6) < .2)
    tabuas_v(X0, X1, PE + .1, ALTO, Y1, 1, 'x', cores, rnd, falta=.05, tab=.28)
    for sx, xx in ((-1, X0), (1, X1)):
        tabuas_v(Y0, Y1, PE + .1, ALTO, xx, sx, 'y', cores, rnd, falta=.08, tab=.28, perfil=alt)
    caixa(P['escuro'], (X1 - X0 - .1, Y1 - Y0 - .1, TOPO - PE - .2), (0, (Y0 + Y1) / 2, (TOPO + PE) / 2), bevel=0, var=0)
    uma_agua(X0 - .25, X1 + .25, Y0 - .35, Y1 + .25, TOPO + .05, ALTO + .1, [P['telha_cinza'], P['telha_cinza_luz'], P['ferrugem'], P['telha_cinza_sombra']], rnd, falta=.12, telha=.6, fil=3)
    # portinhola pendurada e rampa
    caixa(P['escuro'], (.5, .05, .55), (-.4, Y0 - .02, PE + .4), bevel=0, var=0)
    caixa(P['velha_luz'], (.5, .05, .55), (-.68, Y0 - .2, PE + .38), rot=(0, 0, 62), bevel=.01)
    caixa(P['velha'], (.5, 1.1, .05), (-.4, Y0 - .5, PE / 2 - .02), rot=(-26, 0, 0), bevel=.01)
    for k in range(4):
        caixa(P['velha_sombra'], (.5, .04, .03), (-.4, Y0 - .1 - k * .25, PE - .1 - k * .12), rot=(-26, 0, 0), bevel=0)
    # cercado na frente: postes, travessa e tela (faixas finas), uma parte caída
    C0, C1, CY0 = -2.1, 2.1, -2.35
    postes = [(C0, CY0), (-.7, CY0), (.7, CY0), (C1, CY0), (C0, -1.0), (C1, -1.0), (C0, Y0), (C1, Y0)]
    for i, (x, y) in enumerate(postes):
        inc = (rnd.uniform(-6, 6), rnd.uniform(-6, 6), 0) if i != 2 else (0, 38, 0)
        caixa(P['velha_sombra'], (.1, .1, 1.3), (x, y, .62), rot=inc, bevel=.02, var=.06)
    def tela(xa, ya, xb, yb, caida=False):
        L = math.hypot(xb - xa, yb - ya); ang = math.degrees(math.atan2(yb - ya, xb - xa))
        if caida:
            caixa('#8C8E86', (L, 1.1, .02), ((xa + xb) / 2, (ya + yb) / 2 - .5, .03), rot=(0, 0, ang), bevel=0, var=.03)
            return
        caixa(P['velha'], (L, .06, .06), ((xa + xb) / 2, (ya + yb) / 2, 1.22), rot=(0, 0, ang), bevel=.01)
        for z in (.15, .45, .75, 1.05):
            caixa('#8C8E86', (L, .015, .015), ((xa + xb) / 2, (ya + yb) / 2, z), rot=(0, 0, ang), bevel=0, var=.03)
        n = int(L / .18)
        for k in range(n + 1):
            t = k / max(n, 1)
            caixa('#8C8E86', (.015, .015, 1.05), (xa + (xb - xa) * t, ya + (yb - ya) * t, .6), bevel=0, var=.03)
    tela(C0, CY0, -.7, CY0); tela(-.7, CY0, .7, CY0, caida=True); tela(.7, CY0, C1, CY0)
    tela(C0, CY0, C0, Y0); tela(C1, CY0, C1, -1.0)
    caixa(P['velha'], (1.0, .6, .25), (1.1, -.6, .12), bevel=.02)            # comedouro vazio
    cilindro(P['metal_sombra'], .18, .14, (-1.4, -1.6, .07), lados=10, r2=.22, mat='metal')  # bebedouro virado
    chao_mato(rnd, (C0, C1), (CY0, Y1), 18)
    return finalizar('Galinheiro', escurece_base=.2), dict(alvo=(0, 0, 1.2), dist=12, orto=7)

# ==================================================================== chiqueiro
def chiqueiro():
    """Abrigo baixo de tijolo com o telhado caído e cercado de pedra (6 × 5)."""
    novo(); rnd = random.Random(51)
    X0, X1, Y0, Y1 = -2.9, .5, .5, 2.4
    H = 1.35
    for (a, b_, y, fr, ei) in [(X0, X1, Y1, 1, 'x'), (Y0, Y1, X0, -1, 'y'), (Y0, Y1, X1, 1, 'y')]:
        pedras_muro(a, b_, 0, H, y, frente=fr, eixo=ei, rnd=rnd, tam=.3, prof=.16)
    pedras_muro(X0, -1.6, 0, H, Y0, frente=-1, eixo='x', rnd=rnd, tam=.3, prof=.16)
    pedras_muro(-.6, X1, 0, H * .7, Y0, frente=-1, eixo='x', rnd=rnd, tam=.3, prof=.16)
    caixa(P['escuro'], (X1 - X0 - .2, Y1 - Y0 - .2, H - .1), ((X0 + X1) / 2, (Y0 + Y1) / 2, H / 2), bevel=0, var=0)
    # telhado de chapas caído de um lado
    for k, x in enumerate([X0 + .4, X0 + 1.2, X0 + 2.0, X0 + 2.8]):
        caida = k >= 2
        caixa(rnd.choice([P['telha_cinza'], P['ferrugem'], P['telha_cinza_luz']]), (.8, 2.4, .04),
              (x, (Y0 + Y1) / 2 - (.3 if caida else 0), H + .25 - (.55 if caida else 0)),
              rot=(-8 + (24 if caida else 0), (14 if caida else 0), rnd.uniform(-4, 4)), bevel=.01, var=.08)
    caixa(P['velha_sombra'], (X1 - X0 + .3, .12, .12), ((X0 + X1) / 2, Y0 - .05, H + .05), rot=(0, 6, 0), bevel=.02)
    # cercado de pedra baixo com uma brecha e pedras soltas
    M = .55
    pedras_muro(-3.0, -.5, 0, M, -2.4, frente=-1, eixo='x', rnd=rnd, tam=.28, prof=.22)
    pedras_muro(.7, 3.0, 0, M * .7, -2.4, frente=-1, eixo='x', rnd=rnd, tam=.28, prof=.22)
    pedras_muro(-2.4, Y0, 0, M, -3.0, frente=-1, eixo='y', rnd=rnd, tam=.28, prof=.22)
    pedras_muro(-2.4, 2.4, 0, M, 3.0, frente=1, eixo='y', rnd=rnd, tam=.28, prof=.22)
    pedras_muro(X1 + .3, 3.0, 0, M, 2.4, frente=1, eixo='x', rnd=rnd, tam=.28, prof=.22)
    for _ in range(7):
        caixa(rnd.choice([P['pedra'], P['pedra_luz'], P['pedra_sombra']]), (rnd.uniform(.2, .32), rnd.uniform(.18, .26), .16),
              (rnd.uniform(-.4, .7), rnd.uniform(-2.9, -1.9), .08), rot=(0, 0, rnd.uniform(0, 90)), bevel=.04, seg=2)
    # cocho de madeira rachado
    caixa(P['velha'], (1.4, .45, .3), (1.6, -.9, .15), rot=(0, 0, 8), bevel=.03)
    caixa(P['escuro'], (1.25, .3, .05), (1.6, -.9, .29), rot=(0, 0, 8), bevel=0, var=0)
    chao_mato(rnd, (-2.9, 2.9), (-2.3, 2.3), 22)
    return finalizar('Chiqueiro', escurece_base=.2), dict(alvo=(0, 0, .8), dist=12, orto=8)

# ====================================================================== celeiro
def celeiro():
    """Celeiro de vacas e ovelhas (8 × 6, 5,6 m): empena na frente, portão
    emperrado e telhado furado. Montado com a frente em +X e girado no fim."""
    novo(); rnd = random.Random(61)
    DX, WY = 2.8, 3.8           # meia profundidade (X) e meia largura (Y)
    BASE, TOPO, CUME = .2, 3.2, 5.55
    caixa(P['pedra'], (2 * DX + .15, 2 * WY + .15, BASE), (0, 0, BASE / 2), bevel=.04, var=.03)
    caixa(P['escuro'], (2 * DX - .2, 2 * WY - .2, TOPO), (0, 0, TOPO / 2), bevel=0, var=0)
    cores = [P['celeiro'], P['celeiro'], P['celeiro_luz'], P['celeiro_sombra'], P['velha']]
    perfil = lambda y: TOPO + (CUME - TOPO) * (1 - abs(y) / WY)
    for sy in (-1, 1):   # laterais (beirais)
        tabuas_v(-DX, DX, BASE, TOPO, sy * WY, sy, 'x', cores, rnd, falta=.05, tab=.34,
                 buraco=(lambda x: abs(x - 1.2) < .3) if sy < 0 else None)
    tabuas_v(-WY, WY, BASE, CUME - .05, -DX, -1, 'y', cores, rnd, falta=.05, tab=.34, perfil=perfil)
    # frente (+X): tábuas em volta do portão e da janela do feno
    def frente_ok(y):
        return True
    y = -WY
    while y < WY - 1e-3:
        w = .34 * rnd.uniform(.9, 1.1)
        ym = y + w / 2
        top = perfil(ym) - .05
        porta = abs(ym) < 1.3
        z0 = BASE + 2.55 if porta else BASE
        jan = abs(ym) < .55
        segs = [(z0, top)] if not jan else [(z0, TOPO + .2), (TOPO + 1.2, top)]
        for (za, zb) in segs:
            if zb - za > .05 and rnd.random() > .04:
                caixa(rnd.choice(cores), (.06, w * .93, zb - za), (DX + .03, ym, (za + zb) / 2), rot=(rnd.uniform(-1.5, 1.5), 0, 0), bevel=.012, var=.06)
        y += w
    caixa(P['escuro'], (.05, 1.0, 1.0), (DX + .01, 0, TOPO + .7), bevel=0, var=0)
    caixa(P['feno'], (.3, .7, .35), (DX - .1, .1, TOPO + .38), bevel=.05, var=.1)
    caixa(P['velha_luz'], (.06, .5, .95), (DX + .3, -.72, TOPO + .7), rot=(50, 0, 0), bevel=.015)
    for (w, h, yy, z) in [(1.2, .1, 0, TOPO + 1.2), (1.2, .1, 0, TOPO + .2), (.1, 1.0, -.6, TOPO + .7), (.1, 1.0, .6, TOPO + .7)]:
        caixa(P['cal_suja'], (.1, w, h), (DX + .08, yy, z), bevel=.015)
    # portão de correr: trilho torto, uma folha no lugar e outra solta
    caixa(P['metal_escuro'], (.08, 4.4, .08), (DX + .14, 0, BASE + 2.65), rot=(2, 0, 0), bevel=0, mat='metal')
    caixa(P['escuro'], (.05, 2.6, 2.55), (DX + .02, 0, BASE + 1.28), bevel=0, var=0)
    for (cy, rz, rx) in [(.7, 0, 0), (-1.25, -7, -4)]:
        caixa(P['celeiro_luz'], (.08, 1.35, 2.45), (DX + .2, cy, BASE + 1.24), rot=(rx, 0, rz), bevel=.02, var=.05)
        for z in (.4, 1.24, 2.1):
            caixa(P['cal_suja'], (.05, 1.35, .1), (DX + .26, cy, BASE + z), rot=(rx, 0, rz), bevel=.01)
        caixa(P['cal_suja'], (.05, 1.6, .1), (DX + .27, cy, BASE + 1.24), rot=(rx + 60, 0, rz), bevel=.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            caixa(P['cal_suja'], (.18, .18, TOPO - BASE), (sx * (DX + .02), sy * (WY + .02), (TOPO + BASE) / 2), bevel=.03, var=.04)
    # testeiras da empena da frente
    ang = math.degrees(math.atan2(CUME - TOPO, WY))
    comp = math.hypot(CUME - TOPO, WY) + .4
    for sy in (-1, 1):
        caixa(P['cal_suja'], (.12, comp, .2), (DX + .4, sy * WY / 2, (TOPO + CUME) / 2 + .1), rot=(-sy * ang, 0, 0), bevel=.02)
    rc = [P['telha_cinza'], P['telha_cinza'], P['telha_cinza_luz'], P['telha_cinza_sombra'], P['ferrugem']]
    telhado_velho(-DX - .35, DX + .4, -WY - .35, TOPO - .15, CUME + .05, 0, rc, rnd, falta=.08, fileiras=7, telha=.6)
    caixa(P['telha_cinza_sombra'], (2 * DX + .8, .28, .16), (0, 0, CUME + .18), bevel=.04, var=.02)
    esfera(P['barro'], .16, (DX + .3, WY - .5, TOPO - .1), esc=(1, 1.2, .9), seg=8, anel=6)
    for k in range(3):
        caixa(P['palha'], (.5, .8, .35), (DX + .6 + k * .15, -WY + .8 + k * .25, .17), rot=(0, 0, rnd.uniform(-20, 20)), bevel=.08, seg=2, var=.1)
    chao_mato(rnd, (-DX - .45, -DX - .05), (-WY, WY), 12)
    chao_mato(rnd, (-DX, DX), (WY + .05, WY + .45), 6)
    chao_mato(rnd, (-DX, DX), (-WY - .45, -WY - .05), 6)
    j = finalizar('Celeiro', escurece_base=.2)
    j.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'Z'))
    return j, dict(alvo=(0, -.5, 2.3), dist=20, orto=11)

# ===================================================================== estábulo
def estabulo():
    """Estábulo de uma baia (5 × 4,5, 3,8 m), meia-água alta nos fundos."""
    novo(); rnd = random.Random(71)
    X0, X1, Y0, Y1 = -2.3, 2.3, -1.8, 2.1
    FR, FU = 2.7, 3.5
    caixa(P['escuro'], (X1 - X0 - .2, Y1 - Y0 - .2, FR - .2), (0, (Y0 + Y1) / 2, (FR - .2) / 2), bevel=0, var=0)
    cores = [P['velha'], P['velha_luz'], P['velha_sombra'], P['madeira']]
    alt = lambda y: FR + (FU - FR) * (y - Y0) / (Y1 - Y0)
    tabuas_v(X0, -.55, 0, FR, Y0, -1, 'x', cores, rnd, falta=.06, tab=.3)
    tabuas_v(1.05, X1, 0, FR, Y0, -1, 'x', cores, rnd, falta=.06, tab=.3)
    tabuas_v(-.55, 1.05, 2.25, FR, Y0, -1, 'x', cores, rnd, tab=.3)
    tabuas_v(X0, X1, 0, FU, Y1, 1, 'x', cores, rnd, falta=.04, tab=.3)
    for sx, xx in ((-1, X0), (1, X1)):
        tabuas_v(Y0, Y1, 0, FU, xx, sx, 'y', cores, rnd, falta=.06, tab=.3, perfil=alt)
    # porta holandesa: metade de cima aberta, metade de baixo torta
    caixa(P['velha_luz'], (1.5, .08, 1.1), (.25, Y0 - .06, .6), rot=(0, 3, 0), bevel=.02, var=.05)
    caixa(P['cal_suja'], (1.7, .05, .08), (.25, Y0 - .11, .6), rot=(0, 37, 0), bevel=.01)
    caixa(P['velha'], (.08, .75, 1.0), (-.6, Y0 - .45, 1.7), rot=(0, 0, 0), bevel=.02, var=.05)
    for (w, h, xx, z) in [(.12, 2.3, -.6, 1.15), (.12, 2.3, 1.1, 1.15), (1.82, .12, .25, 2.28)]:
        caixa(P['cal_suja'], (w, .12, h), (xx, Y0 - .06, z), bevel=.02)
    caixa(P['escuro'], (.5, .05, .5), (-1.55, Y0 - .02, 1.7), bevel=0, var=0)   # janelinha sem vidro
    uma_agua(X0 - .3, X1 + .3, Y0 - .45, Y1 + .3, FR, FU + .12, [P['velha'], P['velha_sombra'], P['telha_cinza'], P['velha_luz']], rnd, falta=.1, telha=.35, fil=4)
    # arreio do avô na parede e palanque de amarrar
    caixa(P['velha_sombra'], (.06, .06, .5), (1.7, Y0 - .1, 1.9), bevel=0)
    cilindro('#5B391A', .22, .07, (1.7, Y0 - .14, 1.55), rot=(90, 0, 0), lados=12)
    caixa(P['madeira_sombra'], (.4, .12, .3), (1.7, Y0 - .17, 1.3), bevel=.03)
    for xx in (-2.0, -.9):
        caixa(P['velha_sombra'], (.12, .12, 1.05), (xx, Y0 - 1.3, .52), rot=(rnd.uniform(-5, 5), 0, 0), bevel=.02)
    caixa(P['velha'], (1.4, .08, .08), (-1.45, Y0 - 1.3, .95), rot=(0, -6, 0), bevel=.01)
    chao_mato(rnd, (X0 - .3, X1 + .3), (Y1 + .05, Y1 + .4), 8)
    chao_mato(rnd, (X0 - .4, X0 - .1), (Y0, Y1), 5)
    return finalizar('Estabulo', escurece_base=.2), dict(alvo=(0, 0, 1.5), dist=14, orto=8)

# ======================================================================== ponte
def ponte():
    """Ponte de 5 m (ao longo de Y) e 1,8 de largura. 'Ponte' é o que sobrou;
    'Conserto' são as tábuas e o corrimão novos (ligar quando consertar)."""
    novo(); rnd = random.Random(81)
    L, Wd = 5.0, 1.8
    hl, hw = L / 2, Wd / 2
    Z = .32
    for sx in (-1, 1):
        cilindro(P['velha_sombra'], .11, L + .2, (sx * (hw - .15), 0, Z - .14), rot=(90, 0, 0), lados=10)
        for yy in (-hl + .2, -1.0, 1.0, hl - .2):
            cilindro(P['velha_sombra'], .1, 1.2, (sx * (hw - .15), yy, Z - .5), lados=8)
    falta = lambda y: -.9 < y < 1.0
    y = -hl
    while y < hl - 1e-3:
        w = .22
        if not falta(y + w / 2):
            caixa(rnd.choice([P['velha'], P['velha_luz'], P['madeira']]), (Wd, w * .92, .06), (rnd.uniform(-.04, .04), y + w / 2, Z), rot=(0, rnd.uniform(-1.5, 1.5), rnd.uniform(-3, 3)), bevel=.012, var=.07)
        y += w
    # tábuas soltas penduradas no buraco
    caixa(P['velha'], (Wd * .6, .2, .05), (-.4, -.75, Z - .22), rot=(38, 0, 10), bevel=.01)
    caixa(P['velha_luz'], (Wd * .7, .2, .05), (.35, .8, Z - .3), rot=(-50, 0, -8), bevel=.01)
    # corrimão: postes e travessas, quebrado no meio
    for sx in (-1, 1):
        for yy in (-hl + .1, -1.2, 1.2, hl - .1):
            caixa(P['velha_sombra'], (.1, .1, .9), (sx * (hw - .05), yy, Z + .45), rot=(rnd.uniform(-4, 4), 0, 0), bevel=.02)
        caixa(P['velha'], (.07, 1.3, .08), (sx * (hw - .05), -hl + .75, Z + .85), bevel=.01)
        caixa(P['velha'], (.07, 1.3, .08), (sx * (hw - .05), hl - .75, Z + .85), bevel=.01)
    caixa(P['velha'], (.07, 1.4, .08), (hw - .05, -.4, Z + .5), rot=(30, 0, 0), bevel=.01)
    base = finalizar('Ponte', escurece_base=.05)
    y = -1.0
    while y < 1.0:
        w = .22
        caixa(rnd.choice([P['madeira_luz'], P['madeira']]), (Wd, w * .92, .06), (0, y + w / 2, Z), bevel=.012, var=.07)
        y += w
    for sx in (-1, 1):
        caixa(P['madeira_luz'], (.07, 2.5, .08), (sx * (hw - .05), 0, Z + .85), bevel=.01)
    cons = finalizar('Conserto', escurece_base=0)
    cons.parent = None
    return [base, cons], dict(alvo=(0, 0, .3), dist=10, orto=6)

# ========================================================================= poço
def poco():
    novo(); rnd = random.Random(91)
    for k in range(16):
        a = k / 16 * math.tau
        for z in range(3):
            caixa(rnd.choice([P['pedra'], P['pedra_luz'], P['pedra_sombra']]), (.34, .2, .24),
                  (math.cos(a + z * .2) * .58, math.sin(a + z * .2) * .58, .12 + z * .24), rot=(0, 0, math.degrees(a + z * .2) + 90), bevel=.05, seg=2, var=.05)
    cilindro(P['escuro'], .5, .05, (0, 0, .62), lados=16)
    for sx in (-1, 1):
        caixa(P['velha_sombra'], (.12, .12, 1.9), (sx * .62, 0, .95), bevel=.02)
    cilindro(P['velha'], .07, 1.35, (0, 0, 1.45), rot=(0, 90, 0), lados=10)
    caixa(P['metal_sombra'], (.05, .05, .3), (.72, -.1, 1.35), bevel=0, mat='metal')
    rc = [P['telhado'], P['telhado_luz'], P['telhado_sombra']]
    for s in (-1, 1):
        caixa(rnd.choice(rc), (1.5, .62, .05), (0, s * .27, 2.05), rot=(-s * 33, 0, 0), bevel=.01, var=.06)
    caixa(P['telhado_sombra'], (1.55, .12, .12), (0, 0, 2.22), bevel=.02)
    cilindro('#6A6866', .14, .22, (.35, -.62, .76), lados=10, r2=.16, mat='metal')   # balde furado na beira
    return finalizar('Poco', escurece_base=.15), dict(alvo=(0, 0, 1), dist=6, orto=3.2)

# ================================================================ casinha do cão
def casinha():
    novo(); rnd = random.Random(95)
    caixa(P['velha'], (1.0, 1.0, .7), (0, .05, .35), bevel=.03, var=.05)
    caixa(P['escuro'], (.4, .05, .45), (0, -.47, .25), bevel=0, var=0)
    for s in (-1, 1):
        caixa(P['tijolo_luz'], (1.15, .65, .05), (0, .05 + s * .27, .88), rot=(-s * 35, 0, 0), bevel=.01, var=.06)
    caixa(P['cal_suja'], (.6, .05, .12), (0, -.48, .7), bevel=.01)
    cilindro(P['metal'], .12, .06, (.45, -.7, .03), lados=10, mat='metal')
    return finalizar('Casinha', escurece_base=.15), dict(alvo=(0, 0, .4), dist=4, orto=2)

# =============================================================== caixa de remessa
def remessa():
    novo(); rnd = random.Random(97)
    caixa(P['madeira'], (.95, .7, .55), (0, 0, .4), bevel=.03, var=.04)
    for z in (.2, .4, .6):
        caixa(P['madeira_luz'], (.97, .72, .08), (0, 0, z), bevel=.01, var=.05)
    caixa(P['madeira_luz'], (1.0, .75, .07), (0, .1, .72), rot=(-12, 0, 0), bevel=.02, var=.04)
    for sx in (-1, 1):
        caixa(P['madeira_sombra'], (.08, .08, .18), (sx * .4, 0, .09), bevel=.01)
    return finalizar('Remessa', escurece_base=.1), dict(alvo=(0, 0, .4), dist=4, orto=2)

# ================================================================ peças soltas
def pecas_soltas():
    """Peças para repetir no Godot (cercas, tocos, pedras): uma malha por objeto."""
    novo(); rnd = random.Random(99)
    objs = []
    caixa(P['velha_sombra'], (.11, .11, 1.15), (0, 0, .575), bevel=.02, var=0); objs.append(finalizar('Mourao', escurece_base=.2))
    caixa(P['velha'], (1.0, .06, .09), (0, 0, 0), bevel=.012, var=0); objs.append(finalizar('Ripa', escurece_base=0))
    caixa('#8C8E86', (1.0, .012, .012), (0, 0, 0), bevel=0, var=0); objs.append(finalizar('Arame', escurece_base=0))
    cilindro(P['velha'], .22, .35, (0, 0, .175), lados=9, r2=.19)
    cilindro(P['velha_luz'], .19, .02, (0, 0, .355), lados=9)
    for k in range(3):
        a = k * 2.1
        cilindro(P['velha_sombra'], .06, .45, (math.cos(a) * .22, math.sin(a) * .22, .05), rot=(math.sin(a) * 70, -math.cos(a) * 70, 0), lados=6, r2=.02)
    objs.append(finalizar('Toco', escurece_base=.2))
    for k, nome in enumerate(['Pedra1', 'Pedra2']):
        esfera(P['pedra'] if k else P['pedra_luz'], .3, (0, 0, .1), esc=(1.2, .9, .6) if k else (1, 1.1, .7), seg=7, anel=5, var=0)
        objs.append(finalizar(nome, escurece_base=.25))
    # pedra de passo: laje chata e irregular, quase rente ao chão
    bm_r = random.Random(7)
    vs, fs = [], []
    n = 9
    for k in range(n):
        a = k / n * math.tau
        r = .27 * bm_r.uniform(.8, 1.1)
        vs += [(math.cos(a) * r, math.sin(a) * r * .8, 0.0), (math.cos(a) * r * .9, math.sin(a) * r * .72, .05)]
    vs += [(0, 0, .055)]
    for k in range(n):
        j = (k + 1) % n
        fs.append([2 * k, 2 * j, 2 * j + 1, 2 * k + 1])
        fs.append([2 * k + 1, 2 * j + 1, 2 * n])
    o = malha(P['pedra_luz'], vs, fs, var=0)
    import bmesh as _bm
    b_ = _bm.new(); b_.from_mesh(o.data); _bm.ops.recalc_face_normals(b_, faces=b_.faces); b_.to_mesh(o.data); b_.free()
    objs.append(finalizar('PedraPasso', escurece_base=.1))
    return objs, None

# =================================================================== casa (kit)
def casa_kit():
    """Casa da avó montada com o Kenney Building Kit (paredes, janelas, porta,
    pilares, calha) recolorido: casa caiada com molduras de madeira e porta
    verde desbotada. Telhado de barro próprio, mais calmo que o da v1.
    NIVEL 2: reformada (janelas abertas, porta no prumo, telhado inteiro) e com
    um puxado da cozinha no lado oeste (atrás da bancada do avô).
    NIVEL 3: além disso, sobrado (segundo andar) e alpendre na frente toda."""
    import kit
    N = NIVEL
    novo(); rnd = random.Random(31)
    W = 6.6; hw = W / 2
    YF, YB = -1.3, 3.0
    BASE = .22
    TOPO = BASE + 2.4
    DZ = 2.5 if N >= 3 else 0.0          # altura do segundo andar
    TOPO_T = TOPO + DZ                    # topo das paredes (do último andar)
    CUME = 4.4 + DZ
    yc = (YF + YB) / 2
    D = YB - YF
    PAREDE = '#C2B49E' if N == 1 else '#D9CDB6'      # caiada de novo na reforma
    cor = kit.recolor_kenney(parede=PAREDE, moldura=P['madeira_casa'], porta='#6F7D62' if N == 1 else '#5E7A58', madeira=P['velha'] if N == 1 else P['madeira'])
    sx_f, sx_l = W / 6, D / 4            # escala dos módulos de 2 m
    caixa(P['pedra'], (W + .15, D + .15, BASE), (0, yc, BASE / 2), bevel=.04, var=.03)
    pedras_muro(-hw - .07, hw + .07, 0, BASE, YF - .07, frente=-1, eixo='x', rnd=rnd, tam=.24, prof=.05)
    def andar(z0, terreo, sem):
        # frente (lado de fora para -Y): janela | porta | janela (tapada com tábuas na casa velha)
        meio = 'wall-doorway-square' if terreo else 'wall-window-square-detailed'
        for i, n in enumerate(['wall-window-square-detailed', meio, 'wall-window-square-detailed']):
            x = -2 * sx_f + i * 2 * sx_f
            kit.peca(n, (x, YF + .05, z0), 90, cor, esc=(1, sx_f, 1), semente=sem + i)
        for i, n in enumerate(['wall', 'wall-window-square', 'wall']):
            kit.peca(n, (-2 * sx_f + i * 2 * sx_f, YB - .05, z0), -90, cor, esc=(1, sx_f, 1), semente=sem + 10 + i)
        esq = ['wall-window-square-detailed', 'wall'] if (terreo and N == 1) or not terreo else ['wall-doorway-square', 'wall']
        for i, n in enumerate(esq):
            kit.peca(n, (-hw + .05, yc - sx_l + i * 2 * sx_l, z0), 0, cor, esc=(1, sx_l, 1), semente=sem + 20 + i)
        for i, n in enumerate(['wall', 'wall-window-square-detailed']):
            kit.peca(n, (hw - .05, yc - sx_l + i * 2 * sx_l, z0), 180, cor, esc=(1, sx_l, 1), semente=sem + 30 + i)
        for sx in (-1, 1):
            for y in (YF, YB):
                kit.peca('column-thin', (sx * hw, y, z0), 0, cor, esc=(.45, .45, 1.0))
    andar(BASE, True, 0)
    if N == 1:
        kit.peca('barricade-window-b', (2 * sx_f, YF - .02, BASE), 90, cor, esc=(1, sx_f * .95, 1))
        kit.peca('barricade-window-a', (hw + .02, yc + sx_l, BASE), 180, cor, esc=(1, sx_l * .95, 1))
        # porta entreaberta e calha caída
        kit.peca('door-rotate-square-a', (.45 * sx_f, YF + .02, BASE), 90 + 28, cor)
        kit.peca('gutter-vertical-wall', (hw + .12, YF + .15, BASE), 0, cor, rot=(0, 6, 0))
    else:
        kit.peca('door-rotate-square-a', (.45 * sx_f, YF + .02, BASE), 90, cor)
        kit.peca('gutter-vertical-wall', (hw + .12, YF + .15, BASE), 0, cor)
    if N >= 3:
        # cinta de madeira entre os andares e o segundo andar
        caixa(P['madeira_casa'], (W + .12, D + .12, .16), (0, yc, TOPO + .02), bevel=.02, var=.03)
        andar(TOPO + .1, False, 50)
        # sacada de madeira na janela do meio do sobrado
        caixa(P['madeira'], (1.6, .7, .08), (0, YF - .35, TOPO + .12), bevel=.015)
        for xx in (-.75, -.25, .25, .75):
            caixa(P['madeira_casa'], (.06, .06, .8), (xx, YF - .66, TOPO + .52), bevel=.01)
        caixa(P['madeira_luz'], (1.6, .08, .08), (0, YF - .66, TOPO + .92), bevel=.01)
        for sx in (-1, 1):
            caixa(P['madeira_luz'], (.08, .7, .08), (sx * .8, YF - .33, TOPO + .92), bevel=.01)
            caixa(P['madeira_casa_sombra'], (.1, .5, .1), (sx * .7, YF - .3, TOPO - .05), rot=(-35, 0, 0), bevel=.01)
    # forro do beiral
    caixa(P['madeira_casa_sombra'], (W + .2, D + .2, .14), (0, yc, TOPO_T + .05), bevel=.02, var=.03)
    for sx in (-1, 1):
        empena(sx * (hw - .02), YF, YB, TOPO_T + .1, CUME - .1, PAREDE, sx)
    telhado_canal(-hw - .45, hw + .45, YF - .45, TOPO_T - .15, CUME, yc, rnd, fileiras=7, buracos=2 if N == 1 else 0)
    caixa(P['telhado_sombra'], (W + 1.0, .32, .2), (0, yc, CUME + .1), bevel=.06, seg=2, var=.02)
    # chaminé de tijolo nos fundos
    cx, cy = 1.9, 1.6
    for k in range(6):
        z = 3.6 + DZ + k * .22
        for (ox, oy, w, d) in [(0, -.22, .62, .2), (0, .22, .62, .2), (-.22, 0, .2, .3), (.22, 0, .2, .3)]:
            caixa(rnd.choice([P['tijolo'], P['tijolo_luz'], P['tijolo_sombra']]), (w, d, .21),
                  (cx + ox + (.015 if k % 2 else -.015), cy + oy, z + .11), bevel=.035, seg=2, var=.05)
    caixa(P['pedra_escura'], (.7, .7, .1), (cx, cy, 3.6 + DZ + 6 * .22 + .05), bevel=.02)
    # alpendre: na casa velha e na reformada só sobre a porta; no sobrado, na frente toda
    V0, V1 = YF, -2.5
    AX = hw if N >= 3 else 1.5
    caixa(P['escuro'], (2 * AX, V0 - V1, .1), (0, (V0 + V1) / 2, .07), bevel=0, var=0)
    x = -AX
    while x < AX - .05:
        if N > 1 or rnd.random() > .08:
            caixa(rnd.choice([P['velha'], P['velha'], P['velha_luz'], P['madeira']] if N == 1 else [P['madeira'], P['madeira_luz'], P['madeira']]),
                  (.3, V0 - V1, .05), (x + .15, (V0 + V1) / 2, BASE - .02), rot=((rnd.uniform(-1, 1) if N == 1 else 0), 0, 0), bevel=.01, var=.06)
        x += .31
    if N == 1:
        caixa(P['velha'], (1.2, .38, .1), (0, V1 - .2, .05), rot=(0, 3, 0), bevel=.02, var=.05)
    else:
        caixa(P['madeira'], (1.2, .38, .1), (0, V1 - .2, .05), bevel=.02, var=.05)
    colunas = (-AX + .15, AX - .15) if N < 3 else (-AX + .15, -1.15, 1.15, AX - .15)
    for i, px in enumerate(colunas):
        kit.peca('column-thin', (px, V1 + .12, BASE), 0, cor, esc=(.38, .38, .9), rot=((4 if (i and N == 1) else 0), 0, 0))
    caixa(P['madeira_casa_sombra'], (2 * AX + .1, .16, .14), (0, V1 + .12, BASE + 2.2), bevel=.02)
    telhado_canal(-AX - .2, AX + .2, V1 - .35, BASE + 2.25, BASE + 2.85, V0 + .1, rnd, fileiras=3, buracos=0, lados=(-1,), cap=.34)
    # banco encostado na parede, ao lado da janela
    caixa(P['velha'] if N == 1 else P['madeira'], (1.3, .4, .06), (-2.1, YF - .35, BASE + .42), bevel=.02)
    for sx in (-1, 1):
        caixa(P['velha_sombra'], (.06, .36, .42), (-2.1 + sx * .58, YF - .35, BASE + .2), bevel=.01)
    # coisas da varanda (KayKit): balde, lampião, pilha de tábuas para o conserto
    cor_kk = kit.recolor_mapa([('#8B5A3C', P['madeira']), ('#C8956A', P['madeira_luz']), ('#E0B48A', P['madeira_luz']),
                               ('#7A7F8C', P['metal']), ('#A8AEB8', P['metal_luz']), ('#4A4E58', P['metal_escuro']),
                               ('#F2C14E', '#FFD36B'), ('#D9453A', '#B55A3A')])
    kit.peca('bucket_metal', (-1.1, V0 - .5, BASE), 20, cor_kk, fonte='rpg', esc=(.55, .55, .55))
    kit.peca('lantern', (.8, YF - .2, BASE + 1.85), 0, cor_kk, fonte='rpg', esc=(.5, .5, .5))
    if N == 1:
        kit.peca('Wood_Planks_Stack_Small', (2.4, YF - .6, 0), 8, cor_kk, fonte='res', esc=(.6, .6, .6))
    kit.peca('Wood_Log_Stack', (hw + .7, 1.2, 0), 90, cor_kk, fonte='res', esc=(.7, .7, .7))
    vasos = [(1.15, V1 + .45)] if N == 1 else [(1.15, V1 + .45), (2.7, YF - .35), (-.95, V1 + .45)]
    for (vx, vy) in vasos:
        cilindro('#B55A3A', .18, .3, (vx, vy, BASE + .15), lados=10, r2=.23)
        esfera(P['copa'], .26, (vx, vy, BASE + .45), seg=8, anel=6, var=.1)
    if N >= 2:
        # puxado da cozinha no lado oeste: x -5,9 a -3,3 (mundo x 20,6 a 23,2), meia-água para a frente
        PX0, PX1, PY0, PY1 = -5.9, -hw, -.7, 2.8
        PT = BASE + 2.0
        corp = kit.recolor_kenney(parede=PAREDE, moldura=P['madeira_casa'], porta='#5E7A58', madeira=P['madeira'])
        caixa(P['pedra'], (PX1 - PX0 + .1, PY1 - PY0 + .1, BASE), ((PX0 + PX1) / 2, (PY0 + PY1) / 2, BASE / 2), bevel=.04, var=.03)
        ez = 2.0 / 2.4
        paredes_kit(corp, PX0, PX1 + .05, PY0, PY1, BASE, ['wall-window-square-detailed'], ['wall'],
                    ['wall', 'wall-window-square'], [], esc_z=ez, sem=80)
        oitao(PAREDE, PX0, PY0, PY1, PT, PT, PT + .55)
        caixa(P['escuro'], (PX1 - PX0 - .3, PY1 - PY0 - .3, 1.9), ((PX0 + PX1) / 2, (PY0 + PY1) / 2, BASE + .95), bevel=0, var=0)
        telhado_canal(PX0 - .35, PX1 + .05, PY0 - .45, PT - .05, PT + .62, PY1 + .25, rnd, fileiras=4, buracos=0, lados=(-1,), cap=.3)
        for y in (PY0, PY1):
            kit.peca('column-thin', (PX0, y, BASE), 0, corp, esc=(.4, .4, ez))
        # fogão a lenha: chaminezinha de tijolo no puxado
        for k in range(4):
            caixa(rnd.choice([P['tijolo'], P['tijolo_luz']]), (.36, .36, .22), (PX0 + .7, 2.2, PT + .45 + k * .22), bevel=.03, var=.05)
    chao_mato(rnd, (-hw - .3, hw + .3), (YB + .05, YB + .4), 8 if N == 1 else 3)
    if N == 1:
        chao_mato(rnd, (-hw - .4, -hw - .1), (YF, YB), 5)
    chao_mato(rnd, (hw + .1, hw + .4), (YF, YB), 4 if N == 1 else 2)
    return finalizar('Casa', escurece_base=.2), dict(alvo=(-1, -.5, 1.8 + DZ / 2), dist=17, orto=10 + DZ)

# ============================================ construções no estilo da casa (kit)
COR_KK = None
def cor_kaykit():
    import kit
    return kit.recolor_mapa([('#8B5A3C', P['madeira']), ('#C8956A', P['madeira_luz']), ('#E0B48A', P['madeira_luz']),
                             ('#7A7F8C', P['metal']), ('#A8AEB8', P['metal_luz']), ('#4A4E58', P['metal_escuro']),
                             ('#F2C14E', '#FFD36B'), ('#D9453A', '#B55A3A'), ('#3F7FBF', '#6A6866'), ('#E8E0D0', P['creme'])])

def galinheiro_kit():
    """Galinheiro caiado sobre pés (paredes baixas do Kenney), meia-água de
    zinco, portinhola caída, rampa e cercado de tela rasgada (4,5 × 5)."""
    import kit
    novo(); rnd = random.Random(41)
    AMP = NIVEL >= 2      # ampliado: casinha mais larga e funda, cercado de tela mais comprido
    X0, X1, Y0, Y1 = (-2.0, 2.0, .2, 3.2) if AMP else (-1.4, 1.4, .2, 2.3)
    PE = .5; TOPO = 1.8; ALTO = 2.45
    cor = kit.recolor_kenney(parede='#BFB19A', moldura=P['madeira_casa'], porta=P['velha'], madeira=P['velha'])
    for x in (X0 + .1, X1 - .1):
        for y in (Y0 + .1, Y1 - .1):
            caixa(P['velha_sombra'], (.12, .12, PE + .12), (x, y, (PE + .12) / 2), bevel=.02)
    caixa(P['velha'], (X1 - X0 + .1, Y1 - Y0 + .1, .1), (0, (Y0 + Y1) / 2, PE + .05), bevel=.02)
    if AMP:
        paredes_kit(cor, X0, X1, Y0, Y1, PE + .1, ['wall-low', 'wall-low', 'wall-low'], ['wall-low', 'wall-low', 'wall-low'], ['wall-low', 'wall-low'], ['wall-low', 'wall-low'], esc_z=1.0, sem=40)
        # pé do meio (a casinha ficou comprida) e segunda janelinha de tela
        for y in (Y0 + .1, Y1 - .1):
            caixa(P['madeira_sombra'], (.12, .12, PE + .12), (0, y, (PE + .12) / 2), bevel=.02)
        for (w, h, xx, z) in [(.5, .06, -1.45, PE + 1.05), (.5, .06, -1.45, PE + .65), (.06, .45, -1.7, PE + .85), (.06, .45, -1.2, PE + .85)]:
            caixa(P['madeira_luz'], (w, .06, h), (xx, Y0 - .05, z), bevel=.01)
        caixa(P['escuro'], (.42, .04, .36), (-1.45, Y0 - .02, PE + .85), bevel=0, var=0)
    else:
        paredes_kit(cor, X0, X1, Y0, Y1, PE + .1, ['wall-low', 'wall-low'], ['wall-low', 'wall-low'], ['wall-low'], ['wall-low'], esc_z=1.0, sem=40)
    z_t = PE + .1 + 1.2
    for xx, sx in ((X0, -1), (X1 - .1, 1)):
        oitao('#BFB19A', xx, Y0, Y1, z_t, z_t, ALTO - .05)
    caixa('#BFB19A', (X1 - X0, .1, ALTO - z_t), (0, Y1 - .05, (ALTO + z_t) / 2), bevel=0, var=.02)
    for sx in (-1, 1):
        for y in (Y0, Y1):
            kit.peca('column-thin', (sx * X1, y, PE + .1), 0, cor, esc=(.3, .3, .5 if y == Y0 else .78))
    caixa(P['escuro'], (X1 - X0 - .2, Y1 - Y0 - .2, 1.1), (0, (Y0 + Y1) / 2, PE + .65), bevel=0, var=0)
    agua_canal(X0 - .3, X1 + .3, Y0 - .4, z_t + .02, Y1 + .3, ALTO + .12, rnd, fileiras=4, buracos=0 if CONSERTADO else 1, **ZINCO)
    # janelinha tapada com tábuas, portinhola caída e rampa
    caixa(P['escuro'], (.5, .05, .4), (.75, Y0 - .02, PE + .85), bevel=0, var=0)
    if CONSERTADO:
        # janelinha com tela nova e portinhola fechada, tábuas novas
        for (w, h, xx, z) in [(.6, .07, .75, PE + 1.08), (.6, .07, .75, PE + .62), (.07, .5, .47, PE + .85), (.07, .5, 1.03, PE + .85)]:
            caixa(P['madeira_luz'], (w, .06, h), (xx, Y0 - .05, z), bevel=.01)
        for k in range(4):
            caixa('#8C8E86', (.012, .02, .42), (.6 + k * .1, Y0 - .04, PE + .85), bevel=0, var=.02)
        caixa(P['madeira'], (.5, .06, .6), (-.4, Y0 - .05, PE + .42), bevel=.012, var=.05)
        caixa(P['madeira_luz'], (.55, .03, .07), (-.4, Y0 - .09, PE + .42), rot=(0, 48, 0), bevel=.01)
    else:
        kit.peca('barricade-window-a', (.75, Y0 - .06, PE - .05), 90, cor, esc=(1, .3, .55))
        caixa(P['escuro'], (.5, .05, .6), (-.4, Y0 - .02, PE + .42), bevel=0, var=0)
        caixa(P['velha_luz'], (.5, .05, .55), (-.68, Y0 - .2, PE + .38), rot=(0, 0, 62), bevel=.01)
    caixa(P['velha'], (.5, 1.1, .05), (-.4, Y0 - .5, PE / 2 - .02), rot=(-26, 0, 0), bevel=.01)
    for k in range(4):
        caixa(P['velha_sombra'], (.5, .04, .03), (-.4, Y0 - .1 - k * .25, PE - .1 - k * .12), rot=(-26, 0, 0), bevel=0)
    # cercado de tela (igual à v1), com um vão caído
    C0, C1, CY0 = -2.1, 2.1, (-3.85 if AMP else -2.35)
    postes = [(C0, CY0), (-.7, CY0), (.7, CY0), (C1, CY0), (C0, -1.0), (C1, -1.0), (C0, Y0), (C1, Y0)]
    if AMP:
        postes += [(C0, -2.4), (C1, -2.4)]
    for i, (x, y) in enumerate(postes):
        inc = (rnd.uniform(-4, 4), rnd.uniform(-4, 4), 0) if (i != 2 or CONSERTADO) else (0, 38, 0)
        caixa(P['velha_sombra'], (.1, .1, 1.3), (x, y, .62), rot=inc, bevel=.02, var=.04)
    def tela(xa, ya, xb, yb, caida=False):
        L = math.hypot(xb - xa, yb - ya); ang = math.degrees(math.atan2(yb - ya, xb - xa))
        if caida:
            caixa('#8C8E86', (L, 1.1, .02), ((xa + xb) / 2, (ya + yb) / 2 - .5, .03), rot=(0, 0, ang), bevel=0, var=.03)
            return
        caixa(P['velha'], (L, .06, .06), ((xa + xb) / 2, (ya + yb) / 2, 1.22), rot=(0, 0, ang), bevel=.01)
        for z in (.15, .45, .75, 1.05):
            caixa('#8C8E86', (L, .015, .015), ((xa + xb) / 2, (ya + yb) / 2, z), rot=(0, 0, ang), bevel=0, var=.03)
        n = int(L / .18)
        for k in range(n + 1):
            t = k / max(n, 1)
            caixa('#8C8E86', (.015, .015, 1.05), (xa + (xb - xa) * t, ya + (yb - ya) * t, .6), bevel=0, var=.03)
    tela(C0, CY0, -.7, CY0); tela(-.7, CY0, .7, CY0, caida=not CONSERTADO); tela(.7, CY0, C1, CY0)
    tela(C0, CY0, C0, Y0); tela(C1, CY0, C1, -1.0 if not AMP else Y0)
    ck = cor_kaykit()
    kit.peca('Pallet_Wood', (1.1, -.6, 0), 15, ck, fonte='res', esc=(.6, .6, .6))
    kit.peca('bucket_metal', (-1.4, -1.6, 0), 0, ck, fonte='rpg', esc=(.5, .5, .5), rot=(0 if CONSERTADO else 80, 0, 0))
    if AMP:
        # poleiro de varas no cercado e ninhos de palha encostados na casinha
        for xx in (-1.2, 1.2):
            caixa(P['madeira_sombra'], (.08, .08, .9), (xx, -2.9, .45), bevel=.01)
        caixa(P['madeira'], (2.5, .07, .07), (0, -2.9, .85), bevel=.01)
        caixa(P['madeira'], (2.5, .07, .07), (0, -2.9, .5), bevel=.01)
        for k in range(3):
            caixa(P['madeira'], (.42, .38, .3), (.6 + k * .45, Y1 + .25, PE + .4), bevel=.02)
            caixa(P['palha'], (.34, .3, .08), (.6 + k * .45, Y1 + .25, PE + .57), bevel=.03, var=.1)
    chao_mato(rnd, (C0, C1), (CY0, Y1), 4 if CONSERTADO else 14)
    return finalizar('Galinheiro', escurece_base=.2), dict(alvo=(0, 0, 1.2), dist=12, orto=7)

def chiqueiro_kit():
    """Abrigo de pedra com telhado de zinco meio caído (chapas do kit) e
    cercado de pedra baixo com uma brecha (6 × 5)."""
    import kit
    novo(); rnd = random.Random(51)
    AMP = NIVEL >= 2      # ampliado: abrigo e cercado crescem para oeste
    X0, X1, Y0, Y1 = (-5.4 if AMP else -2.9), .5, .5, 2.4
    MO = -5.6 if AMP else -3.0      # muro oeste do cercado
    H = 1.35
    for (a, b_, y, fr, ei) in [(X0, X1, Y1, 1, 'x'), (Y0, Y1, X0, -1, 'y'), (Y0, Y1, X1, 1, 'y')]:
        pedras_muro(a, b_, 0, H, y, frente=fr, eixo=ei, rnd=rnd, tam=.3, prof=.16)
    if AMP:
        # segunda porta no abrigo comprido
        pedras_muro(X0, -4.1, 0, H, Y0, frente=-1, eixo='x', rnd=rnd, tam=.3, prof=.16)
        pedras_muro(-3.1, -1.6, 0, H, Y0, frente=-1, eixo='x', rnd=rnd, tam=.3, prof=.16)
    else:
        pedras_muro(X0, -1.6, 0, H, Y0, frente=-1, eixo='x', rnd=rnd, tam=.3, prof=.16)
    pedras_muro(-.6, X1, 0, H if CONSERTADO else H * .7, Y0, frente=-1, eixo='x', rnd=rnd, tam=.3, prof=.16)
    caixa(P['escuro'], (X1 - X0 - .2, Y1 - Y0 - .2, H - .1), ((X0 + X1) / 2, (Y0 + Y1) / 2, H / 2), bevel=0, var=0)
    # metade do telhado no lugar (zinco calmo) e duas chapas caídas do kit
    if CONSERTADO:
        # telhado inteiro de zinco novo e viga reta
        agua_canal(X0 - .2, X1 + .2, Y0 - .35, H + .05, Y1 + .2, H + .45, rnd, fileiras=3, buracos=0, **ZINCO)
        caixa(P['madeira'], (X1 - X0 + .3, .12, .12), ((X0 + X1) / 2, Y0 - .05, H + .05), bevel=.02)
    else:
        agua_canal(X0 - .2, -1.0, Y0 - .35, H + .05, Y1 + .2, H + .45, rnd, fileiras=3, buracos=0, **ZINCO)
        caixa(P['velha_sombra'], (X1 - X0 + .3, .12, .12), ((X0 + X1) / 2, Y0 - .05, H + .05), rot=(0, 6, 0), bevel=.02)
        zc = kit.recolor_kenney(parede='#8A8C8E', moldura='#A9ABAD', porta=P['ferrugem'], madeira=P['ferrugem'])
        kit.peca('plating-wide', (-.4, (Y0 + Y1) / 2, H - .1), 90, zc, esc=(1, .55, 1.1), rot=(0, 62, 0))
        kit.peca('plating-wide', (.9, Y0 - .3, .06), 70, zc, esc=(1, .5, 1.0), rot=(0, 86, 0))
    # cercado de pedra baixo com uma brecha e pedras soltas
    M = .55
    pedras_muro(MO, -.5, 0, M, -2.4, frente=-1, eixo='x', rnd=rnd, tam=.28, prof=.22)
    if CONSERTADO:
        # brecha fechada com uma porteirinha de madeira
        for z in (.15, .4):
            caixa(P['madeira_luz'], (1.2, .06, .1), (.1, -2.4, z), bevel=.01, var=.05)
        for xx in (-.45, .65):
            caixa(P['madeira'], (.1, .1, .6), (xx, -2.4, .3), bevel=.02)
    pedras_muro(.7, 3.0, 0, M if CONSERTADO else M * .7, -2.4, frente=-1, eixo='x', rnd=rnd, tam=.28, prof=.22)
    pedras_muro(-2.4, Y0, 0, M, MO, frente=-1, eixo='y', rnd=rnd, tam=.28, prof=.22)
    if AMP:
        # segundo cocho de pedra e lamaçal no cercado novo
        caixa(P['pedra'], (1.2, .45, .3), (-4.2, -.9, .15), bevel=.04)
        caixa(P['escuro'], (1.05, .3, .05), (-4.2, -.9, .29), bevel=0, var=0)
        esfera(P['barro'], 1.0, (-3.0, -1.6, 0), esc=(1.3, .8, .03), seg=12, anel=4, var=.05)
    pedras_muro(-2.4, 2.4, 0, M, 3.0, frente=1, eixo='y', rnd=rnd, tam=.28, prof=.22)
    pedras_muro(X1 + .3, 3.0, 0, M, 2.4, frente=1, eixo='x', rnd=rnd, tam=.28, prof=.22)
    ck = cor_kaykit()
    if not CONSERTADO:
        kit.peca('Stone_Chunks_Small', (.1, -2.4, 0), 20, ck, fonte='res', esc=(.8, .8, .8))
    caixa(P['velha'], (1.4, .45, .3), (1.6, -.9, .15), rot=(0, 0, 8), bevel=.03)
    caixa(P['escuro'], (1.25, .3, .05), (1.6, -.9, .29), rot=(0, 0, 8), bevel=0, var=0)
    kit.peca('Fuel_A_Barrel_Dirty', (2.3, .9, 0), 0, kit.recolor_mapa([('#F2B33D', P['ferrugem']), ('#E05A3A', P['ferrugem']), ('#3F7FBF', P['ferrugem']), ('#8A8C8E', P['metal_sombra']), ('#5E3A2A', P['velha_escura'])]), fonte='res', esc=(.55, .55, .55))
    chao_mato(rnd, (MO + .1, 2.9), (-2.3, 2.3), 6 if CONSERTADO else 18)
    return finalizar('Chiqueiro', escurece_base=.2), dict(alvo=(0, 0, .8), dist=12, orto=8)

def celeiro_kit():
    """Celeiro de vacas e ovelhas (8 × 6, 5,6 m) com paredes lisas do Kenney
    pintadas de vermelho celeiro, cunhais creme, portão de correr emperrado,
    janela do feno e telhado de zinco calmo. Montado com a frente em +X e
    girado no fim (como a v1)."""
    import kit
    novo(); rnd = random.Random(61)
    DX, WY = 2.8, 3.8
    BASE, TOPO, CUME = .2, 3.2, 5.55
    VER = P['celeiro']
    cor = kit.recolor_kenney(parede=VER, moldura=P['creme'], porta=P['celeiro_luz'], madeira=P['velha'])
    caixa(P['pedra'], (2 * DX + .15, 2 * WY + .15, BASE), (0, 0, BASE / 2), bevel=.04, var=.03)
    ez = (TOPO - BASE) / 2.4
    # lados (±Y) e fundos (-X) com módulos do kit; a frente (+X) é feita à mão por causa do portão largo
    paredes_kit(cor, -DX, DX, -WY, WY, BASE, ['wall', 'wall-window-square-detailed'], ['wall', 'wall-window-square'],
                ['wall', 'wall', 'wall'], [], esc_z=ez, sem=60)
    if not CONSERTADO:
        kit.peca('barricade-window-c', (DX / 2, -WY - .03, BASE), 90, cor, esc=(1, .65, ez))
    caixa(P['escuro'], (2 * DX - .3, 2 * WY - .3, TOPO - .1), (0, 0, TOPO / 2), bevel=0, var=0)
    for (ya, yb) in ((-WY, -1.3), (1.3, WY)):
        caixa(VER, (.1, yb - ya, TOPO - BASE), (DX - .05, (ya + yb) / 2, (TOPO + BASE) / 2), bevel=0, var=.02)
    caixa(VER, (.1, 2.6, TOPO - BASE - 2.55), (DX - .05, 0, (TOPO + BASE + 2.55) / 2), bevel=0, var=.02)
    # oitões vermelhos nas duas pontas
    for xx in (-DX, DX - .1):
        oitao(VER, xx, -WY, WY, TOPO, 0, 0, zc=CUME - .05)
    caixa(P['escuro'], (.05, 1.0, 1.0), (DX + .01, 0, TOPO + .7), bevel=0, var=0)
    caixa(P['feno'], (.3, .7, .35), (DX - .1, .1, TOPO + .38), bevel=.05, var=.1)
    if CONSERTADO:
        caixa(P['celeiro_luz'], (.06, .5, .95), (DX + .06, -.27, TOPO + .7), bevel=.015)
    else:
        caixa(P['velha_luz'], (.06, .5, .95), (DX + .3, -.72, TOPO + .7), rot=(50, 0, 0), bevel=.015)
    for (w, h, yy, z) in [(1.2, .1, 0, TOPO + 1.2), (1.2, .1, 0, TOPO + .2), (.1, 1.0, -.6, TOPO + .7), (.1, 1.0, .6, TOPO + .7)]:
        caixa(P['creme'], (.1, w, h), (DX + .08, yy, z), bevel=.015)
    ang = math.degrees(math.atan2(CUME - TOPO, WY))
    comp = math.hypot(CUME - TOPO, WY) + .4
    for sy in (-1, 1):
        caixa(P['creme'], (.12, comp, .2), (DX + .4, sy * WY / 2, (TOPO + CUME) / 2 + .1), rot=(-sy * ang, 0, 0), bevel=.02)
    # portão de correr: trilho torto, uma folha no lugar e outra solta
    caixa(P['metal_escuro'], (.08, 4.4, .08), (DX + .14, 0, BASE + 2.65), rot=(0 if CONSERTADO else 2, 0, 0), bevel=0, mat='metal')
    caixa(P['escuro'], (.05, 2.6, 2.55), (DX + .02, 0, BASE + 1.28), bevel=0, var=0)
    for (cy, rz, rx) in ([(.66, 0, 0), (-.66, 0, 0)] if CONSERTADO else [(.7, 0, 0), (-1.25, -7, -4)]):
        caixa(P['celeiro_luz'], (.08, 1.35, 2.45), (DX + .2, cy, BASE + 1.24), rot=(rx, 0, rz), bevel=.02, var=.04)
        for z in (.4, 1.24, 2.1):
            caixa(P['creme'], (.05, 1.35, .1), (DX + .26, cy, BASE + z), rot=(rx, 0, rz), bevel=.01)
        caixa(P['creme'], (.05, 1.6, .1), (DX + .27, cy, BASE + 1.24), rot=(rx + 60, 0, rz), bevel=.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            kit.peca('column-thin', (sx * DX, sy * WY, BASE), 0, cor, esc=(.45, .45, ez))
    agua_canal(-DX - .35, DX + .45, -WY - .4, TOPO - .15, 0, CUME + .05, rnd, fileiras=7, buracos=0 if CONSERTADO else 2, **ZINCO)
    agua_canal(-DX - .35, DX + .45, WY + .4, TOPO - .15, 0, CUME + .05, rnd, fileiras=7, buracos=0 if CONSERTADO else 1, **ZINCO)
    caixa('#6A6866', (2 * DX + .9, .28, .16), (0, 0, CUME + .18), bevel=.04, var=.02)
    ck = cor_kaykit()
    for k in range(3):
        caixa(P['palha'], (.5, .8, .35), (DX + .6 + k * .15, -WY + .8 + k * .25, .17), rot=(0, 0, rnd.uniform(-20, 20)), bevel=.08, seg=2, var=.1)
    kit.peca('Pallet_Wood_Covered_A', (DX + .8, WY - .7, 0), 10, ck, fonte='res', esc=(.7, .7, .7))
    chao_mato(rnd, (-DX - .45, -DX - .05), (-WY, WY), 10)
    if NIVEL >= 2:
        # puxado de zinco no lado leste (mundo x 42,8 a 44,8), aberto para a mangueira maior
        Y0p, Y1p, X0p, X1p = WY, WY + 2.0, -2.4, DX
        ALTO_P, BAIXO_P = 3.0, 2.25
        caixa(P['pedra'], (X1p - X0p, Y1p - Y0p, BASE), ((X0p + X1p) / 2, (Y0p + Y1p) / 2, BASE / 2), bevel=.04, var=.03)
        oitao(VER, X0p, Y0p, Y1p, 0, ALTO_P, BAIXO_P)
        oitao(VER, X1p - .1, Y0p, Y1p, 0, ALTO_P, BAIXO_P)
        caixa(VER, (X1p - X0p, .1, BAIXO_P), ((X0p + X1p) / 2, Y1p - .05, BAIXO_P / 2), bevel=0, var=.02)
        caixa(P['escuro'], (X1p - X0p - .3, Y1p - Y0p - .25, BAIXO_P - .2), ((X0p + X1p) / 2, (Y0p + Y1p) / 2, BAIXO_P / 2), bevel=0, var=0)
        # vão da porta (frente, +X) com meia-porta creme, janelinha no leste
        caixa(P['escuro'], (.05, 1.1, 1.7), (X1p + .01, Y0p + 1.0, BASE + .85), bevel=0, var=0)
        caixa(P['celeiro_luz'], (.07, 1.1, .8), (X1p + .05, Y0p + 1.0, BASE + .4), bevel=.02)
        caixa(P['creme'], (.05, 1.25, .08), (X1p + .1, Y0p + 1.0, BASE + .4), rot=(40, 0, 0), bevel=.01)
        for (yy, z, w, h) in [(Y0p + .38, BASE + .85, .1, 1.8), (Y0p + 1.62, BASE + .85, .1, 1.8), (Y0p + 1.0, BASE + 1.75, 1.35, .1)]:
            caixa(P['creme'], (.08, w, h), (X1p + .06, yy, z), bevel=.015)
        caixa(P['escuro'], (.9, .05, .6), (0, Y1p + .01, 1.5), bevel=0, var=0)
        for (xx, z, w, h) in [(0, 1.84, 1.05, .08), (0, 1.16, 1.05, .08), (-.48, 1.5, .08, .7), (.48, 1.5, .08, .7)]:
            caixa(P['creme'], (w, .06, h), (xx, Y1p + .04, z), bevel=.012)
        for xx in (X0p, X1p):
            caixa(P['creme'], (.12, .12, BAIXO_P), (xx, Y1p - .02, BAIXO_P / 2), bevel=.02)
        agua_canal(X0p - .2, X1p + .35, Y1p + .35, BAIXO_P - .05, Y0p - .1, ALTO_P + .05, rnd, fileiras=4, buracos=0, **ZINCO)
        # mangueira cresce para leste até x 45,2 (mundo): cerca nova
        cerca_nova([(6.9, 4.0), (6.9, 6.2), (2.8, 6.2), (2.8, Y1p)])
    else:
        chao_mato(rnd, (-DX, DX), (WY + .05, WY + .45), 6)
    chao_mato(rnd, (-DX, DX), (-WY - .45, -WY - .05), 6)
    j = finalizar('Celeiro', escurece_base=.2)
    j.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'Z'))
    return j, dict(alvo=(0, -.5, 2.3), dist=20, orto=11)

def estabulo_kit():
    """Estábulo de uma baia (5 × 4,5, 3,8 m): paredes do kit em madeira
    desbotada, porta holandesa, janelinha tapada e meia-água de telha."""
    import kit
    novo(); rnd = random.Random(71)
    X0, X1, Y0, Y1 = -2.3, 2.3, -1.8, 2.1
    FR, FU = 2.7, 3.5
    PAR = '#A89A84'
    cor = kit.recolor_kenney(parede=PAR, moldura=P['madeira_casa'], porta=P['velha_luz'], madeira=P['velha'])
    ez = FR / 2.4
    paredes_kit(cor, X0, X1, Y0, Y1, 0, ['wall-window-square', 'wall-doorway-square'], ['wall', 'wall'], ['wall', 'wall'], ['wall', 'wall'], esc_z=ez, sem=70)
    if not CONSERTADO:
        kit.peca('barricade-window-b', (X0 + 1.15, Y0 - .04, 0), 90, cor, esc=(1, 1.1, ez))
    for xx, sx in ((X0, -1), (X1 - .1, 1)):
        oitao(PAR, xx, Y0, Y1, FR, FR, FU)
    caixa(PAR, (X1 - X0, .1, FU - FR), (0, Y1 - .05, (FU + FR) / 2), bevel=0, var=.02)
    for sx in (-1, 1):
        for y in (Y0, Y1):
            kit.peca('column-thin', (sx * X1, y, 0), 0, cor, esc=(.4, .4, ez if y == Y0 else FU / 2.4))
    caixa(P['escuro'], (X1 - X0 - .3, Y1 - Y0 - .3, FR - .2), (0, (Y0 + Y1) / 2, (FR - .2) / 2), bevel=0, var=0)
    # porta holandesa: metade de cima aberta, metade de baixo torta
    xd = X0 + 3 * (X1 - X0) / 4
    if CONSERTADO:
        # porta holandesa nova: as duas metades no prumo
        for z in (.55, 1.6):
            caixa(P['madeira_luz'], (1.0, .08, 1.0), (xd, Y0 - .08, z), bevel=.02, var=.05)
            caixa(P['creme'], (1.2, .05, .08), (xd, Y0 - .13, z), rot=(0, 37, 0), bevel=.01)
    else:
        caixa(P['velha_luz'], (1.0, .08, 1.0), (xd, Y0 - .08, .55), rot=(0, 3, 0), bevel=.02, var=.05)
        caixa(P['creme'], (1.2, .05, .08), (xd, Y0 - .13, .55), rot=(0, 37, 0), bevel=.01)
        caixa(P['velha'], (.08, .7, .9), (xd - .55, Y0 - .42, 1.6), bevel=.02, var=.05)
    agua_canal(X0 - .3, X1 + .3, Y0 - .45, FR + .02, Y1 + .3, FU + .14, rnd, fileiras=5, buracos=0 if CONSERTADO else 1)
    # arreio do avô na parede e palanque de amarrar
    ck = cor_kaykit()
    kit.peca('rope_bundle_A', (X1 - .5, Y0 - .12, 1.4), 0, ck, fonte='rpg', esc=(.6, .6, .6), rot=(90, 0, 0))
    for xx in (-2.0, -.9):
        caixa(P['velha_sombra'], (.12, .12, 1.05), (xx, Y0 - 1.3, .52), rot=(rnd.uniform(-5, 5), 0, 0), bevel=.02)
    caixa(P['velha'], (1.4, .08, .08), (-1.45, Y0 - 1.3, .95), rot=(0, -6, 0), bevel=.01)
    if NIVEL >= 2:
        # segunda baia a leste (mundo x 50,8 a 53,4) e piquete maior
        B1 = X1 + 2.6
        paredes_kit(cor, X1 - .05, B1, Y0, Y1, 0, ['wall-doorway-square'], ['wall'], [], ['wall', 'wall'], esc_z=ez, sem=90)
        oitao(PAR, B1 - .1, Y0, Y1, FR, FR, FU)
        caixa(PAR, (B1 - X1, .1, FU - FR), ((X1 + B1) / 2, Y1 - .05, (FU + FR) / 2), bevel=0, var=.02)
        caixa(P['escuro'], (B1 - X1 - .3, Y1 - Y0 - .3, FR - .2), ((X1 + B1) / 2, (Y0 + Y1) / 2, (FR - .2) / 2), bevel=0, var=0)
        for y in (Y0, Y1):
            kit.peca('column-thin', (B1, y, 0), 0, cor, esc=(.4, .4, ez if y == Y0 else FU / 2.4))
        xd2 = (X1 + B1) / 2
        for z in (.55, 1.6):
            caixa(P['madeira_luz'], (1.0, .08, 1.0), (xd2, Y0 - .08, z), bevel=.02, var=.05)
            caixa(P['creme'], (1.2, .05, .08), (xd2, Y0 - .13, z), rot=(0, -37, 0), bevel=.01)
        agua_canal(X1 + .3, B1 + .3, Y0 - .45, FR + .02, Y1 + .3, FU + .14, rnd, fileiras=5, buracos=0)
        # selaria: sela no cavalete encostado
        caixa(P['madeira_sombra'], (.6, .1, .7), (B1 + .45, .3, .35), bevel=.02)
        caixa(P['couro'] if 'couro' in P else '#6B4226', (.5, .45, .18), (B1 + .45, .3, .78), bevel=.06, seg=2)
        cerca_nova([(3.5, -6.6), (6.3, -6.6), (6.3, -1.9), (B1, -1.9)])
    else:
        kit.peca('Wood_Log_A', (X1 + .6, 0, 0), 80, ck, fonte='res', esc=(.7, .7, .7))
    chao_mato(rnd, (X0 - .3, X1 + .3), (Y1 + .05, Y1 + .4), 8)
    chao_mato(rnd, (X0 - .4, X0 - .1), (Y0, Y1), 5)
    return finalizar('Estabulo', escurece_base=.2), dict(alvo=(0, 0, 1.5), dist=14, orto=8)

def consertado(fn):
    """Mesma construção, depois do conserto (glb *_ok, trocado no jogo)."""
    def f():
        global CONSERTADO
        CONSERTADO = True
        try:
            return fn()
        finally:
            CONSERTADO = False
    return f

def ampliado(fn, nivel=2):
    """Construção reformada e ampliada (glb *_n2, *_n3; trocada no jogo, obras.gd)."""
    def f():
        global CONSERTADO, NIVEL
        CONSERTADO, NIVEL = True, nivel
        try:
            return fn()
        finally:
            CONSERTADO, NIVEL = False, 1
    return f

# A casa do jogo (casa.glb, casa_n2.glb, casa_n3.glb) agora vem do Hunyuan3D: scripts/casas_tripo/casa_hunyuan*.py.
# Os modelos feitos aqui ficam com outro nome para não sobrescrever.
MODELOS = {'casa_kit': casa_kit, 'casa_v1': casa, 'galinheiro': galinheiro_kit, 'chiqueiro': chiqueiro_kit, 'celeiro': celeiro_kit,
           'estabulo': estabulo_kit, 'galinheiro_v1': galinheiro, 'chiqueiro_v1': chiqueiro, 'celeiro_v1': celeiro, 'estabulo_v1': estabulo, 'ponte': ponte, 'poco': poco, 'casinha': casinha, 'remessa': remessa,
           'pecas': pecas_soltas,
           'galinheiro_ok': consertado(galinheiro_kit), 'chiqueiro_ok': consertado(chiqueiro_kit),
           'celeiro_ok': consertado(celeiro_kit), 'estabulo_ok': consertado(estabulo_kit),
           'casa_kit_n2': ampliado(casa_kit, 2), 'casa_kit_n3': ampliado(casa_kit, 3),
           'galinheiro_n2': ampliado(galinheiro_kit), 'chiqueiro_n2': ampliado(chiqueiro_kit),
           'celeiro_n2': ampliado(celeiro_kit), 'estabulo_n2': ampliado(estabulo_kit)}

for nome, fn in MODELOS.items():
    if SO and nome not in SO:
        continue
    obj, previa = fn()
    objs = obj if isinstance(obj, list) else [obj]
    if previa and os.environ.get('PREVIA'):
        render_previa(os.path.join(SAIDA, 'previas', f'previa_{nome}.png'), tam=(700, 520), yaw=-18, pitch=40, **previa)
    exportar(os.path.join(SAIDA, f'{nome}.glb'), os.path.join(SAIDA, 'blend', f'{nome}.blend'), objs)
    print('ok', nome, sum(len(o.data.polygons) for o in objs))
