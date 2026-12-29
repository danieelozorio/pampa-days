"""Plantas do Pampa gaúcho (direção artística 2026-12-29): butiazeiro, espinilho, salgueiro,
figueira e capim-dos-pampas. Cada espécie sai em 3 variações (altura, inclinação e cor diferentes).
uso: python pampa.py -- <pasta_saida>"""
import sys, os, math, random
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import bpy, lib

SAIDA = sys.argv[sys.argv.index('--') + 1]
MATA, CAMPO, PASTO = '#365437', '#78954A', '#A3B968'
MADEIRA, TRIGO, TERRA = '#805438', '#D9AD55', '#A65E3F'
lib.limpar()

def tira(cor, pts, larg, var=.08, pontas=.15):
    """Folha/lâmina: faixa que estreita para a ponta. pts = pontos do eixo (x,y,z); larg na direção lateral."""
    lat = (0, 0, 0)
    v, f = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        d = [pts[min(i + 1, n - 1)][k] - pts[max(i - 1, 0)][k] for k in range(3)]
        l = math.hypot(d[0], d[1])
        lx, ly = (-d[1] / l, d[0] / l) if l > 1e-4 else (1.0, 0.0)
        w = larg * (1 - (1 - pontas) * (i / (n - 1)) ** 1.5) / 2
        v += [(p[0] - lx * w, p[1] - ly * w, p[2]), (p[0] + lx * w, p[1] + ly * w, p[2])]
        if i:
            a = 2 * (i - 1)
            f.append((a, a + 1, a + 3, a + 2))
    return lib.malha(cor, v, f, var=var, mat='pintado')

def arco(ang, comp, alt0, cai, passos=6, z0=0.0, r0=0.0):
    """Eixo que sobe e se curva para fora (folha de palmeira, lâmina de capim)."""
    pts = []
    for i in range(passos + 1):
        t = i / passos
        r = r0 + comp * t
        z = z0 + alt0 * t - cai * t * t
        pts.append((r * math.cos(ang), r * math.sin(ang), z))
    return pts

def bolota(cor, r, pos, esc, rnd, var=.07):
    return lib.esfera(cor, r, pos, esc=esc, seg=10, anel=7, var=var)

def verde(rnd, base=(MATA, CAMPO, PASTO), pesos=(.4, .4, .2)):
    return rnd.choices(base, pesos)[0]

def butia(rnd, alt):
    inc = rnd.uniform(-.06, .06)
    lib.cilindro('#9A7B58', .17, alt, (0, 0, alt / 2), rot=(inc, 0, 0), lados=9, r2=.12, var=.04)
    for k in range(5):   # anéis das folhas velhas
        lib.cilindro('#7A5E44', .19, .07, (0, 0, alt * (.15 + .17 * k)), lados=9, var=.05)
    n = rnd.randint(13, 17)
    for i in range(n):
        ang = i * 2.4 + rnd.uniform(-.2, .2)
        cima = i / n   # folhas de cima mais em pé
        cor = rnd.choice(['#6F8F48', '#7E9C4E', '#5E7F43', '#8FAE58'])
        tira(cor, arco(ang, rnd.uniform(1.5, 2.0), 1.0 - .6 * cima + .2, 1.9 - 1.1 * cima, z0=alt, passos=7), .5)
    for k in range(3):   # cacho de coquinhos
        a = rnd.uniform(0, 6.28)
        for j in range(5):
            bolota('#E2A83A', .07, (.22 * math.cos(a) + rnd.uniform(-.08, .08), .22 * math.sin(a) + rnd.uniform(-.08, .08), alt - .15 - j * .06), (1, 1, 1.1), rnd)

def espinilho(rnd, alt):
    lib.cilindro(rnd.choice(['#5A4636', '#6A5240']), .13, alt, (0, 0, alt / 2), rot=(rnd.uniform(-.1, .1), rnd.uniform(-.1, .1), 0), lados=8, r2=.07, var=.05)
    for k in range(3):   # galhos tortos
        a = k * 2.1 + rnd.uniform(-.4, .4)
        lib.cilindro('#5A4636', .05, 1.1, (.45 * math.cos(a), .45 * math.sin(a), alt * .85), rot=(math.sin(a) * .9, -math.cos(a) * .9, 0), lados=6, var=.04)
    # copa baixa e larga em camadas finas (guarda-chuva), folhagem miúda e clara
    for k in range(rnd.randint(5, 7)):
        a = rnd.uniform(0, 6.28); r = rnd.uniform(0, 1.5)
        bolota(verde(rnd, (CAMPO, PASTO, '#6E8A3C'), (.3, .3, .4)), rnd.uniform(.8, 1.2),
               (r * math.cos(a), r * math.sin(a), alt + rnd.uniform(-.1, .35)), (1.5, 1.5, .38), rnd)

def salgueiro(rnd, alt):
    lib.cilindro('#6B5B45', .2, alt * .55, (0, 0, alt * .275), rot=(rnd.uniform(-.12, .12), 0, 0), lados=8, r2=.14, var=.05)
    for k in range(5):
        a = k * 1.3 + rnd.uniform(-.3, .3)
        lib.cilindro('#6B5B45', .07, alt * .5, (.35 * math.cos(a), .35 * math.sin(a), alt * .75), rot=(math.sin(a) * .6, -math.cos(a) * .6, 0), lados=6, var=.04)
    for k in range(4):
        a = rnd.uniform(0, 6.28); r = rnd.uniform(.2, 1.0)
        bolota(verde(rnd, ('#7FA05A', '#8DAF62', CAMPO), (.35, .35, .3)), rnd.uniform(.9, 1.3),
               (r * math.cos(a), r * math.sin(a), alt * .98), (1.1, 1.1, .6), rnd)
    for i in range(44):   # ramos pendentes
        a = rnd.uniform(0, 6.28); r = rnd.uniform(.5, 1.9)
        x, y = r * math.cos(a), r * math.sin(a)
        c = rnd.uniform(2.0, 3.4)
        tira(rnd.choice(['#8DAF62', '#7FA05A', '#9CB86C']),
             [(x, y, alt * .95 - c * t + .05 * math.sin(t * 9)) for t in (0, .25, .5, .75, 1)], .22, pontas=.3)

def figueira(rnd, alt):
    lib.cilindro('#7B6A58', .55, alt * .45, (0, 0, alt * .22), lados=10, r2=.4, var=.04)
    for k in range(6):   # raízes tabulares
        a = k * 1.05 + rnd.uniform(-.2, .2)
        lib.cilindro('#7B6A58', .16, 1.2, (.55 * math.cos(a), .55 * math.sin(a), .3), rot=(math.sin(a) * 1.15, -math.cos(a) * 1.15, 0), lados=6, r2=.04, var=.05)
    for k in range(4):
        a = k * 1.6 + rnd.uniform(-.3, .3)
        lib.cilindro('#7B6A58', .24, alt * .5, (.8 * math.cos(a), .8 * math.sin(a), alt * .62), rot=(math.sin(a) * .7, -math.cos(a) * .7, 0), lados=8, r2=.14, var=.05)
    for k in range(9):
        a = k * .7 + rnd.uniform(-.3, .3); r = rnd.uniform(.5, 2.4)
        bolota(verde(rnd, (MATA, '#456A3A', CAMPO), (.45, .35, .2)), rnd.uniform(1.2, 1.8),
               (r * math.cos(a), r * math.sin(a), alt * .9 + rnd.uniform(0, .8)), (1.15, 1.15, .72), rnd)

def capim(rnd, alt):
    for i in range(rnd.randint(34, 44)):
        ang = rnd.uniform(0, 6.28)
        cor = rnd.choice(['#8AA352', '#A3B968', '#7A9448', '#B7BF72'])
        tira(cor, arco(ang, rnd.uniform(.5, .95) * alt, alt * rnd.uniform(.6, 1.0), rnd.uniform(.3, .8) * alt, passos=5, r0=.04), .2, pontas=.08)
    for i in range(rnd.randint(7, 11)):   # penachos claros (flores do capim-dos-pampas)
        a = rnd.uniform(0, 6.28); r = rnd.uniform(.05, .25)
        x, y = r * math.cos(a), r * math.sin(a)
        h = alt * rnd.uniform(1.5, 1.95)
        lib.cilindro('#C9B77E', .012, h, (x, y, h / 2), lados=4, var=.04)
        lib.esfera(rnd.choice(['#E8C77A', '#E7D5AF', '#D9AD55']), .12, (x + .05, y, h), esc=(.8, .8, 3.2), seg=8, anel=6, var=.05)

ESPECIES = [('Butia', butia, (2.4, 3.2, 2.8)), ('Espinilho', espinilho, (2.6, 3.4, 3.0)),
            ('Salgueiro', salgueiro, (4.0, 5.0, 4.4)), ('Figueira', figueira, (5.5, 7.0, 6.2)),
            ('CapimPampas', capim, (1.1, 1.5, 1.3))]
objs = []
for nome, fn, alts in ESPECIES:
    for v, alt in enumerate(alts):
        rnd = random.Random(sum(map(ord, nome)) + v * 17)
        fn(rnd, alt)
        o = lib.finalizar(f'{nome}{v + 1}', escurece_base=.14)
        objs.append(o)
print({o.name: len(o.data.polygons) for o in objs})
lib.exportar(os.path.join(SAIDA, 'pampa.glb'), os.path.join(SAIDA, 'blend', 'pampa.blend'), objs)

if '--previa' in sys.argv:   # fileira só para conferir; vem depois da exportação
    for i, o in enumerate(objs):
        o.location = ((i % 3) * 5 - 5 + (i // 3) * 0, (i // 3) * 7 - 3, 0)
    lib.render_previa(os.path.join(SAIDA, 'previa_pampa.png'), alvo=(0, 8, 2), dist=75, yaw=-10, pitch=40, tam=(1400, 900))
