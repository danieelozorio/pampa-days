# Ervateira do sítio (expansão Do Erval ao Chimarrão) no kit da Vila (kit_lugares).
# Uso: python3 -I ervateira.py -- <pasta_saida> [nome ...] [--previa arquivo.png]
# Construções (vão para projeto/assets/modelos/sitio): ervateira (o velho barbaquá do avô, em ruína), ervateira_ok (nível 1),
# ervateira_n2 e ervateira_n3. Origem no x 52,2 z 24,4 do mapa; frente = -Y (sul). Cabe em x ±2,8 e y de -6 a 3,8.
# Máquinas e miudezas (vão para projeto/assets/modelos/lugares, nomes erv_*): uma peça por arquivo; o que se mexe no jogo
# (mão de pilão, engrenagem, tambor, pás) sai separado, com a origem no eixo.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M, rgb
from vila import rodar
from mathutils import Vector
from fazenda_vila import tabuas, cerca, mato

TEL = ('telha', 'telha2', 'telha3', 'telha', 'telha')
TEL_VELHA = ('#9a5c40', '#8a5038', '#7c4731', '#9a5c40', '#a56a4c')
TIJ = ['#a5553a', '#b2624a', '#96492f', '#ad5a3c', '#8d452e']
JUTA = '#c9ae7c'
ERVA = ['#6f8f3a', '#7fa043', '#5f7f33', '#8aab4d']
SECA = ['#8f9a4a', '#a0a455', '#7f8a40', '#b0ab62']


def tijolos(m, w, h, x=0, y=0, z=0, rz=0, r=None, dens=.42, cor='#8a4a34', esp=.12, passo=(.42, .17)):
    """Parede de tijolo à vista: caixa no tom do rejunte e tijolos soltos em relevo, em fiada desencontrada. Frente = -Y."""
    r = r or random.Random(int(w * 100 + h * 10))
    with m.em((x, y, z), rz):
        m.caixa(cor, (w, esp, h), (0, 0, h / 2), mat='pedra', bevel=0, var=.02, sub=.6)
        nz = max(1, round(h / passo[1])); hz = h / nz
        for k in range(nz):
            nx = max(1, round(w / passo[0])); lx = w / nx; off = .5 if k % 2 else 0
            for i in range(nx + (1 if off else 0)):
                if r.random() > dens: continue
                cx = -w / 2 + lx * (i + .5 - off); a = max(-w / 2, cx - lx / 2 + .012); b = min(w / 2, cx + lx / 2 - .012)
                if b - a < .08: continue
                m.caixa(r.choice(TIJ), (b - a, .045, hz - .028), ((a + b) / 2, -esp / 2 - .012, hz * (k + .5)), mat='pedra', bevel=.008, var=.05)


def lenha(m, x, y, z=0, w=1.2, n=4, rz=0, comp=.42):
    """Pilha de lenha com as pontas para a frente."""
    r = m.r
    with m.em((x, y, z), rz):
        for k in range(n):
            q = max(1, int(w / .17) - k % 2)
            for i in range(q):
                raio = r.uniform(.07, .088); cx = -w / 2 + (i + .5 + (k % 2) * .5) * (w / (int(w / .17)))
                m.cil(r.choice(['#7a5433', '#6b4a2e', '#8a6340']), raio, comp, (cx, comp / 2, .085 + k * .148), (90, 0, 0), 'madeira', 7, var=.1, tampa=False)
                m.cil(r.choice(['#d9b27a', '#cfa468', '#e0bd88']), raio * .96, .012, (cx, -comp / 2, .085 + k * .148), (90, 0, 0), 'madeira', 7, var=.06)


def folhas(m, x, y, z, raio, n, cores=ERVA, alto=.12, t=(.05, .1), ex=1.0, ey=1.0):
    """Monte de folhas soltas (uma face por folha, some melhor no LOD)."""
    r = m.r; vs = []; fs = []; cs = []
    for k in range(n):
        a = r.random() * math.tau; q = math.sqrt(r.random()); px = x + math.cos(a) * q * raio * ex; py = y + math.sin(a) * q * raio * ey; pz = z + alto * (1 - q * q) * r.uniform(.7, 1.1) + .015
        s = r.uniform(*t); b = r.random() * math.tau; c = rgb(r.choice(cores)) * r.uniform(.82, 1.12); i = len(vs); e1 = (math.cos(b) * s, math.sin(b) * s, r.uniform(-.02, .03)); e2 = (-math.sin(b) * s * .45, math.cos(b) * s * .45, r.uniform(-.01, .02))
        vs += [(px - e1[0], py - e1[1], pz), (px + e2[0], py + e2[1], pz + .01), (px + e1[0], py + e1[1], pz + e1[2]), (px - e2[0], py - e2[1], pz + .01)]; cs += [c * .85, c, c * 1.1, c]; fs.append([i + 3, i + 2, i + 1, i])
    m.bruto(vs, fs, [[(0, 0)] * 4] * len(fs), 'folha', 'pintado', 0, False, cs)


def monte(m, x, y, z, raio, alto, cor='#7f9a45', n=70, cores=ERVA):
    """Monte de erva solta: morrinho e folhas por cima."""
    m.torno(cor, [(raio, z), (raio * .82, z + alto * .4), (raio * .5, z + alto * .78), (raio * .18, z + alto * .97), (0, z + alto)], (x, y, 0), 'palha', 14)
    folhas(m, x, y, z, raio * .98, n, cores, alto)


def saco_aberto(m, x, y, z=0, e=1.0, cor='#7f9a45', cores=ERVA):
    r = .27 * e
    m.torno(JUTA, [(r * .82, z), (r * 1.06, z + .12 * e), (r * 1.1, z + .32 * e), (r * .96, z + .5 * e), (r * 1.04, z + .56 * e), (r * 1.08, z + .52 * e)], (x, y, 0), 'reboco', 14, .04)
    monte(m, x, y, z + .47 * e, r * .92, .13 * e, cor, 26, cores)


def saco_pe(m, x, y, z=0, e=1.0, rz=0, faixa=None):
    """Saco de juta cheio, de pé, com a boca costurada e as duas orelhas."""
    with m.em((x, y, z), rz, esc=e):
        m.torno(JUTA, [(.02, .01), (.21, 0), (.27, .1), (.28, .34), (.25, .58), (.17, .7), (.1, .73)], (0, 0, 0), 'reboco', 14, .04)
        m.caixa(JUTA, (.4, .05, .1), (0, 0, .75), mat='reboco', var=.04)
        for sx in (-1, 1): m.esf(JUTA, .055, (sx * .2, 0, .77), mat='reboco', seg=7, an=5)
        m.caixa('#7a5a34', (.36, .056, .014), (0, 0, .745), mat='pintado', bevel=0)
        if faixa: m.torno(faixa, [(.286, .24), (.292, .3), (.286, .42)], (0, 0, 0), 'pintado', 14)


def barbaqua_fora(m, x, y, r=.95, h=1.25, velho=False):
    """Forno redondo de tijolo com a boca de fogo para a frente e a grade de madeira em arco por cima."""
    rd = m.r; n = 16
    for k in range(6):
        hz = h / 6
        if velho and k > 3: continue
        for i in range(n):
            a = math.tau * (i + .5 * (k % 2)) / n
            if velho and k == 3 and rd.random() < .5: continue
            fr = abs(math.atan2(math.sin(a + math.pi / 2), math.cos(a + math.pi / 2)))
            if fr < .42 and k < 3: continue
            m.caixa(rd.choice(TIJ if not velho else ['#7d4f3c', '#8a5a45', '#6d4738', '#75604f']), (math.tau * r / n * .95, .24, hz * .93), (x + math.cos(a) * r, y + math.sin(a) * r, hz * (k + .5)), (0, 0, math.degrees(a) + 90), 'pedra', .02, .07)
    m.cil('#2a1a12', r * .9, .03, (x, y, h * (.45 if velho else .62)), mat='pintado', lados=16)
    if not velho:
        m.arco('#8d452e', .3, .46, .3, (x, y - r + .02, .32), 'pedra', n=7, blocos=True)
        m.caixa('#ff8a2a', (.5, .05, .42), (x, y - r + .16, .24), mat='janela', bevel=0)
        for k in range(3): m.cil('#5b3922', .05, .5, (x - .14 + k * .14, y - r + .1, .07), (90, 0, 0), 'madeira', 6)


def grade_barbaqua(m, x, y, z, w, d, alto=.55, folha=True):
    """Carijo: arcos de madeira roliça com varas atravessadas e os ramos secando por cima."""
    for k in range(4):
        yy = y - d / 2 + d * k / 3
        for i in range(6):
            a0, a1 = math.pi * i / 6, math.pi * (i + 1) / 6; p, q = (math.cos(a0) * w / 2, math.sin(a0) * alto), (math.cos(a1) * w / 2, math.sin(a1) * alto)
            L = math.hypot(q[0] - p[0], q[1] - p[1]); m.caixa('madeira', (L + .03, .06, .06), (x + (p[0] + q[0]) / 2, yy, z + (p[1] + q[1]) / 2), (0, -math.degrees(math.atan2(q[1] - p[1], q[0] - p[0])), 0), bevel=.01)
    for i in range(1, 7):
        a = math.pi * i / 7; m.cil('madeira_c', .022, d + .2, (x + math.cos(a) * (w / 2 + .03), y + d / 2 + .1, z + math.sin(a) * (alto + .03)), (90, 0, 0), 'madeira', 6)
    if folha:
        r = m.r; vs = []; fs = []; cs = []
        for k in range(230):
            a = math.pi * r.uniform(.1, .9); px, pz = x + math.cos(a) * (w / 2 + .06), z + math.sin(a) * (alto + .07); py = y + r.uniform(-d / 2, d / 2); t = r.uniform(.07, .13); b = r.random() * 6.28; i = len(vs); nx, nz = math.cos(a), math.sin(a)
            ux, uz = -nz, nx; e1 = (ux * math.cos(b) * t, math.sin(b) * t, uz * math.cos(b) * t); e2 = (-ux * math.sin(b) * t * .5, math.cos(b) * t * .5, -uz * math.sin(b) * t * .5); c = rgb(r.choice(ERVA + SECA[:2])) * r.uniform(.8, 1.12)
            P = (px + nx * .02, py, pz + nz * .02); vs += [tuple(P[j] - e1[j] for j in range(3)), tuple(P[j] + e2[j] for j in range(3)), tuple(P[j] + e1[j] for j in range(3)), tuple(P[j] - e2[j] for j in range(3))]; cs += [c * .85, c, c * 1.12, c]
            fs.append([i, i + 1, i + 2, i + 3])
        m.bruto(vs, fs, [[(0, 0)] * 4] * len(fs), 'folha', 'pintado', 0, False, cs)


def chamine_redonda(m, x, y, z0, z1, r=.34):
    """Chaminé redonda de tijolo, que afina para cima, com anéis e boca escura."""
    m.torno('#a5553a', [(r * 1.5, z0), (r * 1.5, z0 + .5), (r * 1.2, z0 + .6), (r * 1.05, (z0 + z1) / 2), (r * .86, z1 - .5), (r * 1.08, z1 - .42), (r * 1.08, z1 - .28), (r * .9, z1 - .2), (r * 1.02, z1), (r * .7, z1), (r * .7, z1 - .2)], (x, y, 0), 'pedra', 16)
    rd = m.r
    for k in range(int((z1 - z0) / .2)):
        z = z0 + .7 + k * .2
        if z > z1 - .6: break
        t = (z - z0) / (z1 - z0); q = r * (1.2 - .33 * t) + .004
        for i in range(12):
            if rd.random() < .3: a = math.tau * (i + .5 * (k % 2)) / 12; m.caixa(rd.choice(TIJ), (math.tau * q / 12 * .9, .04, .16), (x + math.cos(a) * q, y + math.sin(a) * q, z), (0, 0, math.degrees(a) + 90), 'pedra', .006, .05)
    m.cil('#1d1712', r * .68, .02, (x, y, z1 - .12), mat='pintado', lados=12)


def caixa_erva(m, x, y, z=0, rz=0, e=1.0):
    with m.em((x, y, z), rz, esc=e):
        m.caixa('madeira_c', (.62, .46, .4), (0, 0, .2), var=.05)
        for zz in (.05, .35): m.caixa('madeira', (.66, .5, .06), (0, 0, zz), var=.05)
        for sx in (-1, 1): m.caixa('madeira', (.07, .5, .4), (sx * .29, 0, .2), var=.05)
        m.esf('#4f7a35', .1, (0, -.24, .2), (1, .15, .6), 'pintado', 10, 6)


def carroca(m, x, y, rz=0, cheia=True):
    """Carrinho de mão de duas rodas, para levar os sacos."""
    with m.em((x, y, 0), rz):
        m.caixa('madeira', (1.0, .72, .06), (0, 0, .46))
        for sy in (-1, 1):
            for k in range(2): m.caixa('madeira_c', (1.0, .035, .1), (0, sy * .35, .54 + k * .13))
            m.caixa('madeira_e', (1.0, .05, .05), (.9, sy * .26, .48), (0, 8, 0))
            with m.em((-.1, sy * .43, .36)):
                m.torno('madeira_e', [(.3, -.03), (.36, -.03), (.36, .03), (.3, .03), (.3, -.03)], (0, 0, 0), 'madeira', 16) if False else None
                m.arco('madeira_e', .29, .36, .06, (0, 0, 0), 'madeira', 0, 360, 16); m.cil('ferro', .055, .1, (0, .05, 0), (90, 0, 0), 'metal', 8)
                for k in range(4): m.caixa('madeira', (.6, .035, .04), (0, 0, 0), (0, k * 45, 0), bevel=0)
        m.caixa('madeira_e', (.05, .05, .42), (.62, 0, .22))
        if cheia: saco_pe(m, -.25, 0, .49, .8, 15); saco_pe(m, .22, .05, .49, .75, -20)


# ------------------------------------------------------------------ as construções
def ruina():
    """O velho barbaquá do avô: forno caído, resto de parede e caibros, tomado pelo mato."""
    m = M('ervateira', 41); rd = random.Random(5)
    barbaqua_fora(m, .6, .9, 1.0, 1.2, True)
    for k in range(9): m.caixa(rd.choice(TIJ[2:]), (.26, .13, .1), (rd.uniform(-1.9, 1.9), rd.uniform(-1.3, -.3), .05), (rd.uniform(-8, 8), 0, rd.uniform(0, 180)), 'pedra', .01, .1)
    tijolos(m, 2.0, .8, -1.2, 2.4, 0, 0, rd, .5, '#75503f'); tijolos(m, 1.1, 1.3, -2.0, 1.85, 0, 90, rd, .5, '#75503f'); tijolos(m, .8, .45, .3, 2.4, 0, 0, rd, .5, '#75503f')
    for x, h, a in ((-2.0, 2.1, 4), (1.95, 1.5, -9), (1.9, .9, 14)): m.caixa('velha', (.16, .16, h), (x, 2.35 if h > 1 else -.6, h / 2), (0, a, 0), var=.1)
    for k in range(4): m.caixa(rd.choice(['velha', '#7a6a58']), (.1, 2.6, .1), (-1.6 + k * .7, .6 + rd.uniform(-.3, .3), .5 + .18 * k), (rd.uniform(20, 32), 0, rd.uniform(-24, 24)), var=.1)
    for k in range(12): m.caixa(rd.choice(TEL_VELHA), (.2, .36, .05), (rd.uniform(-2.2, 2.2), rd.uniform(-1.0, 2.1), .04), (rd.uniform(-10, 10), rd.uniform(-10, 10), rd.uniform(0, 180)), 'telha', .01, .1)
    m.cil('velha', .24, .62, (-1.2, -.7, .24), (0, 78, 20), 'madeira', 12, r2=.2); m.cil('#2a1a12', .15, .02, (-.62, -.52, .37), (0, 78, 20), 'pintado', 10)   # pilão tombado
    mato(m, rd, -1.9, .2, 14, .5); mato(m, rd, 1.8, 1.9, 12, .45); mato(m, rd, .5, 2.5, 9, .4); mato(m, rd, 1.6, -.6, 7, .3)
    folhas(m, .6, .9, .5, .85, 60, ['#5f7a3a', '#7a8a44', '#8a7a44'], .1)
    return m


def nivel1():
    """Produção artesanal: galpãozinho de tábua com telha velha, alpendre e o barbaquá de tijolo do lado de fora."""
    m = M('ervateira_ok', 42); w, d, h, cy = 4.5, 3.3, 2.35, 1.55
    y0 = cy - d / 2
    m.caixa('pedra_e', (w + .14, d + .14, .3), (0, cy, .15), mat='pedra', sub=.6)
    tabuas(m, w, d, h - .3, cy, ['#8a6142', '#7c5638', '#956b49', '#805a3c'], .3)
    m.telhado2(-w / 2, w / 2, cy - d / 2, cy + d / 2, h, 3.75, 'x', .38, None, cores=TEL_VELHA, testeira='madeira_e')
    for sx in (-1, 1): m.prisma('#7c5638', [(-d / 2, 0), (d / 2, 0), (0, 3.68 - h)], .08, (sx * (w / 2 - .04), cy, h), 'madeira', .04, 90)
    # alpendre da frente
    m.agua((-w / 2 - .2, y0 - 1.25, 1.95), (w / 2 + .2, y0 - 1.25, 1.95), (-w / 2 - .2, y0 + .02, 2.42), (w / 2 + .2, y0 + .02, 2.42), cores=TEL_VELHA)
    for x in (-w / 2 + .05, -.35, w / 2 - .05): m.caixa('madeira_e', (.13, .13, 1.98), (x, y0 - 1.12, .99)); m.caixa('madeira_e', (.5, .08, .08), (x, y0 - 1.12, 1.78), (0, 40, 0)); m.caixa('madeira_e', (.5, .08, .08), (x, y0 - 1.12, 1.78), (0, -40, 0))
    m.caixa('madeira_e', (w + .1, .12, .12), (0, y0 - 1.12, 1.98))
    m.porta(-1.1, .02, 1.05, 1.95, y0 - .03, '#6b4a2e', 'madeira_e', degrau=False); m.janela(.75, 1.4, .8, .75, y0 - .03, '#6b4a2e', 'madeira_e')
    # chaminezinha dos fundos
    m.chamine(1.55, 2.35, 2.4, 4.3, .46)
    # bancada, pilão e sacos debaixo do alpendre
    m.caixa('madeira', (1.3, .5, .07), (1.4, y0 - .42, .78)); [m.caixa('madeira_e', (.08, .4, .76), (1.4 + s * .55, y0 - .42, .38)) for s in (-1, 1)]
    saco_aberto(m, 1.15, y0 - .42, .8, .5); m.torno('terracota', [(.09, .82), (.12, .95), (.08, 1.02), (.1, 1.05)], (1.75, y0 - .4, 0), 'telha', 10)
    m.torno('madeira', [(.2, 0), (.24, .06), (.15, .3), (.22, .5), (.26, .72), (.22, .74), (.14, .5), (0, .48)], (.12, y0 - .62, 0), 'madeira', 14); m.cil('madeira_c', .035, 1.0, (.12, y0 - .6, .5), (8, 6, 0), 'madeira', 7)
    saco_pe(m, -2.0, y0 - .4, 0, .85, 20); saco_pe(m, -1.95, y0 - .85, 0, .8, -15); m.lampiao(-.35, 1.62, y0 - .03)
    # barbaquá na frente, à direita
    barbaqua_fora(m, 1.55, -2.55, .82, .95); grade_barbaqua(m, 1.55, -2.55, .95, 1.75, 1.5, .6)
    lenha(m, -1.55, -2.0, 0, 1.3, 4); lenha(m, -2.1, 3.55, 0, .9, 3)
    m.caixa('madeira', (.7, .3, .3), (-1.6, -2.75, .15), (0, 0, 12)); m.barril(2.35, -1.05)
    return m


def nivel2():
    """Pequena ervateira: galpão de tijolo e madeira, telha de barro, chaminé maior, placa e mesa de embalar."""
    m = M('ervateira_n2', 43); w, d, cy, hb, h = 5.0, 5.0, .95, 1.15, 2.95; y0 = cy - d / 2
    m.caixa('pedra_e', (w + .16, d + .16, .28), (0, cy, .14), mat='pedra', sub=.6)
    tijolos(m, w, hb, 0, y0 + .06, .1); tijolos(m, w, hb, 0, cy + d / 2 - .06, .1, 180); tijolos(m, d, hb, -w / 2 + .06, cy, .1, -90); tijolos(m, d, hb, w / 2 - .06, cy, .1, 90)
    tabuas(m, w - .1, d - .1, h - hb - .1, cy, ['#a8764c', '#98683f', '#b28055', '#9d6e46'], hb + .1)
    m.caixa('madeira_e', (w + .06, d + .06, .12), (0, cy, hb + .14))
    m.telhado2(-w / 2, w / 2, cy - d / 2, cy + d / 2, h, 4.95, 'y', .42, None, cores=TEL, testeira='branco', renda='branco')
    for yy, s in ((y0 + .04, 1), (cy + d / 2 - .04, -1)):
        m.prisma('#a8764c', [(-w / 2, 0), (w / 2, 0), (0, 4.86 - h)], .08, (0, yy, h), 'madeira', .04)
        for k in range(9): x = -2.0 + k * .5; m.caixa('#98683f', (.06, .04, (4.8 - h) * (1 - abs(x) / (w / 2)) - .05), (x, yy - .06 * s, h + (4.8 - h) * (1 - abs(x) / (w / 2)) / 2), var=.05, bevel=0)
    # óculo e viga com roldana
    m.janela(0, 3.75, .7, .6, y0 - .03, 'verde_e', 'branco', folhas=False); m.caixa('madeira_e', (.1, .8, .1), (0, y0 - .4, 4.45)); m.cil('ferro', .09, .06, (0.03, y0 - .72, 4.32), (0, 90, 0), 'metal', 10); m.cil('#c9ae7c', .015, .8, (0, y0 - .72, 3.45), mat='pintado', lados=5)
    m.lanternim(0, cy + 1.1, 4.8, .95, .95, .5, '#a8764c', 'branco', galo=False, cores=TEL)
    # portão duplo com arco de tijolo e janelas
    m.porta(-.95, .02, 1.6, 2.15, y0 - .02, 'verde_e', 'branco', dupla=True, degrau=False); m.arco('#8d452e', .92, 1.12, .12, (-.95, y0 - .03, 2.1), 'pedra', 10, 170, 9, blocos=True)
    m.janela(1.5, 1.85, .95, .95, y0 - .03, 'verde_e', 'branco', floreira=True)
    with m.em((-w / 2, cy, 0), -90): m.janela(-1.2, 1.95, .8, .9, -.02, 'verde_e', 'branco'); m.janela(1.2, 1.95, .8, .9, -.02, 'verde_e', 'branco')
    with m.em((w / 2, cy, 0), 90): m.janela(-1.3, 1.95, .8, .9, -.02, 'verde_e', 'branco')
    m.chamine(1.75, 2.45, 2.9, 5.9, .68)
    # placa da frente (a marca do jogador entra por cima dela no jogo)
    m.caixa('ouro', (2.0, .07, .62), (1.25, y0 - .12, 2.78), var=.02); m.caixa('madeira_e', (1.9, .09, .52), (1.25, y0 - .14, 2.78), var=.02)
    for sx in (-1, 1): m.caixa('ferro', (.03, .03, .3), (1.25 + sx * .8, y0 - .14, 3.18), mat='metal', bevel=0)
    m.lampiao(-2.15, 1.9, y0); m.lampiao(.35, 1.9, y0)
    # pátio
    m.toldo(1.5, 1.25, .01, .01, 'verde_e', 'branco') if False else None
    m.caixa('madeira', (1.5, .62, .07), (1.55, y0 - 1.15, .8)); [m.caixa('madeira_e', (.09, .5, .78), (1.55 + s * .62, y0 - 1.15, .39)) for s in (-1, 1)]
    for k in range(3): m.caixa(['#e9dcc0', '#dfd0ae', '#e9dcc0'][k], (.2, .13, .3), (1.1 + k * .3, y0 - 1.1, .98), (0, 0, k * 9 - 9), 'reboco', .02); m.caixa('#4f7a35', (.205, .135, .1), (1.1 + k * .3, y0 - 1.1, .97), (0, 0, k * 9 - 9), 'pintado', 0)
    saco_pe(m, 2.35, y0 - .35, 0, .9, 10); saco_pe(m, 2.35, y0 - .95, 0, .85, -30, '#4f7a35')
    caixa_erva(m, -2.2, y0 - .5, 0, 8); caixa_erva(m, -2.15, y0 - .5, .4, -6, .92); m.barril(-2.3, y0 - 1.15)
    lenha(m, -1.7, -3.25, 0, 1.4, 5); carroca(m, 1.1, -3.4, 160)
    return m


def nivel3():
    """Ervateira regional: tijolo à vista, madeira entalhada, torre do secador, chaminé redonda, expedição e jardim."""
    m = M('ervateira_n3', 44); w, d, cy, h = 5.3, 5.4, .85, 4.05; y0 = cy - d / 2
    m.caixa('pedra', (w + .2, d + .2, .34), (0, cy, .17), mat='pedra', sub=.6)
    tijolos(m, w, h - .2, 0, y0 + .06, .2, dens=.36); tijolos(m, w, h - .2, 0, cy + d / 2 - .06, .2, 180, dens=.2); tijolos(m, d, h - .2, -w / 2 + .06, cy, .2, -90, dens=.36); tijolos(m, d, h - .2, w / 2 - .06, cy, .2, 90, dens=.2)
    for sx in (-1, 1):   # cunhais e pilastras claras
        for sy in (-1, 1): m.caixa('creme', (.3, .3, h - .1), (sx * (w / 2 - .06), cy + sy * (d / 2 - .06), .2 + (h - .1) / 2), mat='reboco', var=.02, sub=.6)
    m.caixa('creme', (w + .1, d + .1, .16), (0, cy, h + .04), mat='reboco', var=.02)
    m.telhado2(-w / 2, w / 2, cy - d / 2, cy + d / 2, h + .08, 5.75, 'y', .48, None, cores=TEL, testeira='branco', renda='branco', calha=None)
    for yy, s in ((y0 + .04, 1), (cy + d / 2 - .04, -1)): m.prisma('#8a4a34', [(-w / 2, 0), (w / 2, 0), (0, 5.64 - h)], .1, (0, yy, h + .06), 'pedra', .02)
    # enxaimel entalhado na empena da frente
    with m.em((0, y0 - .03, h + .12)):
        for a, x0, z0, L in ((0, 0, .12, w - .5), (0, 0, .85, w * .55)): m.caixa('madeira_e', (L, .1, .13), (x0, 0, z0), (0, a, 0))
        for sx in (-1, 1): m.caixa('madeira_e', (.1, .1, .75), (sx * .75, 0, .48)); m.caixa('madeira_e', (.09, .09, .72), (sx * 1.12, 0, .42), (0, sx * 58, 0))
        m.caixa('madeira_e', (.12, .1, 1.7), (0, 0, .95)); m.esf('ouro', .16, (0, -.08, 1.3), (1, .4, 1), 'metal', 12, 8)
        for k in range(6): a = math.tau * k / 6; m.esf('#4f7a35', .12, (math.cos(a) * .27, -.08, 1.3 + math.sin(a) * .27), (.55, .3, 1.1), 'pintado', 8, 6, rot=(0, 90 - math.degrees(a), 0))
    # portão, janelas em arco e letreiro grande
    m.porta(-1.05, .02, 1.7, 2.2, y0 - .02, '#5b3922', 'branco', dupla=True, vidro=True, degrau=False)
    m.janela(1.0, 1.65, .75, 1.0, y0 - .03, 'verde_e', 'branco', floreira=True); m.janela(2.05, 1.65, .75, 1.0, y0 - .03, 'verde_e', 'branco', floreira=True)
    m.caixa('ouro', (3.7, .08, .66), (0, y0 - .16, 2.98), var=.02); m.caixa('madeira_e', (3.58, .1, .54), (0, y0 - .18, 2.98), var=.02)
    for sx in (-1, 1): m.lampiao(sx * 2.15, 2.95, y0 - .02)
    # segundo piso: cinta clara, janelas menores e o balcão da carga
    m.caixa('creme', (w + .08, .1, .12), (0, y0 - .02, 2.5), mat='reboco', var=.02)
    for x in (-1.75, 1.75): m.janela(x, 3.62, .62, .6, y0 - .03, 'verde_e', 'branco', folhas=False)
    m.janela(0, 3.62, .8, .6, y0 - .03, 'verde_e', 'branco', folhas=False)
    with m.em((-w / 2, cy, 0), -90):
        for x in (-1.7, 0, 1.7): m.janela(x, 1.75, .85, 1.05, -.02, 'verde_e', 'branco'); m.janela(x, 3.35, .62, .6, -.02, 'verde_e', 'branco', folhas=False)
        m.caixa('creme', (d + .08, .1, .12), (0, -.02, 2.6), mat='reboco', var=.02)
    with m.em((w / 2, cy, 0), 90):
        for x in (-1.6, .2): m.janela(x, 1.75, .85, 1.05, -.02, 'verde_e', 'branco'); m.janela(x, 3.35, .62, .6, -.02, 'verde_e', 'branco', folhas=False)
    # torre do secador com venezianas e chaminé redonda
    tz = 5.5
    m.caixa('#8a4a34', (1.7, 1.7, 1.9), (-1.35, 2.35, tz - .1), mat='pedra', sub=.5, var=.02)
    for rz in (0, 90, 180, -90):
        with m.em((-1.35, 2.35, 0), rz):
            m.caixa('#2a211b', (1.1, .04, .62), (0, -.86, tz + .42), mat='pintado', bevel=0)
            for j in range(4): m.caixa('branco', (1.1, .04, .1), (0, -.89, tz + .2 + j * .15), (32, 0, 0), bevel=0, var=.03)
            for sx in (-1, 1): m.caixa('creme', (.14, .14, 1.5), (sx * .82, -.82, tz + .1), mat='reboco', var=.02)
    m.telhado4(-2.2, -.5, 1.501, 3.2, tz + .85, tz + 1.65, .28, cores=TEL)
    chamine_redonda(m, 1.7, 2.6, 3.6, 7.9, .36)
    # expedição: plataforma, toldo, caixas e fardos
    m.caixa('madeira_c', (1.9, 1.0, .4), (1.6, y0 - .62, .2), sub=.5); [m.caixa('madeira_e', (.1, .1, .42), (1.6 + s * .9, y0 - 1.08, .21)) for s in (-1, 0, 1)]
    caixa_erva(m, 1.05, y0 - .55, .4, 6); caixa_erva(m, 1.05, y0 - .55, .8, -8, .9); saco_pe(m, 1.75, y0 - .45, .4, .85, 0, '#4f7a35'); saco_pe(m, 2.2, y0 - .5, .4, .85, 25, '#4f7a35'); saco_pe(m, 1.95, y0 - .85, .4, .7, 60)
    # jardim com cerquinha branca, erveirinhas podadas e caminho de pedra
    for x0, x1 in ((-2.65, -1.75), (-.35, .5)):
        n = max(2, round((x1 - x0) / .22))
        for k in range(n + 1): m.caixa('branco', (.07, .04, .46), (x0 + (x1 - x0) * k / n, -3.5, .23), var=.03, bevel=0)
        m.caixa('branco', (x1 - x0, .03, .06), ((x0 + x1) / 2, -3.48, .34), var=.02, bevel=0)
    for x, y in ((-2.3, -2.9), (-2.3, -2.3), (.05, -2.9)):
        m.torno('terra', [(.34, 0), (.3, .07), (0, .09)], (x, y, 0), 'pintado', 10); m.esf('#3f6b2f', .3, (x, y, .42), (1, 1, 1.05), 'pintado', 10, 8, ruga=.06); folhas(m, x, y, .42, .3, 40, ['#4f8036', '#6a9a45', '#3f6b2f'], .3)
    for k in range(4): m.vaso(-2.3 + (k % 2) * 2.35 if k < 2 else 2.45, y0 - .35 if k < 2 else -3.0, 0, .15, ['#d9453a', '#f2c14e', '#e58fb0', '#d9453a'][k], .28) if k != 3 else None
    for k in range(5): m.pedra('pedra_c', (.5, .36, .08), (-1.05 + m.r.uniform(-.12, .12), y0 - .5 - k * .52, .02), m.r.uniform(-20, 20))
    carroca(m, 1.5, -3.7, 172)
    return m


# ------------------------------------------------------------------ máquinas e peças
def forno(nv):
    """Forno do sapeco: fogão de tijolo com a boca acesa. Nível 1 tem o tacho; do 2 em diante, os mancais do tambor (erv_tambor)."""
    m = M('erv_forno%d' % nv, 60 + nv); w = 1.7 if nv == 1 else 2.1
    tijolos(m, w, .85, 0, -.45, 0, esp=.14); tijolos(m, w, .85, 0, .45, 0, 180, esp=.14, dens=.1); tijolos(m, .9, .85, -w / 2 + .07, 0, 0, -90, esp=.14); tijolos(m, .9, .85, w / 2 - .07, 0, 0, 90, esp=.14)
    m.caixa('pedra_c', (w + .1, 1.06, .09), (0, 0, .89), mat='pedra', var=.03)
    m.arco('#8d452e', .28, .42, .1, (0, -.5, .3), 'pedra', n=7, blocos=True); m.caixa('#1a100b', (.56, .06, .34), (0, -.5, .16), mat='pintado', bevel=0); m.prisma('#1a100b', [(math.cos(math.pi * i / 8) * .28, math.sin(math.pi * i / 8) * .28) for i in range(9)], .06, (0, -.5, .3), 'pintado')
    for k in range(3): m.cil('#5b3922', .05, .5, (-.15 + k * .15, -.42, .07), (90, 0, 0), 'madeira', 6)
    if nv == 1:
        m.torno('ferro', [(.3, .92), (.52, 1.0), (.62, 1.14), (.66, 1.16), (.6, 1.1), (.4, 1.0), (0, .97)], (0, 0, 0), 'metal', 18); folhas(m, 0, 0, 1.02, .5, 70, ERVA, .12)
    else:
        for sx in (-1, 1): m.caixa('ferro', (.1, .5, .5), (sx * (w / 2 - .1), 0, 1.16), mat='metal'); m.cil('metal', .12, .12, (sx * (w / 2 - .1) + .06, 0, 1.38), (0, -90, 0), 'metal', 12)
        m.caixa('metal', (.5, .5, .04), (w / 2 + .25, 0, 1.0), (0, 24, 0), 'metal', 0)
    m.torno('ferro', [(.14, .9), (.14, 2.9)], (w / 2 - .3 if nv == 1 else -w / 2 + .3, .36, 0), 'metal', 10); m.torno('ferro', [(.17, 1.7), (.17, 1.76)], (w / 2 - .3 if nv == 1 else -w / 2 + .3, .36, 0), 'metal', 10)
    return m


def tambor():
    """Tambor de ferro que gira em cima do forno (eixo X, origem no eixo)."""
    m = M('erv_tambor', 63)
    with m.em((-.75, 0, 0), ry=90):
        m.torno('#6d7074', [(.3, 0), (.42, .04), (.42, 1.46), (.3, 1.5)], (0, 0, 0), 'metal', 16); m.cil('#2a211b', .3, .02, (0, 0, 1.49), mat='pintado', lados=16); m.cil('#2a211b', .3, .02, (0, 0, -.005), mat='pintado', lados=16)
        for z in (.12, .75, 1.38): m.torno('ferro', [(.43, z - .03), (.455, z - .03), (.455, z + .03), (.43, z + .03)], (0, 0, 0), 'metal', 16)
        for k in range(8): a = math.tau * k / 8; m.caixa('#8b8e92', (.05, .03, 1.3), (math.cos(a) * .43, math.sin(a) * .43, .75), (0, 0, math.degrees(a)), 'metal', 0)
    return m


def barbaqua(nv):
    """Secador. 1: barbaquá de tijolo com a grade em arco; 2: carijo maior com exaustor; 3: secador de esteira com três andares de bandeja."""
    m = M('erv_barbaqua%d' % nv, 65 + nv)
    if nv < 3:
        w, d = (1.9, 1.5) if nv == 1 else (2.6, 1.7); hb = .6
        tijolos(m, w, hb, 0, -d / 2 + .07, 0, esp=.14); tijolos(m, w, hb, 0, d / 2 - .07, 0, 180, esp=.14, dens=.1); tijolos(m, d, hb, -w / 2 + .07, 0, 0, -90, esp=.14); tijolos(m, d, hb, w / 2 - .07, 0, 0, 90, esp=.14)
        m.caixa('#1d120c', (w - .2, d - .2, .03), (0, 0, hb - .12), mat='pintado', bevel=0)
        for x in ((0,) if nv == 1 else (-.7, .7)): m.caixa('#1a100b', (.42, .05, .32), (x, -d / 2 - .01, .2), mat='pintado', bevel=0); m.caixa('#8d452e', (.6, .1, .1), (x, -d / 2 - .02, .41), mat='pedra')
        grade_barbaqua(m, 0, 0, hb, w - .1, d - .15, .62 if nv == 1 else .75)
        if nv == 2: m.torno('ferro', [(.5, 2.2), (.16, 2.55), (.16, 3.0)], (0, 0, 0), 'metal', 12)
    else:
        w, d, h = 3.2, 1.3, 2.0
        for sx in (-1, 0, 1):
            for sy in (-1, 1): m.caixa('verde_e', (.1, .1, h), (sx * (w / 2 - .05), sy * (d / 2 - .05), h / 2), mat='metal')
        for k in range(3):
            z = .5 + k * .5; m.caixa('#8b8e92', (w - .1, d - .12, .05), (0, 0, z), mat='metal', bevel=0); folhas(m, 0, 0, z + .03, 1, 150, SECA + ERVA[:1], .05, (.05, .09), w / 2 - .15, d / 2 - .15)
            for sy in (-1, 1): m.caixa('metal', (w, .04, .12), (0, sy * (d / 2 - .02), z + .02), mat='metal', bevel=0)
        m.caixa('verde_e', (w + .1, d + .1, .1), (0, 0, h + .03), mat='metal'); m.prisma('#8b8e92', [(-.9, 0), (.9, 0), (.22, .5), (-.22, .5)], .9, (0, 0, h + .08), 'metal'); m.torno('ferro', [(.17, h + .5), (.17, 3.0)], (0, 0, 0), 'metal', 12)
        m.caixa('#ff8a2a', (.9, .04, .16), (-.7, -d / 2 - .02, .2), mat='janela', bevel=0); m.caixa('ferro', (w, d, .32), (0, 0, .18), mat='metal')
        m.cil('#f5f1e6', .12, .04, (1.2, -d / 2 - .02, 1.75), (90, 0, 0), 'pintado', 14); m.caixa('#a8332a', (.015, .02, .09), (1.2, -d / 2 - .07, 1.78), (0, 30, 0), 'pintado', 0)
    return m


def pilao():
    m = M('erv_pilao', 70); m.torno('madeira', [(.3, 0), (.36, .07), (.33, .14), (.2, .36), (.26, .5), (.36, .66), (.4, .86), (.36, .9), (.3, .84), (.2, .6), (0, .56)], (0, 0, 0), 'madeira', 18)
    for z, r in ((.1, .365), (.8, .4)): m.torno('ferro', [(r, z), (r + .012, z), (r + .012, z + .05), (r, z + .05)], (0, 0, 0), 'metal', 18)
    folhas(m, 0, 0, .66, .27, 50, SECA, .08); return m


def mao_pilao():
    m = M('erv_mao_pilao', 71); m.torno('madeira_c', [(0, 0), (.1, .02), (.12, .1), (.11, .3), (.05, .42), (.045, .95), (.1, 1.05), (.11, 1.25), (.08, 1.33), (0, 1.34)], (0, 0, 0), 'madeira', 12); return m


def soque():
    """Soque: cavalete com o cocho de madeira e cinco furos por onde sobem e descem as hastes (erv_haste), movidas pelo eixo de cames (erv_cames)."""
    m = M('erv_soque', 72); w = 2.4
    m.caixa('madeira', (w, .62, .5), (0, 0, .35), sub=.5); m.caixa('#3a2618', (w - .2, .4, .03), (0, 0, .605), mat='pintado', bevel=0); folhas(m, 0, 0, .6, 1, 110, SECA, .06, (.04, .07), w / 2 - .15, .18)
    for sx in (-1, 1):
        m.caixa('madeira_e', (.16, .5, 2.4), (sx * (w / 2 + .02), .1, 1.2)); m.caixa('madeira_e', (.2, 1.0, .14), (sx * (w / 2 + .02), .05, .07)); m.caixa('madeira_e', (.1, .1, 1.0), (sx * (w / 2 + .02), -.2, .5), (30, 0, 0))
    for z in (1.2, 1.95): m.caixa('madeira_c', (w, .1, .12), (0, -.12, z)); m.caixa('madeira_c', (w, .1, .12), (0, .12, z))
    m.caixa('madeira_e', (w + .3, .5, .12), (0, .1, 2.42)); return m


def haste():
    m = M('erv_haste', 73); m.caixa('madeira_c', (.14, .14, 1.75), (0, 0, .95)); m.caixa('ferro', (.17, .17, .22), (0, 0, .11), mat='metal'); m.caixa('madeira_e', (.12, .34, .1), (0, .16, 1.0)); return m


def cames():
    """Eixo de cames do soque (eixo X)."""
    m = M('erv_cames', 74)
    m.cil('madeira_e', .11, 2.6, (-1.3, 0, 0), (0, 90, 0), 'madeira', 12)
    for k in range(5): a = 72 * k * 2; m.caixa('madeira_c', (.12, .12, .5), (-.88 + k * .44, 0, 0), (a, 0, 0))
    return m


def moinho():
    """Moinho de pedra: base, duas mós com a caixa de madeira, moega em cima e bica por onde sai a erva moída."""
    m = M('erv_moinho', 75)
    m.caixa('madeira', (1.3, 1.3, .12), (0, 0, .66)); [m.caixa('madeira_e', (.16, .16, .62), (sx * .54, sy * .54, .31)) for sx in (-1, 1) for sy in (-1, 1)]
    m.torno('pedra', [(.55, .72), (.58, .76), (.58, .96), (.55, 1.0), (0, 1.0)], (0, 0, 0), 'pedra', 20); m.torno('madeira_c', [(.64, .72), (.64, 1.06), (.6, 1.06), (.6, .74)], (0, 0, 0), 'madeira', 20)
    for z in (.78, .98): m.torno('ferro', [(.64, z), (.652, z), (.652, z + .04), (.64, z + .04)], (0, 0, 0), 'metal', 20)
    with m.em((0, 0, 1.45)):   # moega: funil de quatro tábuas
        for rz in (0, 90, 180, -90):
            with m.em(rz=rz): m.caixa('madeira', (.62, .04, .55), (0, -.3, .22), (24, 0, 0), var=.05)
    for sx in (-1, 1): m.caixa('madeira_e', (.08, .08, .95), (sx * .5, .42, 1.2)); m.caixa('madeira_e', (.08, .08, .95), (sx * .5, -.42, 1.2))
    m.caixa('madeira_e', (1.08, .08, .08), (0, .42, 1.62)); m.caixa('madeira_e', (1.08, .08, .08), (0, -.42, 1.62)); folhas(m, 0, 0, 1.84, .33, 50, SECA, .1)
    m.caixa('madeira_c', (.3, .5, .04), (0, -.82, .78), (28, 0, 0)); [m.caixa('madeira_c', (.03, .5, .12), (sx * .15, -.82, .82), (28, 0, 0)) for sx in (-1, 1)]
    saco_aberto(m, 0, -1.12, 0, 1.05); return m


def mo():
    """Mó de cima, que gira (eixo Z, origem no centro)."""
    m = M('erv_mo', 76); m.torno('pedra_c', [(.12, .0), (.54, 0), (.56, .04), (.56, .15), (.52, .19), (.14, .19), (.12, .16)], (0, 0, 0), 'pedra', 20)
    for k in range(6): m.caixa('pedra_e', (.36, .035, .02), (.33 * math.cos(k * math.pi / 3), .33 * math.sin(k * math.pi / 3), .192), (0, 0, k * 60 + 18), 'pedra', 0)
    m.cil('ferro', .06, .5, (0, 0, 0), mat='metal', lados=10); return m


def engrenagem(nome, r, n, cor='ferro'):
    def fn():
        m = M(nome, 77); e = .09
        m.arco(cor, r * .74, r * .92, e, (0, 0, 0), 'metal', 0, 360, 24)
        for k in range(n): a = 360 / n * k; m.caixa(cor, (r * .2, e, math.tau * r / n * .48), (math.cos(math.radians(a)) * r * .98, 0, math.sin(math.radians(a)) * r * .98), (0, -a, 0), 'metal', .008)
        for k in range(5): m.caixa(cor, (r * 1.6, e * .6, r * .1), (0, 0, 0), (0, k * 36, 0), 'metal', 0)
        m.cil('ouro', r * .2, e * 1.5, (0, e * .75, 0), (90, 0, 0), 'metal', 12); return m
    return fn


def esteira():
    """Mesa da esteira (o jogo põe a correia que anda por cima, a 0,82 m)."""
    m = M('erv_esteira', 80); w = 3.0
    for sy in (-1, 1): m.caixa('verde_e', (w, .06, .16), (0, sy * .33, .78), mat='metal')
    for x in (-1.3, 0, 1.3): [m.caixa('ferro', (.07, .07, .74), (x, sy * .3, .37), mat='metal') for sy in (-1, 1)]; m.caixa('ferro', (.05, .6, .05), (x, 0, .25), mat='metal', bevel=0)
    for k in range(9): m.cil('metal', .05, .6, (-1.36 + k * .34, .3, .76), (90, 0, 0), 'metal', 8)
    m.caixa('#a8332a', (.24, .1, .3), (1.2, -.42, .7), mat='metal'); m.esf('#3fae5a', .035, (1.2, -.48, .78), mat='janela', seg=7, an=5); return m


def bancada_mistura():
    m = M('erv_bancada', 81); w = 2.0
    m.caixa('madeira_c', (w, .8, .09), (0, 0, .88), sub=.5); [m.caixa('madeira', (.1, .1, .84), (sx * (w / 2 - .1), sy * .3, .42)) for sx in (-1, 1) for sy in (-1, 1)]; m.caixa('madeira', (w - .2, .6, .05), (0, 0, .25))
    m.torno('#d9b27a', [(.16, .93), (.3, 1.0), (.36, 1.1), (.33, 1.1), (.2, .98), (0, .97)], (-.55, 0, 0), 'madeira', 18); monte(m, -.55, 0, 1.03, .28, .12, '#7f9a45', 45)
    for k, (c, f) in enumerate((('#f0c84a', '#e8b83a'), ('#7fae6a', '#5f8f4a'), ('#c98a4b', '#b8763a'))):
        x = .1 + k * .3; m.torno('#cfe0dc', [(.09, .93), (.1, 1.13), (.07, 1.16), (.075, 1.19)], (x, .2, 0), 'pintado', 12); m.cil(c, .088, .15, (x, .2, .935), mat='pintado', lados=12); m.cil('madeira', .075, .04, (x, .2, 1.18), mat='madeira', lados=10)
    m.esf('#e8c23a', .1, (.35, -.18, .95), (1.4, .7, .5), 'pintado', 9, 6, ruga=.1); m.caixa('madeira', (.4, .06, .03), (-.05, -.22, .95), (0, 0, 24)); saco_aberto(m, .55, .05, .28, .55, '#a0a455', SECA); return m


def mesa_embalagem():
    """Mesa de embalar com a balança de dois pratos, a pilha de papel e a prensa."""
    m = M('erv_embalar', 82); w = 2.0
    m.caixa('madeira', (w, .8, .09), (0, 0, .88), sub=.5); [m.caixa('madeira_e', (.1, .1, .84), (sx * (w / 2 - .1), sy * .3, .42)) for sx in (-1, 1) for sy in (-1, 1)]
    m.cil('ouro', .16, .04, (-.55, .05, .93), mat='metal', lados=14); m.cil('ouro', .025, .42, (-.55, .05, .95), mat='metal', lados=8); m.caixa('ouro', (.62, .03, .03), (-.55, .05, 1.36), mat='metal')
    for sx in (-1, 1):
        m.torno('ouro', [(0, 1.06), (.1, 1.07), (.14, 1.1)], (-.55 + sx * .3, .05, 0), 'metal', 14); [m.caixa('ferro', (.01, .01, .28), (-.55 + sx * .3 + q * .06, .05, 1.23), (0, -q * 14, 0), 'metal', 0) for q in (-1, 1)]
    monte(m, -.25, .05, 1.07, .1, .06, '#7f9a45', 14)
    for k in range(6): m.caixa(['#e9dcc0', '#dccda8'][k % 2], (.42, .3, .02), (.15, -.1, .94 + k * .02), (0, 0, m.r.uniform(-5, 5)), 'pintado', 0)
    m.caixa('ferro', (.36, .36, .06), (.68, .05, .95), mat='metal'); [m.caixa('ferro', (.05, .05, .6), (.68 + sx * .15, .05, 1.25), mat='metal') for sx in (-1, 1)]; m.caixa('ferro', (.4, .1, .08), (.68, .05, 1.56), mat='metal'); m.cil('metal', .03, .42, (.68, .05, 1.28), mat='metal', lados=8); m.caixa('metal', (.44, .04, .04), (.68, .05, 1.72), mat='metal'); m.caixa('#a8332a', (.26, .26, .05), (.68, .05, 1.27), mat='metal')
    return m


def prateleira():
    """Estante de três tábuas para os pacotes (o jogo põe os pacotes de verdade)."""
    m = M('erv_prateleira', 83); w = 2.2
    for sx in (-1, 1): m.caixa('madeira_e', (.09, .42, 2.0), (sx * (w / 2 - .04), 0, 1.0))
    for z in (.3, .85, 1.4): m.caixa('madeira_c', (w, .42, .06), (0, 0, z), sub=.6)
    m.caixa('madeira_e', (w + .14, .5, .08), (0, 0, 2.02)); m.caixa('madeira', (w - .1, .03, 1.75), (0, .2, 1.1), sub=.5)
    m.prisma('madeira_e', [(-.5, 0), (.5, 0), (.3, .16), (0, .24), (-.3, .16)], .06, (0, -.18, 2.05), 'madeira'); return m


def painel_encomendas():
    m = M('erv_quadro', 84); m.caixa('madeira_e', (1.5, .06, 1.0), (0, 0, 1.55)); m.caixa('#b98f5c', (1.36, .07, .86), (0, -.01, 1.55), mat='palha', bevel=0)
    for k, (x, z, a) in enumerate(((-.42, 1.72, 4), (.05, 1.7, -5), (.45, 1.66, 3), (-.3, 1.32, -4), (.22, 1.3, 6))):
        m.caixa(['#f5f1e6', '#f0e2b8', '#f5f1e6', '#dbe8cf', '#f5f1e6'][k], (.3, .02, .28), (x, -.055, z), (0, a, 0), 'pintado', 0); m.esf(['#c8372d', '#3f8f4a', '#c8372d', '#d9a12e', '#3f8f4a'][k], .022, (x, -.07, z + .11), mat='pintado', seg=6, an=4)
        for j in range(3): m.caixa('#6b5a45', (.2, .024, .012), (x, -.057, z + .03 - j * .055), (0, a, 0), 'pintado', 0)
    return m


def escrivaninha():
    m = M('erv_escritorio', 85); m.caixa('madeira', (1.5, .7, .07), (0, 0, .76)); [m.caixa('madeira_e', (.42, .62, .7), (sx * .5, .02, .36)) for sx in (-1, 1)]
    for sx in (-1, 1):
        for k in range(3): m.caixa('madeira', (.36, .02, .19), (sx * .5, -.3, .14 + k * .22), bevel=.01); m.esf('ouro', .02, (sx * .5, -.32, .14 + k * .22), mat='metal', seg=6, an=4)
    m.caixa('#7d2620', (.42, .3, .05), (-.1, -.05, .82), (0, 0, 8), 'pintado'); m.caixa('#f5f1e6', (.38, .27, .02), (-.1, -.05, .85), (0, 0, 8), 'pintado', 0); m.torno('ouro', [(.09, .8), (.09, .82), (.02, .84), (.02, 1.06)], (.5, .12, 0), 'metal', 10); m.torno('#2f7a50', [(.17, 1.02), (.09, 1.16), (.03, 1.18)], (.5, .12, 0), 'pintado', 12)
    m.torno('#7a4a26', [(.05, .8), (.09, .84), (.1, .9), (.07, .97), (.075, 1.0)], (-.55, -.1, 0), 'pintado', 12); m.cil('metal', .009, .26, (-.53, -.1, .9), (0, 24, 0), 'metal', 6); return m


def simples(nome, sem, fn):
    def f():
        m = M(nome, sem); fn(m); return m
    return f


def ramos(m):
    """Feixe de ramos frescos de erva-mate amarrado: hastes em leque, folhas dobradas na nervura, frente e verso com vértices próprios."""
    r = m.r; vs = []; fs = []; cs = []
    for k in range(9):
        a = (k - 4) * 7; b = r.uniform(-14, 14); comp = r.uniform(.5, .62) - abs(k - 4) * .02
        d = Vector((math.sin(math.radians(a)), math.sin(math.radians(b)) * .8, math.cos(math.radians(a)))).normalized(); base = Vector((d.x * .1, d.y * .1, .14))
        m.cil('#79553C', .013, comp + .12, tuple(base - d * .14), (-math.degrees(math.asin(d.y)), math.degrees(math.atan2(d.x, d.z)), 0), 'pintado', 5)
        for j in range(13):
            q = .2 + .8 * j / 12; o = base + d * comp * q; g = j * 2.4 + k; t = r.uniform(.19, .24) * (1.12 - q * .35)
            lado = (d.cross(Vector((0, 1, 0))).normalized() * math.cos(g) + d.cross(Vector((1, 0, 0))).normalized() * math.sin(g)); e = (lado * .85 + d * (.5 + q * .6)).normalized(); w = e.cross(d).normalized(); n = w.cross(e)
            c = rgb('#A4CC59' if j > 10 else r.choice(['#357A42', '#4a8c45', '#599447'])) * r.uniform(.92, 1.08)
            pts = [o, o + e * t * .45 + w * t * .3 + n * .012, o + e * t, o + e * t * .45 - w * t * .3 + n * .012, o + e * t * .5 - n * .008]
            for verso in (0, 1):
                i = len(vs); vs += [tuple(v - n * .003 * verso) for v in pts]; cs += [c * x * (.86 if verso else 1) for x in (.8, 1, 1.15, 1, .9)]
                for f in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)): fs.append([i + x for x in (f[::-1] if verso else f)])
    m.bruto(vs, fs, [[(0, 0)] * 3] * len(fs), 'folha', 'pintado', 0, False, cs); m.torno('#c9ae7c', [(.075, .1), (.09, .13), (.09, .17), (.075, .2)], (0, 0, 0), 'pintado', 10)


def tesoura_poda():
    """Tesoura de poda na mão do Juca: cabos de madeira, lâminas de metal. Cabo no Z (para cima = lâmina), como as outras ferramentas."""
    m = M('TesouraPoda', 90)
    for sx in (-1, 1):
        with m.em((0, 0, .12), ry=sx * 11):
            m.torno('#b98a58', [(0, -.4), (.02, -.4), (.026, -.36), (.024, -.24), (.02, -.14), (.016, -.12)], (0, 0, 0), 'pintado', 8); m.torno('#a8332a', [(.0225, -.15), (.025, -.15), (.025, -.12), (.018, -.1)], (0, 0, 0), 'pintado', 8); m.cil('#85898e', .012, .12, (0, 0, -.13), mat='metal', lados=6)
        with m.em((0, sx * .008, .12), ry=-sx * 9):
            lam = [(-.012, 0), (.026, .02), (.034, .1), (.02, .2), (0, .27), (-.006, .14)]
            m.prisma('#d5dade' if sx > 0 else '#b9bfc5', [(x * -sx, z) for x, z in lam], .012, (0, 0, 0), 'metal', 0)
    m.cil('ouro', .022, .04, (0, .02, .125), (90, 0, 0), 'metal', 10); m.torno('#85898e', [(.012, -.02), (.016, 0), (.012, .02)], (0, 0, .02), 'metal', 6)
    return m


def trofeu(nome, cor, base):
    def fn():
        m = M(nome, 91); m.caixa(base, (.26, .26, .1), (0, 0, .05)); m.caixa('ouro', (.14, .01, .05), (0, -.133, .05), mat='metal', bevel=0); m.torno(cor, [(.08, .1), (.05, .14), (.025, .2), (.03, .24), (.1, .3), (.13, .4), (.115, .48), (.125, .5), (.1, .5), (.09, .42), (0, .36)], (0, 0, 0), 'metal', 16)
        for sx in (-1, 1): m.arco(cor, .05, .07, .025, (sx * .13, 0, .4), 'metal', 0, 360, 10)
        m.cil('#d9dde0', .008, .34, (.03, 0, .34), (0, 26, 0), 'metal', 6); folhas(m, 0, 0, .46, .09, 24, ERVA, .05, (.02, .035)); return m   # é uma cuia com bomba
    return fn


def termica(m): m.torno('#2f6b45', [(.09, 0), (.1, .02), (.1, .3), (.08, .36), (.06, .38)], (0, 0, 0), 'metal', 14); m.torno('#c9ccd0', [(.065, .38), (.07, .4), (.07, .47), (.05, .49), (0, .49)], (0, 0, 0), 'metal', 12); m.arco('#c9ccd0', .06, .08, .03, (.1, 0, .2), 'metal', -90, 90, 8)


def cuia_gigante(m):
    """Cuia de festa, com bomba, para o meio da praça."""
    m.torno('#e8dcc0', [(.9, 0), (1.0, .06), (1.0, .3), (.9, .36), (0, .36)], (0, 0, 0), 'reboco', 24); m.torno('#7a4a26', [(.3, .36), (.52, .5), (.82, .85), (.95, 1.25), (.86, 1.65), (.66, 1.92), (.7, 2.1), (.78, 2.2), (.7, 2.22), (.6, 2.05), (0, 1.95)], (0, 0, 0), 'pintado', 28)
    m.torno('#d9dde0', [(.71, 2.02), (.79, 2.1), (.83, 2.24), (.77, 2.26), (.69, 2.12)], (0, 0, 0), 'metal', 28); m.torno('ouro', [(.955, 1.2), (.972, 1.22), (.955, 1.28)], (0, 0, 0), 'metal', 28)
    monte(m, -.12, 0, 2.02, .56, .34, '#7fa043', 160); m.cil('#d9dde0', .045, 1.75, (.2, 0, 1.9), (0, 27, 0), 'metal', 10); m.esf('ouro', .09, (.66, 0, 2.82), mat='metal', seg=10, an=8); m.caixa('ouro', (.34, .1, .06), (1.08, 0, 3.47), (0, -14, 0), 'metal')
    for k in range(10): a = math.tau * k / 10; m.vaso(math.cos(a) * 1.25, math.sin(a) * 1.25, 0, .13, ['#d9453a', '#f2c14e', '#f6eee0'][k % 3], .2)


def palco(m):
    """Palco da premiação, com três degraus."""
    m.caixa('madeira', (4.4, 2.2, .4), (0, 0, .2), sub=.6)
    for k in range(9): m.caixa('madeira_c', (.46, 2.16, .04), (-1.96 + k * .49, 0, .42), var=.06)
    for x, h, c, t in ((0, .62, 'ouro', '1'), (-1.1, .42, '#cfd6dd', '2'), (1.1, .28, '#c98a4b', '3')): m.caixa('madeira_c', (1.0, .8, h), (x, .35, .42 + h / 2)); m.caixa(c, (.7, .02, h * .7), (x, -.06, .42 + h / 2), mat='metal'); m.texto(t, min(.4, h * .75), 'madeira_e', (x, -.08, .42 + h / 2))
    for sx in (-1, 1): m.caixa('madeira_e', (.12, .12, 2.9), (sx * 2.1, .95, 1.85))
    m.caixa('madeira_e', (4.5, .12, .14), (0, .95, 3.3)); m.caixa('#1f5a33', (4.0, .05, .75), (0, .95, 2.85), mat='pintado'); m.texto('FESTIVAL DO CHIMARRÃO', .36, 'creme', (0, .91, 2.85), larg=3.7)
    for k in range(3): m.caixa('madeira', (1.0, .3, .13 * (3 - k)), (0, -1.25 - k * .3, .065 * (3 - k)))


def barraca(cor):
    def fn(m):
        m.caixa('madeira', (2.0, .7, .08), (0, 0, .86)); [m.caixa('madeira_e', (.1, .1, .84), (sx * .9, sy * .28, .42)) for sx in (-1, 1) for sy in (-1, 1)]
        for k in range(8): m.caixa(cor if k % 2 else '#f5f1e6', (.25, .03, .5), (-.875 + k * .25, -.36, .6), mat='pintado', bevel=0)
        for sx in (-1, 1): [m.caixa('madeira_e', (.09, .09, 2.3), (sx * 1.0, y, 1.15)) for y in (-.45, .55)]
        m.toldo(0, 2.45, 2.3, 1.5, cor, '#f5f1e6', y=.75, desce=.35)
        saco_aberto(m, -.7, .02, .9, .6); saco_aberto(m, -.32, .05, .9, .6, '#a0a455', SECA); m.torno('#2f6b45', [(.08, .9), (.09, .92), (.09, 1.2), (.06, 1.28), (0, 1.28)], (.75, .1, 0), 'metal', 12)
        for k in range(3): m.torno('#7a4a26', [(.03, .9), (.075, .95), (.085, 1.02), (.06, 1.1), (.068, 1.13), (0, 1.08)], (.08 + k * .2, -.05, 0), 'pintado', 12); m.cil('#d9dde0', .007, .2, (.09 + k * .2, -.05, 1.04), (0, 24, 0), 'metal', 5)
    return fn


CONSTR = {'ervateira': ruina, 'ervateira_ok': nivel1, 'ervateira_n2': nivel2, 'ervateira_n3': nivel3}
PECAS = {'erv_forno1': lambda: forno(1), 'erv_forno2': lambda: forno(2), 'erv_tambor': tambor, 'erv_barbaqua1': lambda: barbaqua(1), 'erv_barbaqua2': lambda: barbaqua(2), 'erv_barbaqua3': lambda: barbaqua(3),
         'erv_pilao': pilao, 'erv_mao_pilao': mao_pilao, 'erv_soque': soque, 'erv_haste': haste, 'erv_cames': cames, 'erv_moinho': moinho, 'erv_mo': mo,
         'erv_engrenagem_g': engrenagem('erv_engrenagem_g', .55, 22), 'erv_engrenagem_p': engrenagem('erv_engrenagem_p', .28, 11, 'ouro'), 'erv_esteira': esteira, 'erv_bancada': bancada_mistura, 'erv_embalar': mesa_embalagem,
         'erv_prateleira': prateleira, 'erv_quadro': painel_encomendas, 'erv_escritorio': escrivaninha,
         'erv_lenha': simples('erv_lenha', 86, lambda m: lenha(m, 0, 0, 0, 1.3, 5)), 'erv_saco': simples('erv_saco', 87, lambda m: saco_pe(m, 0, 0, 0, 1, 0, '#4f7a35')), 'erv_saco_aberto': simples('erv_saco_aberto', 88, lambda m: saco_aberto(m, 0, 0)),
         'erv_caixa': simples('erv_caixa', 89, lambda m: caixa_erva(m, 0, 0)), 'erv_monte': simples('erv_monte', 92, lambda m: monte(m, 0, 0, 0, .6, .4, '#7f9a45', 150)), 'erv_ramos': simples('erv_ramos', 93, ramos),
         'erv_carrinho': simples('erv_carrinho', 94, lambda m: carroca(m, 0, 0)), 'erv_termica': simples('erv_termica', 95, termica), 'erv_trofeu_1': trofeu('erv_trofeu_1', '#c98a4b', 'madeira'), 'erv_trofeu_2': trofeu('erv_trofeu_2', '#cfd6dd', 'madeira'), 'erv_trofeu_3': trofeu('erv_trofeu_3', 'ouro', 'madeira_e'),
         'erv_cuia_festa': simples('erv_cuia_festa', 96, cuia_gigante), 'erv_palco': simples('erv_palco', 97, palco), 'erv_barraca_a': simples('erv_barraca_a', 98, barraca('#2f7a45')), 'erv_barraca_b': simples('erv_barraca_b', 99, barraca('#c8372d')),
         'tesoura_poda': tesoura_poda}
TODOS = {**CONSTR, **PECAS}

if __name__ == '__main__':
    pecas = '--pecas' in sys.argv; constr = '--construcoes' in sys.argv
    for f in ('--pecas', '--construcoes'):
        if f in sys.argv: sys.argv.remove(f)
    rodar(PECAS if pecas else CONSTR if constr else TODOS, cols=4 if constr else 7, passo=8 if constr else 4.2)
