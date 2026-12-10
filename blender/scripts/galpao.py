# Galpão vermelho com telhado gambrel (quebrado) e portão duplo em X,
# mais os dois silos de metal colados à direita.
# Centro do galpão no Godot: (30,4; 15). Silos em (35,6; 14,3) e (37,3; 15,1).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from pecas import *
import lib

SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '/home/claude/blender/saida'
limpar()
rnd = random.Random(33)
P = PAL
W, D = 8.2, 5.6
hw, hd = W / 2, D / 2
BASE = 0.2
TOPO = 3.3
# perfil gambrel (x, z), do beiral esquerdo ao direito
BEIRAL = 0.35
perfil = [(-hw - BEIRAL, TOPO - 0.25), (-2.75, 5.25), (0, 6.6), (2.75, 5.25), (hw + BEIRAL, TOPO - 0.25)]

def z_telhado(x):
    for (x0, z0), (x1, z1) in zip(perfil[:-1], perfil[1:]):
        if x0 <= x <= x1:
            return z0 + (z1 - z0) * (x - x0) / (x1 - x0)
    return TOPO

def z_empena(x):
    # topo da parede da empena (um pouco abaixo do telhado)
    return z_telhado(x) - 0.12

# alicerce e miolo
caixa(P['pedra'], (W + 0.15, D + 0.15, BASE), (0, 0, BASE / 2), bevel=0.04, var=0.03)
caixa(P['galpao_sombra'], (W - 0.1, D - 0.1, TOPO - BASE), (0, 0, (TOPO + BASE) / 2), bevel=0, var=0)
vs = []
# empenas (pentágono) na frente e no fundo
for sy in (-1, 1):
    y = sy * (hd - 0.05)
    pts = [(-hw + 0.05, TOPO - 0.1), (-2.7, 5.15), (0, 6.45), (2.7, 5.15), (hw - 0.05, TOPO - 0.1)]
    v = [(x, y, z) for x, z in pts] + [(x, y - sy * 0.1, z) for x, z in pts]
    malha(P['galpao_sombra'], v, [[0, 1, 2, 3, 4], [9, 8, 7, 6, 5]] + [[i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i] for i in range(5)], var=0)
# tábuas verticais vermelhas
for sy in (-1, 1):
    tabuas_verticais(-hw, hw, BASE, TOPO, sy * hd, frente=sy, eixo='x', cor='galpao', perfil=z_empena)
for sx in (-1, 1):
    tabuas_verticais(-hd, hd, BASE, TOPO, sx * hw, frente=sx, eixo='y', cor='galpao')
# faixa branca no pé, cantos e beirais
for sy in (-1, 1):
    caixa(P['branco'], (W + 0.2, 0.14, 0.18), (0, sy * (hd + 0.07), BASE + 0.09), bevel=0.02)
for sx in (-1, 1):
    caixa(P['branco'], (0.14, D + 0.2, 0.18), (sx * (hw + 0.07), 0, BASE + 0.09), bevel=0.02)
    for sy in (-1, 1):
        caixa(P['branco'], (0.2, 0.2, TOPO - BASE), (sx * (hw + 0.06), sy * (hd + 0.06), (TOPO + BASE) / 2), bevel=0.03)
# arremate branco acompanhando o gambrel na frente e no fundo
for sy in (-1, 1):
    for (x0, z0), (x1, z1) in zip(perfil[:-1], perfil[1:]):
        L = math.hypot(x1 - x0, z1 - z0)
        a = math.degrees(math.atan2(z1 - z0, x1 - x0))
        caixa(P['branco'], (L + 0.1, 0.16, 0.18), ((x0 + x1) / 2, sy * (hd + BEIRAL + 0.05), (z0 + z1) / 2 + 0.06),
              rot=(0, -a, 0), bevel=0.03)

# telhado cinza de telhas, 4 águas do gambrel, fileiras ao longo de Y
cores = [P['telha_cinza']] * 5 + [P['telha_cinza_luz']] * 2 + [P['telha_cinza_sombra']]
Y0, Y1 = -hd - BEIRAL, hd + BEIRAL
for (x0, z0), (x1, z1) in zip(perfil[:-1], perfil[1:]):
    sobe = z1 > z0
    (xa, za), (xb, zb) = ((x0, z0), (x1, z1)) if sobe else ((x1, z1), (x0, z0))  # a = baixo
    L = math.hypot(xb - xa, zb - za)
    fil = max(2, round(L / 0.5))
    ang = math.degrees(math.atan2(zb - za, abs(xb - xa)))
    sgn = 1 if xb > xa else -1
    for r in range(fil):
        t = (r + 0.5) / fil
        x = xa + (xb - xa) * t
        z = za + (zb - za) * t + 0.07
        y = Y0
        while y < Y1 - 1e-3:
            w = min(0.55 * rnd.uniform(0.85, 1.15), Y1 - y)
            caixa(rnd.choice(cores), (L / fil * 1.3, w * 0.98, 0.09), (x, y + w / 2, z),
                  rot=(0, -sgn * (ang + 3), 0), bevel=0.012, var=0.05)
            y += w
caixa(P['telha_cinza_sombra'], (0.34, Y1 - Y0 + 0.1, 0.2), (0, 0, 6.68), bevel=0.05, seg=2)

# portão duplo em X (frente = -Y)
YF = -hd - 0.08
pw, ph = 3.0, 2.6
caixa('#3A1F18', (pw, 0.06, ph), (0, YF + 0.04, BASE + ph / 2), bevel=0, var=0)
for sx in (-1, 1):
    cx = sx * pw / 4
    tabuas_verticais(cx - pw / 4 + 0.05, cx + pw / 4 - 0.05, BASE + 0.05, BASE + ph - 0.05, YF - 0.02, frente=-1, eixo='x', cor='galpao_luz', tab=0.28, var=0.06)
    yb = YF - 0.13
    for (w, h, x, z) in [(pw / 2, 0.14, cx, BASE + 0.1), (pw / 2, 0.14, cx, BASE + ph - 0.07),
                         (0.14, ph, cx - pw / 4 + 0.07, BASE + ph / 2), (0.14, ph, cx + pw / 4 - 0.07, BASE + ph / 2)]:
        caixa(P['branco'], (w, 0.08, h), (x, yb, z), bevel=0.02, var=0.02)
    diag = math.hypot(pw / 2 - 0.2, ph - 0.2)
    a = math.degrees(math.atan2(ph - 0.2, pw / 2 - 0.2))
    for s in (-1, 1):
        caixa(P['branco'], (diag, 0.07, 0.13), (cx, yb - 0.01, BASE + ph / 2), rot=(0, s * a, 0), bevel=0.02, var=0.02)
caixa(P['branco'], (pw + 0.5, 0.16, 0.18), (0, YF - 0.06, BASE + ph + 0.12), bevel=0.02)   # verga
caixa(P['metal_escuro'], (pw + 1.4, 0.08, 0.08), (0, YF - 0.2, BASE + ph + 0.3), bevel=0.01)  # trilho
# porta do palheiro com feno
zl = 4.25
caixa('#3A1F18', (1.2, 0.06, 1.0), (0, YF + 0.04, zl), bevel=0)
for (w, h, x, z) in [(1.4, 0.12, 0, zl + 0.56), (1.4, 0.12, 0, zl - 0.56), (0.12, 1.2, -0.66, zl), (0.12, 1.2, 0.66, zl)]:
    caixa(P['branco'], (w, 0.12, h), (x, YF - 0.06, z), bevel=0.02)
for k in range(9):
    caixa(rnd.choice([P['feno'], P['feno_sombra']]), (rnd.uniform(0.25, 0.45), 0.4, rnd.uniform(0.15, 0.3)),
          (rnd.uniform(-0.4, 0.4), YF - 0.05, zl - 0.35 + rnd.uniform(0, 0.4)), rot=(0, rnd.uniform(-25, 25), rnd.uniform(-20, 20)), bevel=0.03, var=0.08)
caixa(P['madeira_sombra'], (0.14, 1.0, 0.14), (0, YF - 0.45, 5.25), bevel=0.02)  # viga da polia
cilindro(P['metal_escuro'], 0.1, 0.06, (0, YF - 0.9, 5.15), rot=(90, 0, 0), lados=12)
# janelas da frente e da lateral esquerda
for dx in (-2.75, 2.75):
    janela(dx, YF - 0.02, BASE + 1.7, w=0.7, h=0.7, venezianas=False, floreira=False, rnd=rnd)
for dy in (-1.3, 1.3):
    janela(dy, -hw - 0.08, BASE + 1.8, w=0.7, h=0.7, frente=-1, eixo='y', venezianas=False, floreira=False, rnd=rnd)
# lampião sobre o portão
caixa('#3E3A36', (0.2, 0.2, 0.05), (0, YF - 0.3, BASE + ph + 0.62), bevel=0.01)
caixa('#FFD36B', (0.14, 0.14, 0.2), (0, YF - 0.3, BASE + ph + 0.48), bevel=0.01, mat='janela')
# cata-vento de galo no cume
cilindro(P['metal_escuro'], 0.025, 0.9, (0, -hd + 0.2, 7.1), lados=6)
caixa(P['metal_escuro'], (0.6, 0.03, 0.03), (0, -hd + 0.2, 7.3), bevel=0)
caixa(P['metal_escuro'], (0.03, 0.6, 0.03), (0, -hd + 0.2, 7.3), bevel=0)
malha('#3E3A36', [(-0.25, -hd + 0.2, 7.5), (0.25, -hd + 0.2, 7.5), (0.32, -hd + 0.2, 7.75), (0.1, -hd + 0.2, 7.68),
                   (0.0, -hd + 0.2, 7.9), (-0.15, -hd + 0.2, 7.72), (-0.3, -hd + 0.2, 7.62)], [[0, 1, 2, 3, 4, 5, 6]], var=0)

galpao = finalizar('Galpao', escurece_base=0.2)

# ---------------------------------------------------------------- silos
metal = material('metal', rough=0.5, metal=0.15)
def silo(cx, cy, h, r=0.97):
    cilindro(P['pedra'], r + 0.15, 0.25, (cx, cy, 0.125), lados=24, bevel=0.03)
    n = int(h / 0.25)
    for k in range(n):
        z = 0.25 + k * (h - 0.25) / n
        rr = r + (0.025 if k % 2 else 0)
        cilindro(P['metal_luz'] if k % 2 else P['metal'], rr, (h - 0.25) / n + 0.001, (cx, cy, z + (h - 0.25) / n / 2), lados=28, mat=metal, var=0.02)
    for z in (0.3, h * 0.5, h - 0.05):
        cilindro(P['metal_sombra'], r + 0.05, 0.08, (cx, cy, z), lados=28, mat=metal, var=0.02)
    esfera(P['metal_luz'], r + 0.08, (cx, cy, h), esc=(1, 1, 0.55), seg=28, anel=10, mat=metal, var=0.02)
    cilindro(P['metal_sombra'], 0.22, 0.35, (cx, cy, h + 0.62), lados=12, r2=0.08, mat=metal)
    esfera(P['metal_escuro'], 0.09, (cx, cy, h + 0.82), seg=8, anel=6, mat=metal)
    # escada na frente
    ly = cy - r - 0.12
    for sx in (-0.18, 0.18):
        caixa(P['metal_escuro'], (0.04, 0.04, h - 0.3), (cx + sx, ly, 0.3 + (h - 0.3) / 2), bevel=0, mat=metal)
    z = 0.45
    while z < h - 0.1:
        caixa(P['metal_escuro'], (0.36, 0.03, 0.03), (cx, ly, z), bevel=0, mat=metal)
        z += 0.3
    # gaiola da escada (arcos)
    z = 2.2
    while z < h:
        for a in range(5):
            ang = math.radians(-180 + a * 45)
            caixa(P['metal_escuro'], (0.03, 0.03, 0.03), (cx + 0.3 * math.cos(ang), ly - 0.05 + 0.3 * math.sin(ang), z), bevel=0, mat=metal)
        caixa(P['metal_escuro'], (0.62, 0.03, 0.03), (cx, ly - 0.35, z), bevel=0, mat=metal)
        z += 0.7
silo(5.2, 0.7, 6.0)
silo(6.9, -0.1, 5.4)
# calha que liga silo e galpão
caixa(P['metal_sombra'], (1.7, 0.18, 0.18), (4.4, 0.5, 4.6), rot=(0, 25, 0), bevel=0.02, mat=metal)
silos = finalizar('Silos', escurece_base=0.12)

render_previa(os.path.join(SAIDA, 'previa_galpao.png'), alvo=(1.5, -0.5, 2.6), dist=27, yaw=-18, pitch=34)
exportar(os.path.join(SAIDA, 'galpao.glb'), os.path.join(SAIDA, 'blend', 'galpao.blend'), [galpao])
exportar(os.path.join(SAIDA, 'silos.glb'), None, [silos])
print('faces', len(galpao.data.polygons), len(silos.data.polygons))
