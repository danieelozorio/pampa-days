# CTG, Lagoa, Mata da Cascata e Ruínas das Missões. uso: python3 outros.py -- <pasta_saida> [nome ...] [--previa arquivo.png]
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M, rgb
from vila import roda, rodar, RS, BR

# ------------------------------------------------------------------ CTG
def tora(m, L, x, y, z, eixo='x', r=.13, cor=None):
    c = cor or m.r.choice(['#8a5f3c', '#7e5535', '#946843'])
    m.cil(c, r, L, (x - L / 2, y, z) if eixo == 'x' else (x, y + L / 2, z), (0, 90, 0) if eixo == 'x' else (90, 0, 0), lados=8, var=.08)

def galpao_ctg():
    m = M('galpao_ctg', 41); w, d, h = 12.5, 7.6, 3.4; f = -d / 2
    m.caixa('#5e4029', (w - .1, d - .1, h), (0, 0, h / 2), bevel=0, sub=.7); m.caixa('pedra_e', (w + .35, d + .35, .4), (0, 0, .2), mat='pedra', sub=.7)
    # paredes de costaneira
    n = int(w / .34)
    for k in range(n):
        x = -w / 2 + w * (k + .5) / n
        if abs(x) > 1.45: m.caixa(['#8a5f3c', '#7e5535', '#946843', '#855a38'][k % 4], (w / n * .95, .1, h - .3), (x, f - .03, h / 2 + .15), var=.08)
    nd = int(d / .34)
    for sx in (-1, 1):
        for k in range(nd): m.caixa(['#8a5f3c', '#7e5535', '#946843'][k % 3], (.1, d / nd * .95, h - .3), (sx * (w / 2 + .03), f + d * (k + .5) / nd, h / 2 + .15), var=.08)
    m.telhado2(-w / 2, w / 2, f, d / 2, h, h + 2.7, 'x', .55, cores=('#b98d58', '#c49a62', '#a87e4c', '#b98d58'), passo=.3, fila=.5, alto=.05, mat='palha')
    for sx in (-1, 1): m.prisma('#7e5535', [(f, 0), (-f, 0), (0, 2.6)], .12, (sx * (w / 2 - .02), 0, h), 'madeira', 0, 90)
    # varanda da frente com frontão
    m.telhado2(-2.7, 2.7, f - 2.2, .5, h - .35, h + 1.5, 'y', .35, cores=('#b98d58', '#c49a62', '#a87e4c', '#b98d58'), passo=.3, fila=.5, alto=.05, mat='palha')
    g = f - 2.0; m.prisma('#8a5f3c', [(-2.55, 0), (2.55, 0), (0, 1.72)], .14, (0, g, h - .35), 'madeira'); m.placa('CTG PORTEIRA DO PAMPA', 0, h + .0, 4.3, .6, '#3c2616', '#f0c02f', f - 2.6, .44)
    for sx in (-1, 1):
        m.cil('#6b472b', .15, h - .3, (sx * 2.4, g + .1, 0), lados=9); m.caixa('#6b472b', (.12, .12, 1.0), (sx * 2.05, g + .1, h - .75), (0, sx * 42, 0))
    m.caixa('#6b472b', (5.2, .2, .22), (0, g + .1, h - .42)); m.caixa('pedra', (6.0, 2.3, .16), (0, f - 1.1, .08), mat='pedra', sub=.6)
    # roda de carreta e guampa no frontão
    with m.em((0, g - .12, h + .82)): roda(m, .42)
    m.porta(0, .2, 2.0, 2.45, f - .03, '#5b3922', '#6b472b', dupla=True, degrau=False)
    for x in (-4.6, -3.0, 3.0, 4.6): m.janela(x, 1.8, .85, 1.1, f - .1, '#6b2f24', '#c9a878', vidros=2)
    for rz in (90, -90):
        with m.em(((w / 2 + .08) * (1 if rz > 0 else -1), 0, 0), rz): m.janela(-1.6, 1.8, .85, 1.1, 0, '#6b2f24', '#c9a878'); m.janela(1.6, 1.8, .85, 1.1, 0, '#6b2f24', '#c9a878')
    for sx in (-1, 1): m.lampiao(sx * 1.35, 2.5, f - .05); m.barril(sx * 5.6, f - .55)
    m.chamine(4.2, 1.2, h, h + 3.2, 1.15, 'pedra', ('#b98d58', '#c49a62', '#a87e4c', '#b98d58')); m.lanternim(-2.4, 0, h + 2.45, 1.7, 1.3, .7, '#7e5535', '#a87e4c', cores=('#b98d58', '#c49a62', '#a87e4c', '#b98d58'), mat='palha')
    return m

def fogo_chao():
    m = M('fogo_chao', 42)
    for k in range(13): a = k * math.tau / 13; m.pedra(m.r.choice(['pedra', 'pedra_e', 'pedra_c']), (.42, .36, .34), (math.cos(a) * 1.05, math.sin(a) * 1.05, .12), k * 28)
    m.torno('#2c2622', [(.95, .03), (0, .1)], mat='pedra', lados=14)
    for k in range(6): m.cil(['#4a3324', '#2c211b'][k % 2], .08, .95, (math.cos(k) * .45, math.sin(k) * .45, .1), (0, 78, k * 57 + 180), lados=7)
    for k in range(20): m.pedra(m.r.choice(['#ff7a1f', '#ffae35', '#e2461a', '#ffd05a']), (.16, .16, .12), (m.r.uniform(-.5, .5), m.r.uniform(-.5, .5), .13), mat='janela', var=.1)
    # espetos com costela
    for a in (20, 70, 120, 200, 250, 310):
        t = math.radians(a)
        with m.em((math.cos(t) * 1.25, math.sin(t) * 1.25, 0), a + 90, 14):
            m.caixa('#8f9296', (.035, .02, 1.75), (0, 0, .85), mat='metal', bevel=0); m.caixa('#8f9296', (.5, .02, .035), (0, 0, .8), mat='metal', bevel=0)
            m.caixa(['#7a3a22', '#8a4526', '#6e321e'][a % 3], (.52, .11, .72), (0, -.04, 1.05), mat='telha', bevel=.05)
            for q in range(5): m.caixa('#e0c49a', (.035, .03, .66), (-.2 + q * .1, -.1, 1.05), mat='pintado', bevel=.008)
    return m

def arquibancada():
    m = M('arquibancada', 43)
    for k in range(4):
        m.caixa('madeira_c', (6, .42, .07), (0, .55 * k, .45 + k * .42), var=.05); m.caixa('madeira', (6, .3, .05), (0, .55 * k - .36, .2 + k * .42))
        for x in (-2.8, -.95, .95, 2.8): m.caixa('madeira_e', (.1, .1, .45 + k * .42), (x, .55 * k, (.45 + k * .42) / 2))
    for z in (2.2, 2.6): m.caixa('madeira', (6, .06, .12), (0, 1.95, z))
    for x in (-2.95, -1, 1, 2.95): m.caixa('madeira_e', (.1, .1, 2.7), (x, 1.98, 1.35))
    return m

def palanque():
    m = M('palanque', 44)
    for sx in (-1, 1):
        for y in (-.9, .9): m.caixa('madeira_e', (.16, .16, 4.0), (sx * 1.3, y, 2.0))
    m.caixa('madeira_c', (2.9, 2.1, .1), (0, 0, 1.6), sub=.6); m.telhado2(-1.4, 1.4, -1.0, 1.0, 4.0, 4.85, 'x', .3, cores=('#b98d58', '#c49a62', '#a87e4c', '#b98d58'), passo=.3, fila=.5, mat='palha')
    for y in (-.98,): m.caixa('#a8332a', (2.8, .05, .3), (0, y, 1.85), mat='pintado'); m.caixa('#f0c02f', (2.8, .05, .3), (0, y, 2.15), mat='pintado'); m.caixa('#2f7d46', (2.8, .05, .3), (0, y, 2.45), mat='pintado')
    for sx in (-1, 1): m.caixa('madeira', (.06, 1.8, .1), (sx * 1.36, 0, 2.45)); m.caixa('madeira', (.06, 1.8, .1), (sx * 1.36, 0, 2.0))
    m.cil('ferro', .02, .5, (.0, -.7, 2.6), mat='metal', lados=6); m.esf('#55575c', .07, (0, -.7, 3.12), mat='metal'); m.prisma('#9a9ea2', [(-.1, -.1), (.35, -.28), (.35, .28), (-.1, .1)], .3, (1.55, -.9, 3.7), 'metal')
    for k in range(6): m.caixa('madeira', (.7, .06, .06), (1.75, .5, .25 + k * .26))
    for q in (-.35, .35): m.caixa('madeira_e', (.07, .07, 1.7), (1.75 + q, .5, .85))
    return m

def cerca_rodeio():
    m = M('cerca_rodeio', 45)
    for x in (-1.5, 0): m.cil('#7a5436', .1, 1.55, (x, 0, 0), lados=8)
    for z in (.4, .8, 1.2): m.caixa(m.r.choice(['#94683f', '#8a5f3a']), (3.05, .07, .17), (0, -.1, z), (0, m.r.uniform(-.6, .6), 0), var=.08)
    return m

def vaquinha():   # a vaca mecânica do tiro de laço: cavalete com cabeça de tábua e guampas
    m = M('vaquinha', 46)
    m.cil('#a8703f', .24, 1.15, (-.6, 0, .72), (0, 90, 0), lados=12)
    for x in (-.45, .4):
        for sy in (-1, 1): m.caixa('madeira', (.08, .08, .8), (x, sy * .17, .38), (sy * 14, 0, 0))
    m.caixa('#a8703f', (.3, .24, .4), (.72, 0, .95), (0, 24, 0)); m.caixa('#f0e6d2', (.05, .16, .22), (.88, 0, .9), (0, 24, 0), 'pintado')
    for sy in (-1, 1): m.cil('#efe6d0', .045, .3, (.66, sy * .12, 1.12), (-sy * 62, 0, 0), 'pintado', 8, .025); m.cil('#efe6d0', .025, .16, (.66, sy * .38, 1.26), (-sy * 10, 0, 0), 'pintado', 8, .006)
    m.cil('#8a5a34', .02, .55, (-.6, 0, .8), (0, 200, 0), 'pintado', 6); return m

def bandeirinhas():
    m = M('bandeirinhas', 47)
    for sx in (-1, 1): m.cil('madeira', .06, 3.4, (sx * 3, 0, 0), lados=8)
    cs = ['#d3322b', '#f0c02f', '#2f7d46', '#f5f1e6', '#36618a']
    for k in range(20):
        u = (k + .5) / 20; x = -3 + 6 * u; z = 3.3 - 1.1 * 4 * u * (1 - u) * .55; m.caixa('#e6dcc4', (.32, .015, .015), (x, 0, z), (0, (u - .5) * 44 * -.55, 0), 'pintado', 0); m.prisma(cs[k % 5], [(-.12, 0), (.12, 0), (.12, -.3), (0, -.2), (-.12, -.3)], .012, (x, 0, z), 'pintado')
    return m
def mesa_campo():
    m = M('mesa_campo', 48); m.caixa('madeira_c', (2.4, .9, .08), (0, 0, .78), sub=.5)
    for x in (-.9, .9): m.caixa('madeira', (.1, .8, .75), (x, 0, .38))
    for y in (-.8, .8):
        m.caixa('madeira_c', (2.4, .32, .06), (0, y, .46)); 
        for x in (-.9, .9): m.caixa('madeira', (.09, .26, .44), (x, y, .22))
    m.torno('#e8e2d2', [(0, .83), (.2, .84), (.22, .87)], (-.5, 0, 0), 'pintado', 12); m.esf('#7a3a22', .14, (-.5, 0, .9), (1.2, .8, .5), 'telha'); m.cil('#c23b2e', .07, .3, (.3, .15, .82), mat='pintado'); m.esf('#6b8a3a', .07, (.55, -.1, .9), mat='pintado'); m.cil('#c9c9c9', .008, .12, (.57, -.1, .93), (0, 20, 0), 'metal', 5); m.torno('#c98a45', [(0, .82), (.16, .82), (.14, .9), (0, .95)], (.0, -.15, 0), 'telha', 10); return m
def mastro(nome, fx):
    def fn(): m = M(nome, 49); m.mastro(0, 0, 6.2, fx, 1.8); return m
    return fn
def porteira_ctg():
    m = M('porteira_ctg', 50)
    for sx in (-1, 1): m.cil('#6b472b', .2, 3.9, (sx * 2.1, 0, 0), lados=10); m.pedra('pedra', (.8, .8, .5), (sx * 2.1, 0, .15)); m.lampiao(sx * 2.1, 2.3, -.18)
    m.cil('#6b472b', .16, 5.4, (-2.7, 0, 3.65), (0, 90, 0), lados=10); m.placa('BUENAS, TCHÊ!', 0, 3.1, 2.8, .52, '#3c2616', '#f0e0b8', 0); 
    for sx in (-1, 1): m.cil('ferro', .015, .4, (sx * 1.1, -.05, 3.25), mat='metal', lados=5)
    with m.em((0, -.02, 4.2)): roda(m, .5)
    return m

# ------------------------------------------------------------------ Lagoa
def farol():
    m = M('farol', 61)
    m.torno('pedra', [(2.1, 0), (2.0, .7), (1.7, .75)], mat='pedra', lados=18, suave=False)
    zs = [.7, 2.2, 3.7, 5.2, 6.7]
    for k in range(4): r0, r1 = 1.5 - k * .15, 1.5 - (k + 1) * .15; m.torno('#c23b2e' if k % 2 else '#f5f1e6', [(r0, zs[k]), ((r0 + r1) / 2, (zs[k] + zs[k + 1]) / 2), (r1, zs[k + 1])], mat='reboco', lados=22)
    m.torno('#f5f1e6', [(.9, 6.7), (1.3, 6.85), (1.35, 6.98), (0, 7.0)], mat='reboco', lados=22)
    for k in range(12): a = k * math.tau / 12; m.cil('ferro', .02, .6, (math.cos(a) * 1.24, math.sin(a) * 1.24, 7.0), mat='metal', lados=5)
    m.arco('ferro', 1.22, 1.27, .04, (0, 0, 0), 'metal', 0, 360, 1) if 0 else m.torno('ferro', [(1.22, 7.58), (1.27, 7.58), (1.27, 7.63), (1.22, 7.63)], mat='metal', lados=22)
    m.torno('#ffe9a8', [(.55, 7.0), (.55, 8.0)], mat='janela', lados=10, suave=False)
    for k in range(10): a = k * math.tau / 10; m.cil('ferro', .03, 1.02, (math.cos(a) * .57, math.sin(a) * .57, 7.0), mat='metal', lados=5)
    m.torno('#a8332a', [(.8, 7.98), (.6, 8.25), (.2, 8.6), (.06, 8.7), (.05, 9.0), (0, 9.02)], mat='metal', lados=18)
    with m.em((0, -1.52, 0)): m.porta(0, .75, .85, 1.7, 0, '#36618a', degrau=False); 
    for z in (3.2, 5.0): m.janela(0, z, .4, .6, -1.5 + (z - .7) * .1 + .12, '#36618a', folhas=False)
    for k in range(4): m.caixa('pedra_c', (1.2, .3, .18 * (4 - k)), (0, -1.75 - k * .28, .09 * (4 - k)), mat='pedra')
    return m
def casa_pesca():
    m = M('casa_pesca', 62); w, d, h = 6.4, 4.8, 2.9; f = -d / 2
    n = int(h / .22); m.caixa('#4f7f94', (w, d, h), (0, 0, h / 2), bevel=0, sub=.6)
    for k in range(n):
        for (W, y, rz) in ((w, d / 2, 0), (d, w / 2, 90), (d, w / 2, -90)):
            with m.em((0, 0, 0), rz): m.caixa(['#6a9ab0', '#6394aa', '#719fb4'][k % 3], (W + .04, .05, h / n * 1.05), (0, -y - .02, .2 + (k + .5) * (h - .2) / n), (-6, 0, 0), var=.05)
    m.caixa('pedra_e', (w + .15, d + .15, .25), (0, 0, .12), mat='pedra', sub=.6); m.telhado2(-w / 2, w / 2, f, d / 2, h, h + 1.5, 'x', .45, oitao='#6394aa', cores=('zinco', '#98a0a3', '#a08c78', 'zinco'), passo=.2, alto=.035, mat='metal', testeira='branco', renda='#e8e2d2')
    m.cil('ferro', .11, 1.5, (2.0, .9, h + .7), mat='metal', lados=10); m.torno('ferro', [(.22, h + 2.2), (.03, h + 2.4), (0, h + 2.4)], (2.0, .9, 0), 'metal', 10)
    m.porta(-1.3, .15, 1.0, 1.95, f - .04, '#e8e2d2', '#e8e2d2'); m.janela(1.4, 1.65, 1.5, 1.05, f - .05, folhas=False, vidros=3); m.placa('PEIXARIA', 0, h + .15, 2.8, .55, '#24506a', 'branco', f - .42)
    m.caixa('madeira_c', (2.0, .7, .08), (1.4, f - .75, .85)); 
    for x in (.55, 2.25): m.caixa('madeira', (.08, .6, .82), (x, f - .75, .41))
    m.caixa('#dfeaf0', (1.8, .55, .08), (1.4, f - .75, .92), mat='reboco')
    for k in range(6): peixe(m, .7 + k * .28, f - .75, .99, .32, ['#9fb0b8', '#b8a07a', '#8fa3a0'][k % 3], 80)
    m.barril(-2.7, f - .5); m.caixote(-.3, f - .5, cheio='#9fb0b8')
    return m
def peixe(m, x, y, z, L, cor, rz):
    with m.em((x, y, z), rz): m.esf(cor, .5, (0, 0, 0), (L, L * .3, L * .2), 'pintado', 10, 6); m.prisma(cor, [(-.5 * L, 0), (-.72 * L, .16 * L), (-.72 * L, -.16 * L)], .012, (0, 0, 0), 'pintado', rz=0)
def barco(nome, sem, c1, c2):
    m = M(nome, sem); n = 11; sec = []
    for k in range(n):
        u = k / (n - 1) * 2 - 1; b = .62 * (1 - abs(u) ** 2.6) ** .7 if abs(u) < 1 else .0; b = max(b, .02 if u > 0 else .34 * (1 if u <= -1 else 0) + (b if u > -1 else 0)); zt = .62 + .22 * u * u; sec.append((u * 1.9, b, zt))
    for esc, cor, inv in ((1, c1, False), (.9, '#a87f55', True)):
        vs = []; fs = []; uv = []; cs = []
        for x, b, zt in sec:
            for a, z, c in ((-1, zt, c2), (-.92, zt - .13, c1), (-.55, .16, c1), (0, .06, c1), (.55, .16, c1), (.92, zt - .13, c1), (1, zt, c2)): vs.append((x * (.97 if inv else 1), a * b * esc, z + (.05 if inv else 0))); cs.append(rgb(cor if inv else c))
        for k in range(n - 1):
            for q in range(6): f_ = [k * 7 + q, (k + 1) * 7 + q, (k + 1) * 7 + q + 1, k * 7 + q + 1]; fs.append(f_ if inv else f_[::-1]); uv.append([(vs[i][0] / 1.6, q * .15) for i in fs[-1]])
        m.bruto(vs, fs, uv, cor, 'madeira', 0, False, cs)
    for x in (-1.0, 0, .95): m.caixa('madeira_c', (.26, 1.0 if x == 0 else .86, .05), (x, 0, .48))
    for sy in (-1, 1): m.cil('madeira_c', .025, 1.9, (-.6, sy * .3, .55), (0, 84, sy * 6), lados=6); m.caixa('madeira_c', (.45, .14, .025), (1.35, sy * (.3 + .2), .74), (0, -6, sy * 6))
    return m
def trapiche():   # módulo de 2 m, ao longo de Y
    m = M('trapiche', 65)
    for k in range(8): m.caixa(m.r.choice(['#a08a70', '#947d63', '#ab957a']), (1.9, .23, .06), (m.r.uniform(-.03, .03), -.875 + k * .25, .5), (0, 0, m.r.uniform(-1.2, 1.2)), var=.08)
    for sx in (-1, 1): m.caixa('#6e5a45', (.12, 2, .12), (sx * .75, 0, .4)); m.cil('#6e5a45', .1, 2.0, (sx * .9, 0, -1.2), lados=8); m.torno('#d9cba8', [(.105, .58), (.13, .6), (.13, .72), (.105, .74)], (sx * .9, 0, 0), 'palha', 8)
    return m
def rede():
    m = M('rede', 66)
    for sx in (-1, 1): m.cil('#8a7458', .06, 2.0, (sx * 1.4, 0, 0), lados=7)
    m.cil('#8a7458', .045, 3.0, (-1.5, 0, 1.92), (0, 90, 0), lados=7)
    for k in range(15): x = -1.35 + k * .193; m.caixa('#5f7f7a', (.018, .018, 1.5), (x, .02 * math.sin(k), 1.15), (0, 8 * math.sin(k * .9), 0), 'pintado', 0)
    for k in range(8): m.caixa('#5f7f7a', (2.75, .018, .018), (0, .0, .45 + k * .19), (0, 2 * math.sin(k * 2), 0), 'pintado', 0)
    for k in range(6): m.esf(['#d9803a', '#f0e6cf'][k % 2], .07, (-1.2 + k * .48, 0, 1.86), seg=7, an=5)
    return m
def junco():
    m = M('junco', 67)
    for k in range(22):
        a = k * 2.4; q = .42 * math.sqrt(k / 22); h = m.r.uniform(.8, 1.5); ix, iy = m.r.uniform(-9, 9), m.r.uniform(-9, 9); m.caixa(m.r.choice(['#7f8f45', '#93a052', '#6d7f3c', '#a8a65c']), (.035, .018, h), (math.cos(a) * q, math.sin(a) * q, h / 2 - .1), (ix, iy, a * 57), 'pintado', 0, .1)
        if k % 4 == 0: m.cil('#7a4f2e', .035, .22, (math.cos(a) * q, math.sin(a) * q, h - .1), mat='pintado', lados=6)
    return m
def boia_p():
    m = M('guarda_sol', 68); m.cil('branco', .03, 2.3, (0, 0, 0), mat='pintado', lados=6)
    for k in range(10): a, b = k * math.tau / 10, (k + 1) * math.tau / 10; c = ['#e0533d', '#f5f1e6'][k % 2]; m.bruto([(0, 0, 2.35), (math.cos(a) * 1.25, math.sin(a) * 1.25, 1.95), (math.cos(b) * 1.25, math.sin(b) * 1.25, 1.95)], [[0, 1, 2], [2, 1, 0]], [[(0, 0)] * 3] * 2, c, 'pintado', .02)
    m.caixa('#4f93a8', (.8, 1.7, .03), (1.0, -.2, .03), (0, 0, 12), 'pintado'); m.caixa('#f5f1e6', (.8, .25, .035), (1.05, .3, .03), (0, 0, 12), 'pintado'); return m

# ------------------------------------------------------------------ Mata da Cascata
def araucaria(nome, sem, H):
    m = M(nome, sem); r = m.r
    m.torno('#7d6552', [(.42, -.1), (.27, .4), (.2, H * .5), (.13, H * .92), (.05, H + .1)], mat='madeira', lados=10)
    for k in range(6): z = H * (.12 + k * .12); m.torno('#6a5444', [(.29 - .02 * k, z), (.31 - .02 * k, z + .05), (.28 - .02 * k, z + .1)], mat='madeira', lados=10)
    # taça: braços que saem do alto e sobem na ponta, com tufos
    for an, (z, R, n) in enumerate(((H * .72, H * .27, 7), (H * .84, H * .34, 9), (H * .95, H * .29, 8), (H * 1.02, H * .17, 6))):
        for k in range(n):
            a = k * math.tau / n + an * .5 + r.uniform(-.15, .15); q = R * r.uniform(.88, 1.1); ex, ey, ez = math.cos(a) * q, math.sin(a) * q, z + q * .3
            L = math.sqrt(q * q + (q * .3) ** 2); m.cil('#6a5444', .055, L, (0, 0, z), (0, 73, math.degrees(a)), lados=6, r2=.03, tampa=False)
            for t, s in ((.55, .26), (.78, .36), (1.0, .46)):
                c = ['#3f6236', '#4a7040', '#35552f', '#55803f'][r.randrange(4)]; m.esf(c, s * H / 6.5, (ex * t + r.uniform(-.1, .1), ey * t + r.uniform(-.1, .1), z + (ez - z) * t + .12), (1, 1, .55), 'folha_a', 10, 6, ruga=.07, suave=True, var=.12)
    m.esf('#4a7040', .5 * H / 6.5, (0, 0, H * 1.12), (1.1, 1.1, .6), 'folha_a', 10, 6, ruga=.06, suave=True); return m
def xaxim():
    m = M('xaxim', 73); H = 1.7; m.torno('#5a3f2c', [(.26, -.1), (.2, .3), (.17, H)], mat='palha', lados=9)
    for k in range(13):
        a = k * math.tau / 13 * 1.0; c = ['#4f7d36', '#5f8f3f', '#457030'][k % 3]; up = .5 if k % 2 else .25; vs = []; fs = []
        for i in range(8):
            t = i / 7; q = t * 1.3; z = H + up * math.sin(t * 2.6) - t * t * .5; wd = .17 * math.sin(math.pi * min(1, t * .92 + .08)) + .01
            for s in (-1, 1): vs.append((math.cos(a) * q - math.sin(a) * wd * s, math.sin(a) * q + math.cos(a) * wd * s, z - .05))
            vs.append((math.cos(a) * q, math.sin(a) * q, z))
        for i in range(7):
            b = i * 3
            for p in (0, 1): f_ = [b + p, b + 2, b + 5, b + 3 + p]; fs += [f_, f_[::-1]]
        m.bruto(vs, fs, [[(0, 0)] * 4] * len(fs), c, 'folha_a', .1)
    return m
def basalto(nome, sem, w, h):
    """Trecho de paredão de basalto em colunas."""
    m = M(nome, sem); r = m.r; n = int(w / .62)
    for k in range(n):
        for j in range(3):
            x = -w / 2 + w * (k + .5) / n + (j % 2) * .3; y = j * .55; H = h * (r.uniform(.86, 1.0) if j else r.uniform(.55, .9)); L = 6; c = r.choice(['#7d776c', '#8a8377', '#6f6a61', '#948b7c', '#7a7f72'])
            m.cil(c, .42, H, (x, y, -.15), (0, 0, r.uniform(0, 60)), 'pedra', L, .38, .08, False)
            if r.random() < .55: m.esf(r.choice(['#5d7d38', '#6d8f42', '#4f6f34']), .4, (x, y, H - .15), (1, 1, .28), 'folha_a', 8, 5, ruga=.15, suave=False)
    for k in range(int(w * 1.4)): m.pedra(r.choice(['#7d776c', '#8a8377', '#6f6a61']), (r.uniform(.4, .8), r.uniform(.4, .7), r.uniform(.3, .6)), (r.uniform(-w / 2, w / 2), r.uniform(-.75, -.4), .12), r.uniform(0, 90))
    return m
def rochedo(nome, sem, s):
    m = M(nome, sem); r = m.r
    for k in range(5): m.pedra(r.choice(['#857f73', '#777167', '#918a7c']), (r.uniform(.8, 1.4) * s, r.uniform(.7, 1.2) * s, r.uniform(.7, 1.3) * s), (r.uniform(-.6, .6) * s, r.uniform(-.4, .4) * s, r.uniform(.15, .5) * s), r.uniform(0, 90), .2, seg=2)
    for k in range(4): m.esf(r.choice(['#5d7d38', '#6d8f42']), .32 * s, (r.uniform(-.5, .5) * s, r.uniform(-.3, .3) * s, .95 * s), (1.2, 1, .3), 'folha_a', 8, 5, ruga=.15, suave=False)
    return m
def pinguela():   # ponte sobre o arroio, ao longo de X, 6 m
    m = M('pinguela', 77)
    for sy in (-1, 1):
        tora(m, 6.4, 0, sy * .55, .25, 'x', .16)
        for k in range(4): x = -2.9 + k * 1.93; m.cil('#6b472b', .08, 1.3, (x, sy * .78, .1), lados=8)
        for k in range(3): m.cil('#c9ae7c', .03, 1.95, (-2.9 + k * 1.93, sy * .78, 1.25), (0, 92 if k != 1 else 90, 0), 'palha', 6)
    for k in range(25): m.caixa(m.r.choice(['#a37a4e', '#94693f', '#ab8357']), (.23, 1.55, .06), (-3.05 + k * .254, 0, .43), (0, 0, m.r.uniform(-1.5, 1.5)), var=.08)
    return m
def cabana():
    m = M('cabana', 78); w, d, h = 5.0, 4.2, 2.6; f = -d / 2; m.caixa('#5b3f2a', (w - .2, d - .2, h), (0, 0, h / 2), bevel=0)
    for k in range(10):
        z = .13 + k * .26
        for y in (f, -f): tora(m, w + .5, 0, y, z)
        for x in (-w / 2, w / 2): tora(m, d + .5, x, 0, z + .1, 'y')
    m.telhado2(-w / 2, w / 2, f, d / 2, h + .1, h + 1.9, 'x', .6, cores=('#7f8a55', '#8a7a52', '#96865a', '#6f7d4a'), passo=.3, fila=.5, mat='palha')
    for sx in (-1, 1): m.prisma('#7e5535', [(f, 0), (-f, 0), (0, 1.8)], .14, (sx * (w / 2 - .05), 0, h), 'madeira', 0, 90)
    m.porta(-.8, .1, .95, 1.8, f - .14, '#6b472b', '#8a5f3c'); m.janela(1.2, 1.4, .8, .8, f - .14, '#4f6f3a', '#8a5f3c', floreira=True); m.caixa('pedra', (.9, .8, 3.6), (w / 2 + .3, .3, 1.8), mat='pedra', sub=.4)
    m.placa('ERVA-MATE DA IARA', 0, h + .28, 3.0, .42, '#3f5a2c', 'creme', f - .62)
    for k in range(5): m.saco(1.0 + (k % 3) * .5, f - .8 - (k // 3) * .4, 0, '#8fa35a' if k % 2 else '#c9ae7c', .9, k * 30)
    # varal de ervas secando
    for x in (-3.3, -5.3): m.cil('#8a5f3c', .06, 1.9, (x, -.6, 0), lados=7)
    m.cil('#8a5f3c', .04, 2.2, (-5.4, -.6, 1.8), (0, 90, 0), lados=6)
    for k in range(7): m.esf(['#7f9a45', '#d9c25a', '#6a8a3c'][k % 3], .16, (-5.1 + k * .28, -.6, 1.52), (.7, .7, 1.5), 'palha', 7, 6, ruga=.15, suave=False)
    return m
def pinha():
    m = M('pinhao', 79); m.esf('#8a5a30', .17, (0, 0, .16), (1, 1, .95), 'palha', 10, 8, ruga=.1, suave=False)
    for k in range(7): a = k * .9; m.esf(['#a5582c', '#b8683a'][k % 2], .055, (math.cos(a) * .27, math.sin(a) * .27, .05), (1.5, .8, .8), seg=7, an=5, rot=(0, 0, k * 50))
    return m
def marcela():
    m = M('marcela', 80)
    for k in range(15):
        a = k * 2.4; q = .3 * math.sqrt(k / 15); h = m.r.uniform(.35, .6); m.caixa('#8f9f62', (.02, .02, h), (math.cos(a) * q, math.sin(a) * q, h / 2), (math.sin(a) * -12, math.cos(a) * 12, 0), 'pintado', 0)
        for j in range(4): m.esf(['#ecd25a', '#f2de7a', '#dcbf45'][j % 3], .055, (math.cos(a) * q * 1.4 + m.r.uniform(-.07, .07), math.sin(a) * q * 1.4 + m.r.uniform(-.07, .07), h + m.r.uniform(-.03, .06)), seg=6, an=4)
    return m

# ------------------------------------------------------------------ Missões
MC = ['missoes', 'missoes_c', 'missoes_e', '#a86a4c', '#bb7a58']
def cantaria(m, w, h, y, z0=0, perfil=None, bl=(.55, .95), hh=.42, prof=.75, cor=MC, furo=None, limo=.12):
    """Parede de blocos de arenito vermelho; perfil(x) dá a altura quebrada; furo(x, z) abre portas e arcos."""
    z = z0; lin = 0
    while z < z0 + h - .05:
        x = -w / 2 - (.35 if lin % 2 else 0); zc = z + hh / 2
        while x < w / 2 - .05:
            L = m.r.uniform(*bl); a, b = max(x, -w / 2), min(x + L, w / 2); xc = (a + b) / 2
            if b - a > .12 and (not perfil or zc < perfil(xc)) and not (furo and furo(xc, zc)):
                m.caixa(m.r.choice(cor), (b - a - .025, prof + m.r.uniform(-.06, .06), hh - .025), (xc, y, zc), (0, 0, m.r.uniform(-.8, .8)), 'pedra', .035, .07)
                if m.r.random() < limo: m.esf(m.r.choice(['#6d8f42', '#7f9a45', '#5d7d38']), .22, (xc, y - .1, z + hh), (1.4, 1.2, .3), 'folha_a', 7, 5, ruga=.15, suave=False)
            x += L
        z += hh; lin += 1
def igreja_missoes():
    m = M('igreja_missoes', 91); W = 15.0
    pf = lambda x: 5.6 + (1.9 * max(0, 1 - abs(x) / 3.4)) + (.9 if abs(x) > 5 else 0) - (1.6 if 3.4 < x < 5 else 0) + math.sin(x * 2.1) * .3 - (.8 if x > 6.6 else 0)
    arcos = [(0, 1.15, 2.9), (-3.6, .85, 2.3), (3.6, .85, 2.3)]
    def furo(x, z):
        for cx, r, hz in arcos:
            if abs(x - cx) < r and (z < hz or math.hypot(x - cx, z - hz) < r + .05): return True
        return math.hypot(x, z - 5.55) < .75 or (abs(abs(x) - 3.6) < .5 and 4.1 < z < 5.3)
    cantaria(m, W, 8.6, 0, 0, pf, prof=1.0, furo=furo)
    for cx, r, hz in arcos: m.arco('missoes_c', r - .05, r + .38, 1.16, (cx, 0, hz), 'pedra', n=9, blocos=True, var=.08)
    m.arco('missoes_c', .68, .98, 1.14, (0, 0, 5.55), 'pedra', 0, 360, 12, blocos=True, var=.08)
    # pilastras e cornija
    for x in (-7.3, -5.4, -1.9, 1.9, 5.4, 7.3):
        H = 4.9; m.caixa('missoes_c', (.75, .4, .5), (x, -.6, .25), mat='pedra'); 
        for k in range(10): m.caixa(m.r.choice(MC), (.56, .34, .42), (x, -.58, .72 + k * .43), mat='pedra', bevel=.03, var=.06)
        m.caixa('missoes_c', (.82, .46, .28), (x, -.6, H + .1), mat='pedra'); m.caixa('missoes', (.68, .4, .16), (x, -.6, H - .13), mat='pedra')
    for k in range(20):
        x = -7.4 + k * .78; m.caixa(m.r.choice(MC), (.76, .5, .3), (x, -.6, 5.42), mat='pedra', bevel=.04) if not (abs(x) < .9) else None
    # torre sineira, à direita de quem entra (como em São Miguel)
    with m.em((9.1, .6, 0)):
        for rz in (0, 90, 180, 270):
            with m.em((0, 0, 0), rz): cantaria(m, 3.2, 8.2, -1.35, 0, lambda x: 8.0 + (.4 if rz else 0) - (abs(x) * .3), prof=.55, furo=lambda x, z: abs(x) < .55 and 5.4 < z < 7.1, limo=.06); m.arco('missoes_c', .5, .8, .6, (0, -1.35, 6.7), 'pedra', n=7, blocos=True)
        for z in (3.9, 4.9): m.caixa('missoes_c', (3.7, 3.7, .24), (0, 0, z), mat='pedra', sub=.6)
        m.torno('#7a7a52', [(0, .75), (.12, .72), (.22, .5), (.28, .2), (.42, .02), (.38, 0), (0, .1)], (0, -1.0, 5.75), 'metal', 14)
    # paredes laterais da nave caindo aos pedaços
    for sx in (-1, 1):
        with m.em((sx * 6.9, 5.3, 0), 90): cantaria(m, 9.6, 5, 0, 0, lambda x: 4.2 - (x + 4.8) * .33 + math.sin(x * 3 + sx) * .5, prof=.8, furo=lambda x, z: abs(x + 1.4) < .75 and z < 2.2)
    # colunas quebradas dentro
    for y in (3.0, 5.6, 8.2):
        for sx in (-1, 1):
            H = m.r.uniform(.8, 2.6); m.caixa('missoes_c', (1.0, 1.0, .35), (sx * 3.4, y, .17), mat='pedra', bevel=.05); z = .35
            while z < H: m.cil(m.r.choice(MC), .38, .5, (sx * 3.4, y, z), (0, 0, m.r.uniform(0, 90)), 'pedra', 10, var=.07); z += .5
    for k in range(26): m.pedra(m.r.choice(MC), (m.r.uniform(.35, .7), m.r.uniform(.35, .6), m.r.uniform(.25, .45)), (m.r.uniform(-7, 8), m.r.choice([m.r.uniform(-2.2, -1.1), m.r.uniform(1.4, 9)]), .12), m.r.uniform(0, 90), .1)
    return m
def cruz_missioneira():
    m = M('cruz_missioneira', 92)
    for k in range(3): m.caixa('missoes_c', (1.9 - k * .5, 1.9 - k * .5, .3), (0, 0, .15 + k * .3), mat='pedra', bevel=.05)
    m.caixa('missoes', (.34, .3, 3.6), (0, 0, 2.6), mat='pedra', bevel=.05, var=.02)
    for z, w in ((3.05, 1.7), (3.75, 1.15)):
        m.caixa('missoes', (w, .3, .32), (0, 0, z), mat='pedra', bevel=.05, var=.02)
        for sx in (-1, 1): m.caixa('missoes_c', (.12, .36, .44), (sx * w / 2, 0, z), mat='pedra', bevel=.04)
    m.caixa('missoes_c', (.46, .36, .12), (0, 0, 4.42), mat='pedra', bevel=.04); return m
def muro_missoes(nome, sem, w, f):
    m = M(nome, sem); cantaria(m, w, 2.6, 0, 0, f, prof=.65); 
    for k in range(4): m.pedra(m.r.choice(MC), (.45, .4, .3), (m.r.uniform(-w / 2, w / 2), m.r.uniform(-.9, -.6), .1), m.r.uniform(0, 90))
    return m
def arcada():
    m = M('arcada', 95)
    for k in range(4):
        x = -4.5 + k * 3.0; z = 0; m.caixa('missoes_c', (.9, .9, .3), (x, 0, .15), mat='pedra', bevel=.05)
        while z < 2.0: m.caixa(m.r.choice(MC), (.62, .62, .42), (x, 0, .5 + z), (0, 0, m.r.uniform(-1.5, 1.5)), 'pedra', .04, .07); z += .43
        m.caixa('missoes_c', (.85, .85, .22), (x, 0, 2.6), mat='pedra', bevel=.04)
        if k < 3 and k != 1: m.arco('missoes', 1.15, 1.55, .6, (x + 1.5, 0, 2.7), 'pedra', n=9, blocos=True, var=.08)
        if k == 1: m.arco('missoes', 1.15, 1.55, .6, (x + 1.5, 0, 2.7), 'pedra', a0=100, a1=180, n=4, blocos=True, var=.08)
    for k in range(5): m.pedra(m.r.choice(MC), (.5, .45, .35), (m.r.uniform(-.9, 1.3), m.r.uniform(-1.2, .9), .12), m.r.uniform(0, 90))
    return m
def museu():
    m = M('museu', 96); w, d, h = 7.0, 5.0, 3.0; f = -d / 2; m.corpo(w, d, h, '#f0e4cc', quinas=None, barrado='missoes'); m.telhado4(-w / 2, w / 2, f, d / 2, h, h + 1.6, .9)
    for x in (-3.2, -1.1, 1.1, 3.2): m.cil('missoes', .16, 2.55, (x, f - .8, 0), mat='pedra', lados=8); m.caixa('missoes_c', (.42, .42, .16), (x, f - .8, 2.55), mat='pedra')
    m.caixa('missoes_c', (w + 1.4, d + 2.2, .12), (0, -.2, .06), mat='pedra', sub=.6); m.porta(0, .15, 1.2, 2.0, f, '#6b472b', 'missoes_c', dupla=True); m.placa('MUSEU DAS MISSÕES', 0, h + .15, 3.9, .5, '#5b2f20', 'creme', f - 1.0)
    for sx in (-1, 1): m.janela(sx * 2.2, 1.6, .9, 1.1, f, '#6b472b', 'missoes_c')
    return m
def reliquia():
    m = M('reliquia', 97); m.torno('#b8683f', [(.1, 0), (.2, .08), (.24, .2), (.17, .34), (.1, .38), (.14, .44), (.12, .44), (0, .3)], (0, 0, 0), 'telha', 14)
    for z in (.14, .24): m.torno('#f0dcb8', [(.236 if z < .2 else .222, z), (.243 if z < .2 else .226, z + .02), (.236 if z < .2 else .216, z + .035)], mat='pintado', lados=14)
    return m
def estatua():
    m = M('estatua', 98); m.caixa('missoes_c', (1.0, 1.0, .3), (0, 0, .15), mat='pedra', bevel=.05); m.caixa('missoes', (.75, .75, .75), (0, 0, .65), mat='pedra', bevel=.05); m.caixa('missoes_c', (.9, .9, .14), (0, 0, 1.08), mat='pedra')
    m.torno('missoes_c', [(.3, 1.14), (.27, 1.6), (.2, 1.95), (.24, 2.15), (.12, 2.32), (0, 2.34)], mat='pedra', lados=12); m.esf('missoes_c', .15, (0, 0, 2.46), (1, 1, 1.15), 'pedra'); m.torno('missoes', [(.22, 2.6), (.24, 2.62), (.22, 2.64)], mat='pedra', lados=12)
    for sx in (-1, 1): m.caixa('missoes_c', (.1, .3, .12), (sx * .13, -.2, 1.95), (0, 0, sx * 30), 'pedra', .03)
    return m
def placa_estrada():
    m = M('placa_estrada', 99); m.cil('madeira_e', .08, 2.3, (0, 0, 0), lados=8)
    for k, (t, a) in enumerate((('SÍTIO', 8), ('VILA', -8), ('CTG', 6))): 
        with m.em((0, -.1, 2.0 - k * .42), a * .3): s = 1 if k % 2 == 0 else -1; m.prisma('madeira_c', [(-.55 * s, -.16), (.5 * s, -.16), (.72 * s, 0), (.5 * s, .16), (-.55 * s, .16)], .06, (0, 0, 0), 'madeira', .05); m.texto(t, .22, 'madeira_e', (0, -.035, .01), prof=.005)
    m.pedra('pedra', (.5, .5, .3), (0, 0, .08)); return m

TODOS = dict(galpao_ctg=galpao_ctg, fogo_chao=fogo_chao, arquibancada=arquibancada, palanque=palanque, cerca_rodeio=cerca_rodeio, vaquinha=vaquinha, bandeirinhas=bandeirinhas, mesa_campo=mesa_campo,
    mastro_rs=mastro('mastro_rs', RS), mastro_br=mastro('mastro_br', BR), porteira_ctg=porteira_ctg,
    farol=farol, casa_pesca=casa_pesca, barco_a=lambda: barco('barco_a', 63, '#3f7fa0', '#f5f1e6'), barco_b=lambda: barco('barco_b', 64, '#c9523c', '#f2d27a'), trapiche=trapiche, rede=rede, junco=junco, guarda_sol=boia_p,
    araucaria_a=lambda: araucaria('araucaria_a', 71, 7.0), araucaria_b=lambda: araucaria('araucaria_b', 72, 5.6), xaxim=xaxim, basalto_a=lambda: basalto('basalto_a', 74, 4.0, 3.6), basalto_b=lambda: basalto('basalto_b', 75, 4.0, 3.0),
    rochedo_a=lambda: rochedo('rochedo_a', 76, 1.0), rochedo_b=lambda: rochedo('rochedo_b', 81, .6), pinguela=pinguela, cabana=cabana, pinhao=pinha, marcela=marcela,
    igreja_missoes=igreja_missoes, cruz_missioneira=cruz_missioneira, muro_a=lambda: muro_missoes('muro_a', 93, 6.0, lambda x: 1.7 + math.sin(x * 1.7) * .7), muro_b=lambda: muro_missoes('muro_b', 94, 4.0, lambda x: 1.0 + x * .35 + math.sin(x * 4) * .3),
    arcada=arcada, museu=museu, reliquia=reliquia, estatua=estatua, placa_estrada=placa_estrada)
if __name__ == '__main__': rodar(TODOS)
