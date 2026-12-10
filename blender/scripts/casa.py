# Casa da estância: dois pavimentos (térreo + sótão com águas-furtadas),
# varanda na frente, chaminé de pedra à direita.
# Pegada igual à da casa antiga: 10 × 5,5 tiles, centro em (31,5; 4,25) no Godot.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from pecas import *

SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '/home/claude/blender/saida'
limpar()
rnd = random.Random(21)
P = PAL
W, D = 10.0, 5.5          # largura (X) e profundidade (Y)
hw, hd = W / 2, D / 2
BASE = 0.24               # altura do alicerce (= piso da varanda)
TOPO = BASE + 3.2         # topo das paredes
CUME = 6.0
BEIRAL = 0.45

# alicerce de pedra e corpo da casa
caixa(P['pedra'], (W + 0.2, D + 0.2, BASE), (0, 0, BASE / 2), bevel=0.04, var=0.03)
caixa(P['creme'], (W - 0.1, D - 0.1, TOPO - BASE), (0, 0, (TOPO + BASE) / 2), bevel=0, var=0.0)
pedras_muro(-hw - 0.1, hw + 0.1, 0, BASE, -hd - 0.1, frente=-1, eixo='x', rnd=rnd, tam=0.24, prof=0.06)
# revestimento de tábuas (frente, laterais e fundos)
tabuado(-hw, hw, BASE, TOPO, -hd, frente=-1, eixo='x', cor='creme', rnd=rnd)
tabuado(-hw, hw, BASE, TOPO, hd, frente=1, eixo='x', cor='creme', rnd=rnd)
tabuado(-hd, hd, BASE, TOPO, -hw, frente=-1, eixo='y', cor='creme', rnd=rnd)
tabuado(-hd, hd, BASE, TOPO, hw, frente=1, eixo='y', cor='creme', rnd=rnd)
# cantoneiras de madeira
for sx in (-1, 1):
    for sy in (-1, 1):
        caixa(P['madeira_casa'], (0.24, 0.24, TOPO - BASE + 0.05), (sx * (hw + 0.02), sy * (hd + 0.02), (TOPO + BASE) / 2), bevel=0.03, var=0.04)
# faixa entre pavimentos e beiral
caixa(P['madeira_casa'], (W + 0.14, D + 0.14, 0.16), (0, 0, TOPO - 0.05), bevel=0.02, var=0.03)

# empenas (triângulos das laterais) com tábuas
for sx in (-1, 1):
    x = sx * (hw - 0.05)
    vs = [(x, -hd, TOPO), (x, hd, TOPO), (x, 0, CUME - 0.05), (x + sx * 0.1, -hd, TOPO), (x + sx * 0.1, hd, TOPO), (x + sx * 0.1, 0, CUME - 0.05)]
    malha(P['creme'], vs, [[0, 2, 1], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], var=0.02)
    # tábuas verticais na empena
    k = 0
    yy = -hd + 0.15
    while yy < hd - 0.1:
        topo = TOPO + (CUME - TOPO) * (1 - abs(yy) / hd) - 0.1
        if topo - TOPO > 0.15:
            caixa(P['creme'], (0.05, 0.26, topo - TOPO), (x + sx * 0.12, yy, (topo + TOPO) / 2), bevel=0.01, var=0.05)
        yy += 0.3
    janela(0, x + sx * 0.14, TOPO + 0.95, w=0.6, h=0.7, frente=sx, eixo='y', venezianas=False, floreira=False, rnd=rnd)

# telhado de telhas
rcores = [P['telhado']] * 5 + [P['telhado_luz']] * 2 + [P['telhado_sombra']]
telhado_duas_aguas(-hw - BEIRAL, hw + BEIRAL, -hd - BEIRAL, TOPO - 0.35, CUME, rcores, fileiras=8, rnd=rnd)
# testeiras nas pontas do telhado
ang = math.atan2(CUME - TOPO + 0.35, hd + BEIRAL)
comp = math.hypot(CUME - TOPO + 0.35, hd + BEIRAL)
for sx in (-1, 1):
    for sy in (-1, 1):
        caixa(P['madeira_casa_sombra'], (0.12, comp + 0.1, 0.2),
              (sx * (hw + BEIRAL + 0.02), sy * (hd + BEIRAL) / 2, (TOPO - 0.35 + CUME) / 2 + 0.05),
              rot=(-sy * math.degrees(ang), 0, 0), bevel=0.02, var=0.03)
caixa(P['telhado_sombra'], (W + 2 * BEIRAL + 0.1, 0.36, 0.2), (0, 0, CUME + 0.1), bevel=0.05, seg=2, var=0.02)

# águas-furtadas (2 janelas do sótão na frente)
incl = (CUME - (TOPO - 0.35)) / (hd + BEIRAL)
for dx in (-2.5, 2.5):
    yf = -1.85
    zr = TOPO - 0.35 + incl * (hd + BEIRAL + yf)
    z0, z1 = zr - 0.2, zr + 0.95
    caixa(P['creme'], (1.3, 1.85, z1 - z0), (dx, yf + 0.92, (z0 + z1) / 2), bevel=0.02, var=0.02)
    janela(dx, yf - 0.02, (z0 + z1) / 2 + 0.12, w=0.6, h=0.6, frente=-1, venezianas=False, floreira=False, rnd=rnd)
    for sx in (-1, 1):
        caixa(P['madeira_casa'], (0.12, 0.12, z1 - z0), (dx + sx * 0.66, yf - 0.02, (z0 + z1) / 2), bevel=0.02)
    # telhadinho
    for sx in (-1, 1):
        caixa(P['telhado'], (0.95, 2.2, 0.09), (dx + sx * 0.42, yf + 0.85, z1 + 0.27), rot=(0, sx * 32, 0), bevel=0.015, var=0.06)
        caixa(P['telhado_sombra'], (0.95, 0.06, 0.1), (dx + sx * 0.42, yf - 0.26, z1 + 0.22), rot=(0, sx * 32, 0), bevel=0.01, var=0.03)
    caixa(P['telhado_sombra'], (0.14, 2.2, 0.12), (dx, yf + 0.85, z1 + 0.55), bevel=0.03)
    vs = [(dx - 0.65, yf - 0.03, z1), (dx + 0.65, yf - 0.03, z1), (dx, yf - 0.03, z1 + 0.5),
          (dx - 0.65, yf + 0.2, z1), (dx + 0.65, yf + 0.2, z1), (dx, yf + 0.2, z1 + 0.5)]
    malha(P['branco'], vs, [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]], var=0.02)

# chaminé de pedra (topo ≈ 6,4, onde nasce a fumaça)
cx, cy = 3.4, -0.45
for k in range(9):
    z = 4.6 + k * 0.22
    for (ox, oy, w, d) in [(0, -0.3, 0.86, 0.26), (0, 0.3, 0.86, 0.26), (-0.3, 0, 0.26, 0.4), (0.3, 0, 0.26, 0.4)]:
        caixa(rnd.choice([P['tijolo'], P['tijolo_luz'], P['tijolo_sombra']]),
              (w * rnd.uniform(0.95, 1.05), d * rnd.uniform(0.95, 1.05), 0.21),
              (cx + ox + (0.02 if k % 2 else -0.02), cy + oy, z + 0.11), bevel=0.04, seg=2, var=0.05)
caixa(P['pedra'], (0.98, 0.98, 0.14), (cx, cy, 4.6 + 9 * 0.22 + 0.07), bevel=0.04, seg=2)
caixa(P['pedra_escura'], (0.5, 0.5, 0.06), (cx, cy, 4.6 + 9 * 0.22 + 0.12), bevel=0.0)

# janelas do térreo e porta
YW = -hd - 0.06
for dx in (-3.6, -2.0, 2.0, 3.6):
    janela(dx, YW, BASE + 1.35, w=0.75, h=0.95, rnd=rnd)
for sx in (-1, 1):
    janela(-0.9, sx * (hw + 0.06), BASE + 1.35, w=0.75, h=0.95, frente=sx, eixo='y', rnd=rnd)
    janela(1.3, sx * (hw + 0.06), BASE + 1.35, w=0.75, h=0.95, frente=sx, eixo='y', rnd=rnd)
# porta de duas folhas com bandeira
caixa(P['madeira_sombra'], (1.15, 0.08, 2.05), (0, YW + 0.02, BASE + 1.02), bevel=0.0)
for sx in (-1, 1):
    caixa(P['madeira'], (0.52, 0.1, 1.9), (sx * 0.28, YW - 0.03, BASE + 0.97), bevel=0.02, var=0.05)
    for z in (0.55, 1.35):
        caixa(P['madeira_luz'], (0.36, 0.04, 0.55), (sx * 0.28, YW - 0.09, BASE + z), bevel=0.02, var=0.04)
    esfera('#E0B040', 0.035, (sx * 0.07, YW - 0.12, BASE + 1.0), seg=8, anel=6)
for (w, h, x, z) in [(0.1, 2.3, -0.66, 1.1), (0.1, 2.3, 0.66, 1.1), (1.42, 0.12, 0, 2.2)]:
    caixa(P['branco'], (w, 0.14, h), (x, YW - 0.04, BASE + z), bevel=0.02)
caixa(P['vidro'], (1.1, 0.04, 0.3), (0, YW - 0.01, BASE + 2.42), mat='janela', bevel=0, var=0.0)
caixa(P['branco'], (1.42, 0.14, 0.1), (0, YW - 0.04, BASE + 2.62), bevel=0.02)

# varanda: deck, pilares, guarda-corpo e telhadinho
VY0, VY1 = -hd, -hd - 1.4
caixa(P['madeira_sombra'], (W - 0.3, 1.45, BASE - 0.04), (0, (VY0 + VY1) / 2, (BASE - 0.04) / 2), bevel=0.02)
x = -hw + 0.15
while x < hw - 0.15:
    caixa(P['madeira'], (0.3, 1.45, 0.05), (x + 0.15, (VY0 + VY1) / 2, BASE - 0.02), bevel=0.01, var=0.08)
    x += 0.31
caixa(P['madeira'], (1.4, 0.4, 0.12), (0, VY1 - 0.2, 0.06), bevel=0.02, var=0.04)   # degrau
pil = [-4.5, -2.7, -0.9, 0.9, 2.7, 4.5]
for px in pil:
    caixa(P['branco'], (0.16, 0.16, 2.4), (px, VY1 + 0.12, BASE + 1.2), bevel=0.03, var=0.02)
    caixa(P['branco_sombra'], (0.26, 0.26, 0.14), (px, VY1 + 0.12, BASE + 0.07), bevel=0.02)
for a, b in zip(pil[:-1], pil[1:]):
    if a == -0.9:
        continue
    caixa(P['branco'], (b - a, 0.1, 0.08), ((a + b) / 2, VY1 + 0.12, BASE + 0.82), bevel=0.015)
    caixa(P['branco'], (b - a, 0.08, 0.06), ((a + b) / 2, VY1 + 0.12, BASE + 0.2), bevel=0.01)
    n = int((b - a) / 0.22)
    for k in range(1, n):
        caixa(P['branco_luz'], (0.05, 0.05, 0.6), (a + k * (b - a) / n, VY1 + 0.12, BASE + 0.5), bevel=0, var=0.03)
caixa(P['branco'], (W - 0.2, 0.2, 0.18), (0, VY1 + 0.12, BASE + 2.45), bevel=0.02)
# telhado da varanda (uma água)
z_alto, z_baixo = TOPO - 0.45, BASE + 2.55
prof = abs(VY1 - VY0) + 0.35
ang = math.degrees(math.atan2(z_alto - z_baixo, prof))
fil = 3
for r in range(fil):
    t = (r + 0.5) / fil
    y = VY1 - 0.35 + prof * t
    z = z_baixo + (z_alto - z_baixo) * t + 0.06
    xx = -hw - 0.1
    while xx < hw + 0.1:
        w = min(0.55 * rnd.uniform(0.85, 1.15), hw + 0.1 - xx)
        caixa(rnd.choice(rcores), (w * 0.98, prof / fil * 1.3, 0.08), (xx + w / 2, y, z), rot=(ang + 3, 0, 0), bevel=0.012, var=0.07)
        xx += w
caixa(P['madeira_casa_sombra'], (W + 0.2, 0.1, 0.16), (0, VY1 - 0.36, z_baixo - 0.02), bevel=0.02)

# detalhes da varanda: banco, vasos, lampião e cuia de chimarrão no banco
caixa(P['madeira'], (1.5, 0.42, 0.07), (-2.0, VY0 - 0.35, BASE + 0.45), bevel=0.02)
caixa(P['madeira'], (1.5, 0.07, 0.45), (-2.0, VY0 - 0.14, BASE + 0.72), bevel=0.02)
for sx in (-1, 1):
    caixa(P['madeira_sombra'], (0.07, 0.38, 0.45), (-2.0 + sx * 0.68, VY0 - 0.35, BASE + 0.22), bevel=0.01)
cilindro('#5E8A3A', 0.07, 0.12, (-1.6, VY0 - 0.35, BASE + 0.55), lados=10, r2=0.09)   # cuia
cilindro('#C9C2B0', 0.012, 0.18, (-1.57, VY0 - 0.36, BASE + 0.66), lados=6, rot=(0, 15, 0))  # bomba
for px in (-0.65, 0.65):
    cilindro('#B55A3A', 0.2, 0.32, (px * 1.0, VY1 + 0.35, BASE + 0.16), lados=12, r2=0.26)
    esfera(P['copa'], 0.3, (px, VY1 + 0.35, BASE + 0.5), seg=10, anel=8, var=0.1)
    for k in range(4):
        a = k * 1.6
        esfera(rnd.choice([P['flor_vermelha'], P['flor_rosa']]), 0.07,
               (px + math.cos(a) * 0.22, VY1 + 0.35 + math.sin(a) * 0.22, BASE + 0.6), seg=6, anel=4)
# lampião ao lado da porta
caixa(P['madeira_sombra'], (0.06, 0.25, 0.06), (0.95, YW - 0.12, BASE + 2.0), bevel=0)
caixa('#3E3A36', (0.18, 0.18, 0.05), (0.95, YW - 0.3, BASE + 2.12), bevel=0.01)
caixa('#FFD36B', (0.13, 0.13, 0.22), (0.95, YW - 0.3, BASE + 1.98), bevel=0.01, mat='janela')
caixa('#3E3A36', (0.18, 0.18, 0.04), (0.95, YW - 0.3, BASE + 1.86), bevel=0.01)

# arbustos floridos encostados na casa
for x0 in (-4.4, -3.1, 2.8, 4.3):
    esfera(P['copa'], 0.32, (x0, VY1 - 0.55, 0.25), esc=(1.3, 0.9, 0.9), seg=10, anel=8, var=0.12)
    cf = rnd.choice([P['flor_amarela'], P['flor_vermelha'], P['flor_rosa']])
    for k in range(7):
        a = rnd.uniform(0, 6.28)
        esfera(cf, 0.045, (x0 + math.cos(a) * 0.36, VY1 - 0.55 + math.sin(a) * 0.25, 0.3 + rnd.uniform(0.05, 0.22)), seg=6, anel=4)

casa = finalizar('Casa', escurece_base=0.18)
render_previa(os.path.join(SAIDA, 'previa_casa.png'), alvo=(0, -0.8, 2.4), dist=24, yaw=-18, pitch=38)
exportar(os.path.join(SAIDA, 'casa.glb'), os.path.join(SAIDA, 'blend', 'casa.blend'))
print('faces', len(casa.data.polygons))
