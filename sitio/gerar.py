# Gera o sítio do croqui (2026-12-09): textura do chão, mapa.json (áreas,
# colisão, arroio, ponte) e a lista de peças que o Godot monta no Mundo.tscn.
# uso: python3 -I gerar.py <pasta_projeto_godot> <kit.json>
import sys, os, json, math, random
from PIL import Image, ImageDraw, ImageFilter

PROJ, KIT = sys.argv[1], sys.argv[2]
kit = json.load(open(KIT))
rnd = random.Random(2026)
MW, MH = 56, 76
# O sítio original tem 50 m de fundo (MH0). Em 2026-12-12 o mapa cresceu para o sul
# (campo do vizinho, croqui sitio/proposta_ampliacao.png): tudo o que já existia é sorteado
# com MH0 e na mesma ordem, para os tocos, pedras e jogos salvos não mudarem. A área nova
# tem sorteio próprio (rnd3) na seção "campo do sul".
MH0 = 50
PX = 12                      # pixels por metro no chao.png (desenho do mapa do HUD)
CW, CH = MW * 2, MH * 2      # grade de colisão de 0,5 m

# ------------------------------------------------------------------ layout
# (nome, x, z, w, d, altura, telhado p/ mapa)
PREDIOS = [
    ('Casa', 23, 4, 7, 6, 4.8, '#7A563B'),
    ('Galinheiro', 13.5, 4.5, 4.5, 5, 2.6, '#635C54'),
    ('Chiqueiro', 5, 5, 6, 5, 1.8, '#635C54'),
    ('Celeiro', 35, 3.5, 8, 6, 5.6, '#635C54'),
    ('Estabulo', 46, 4.5, 5, 4.5, 3.8, '#8A7560'),
]
# modelo, posição da origem (centro), índice do prédio (transparência)
MODELOS = [
    ('Casa', 'casa', (26.5, 7.0), 0), ('Galinheiro', 'galinheiro', (15.75, 7.0), 1),
    ('Chiqueiro', 'chiqueiro', (8.0, 7.5), 2), ('Celeiro', 'celeiro', (39.0, 6.6), 3),
    ('Estabulo', 'estabulo', (48.5, 6.4), 4), ('Poco', 'poco', (32.25, 9.75), None),
    ('CasinhaPingo', 'casinha', (31.8, 6.0), None), ('CaixaRemessa', 'remessa', (51.5, 16.3), None),
    ('Ponte', 'ponte', (26.5, 31.5), None),
]
TRILHA_Z = 14.5
CANTEIRO = (19, 17, 6, 6)                         # x, z, w, d  (4 sacos)
CA = [(7, 17, 18, 12), (28, 17, 21, 12)]          # lavoura de cá (52 sacos)
LA = [(7, 34, 18, 12), (28, 34, 21, 12)]          # lavoura de lá (52 sacos, bloqueada)
HORTA = (19.5, 11, 4.5, 2)
MANGUEIRA = (35, 10, 8, 3.5)
PIQUETE = (46, 9.5, 6, 3.5)
RIO_Z = 31.5
UMBU = (52.5, 40)
# campo do sul (área nova, comprada do vizinho): açude, potreiro e lavoura de 12 sacos
ACUDE = (12.5, 59.5, 6.2, 4.2)                    # centro x, z e raios
POTREIRO = (31, 54, 21, 15)                       # x, z, w, d (pasto aberto: a cerca foi tirada em 2026-12-14)
SUL = [(7, 66, 18, 6)]                            # lavoura do sul (12 sacos, bloqueada até comprar)
TRILHAS_SUL = [(26.5, 50.5, 26.5, 72.5, 1.5), (26.5, 61.5, 31.0, 61.5, 1.1), (19.3, 59.5, 26.5, 59.5, 1.0)]
CERCAS_SUL = [(.6, 48.5, .6, 74.5, 'arame', 'velha'), (55.4, 48.5, 55.4, 74.5, 'arame', 'velha'), (.6, 74.5, 55.4, 74.5, 'arame', 'velha'),
              (31, 54, 52, 54, 'tabua', 'velha'), (52, 54, 52, 69, 'tabua', 'velha'), (31, 69, 52, 69, 'tabua', 'velha'),
              (31, 54, 31, 60.4, 'tabua', 'velha'), (31, 62.6, 31, 69, 'tabua', 'velha')]
# Cerca do potreiro tirada (pedido do Gabriel, 2026-12-14): os bichos ficam soltos no pasto.
# As peças continuam sorteadas (o rnd3 segue igual para o resto), mas não entram no mapa.
SEM_CERCA = [c for c in CERCAS_SUL if c[4] == 'tabua']
def no_acude(x, z, m=0.0):
    cx, cz, rx, rz = ACUDE
    return ((x - cx) / (rx + m)) ** 2 + ((z - cz) / (rz + m)) ** 2 <= 1

def rio_z(x):
    return RIO_Z + math.sin(x / 6) * .5 + math.sin(x / 2.6) * .15
RIO = [(x / 2, rio_z(x / 2)) for x in range(-4, MW * 2 + 5)]
RIO_MEIA = 1.2

def dentro(r, x, z, m=0.0):
    return r[0] - m <= x <= r[0] + r[2] + m and r[1] - m <= z <= r[1] + r[3] + m

# trilhas: segmentos (x1, z1, x2, z2, largura)
TRILHAS = [
    (-1, TRILHA_Z, MW + 1, TRILHA_Z, 1.6),
    (26.5, 9.9, 26.5, TRILHA_Z, 1.4),      # casa
    (15.6, 9.4, 15.6, TRILHA_Z, 1.1),      # galinheiro
    (8.1, 9.9, 8.1, TRILHA_Z, 1.1),        # chiqueiro
    (39, 13.5, 39, TRILHA_Z, 1.1),         # mangueira
    (49, 13, 49, TRILHA_Z, 1.0),           # piquete
    (32.2, 10.6, 32.2, TRILHA_Z, 1.0),     # poço
    (26.5, TRILHA_Z, 26.5, 29.2, 1.5),     # descida até a ponte
    (26.5, 33.8, 26.5, MH0 + 1, 1.5),      # da ponte até a saída sul
]
def na_trilha(x, z, m=0.0):
    for (x1, z1, x2, z2, w) in TRILHAS:
        if x1 == x2:
            if abs(x - x1) <= w / 2 + m and min(z1, z2) - m <= z <= max(z1, z2) + m:
                return True
        elif abs(z - z1) <= w / 2 + m and min(x1, x2) - m <= x <= max(x1, x2) + m:
            return True
    return False

# ------------------------------------------------------------------ cercas
# (x1, z1, x2, z2, estilo, estado)  estilo: tabua | arame ; estado: velha | caida
CERCAS = [
    (.6, 3.2, 55.4, 3.2, 'tabua', 'velha'),
    (.6, 3.2, .6, 13.3, 'tabua', 'velha'), (.6, 15.7, .6, 29.6, 'tabua', 'velha'), (.6, 33.4, .6, 48.5, 'arame', 'velha'),
    (55.4, 3.2, 55.4, 13.3, 'tabua', 'velha'), (55.4, 15.7, 55.4, 29.6, 'tabua', 'velha'), (55.4, 33.4, 55.4, 48.5, 'arame', 'velha'),
    (.6, 48.5, 25.4, 48.5, 'arame', 'velha'), (27.6, 48.5, 55.4, 48.5, 'arame', 'velha'),
    # mangueira (frente do celeiro), com a porteira caída no meio
    (35, 9.4, 35, 13.5, 'tabua', 'velha'), (43, 9.4, 43, 13.5, 'tabua', 'velha'),
    (35, 13.5, 38.2, 13.5, 'tabua', 'velha'), (39.8, 13.5, 43, 13.5, 'tabua', 'velha'),
    # piquete do estábulo
    (46, 8.3, 46, 13, 'tabua', 'velha'), (52, 8.3, 52, 13, 'tabua', 'velha'), (46, 8.3, 51, 8.3, 'tabua', 'velha'),
    (46, 13, 48.3, 13, 'tabua', 'velha'), (49.7, 13, 52, 13, 'tabua', 'velha'),
]
# porteiras: (x, z, eixo do vão, largura, estado)
PORTEIRAS = [(.6, 14.5, 'z', 2.4, 'aberta'), (55.4, 14.5, 'z', 2.4, 'aberta'), (26.5, 48.5, 'x', 2.2, 'fechada'),
             (39, 13.5, 'x', 1.6, 'caida'), (49, 13, 'x', 1.4, 'caida')]

# ------------------------------------------------------------------ transformações
def xf(x, y, z, ry=0.0, s=(1, 1, 1), rx=0.0, rz=0.0):
    """Buffer do MultiMesh (3 linhas × [base x, base y, base z, origem])."""
    cy, sy_ = math.cos(ry), math.sin(ry)
    cx, sx_ = math.cos(rx), math.sin(rx)
    cz, sz_ = math.cos(rz), math.sin(rz)
    Ry = [[cy, 0, sy_], [0, 1, 0], [-sy_, 0, cy]]
    Rx = [[1, 0, 0], [0, cx, -sx_], [0, sx_, cx]]
    Rz = [[cz, -sz_, 0], [sz_, cz, 0], [0, 0, 1]]
    def mm(a, b):
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    M = mm(mm(Ry, Rx), Rz)
    M = [[M[i][j] * s[j] for j in range(3)] for i in range(3)]
    return [M[0][0], M[0][1], M[0][2], x, M[1][0], M[1][1], M[1][2], y, M[2][0], M[2][1], M[2][2], z]

inst = {}   # tipo -> lista de floats
def por(tipo, *a, **k):
    inst.setdefault(tipo, []).extend(xf(*a, **k))

# ------------------------------------------------------------------ colisão
col = bytearray(CW * CH)
def solido(x0, z0, x1, z1, v=1):
    for j in range(max(0, int(z0 * 2)), min(CH, int(math.ceil(z1 * 2)))):
        for i in range(max(0, int(x0 * 2)), min(CW, int(math.ceil(x1 * 2)))):
            col[j * CW + i] = max(col[j * CW + i], v)
## Moitas, pedras e tocos de enfeite que o Juca contorna: (x, z, raio). Só viram
## sólidas no fim (antes de gravar a colisão), para não mudar onde o resto é sorteado.
moitas = []
MOITA_R = {'Vegetacao/Bush_Common_Flowers': .3, 'Arbusto1': .45, 'Arbusto2': .45, 'ArbustoFlor': .35,
           'ArbustoFrutas': .35, 'Touceira': .35, 'Pedra1': .3, 'Pedra2': .3, 'Pedra4': .3, 'Tora': .3, 'Toco': .25}
def moita(tipo, x, z, f=1.0):
    # perto dos prédios (z < 14) as ampliações apagam a vegetação: lá fica sem colisão
    if tipo in MOITA_R and z >= 14:
        moitas.append((x, z, MOITA_R[tipo] * f))
def linha_solida(x1, z1, x2, z2):
    n = int(math.hypot(x2 - x1, z2 - z1) * 4) + 1
    for k in range(n + 1):
        t = k / n
        x, z = x1 + (x2 - x1) * t, z1 + (z2 - z1) * t
        solido(x - .15, z - .15, x + .15, z + .15)

# prédios (corpo) e peças
solido(23.2, 4.0, 29.8, 9.7)                # casa + varanda
solido(14.3, 4.5, 17.2, 6.8)                # galinheiro
solido(5.0, 5.1, 8.6, 7.1)                  # abrigo do chiqueiro
solido(35.2, 3.6, 42.8, 9.4)                # celeiro
solido(46.2, 4.3, 50.8, 8.3)                # estábulo
solido(31.5, 9.0, 33.0, 10.5)               # poço
solido(31.2, 5.4, 32.4, 6.6)                # casinha
solido(51.0, 15.9, 52.0, 16.7)              # caixa de remessa
# muros do chiqueiro e tela do galinheiro
for seg in [(5, 9.9, 7.5, 9.9), (8.7, 9.9, 11, 9.9), (5, 7.0, 5, 9.9), (11, 5.1, 11, 9.9), (8.8, 5.1, 11, 5.1),
            (13.65, 9.35, 15.05, 9.35), (16.45, 9.35, 17.85, 9.35), (13.65, 6.8, 13.65, 9.35), (17.85, 8.0, 17.85, 9.35)]:
    linha_solida(*seg)
for (x1, z1, x2, z2, est, estado) in CERCAS:
    linha_solida(x1, z1, x2, z2)
solido(25.4, 48.3, 27.6, 48.7)              # porteira sul fechada
solido(0, 0, MW, 3.2)                       # mata da divisa (fora da cerca)
# arroio (água) — a ponte está quebrada, então não passa
for j in range(CH):
    for i in range(CW):
        x, z = (i + .5) / 2, (j + .5) / 2
        if abs(z - rio_z(x)) < RIO_MEIA + .15:
            col[j * CW + i] = 2

# ------------------------------------------------------------------ árvores
arvores = []   # (x, z, tipo, escala, giro)
TIPOS_ARV = ['CommonTree_1', 'CommonTree_2', 'CommonTree_3', 'CommonTree_4', 'CommonTree_5']
PINHEIROS = ['Pine_1', 'Pine_2', 'Pine_3', 'Pine_5']
x = -2.0
while x < MW + 3:                         # mata ao norte, atrás da cerca
    arvores.append((x + rnd.uniform(-.4, .4), rnd.uniform(.4, 2.2), rnd.choice(TIPOS_ARV + PINHEIROS[:2]), rnd.uniform(.9, 1.15), rnd.uniform(0, 6.28)))
    x += rnd.uniform(2.4, 3.4)
for z in [5, 8.5, 12]:                    # fora da cerca, oeste e leste (moldura)
    arvores.append((-1.6, z, rnd.choice(TIPOS_ARV), 1.0, rnd.uniform(0, 6.28)))
    arvores.append((MW + 1.6, z, rnd.choice(TIPOS_ARV), 1.0, rnd.uniform(0, 6.28)))
z = 17.0
while z < 46:                             # capão de oeste (dentro da cerca)
    arvores.append((rnd.uniform(2.2, 3.8), z, rnd.choice(TIPOS_ARV), rnd.uniform(.8, 1.0), rnd.uniform(0, 6.28)))
    z += rnd.uniform(3.0, 3.8)
arvores.append((UMBU[0], UMBU[1], 'Umbu', 1.45, 1.2))   # umbu velho (Blender: umbu.py; esc no kit.json compensa o 1,45)
for (ax, az, t, s, g) in arvores:
    for k, _ in enumerate(kit['Arvores/' + t]):
        por(f'Arvores/{t}#{k}', ax, 0, az, g, (s * kit['Arvores/' + t][0]['esc'],) * 3)
    if 0 < ax < MW and 3.2 < az < MH0:
        solido(ax - .35, az - .35, ax + .35, az + .35)

# ------------------------------------------------------------------ cercas (peças)
def cerca(x1, z1, x2, z2, estilo, estado):
    L = math.hypot(x2 - x1, z2 - z1)
    ang = math.atan2(z2 - z1, x2 - x1)
    n = max(1, round(L / 2.0))
    passo = L / n
    for k in range(n + 1):
        t = k / n
        x, z = x1 + (x2 - x1) * t, z1 + (z2 - z1) * t
        inc = rnd.uniform(-.09, .09) if estado == 'velha' else 0
        if estilo == 'arame':
            por('pecas/Mourao', x, 0, z, rnd.uniform(0, 3), (.7, .95, .7), rx=inc, rz=rnd.uniform(-.06, .06))
        else:
            por('pecas/Mourao', x, 0, z, rnd.uniform(0, 3), (1, rnd.uniform(.92, 1.05), 1), rx=inc, rz=rnd.uniform(-.06, .06))
        if k == n:
            break
        mx, mz = x + math.cos(ang) * passo / 2, z + math.sin(ang) * passo / 2
        if estilo == 'arame':
            for h in (.35, .65, .92):
                if rnd.random() > .12:
                    por('pecas/Arame', mx, h + rnd.uniform(-.03, .03), mz, -ang, (passo, 1, 1), rz=rnd.uniform(-.03, .03))
        else:
            for h in (.45, .9):
                r = rnd.random()
                if r < .14:      # ripa caída no chão
                    por('pecas/Ripa', mx + rnd.uniform(-.3, .3), .05, mz + rnd.uniform(.2, .6), -ang + rnd.uniform(-.5, .5), (passo * .9, 1, 1), rx=1.4)
                elif r < .22:    # ripa pendurada por uma ponta
                    por('pecas/Ripa', mx, h - .22, mz, -ang, (passo, 1, 1), rz=.35)
                else:
                    por('pecas/Ripa', mx, h + rnd.uniform(-.03, .03), mz, -ang, (passo, 1, 1), rz=rnd.uniform(-.04, .04))
for c in CERCAS:
    cerca(*c)
for (px, pz, eixo, larg, estado) in PORTEIRAS:
    for s in (-1, 1):
        ox, oz = (s * larg / 2, 0) if eixo == 'x' else (0, s * larg / 2)
        por('pecas/Mourao', px + ox, 0, pz + oz, 0, (1.3, 1.2, 1.3))
    if estado == 'aberta':      # folha encostada aberta, para dentro do sítio
        dx = 1 if px < MW / 2 else -1
        hx, hz = px, pz - larg / 2
        for h in (.35, .7, 1.05):
            por('pecas/Ripa', hx + dx * larg * .45, h, hz + .15, -0.0, (larg * .9, 1.2, 1.2))
        por('pecas/Ripa', hx + dx * larg * .45, .7, hz + .15, 0, (1.2, 1.2, 1.2), rz=.75)
    elif estado == 'fechada':
        for h in (.35, .7, 1.05):
            por('pecas/Ripa', px, h, pz, 0, (larg, 1.2, 1.2))
        por('pecas/Ripa', px, .7, pz, 0, (larg * 1.05, 1.2, 1.2), rz=.45)
        por('pecas/Arame', px, .72, pz - .05, math.pi / 2, (.3, 6, 6))       # corrente
    else:                        # porteira caída no chão
        for h in (-.3, 0, .3):
            por('pecas/Ripa', px + (h if eixo == 'z' else 0), .06, pz + .6 + (h if eixo == 'x' else 0), .2, (larg, 1.2, 1.2), rx=1.5)

# ------------------------------------------------------------------ máscara do terreno (shader)
# RGBA, 8 px por metro, lida pelo assets/shaders/terreno.gdshader:
#   R = trilhas: 0,5 na borda, sobe até o centro (o shader distorce a borda com ruído)
#   G = 1 canteiro arado / horta, 0,5 lavoura com mato (bordas retas: casam com a grade de 1 m)
#   B = desgaste / terra batida (pátios, currais, porteiras, pé das cercas)
#   A = barranco do arroio (1 na beira da água)
import numpy as np
MPX = 8
_xs = (np.arange(MW * MPX) + .5) / MPX
_zs = (np.arange(MH * MPX) + .5) / MPX
GX, GZ = np.meshgrid(_xs, _zs)
def _dist_seg(x1, z1, x2, z2):
    dx, dz = x2 - x1, z2 - z1
    L2 = dx * dx + dz * dz
    t = np.clip(((GX - x1) * dx + (GZ - z1) * dz) / max(L2, 1e-9), 0, 1)
    return np.hypot(GX - (x1 + t * dx), GZ - (z1 + t * dz))
M_R = np.zeros_like(GX)
for (x1, z1, x2, z2, w) in TRILHAS + TRILHAS_SUL:
    M_R = np.maximum(M_R, np.clip(.5 + (w / 2 - _dist_seg(x1, z1, x2, z2)) / 2.0, 0, 1))
M_G = np.zeros_like(GX)
def _ret(arr, r, v):
    m = (GX >= r[0]) & (GX < r[0] + r[2]) & (GZ >= r[1]) & (GZ < r[1] + r[3])
    arr[m] = np.maximum(arr[m], v)
for r in CA + LA + SUL:
    _ret(M_G, r, .5)
_ret(M_G, HORTA, 1.0)
M_B = np.zeros_like(GX)
def _elipse(cx, cz, rx, rz, v):
    d = ((GX - cx) / rx) ** 2 + ((GZ - cz) / rz) ** 2
    np.maximum(M_B, np.clip((1 - d) * 1.6, 0, 1) * v, out=M_B)
for (cx, cz, rx, rz, v) in [(26.5, 11.0, 2.8, 1.5, 1), (39, 10.3, 3.0, 1.0, 1), (15.6, 10.0, 1.5, .8, .9), (48.5, 9.3, 1.8, .9, .9),
                            (8.1, 10.2, 1.4, .7, .9), (32.2, 10.9, 1.3, .7, .8), (51.5, 15.6, 1.3, .8, .8), (.8, 14.5, 1.5, 1.8, .9),
                            (55.2, 14.5, 1.5, 1.8, .9), (26.5, 48.2, 1.6, 1.0, .8), (31.8, 6.9, .9, .6, .7), (20.9, 10.4, 1.6, .5, .6)]:
    _elipse(cx, cz, rx, rz, v)
for (r, v) in [(MANGUEIRA, .75), (PIQUETE, .65), ((5.2, 7.3, 5.6, 2.5), .7), ((13.8, 6.9, 3.9, 2.4), .75)]:
    m = (GX >= r[0]) & (GX < r[0] + r[2]) & (GZ >= r[1]) & (GZ < r[1] + r[3])
    M_B[m] = np.maximum(M_B[m], v)
for (x1, z1, x2, z2, est, estado) in CERCAS + [c for c in CERCAS_SUL if c not in SEM_CERCA]:
    np.maximum(M_B, np.clip(1 - _dist_seg(x1, z1, x2, z2) / .35, 0, 1) * .5, out=M_B)
M_B[M_G > 0] = 0
_b = Image.fromarray((M_B * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(MPX * .35))
M_B = np.asarray(_b).astype(float) / 255
_rio = np.abs(GZ - (RIO_Z + np.sin(GX / 6) * .5 + np.sin(GX / 2.6) * .15))
M_A = np.clip((RIO_MEIA + .75 - _rio) / .75, 0, 1)
_dn = np.sqrt(((GX - ACUDE[0]) / ACUDE[2]) ** 2 + ((GZ - ACUDE[1]) / ACUDE[3]) ** 2)
M_A = np.maximum(M_A, np.clip((.75 - (_dn - 1) * ACUDE[3]) / .75, 0, 1))
M_B[M_A > .5] = 0
mascara = np.stack([M_R, M_G, M_B, M_A], -1)
Image.fromarray((mascara * 255).round().astype(np.uint8), 'RGBA').save(os.path.join(PROJ, 'assets/texturas/terreno_mascara.png'))

def m_em(x, z):
    """Valores da máscara (R, G, B, A) num ponto do mundo."""
    i = min(MW * MPX - 1, max(0, int(x * MPX))); j = min(MH * MPX - 1, max(0, int(z * MPX)))
    return mascara[j, i]

# ruído que se repete (para o shader): R grande, G médio, B fino, A bem fino
def _ruido(n, periodo, oitavas, sem):
    rg = np.random.default_rng(sem)
    tot = np.zeros((n, n)); amp = 1.0; soma = 0
    for o in range(oitavas):
        p = periodo * 2 ** o
        g = rg.random((p, p))
        u = np.arange(n) * p / n
        i0 = np.floor(u).astype(int); f = u - i0
        f = f * f * (3 - 2 * f)
        i1 = (i0 + 1) % p
        a = g[np.ix_(i0, i0)] * (1 - f)[None, :] + g[np.ix_(i0, i1)] * f[None, :]
        b = g[np.ix_(i1, i0)] * (1 - f)[None, :] + g[np.ix_(i1, i1)] * f[None, :]
        tot += (a * (1 - f)[:, None] + b * f[:, None]) * amp
        soma += amp; amp *= .5
    tot /= soma
    tot = (tot - tot.min()) / (tot.max() - tot.min())
    return tot
_N = 256
ruido = np.stack([_ruido(_N, 4, 3, 1), _ruido(_N, 8, 3, 2), _ruido(_N, 16, 2, 3), _ruido(_N, 32, 2, 4)], -1)
Image.fromarray((ruido * 255).round().astype(np.uint8), 'RGBA').save(os.path.join(PROJ, 'assets/texturas/terreno_ruido.png'))

# ------------------------------------------------------------------ vegetação
def livre_grama(x, z):
    if na_trilha(x, z, .25):
        return False
    for r in CA + LA + [CANTEIRO, HORTA]:
        if dentro(r, x, z, .1):
            return False
    if abs(z - rio_z(x)) < RIO_MEIA + .3:
        return False
    i, j = int(x * 2), int(z * 2)
    if 0 <= i < CW and 0 <= j < CH and col[j * CW + i] == 1:
        return False
    return True

def esp(tipo, x, z, f=1.0, ry=None):
    k = kit[tipo]
    e = k[0]['esc'] * f
    g = rnd.uniform(0, 6.28) if ry is None else ry
    for n in range(len(k)):
        por(f'{tipo}#{n}', x, 0, z, g, (e, e, e))
    moita(tipo, x, z, f)

# grama e flores no gramado
for _ in range(5200):
    x, z = rnd.uniform(.8, MW - .8), rnd.uniform(3.4, MH0 - .8)
    if not livre_grama(x, z):
        continue
    r = rnd.random()
    if r < .45: esp('Vegetacao/Grass_Common_Short', x, z, rnd.uniform(.8, 1.3))
    elif r < .72: esp('Vegetacao/Grass_Wispy_Short', x, z, rnd.uniform(.8, 1.4))
    elif r < .82: esp('Vegetacao/Clover_1', x, z, rnd.uniform(.8, 1.2))
    elif r < .87: esp('Vegetacao/Flower_3_Group', x, z, rnd.uniform(.8, 1.2))
    elif r < .91: esp('Vegetacao/Flower_4_Group', x, z, rnd.uniform(.8, 1.2))
    elif r < .925: esp('Vegetacao/Pebble_Round_2', x, z, rnd.uniform(.5, .8))
    elif r < .94: esp('Vegetacao/Grass_Common_Short', x, z, rnd.uniform(.8, 1.3))
    elif r < .948: esp('Vegetacao/Fern_1', x, z, rnd.uniform(.6, .85))
    elif r < .975: esp('Vegetacao/Mushroom_Common', x, z, rnd.uniform(.7, 1.0))
    elif r < .99 and (x < 6 or x > 50 or z > 44):
        esp('Vegetacao/Bush_Common_Flowers', x, z, rnd.uniform(.7, 1.0))

# mato nas lavouras (capim alto, tocos e pedras: tudo até ~1,2 m)
obst = []
for r in CA + LA:
    area = r[2] * r[3]
    for _ in range(int(area * 2.2)):
        x, z = rnd.uniform(r[0] + .2, r[0] + r[2] - .2), rnd.uniform(r[1] + .2, r[1] + r[3] - .2)
        if dentro(CANTEIRO, x, z, .15) or na_trilha(x, z, .2):
            continue
        q = rnd.random()
        if q < .55: esp('Vegetacao/Grass_Wispy_Short', x, z, rnd.uniform(1.6, 2.6))
        elif q < .8: esp('Vegetacao/Grass_Common_Short', x, z, rnd.uniform(1.5, 2.3))
        elif q < .93: esp('Vegetacao/Fern_1', x, z, rnd.uniform(.8, 1.1))
        else: esp('Vegetacao/Plant_1_Big', x, z, rnd.uniform(.8, 1.1))
    for _ in range(int(area / 11)):
        x, z = rnd.uniform(r[0] + .5, r[0] + r[2] - .5), rnd.uniform(r[1] + .5, r[1] + r[3] - .5)
        if dentro(CANTEIRO, x, z, .4):
            continue
        t = rnd.random()
        if t < .4:
            # peças do kit misto (mesmo número de sorteios de antes: o resto do mapa não muda)
            esp('Misto/Toco', x, z, rnd.uniform(.75, 1.05)); obst.append(('toco', x, z))
        elif t < .7:
            esp('Misto/Pedra' + rnd.choice('144'), x, z, rnd.uniform(.65, .95)); obst.append(('pedra', x, z))
        else:
            esp('Misto/' + rnd.choice(['Pedra2', 'Pedra2', 'Tora']), x, z, rnd.uniform(.8, 1.1)); obst.append(('pedra', x, z))
# margens do arroio: pedras e capim
for _ in range(220):
    x = rnd.uniform(0, MW)
    s = rnd.choice((-1, 1))
    z = rio_z(x) + s * (RIO_MEIA + rnd.uniform(.05, .5))
    if abs(x - 26.5) < 1.5:
        continue
    if rnd.random() < .45:
        esp('Margens/Pebble_Round_1', x, z, rnd.uniform(.6, 1.1))
    else:
        esp('Vegetacao/Grass_Wispy_Short', x, z, rnd.uniform(1.2, 1.8))
# horta da avó: couve, cenoura e tomate em três canteiros
hx, hz, hw, hd = HORTA
for i, tipo in enumerate(['Lavouras/cabbage', 'Lavouras/crop_carrot', 'Horta/tomato']):
    z = hz + .35 + i * .65
    x = hx + .35
    while x < hx + hw - .2:
        esp(tipo, x, z, rnd.uniform(.8, 1.0) * (.6 if 'cabbage' in tipo else 1), rnd.uniform(0, 6.28))
        x += .45

# ------------------------------------------------------------------ bordas decoradas
# Tufos, flores e cascalho ao longo das trilhas, ao pé das cercas e em volta das
# construções; pedras de passo nas trilhas pequenas. Nunca no meio da trilha
# (R > 0,62 na máscara), nem em lavoura/canteiro (G > 0), nem em célula de colisão.
def livre_borda(x, z, dentro_trilha=False):
    if not (.7 < x < MW - .7 and 3.4 < z < MH0 - .5):
        return False
    r, g, b, a = m_em(x, z)
    if g > 0 or a > .55:
        return False
    if not dentro_trilha and r > .56:
        return False
    i, j = int(x * 2), int(z * 2)
    return col[j * CW + i] == 0

def tufo(x, z, f=1.0):
    esp(rnd.choice(['Vegetacao/Grass_Common_Short', 'Vegetacao/Grass_Wispy_Short']), x, z, rnd.uniform(.9, 1.5) * f)

def enfeite_borda(x, z):
    q = rnd.random()
    if q < .55: tufo(x, z)
    elif q < .68: esp('Vegetacao/Flower_3_Group', x, z, rnd.uniform(.7, 1.0))
    elif q < .78: esp('Vegetacao/Flower_4_Group', x, z, rnd.uniform(.7, 1.0))
    elif q < .88: esp('Vegetacao/Clover_1', x, z, rnd.uniform(.7, 1.0))
    elif q < .93: esp('Vegetacao/Pebble_Round_' + rnd.choice('23'), x, z, rnd.uniform(.35, .6))
    else: tufo(x, z, 1.2)

TRILHAS_PEQUENAS = [(15.6, 9.6, 15.6, TRILHA_Z - .8), (8.1, 10.1, 8.1, TRILHA_Z - .8), (32.2, 10.8, 32.2, TRILHA_Z - .8),
                    (49, 13.2, 49, TRILHA_Z - .8), (39, 13.7, 39, TRILHA_Z - .8)]
for (x1, z1, x2, z2, w) in TRILHAS:
    L = math.hypot(x2 - x1, z2 - z1)
    ux, uz = (x2 - x1) / L, (z2 - z1) / L
    nx, nz = -uz, ux
    s = 0.0
    while s < L:
        s += rnd.uniform(.22, .45)
        cx, cz = x1 + ux * s, z1 + uz * s
        for lado in (-1, 1):
            off = w / 2 + rnd.uniform(-.05, .4)
            x, z = cx + nx * off * lado, cz + nz * off * lado
            if livre_borda(x, z):
                enfeite_borda(x, z)
            if rnd.random() < .12:          # cascalho na beira, já em cima da terra
                off = w / 2 - rnd.uniform(.05, .3)
                x, z = cx + nx * off * lado, cz + nz * off * lado
                if livre_borda(x, z, True):
                    esp('Vegetacao/Pebble_Round_' + rnd.choice('23'), x, z, rnd.uniform(.25, .45))
for (x1, z1, x2, z2, est, estado) in CERCAS:
    L = math.hypot(x2 - x1, z2 - z1)
    s = 0.0
    while s < L:
        s += rnd.uniform(.3, .6)
        t = s / L
        for lado in (-1, 1):
            if rnd.random() < .6:
                x = x1 + (x2 - x1) * t + lado * (z2 - z1) / L * rnd.uniform(.12, .3)
                z = z1 + (z2 - z1) * t - lado * (x2 - x1) / L * rnd.uniform(.12, .3)
                if livre_borda(x, z):
                    tufo(x, z, rnd.uniform(.9, 1.3))
for (n, x0, z0, w, d_, h, t) in PREDIOS:
    per = 2 * (w + d_)
    for _ in range(int(per * 2.2)):
        u = rnd.uniform(0, per)
        if u < w: x, z = x0 + u, z0 - .25
        elif u < w + d_: x, z = x0 + w + .25, z0 + u - w
        elif u < 2 * w + d_: x, z = x0 + (u - w - d_), z0 + d_ + .25
        else: x, z = x0 - .25, z0 + (u - 2 * w - d_)
        x += rnd.uniform(-.2, .2); z += rnd.uniform(-.2, .2)
        if livre_borda(x, z):
            enfeite_borda(x, z)
for (x1, z1, x2, z2) in TRILHAS_PEQUENAS:
    L = abs(z2 - z1)
    k = 0
    z = min(z1, z2) + .25
    while z < max(z1, z2):
        por('pecas/PedraPasso', x1 + rnd.uniform(-.1, .1) + (.12 if k % 2 else -.12), .0, z, rnd.uniform(0, 6.28), (rnd.uniform(.85, 1.15),) * 3)
        z += rnd.uniform(.5, .62); k += 1

# ------------------------------------------------------------------ kit misto no capão e no umbu
# (2026-12-09, aprovado pelo Ozório). Sorteio próprio (rnd2) para não mudar o resto do mapa.
rnd2 = random.Random(2026)
postos = [(a[0], a[1], 1.6) for a in arvores]
def livre_capao(x, z, raio):
    if na_trilha(x, z, .4) or abs(z - rio_z(x)) < RIO_MEIA + .8:
        return False
    i, j = int(x * 2), int(z * 2)
    if not (0 <= i < CW and 0 <= j < CH) or col[j * CW + i] != 0:
        return False
    return all(math.hypot(x - px, z - pz) > raio + pr for (px, pz, pr) in postos)
def espalha(nome, n, area, raio, f=(.85, 1.1), solido_r=0.0, tentativas=60):
    for _ in range(n):
        for _ in range(tentativas):
            x, z = rnd2.uniform(area[0], area[2]), rnd2.uniform(area[1], area[3])
            if livre_capao(x, z, raio):
                fe = rnd2.uniform(*f)
                e = kit['Misto/' + nome][0]['esc'] * fe
                por(f'Misto/{nome}#0', x, 0, z, rnd2.uniform(0, 6.28), (e, e, e))
                if not solido_r:
                    moita(nome, x, z, fe)
                postos.append((x, z, raio))
                if solido_r:
                    solido(x - solido_r, z - solido_r, x + solido_r, z + solido_r)
                break
CAPAO = (1.0, 16.5, 5.7, 46.0)
espalha('ArvoreSeca', 2, CAPAO, 1.0, (.85, 1.0), .3)
espalha('TroncoCaido', 2, CAPAO, 1.3, (.65, .75), .5)
for nome, n in (('Arbusto1', 5), ('Arbusto2', 5), ('ArbustoFlor', 4), ('ArbustoFrutas', 3), ('Touceira', 5)):
    espalha(nome, n, CAPAO, .55, (.8, 1.1))
for nome, n in (('Pedra1', 2), ('Pedra4', 2), ('Pedra2', 3), ('Tora', 2), ('Toco', 3)):
    espalha(nome, n, CAPAO, .45, (.8, 1.05))
ARREDOR_UMBU = (UMBU[0] - 3.2, UMBU[1] - 3.0, min(MW - .6, UMBU[0] + 3.2), UMBU[1] + 3.0)
postos = [p for p in postos if not (p[0] == UMBU[0] and p[1] == UMBU[1])] + [(UMBU[0], UMBU[1], 1.2)]
for nome, n in (('Arbusto1', 1), ('ArbustoFlor', 2), ('Touceira', 2), ('Pedra2', 1), ('Toco', 1)):
    espalha(nome, n, ARREDOR_UMBU, .5, (.8, 1.0))

# ------------------------------------------------------------------ campo do sul (área nova)
# Tudo daqui tem sorteio próprio (rnd3) e entra no fim das listas: o resto do mapa
# e a ordem dos obstáculos (salvos por índice) não mudam.
rnd3 = random.Random(1212)
# colisão: cercas novas, açude é água (2). A do potreiro entra só durante o sorteio
# (para os tocos e pedras saírem nos mesmos lugares) e é tirada antes de gravar.
for c in CERCAS_SUL:
    if c in SEM_CERCA:
        _antes = bytes(col)
        linha_solida(*c[:4])
        _sem_cerca = [k for k in range(len(col)) if col[k] != _antes[k]] + globals().get('_sem_cerca', [])
    else:
        linha_solida(*c[:4])
solido(0, MH - 1.2, MW, MH)
for j in range(int(48 * 2), CH):
    for i in range(CW):
        x, z = (i + .5) / 2, (j + .5) / 2
        if no_acude(x, z, -.15):
            col[j * CW + i] = 2
def _cerca3(x1, z1, x2, z2, estilo, estado):
    global rnd
    r0 = rnd; rnd = rnd3
    try:
        cerca(x1, z1, x2, z2, estilo, estado)
    finally:
        rnd = r0
for c in CERCAS_SUL:
    if c in SEM_CERCA:
        _guarda = inst
        inst = {}           # sorteia igual, mas joga as peças fora
        _cerca3(*c)
        inst = _guarda
    else:
        _cerca3(*c)
# árvores: moldura ao sul (fora da cerca), oeste e leste, sombra no potreiro e beira do açude
arv_sul = []
x = -2.0
while x < MW + 3:
    arv_sul.append((x + rnd3.uniform(-.4, .4), rnd3.uniform(75.6, 77.5), rnd3.choice(TIPOS_ARV + PINHEIROS[:2]), rnd3.uniform(.9, 1.15), rnd3.uniform(0, 6.28)))
    x += rnd3.uniform(2.4, 3.4)
for z in [53, 58, 63, 68, 73]:
    arv_sul.append((-1.6, z + rnd3.uniform(-1, 1), rnd3.choice(TIPOS_ARV), 1.0, rnd3.uniform(0, 6.28)))
    arv_sul.append((MW + 1.6, z + rnd3.uniform(-1, 1), rnd3.choice(TIPOS_ARV), 1.0, rnd3.uniform(0, 6.28)))
arv_sul += [(48.5, 65.0, 'CommonTree_2', 1.1, 2.0), (3.0, 53.5, 'CommonTree_4', .95, 1.0), (3.2, 71.0, 'Pine_1', 1.0, .5),
            (53.4, 72.0, 'CommonTree_1', 1.0, 4.0), (20.8, 54.6, 'CommonTree_3', .9, 3.0)]
for (ax, az, t, s_, g) in arv_sul:
    for k, _ in enumerate(kit['Arvores/' + t]):
        por(f'Arvores/{t}#{k}', ax, 0, az, g, (s_ * kit['Arvores/' + t][0]['esc'],) * 3)
    if 0 < ax < MW and MH0 < az < MH - 1:
        solido(ax - .35, az - .35, ax + .35, az + .35)
arvores += arv_sul
def esp3(tipo, x, z, f=1.0, ry=None):
    k = kit[tipo]
    e = k[0]['esc'] * f
    g = rnd3.uniform(0, 6.28) if ry is None else ry
    for n in range(len(k)):
        por(f'{tipo}#{n}', x, 0, z, g, (e, e, e))
    moita(tipo, x, z, f)
def na_trilha_sul(x, z, m=0.0):
    for (x1, z1, x2, z2, w) in TRILHAS_SUL:
        if x1 == x2:
            if abs(x - x1) <= w / 2 + m and min(z1, z2) - m <= z <= max(z1, z2) + m:
                return True
        elif abs(z - z1) <= w / 2 + m and min(x1, x2) - m <= x <= max(x1, x2) + m:
            return True
    return False
def livre_sul(x, z):
    if na_trilha_sul(x, z, .25) or na_trilha(x, z, .25) or no_acude(x, z, .5):
        return False
    for r in SUL:
        if dentro(r, x, z, .1):
            return False
    i, j = int(x * 2), int(z * 2)
    return 0 <= i < CW and 0 <= j < CH and col[j * CW + i] == 0
# capim e flores (o pasto do potreiro um pouco mais alto)
for _ in range(2700):
    x, z = rnd3.uniform(.8, MW - .8), rnd3.uniform(MH0 - .6, MH - 1.6)
    if not livre_sul(x, z):
        continue
    r = rnd3.random()
    f = 1.25 if dentro((POTREIRO[0], POTREIRO[1], POTREIRO[2], POTREIRO[3]), x, z) else 1.0
    if r < .45: esp3('Vegetacao/Grass_Common_Short', x, z, rnd3.uniform(.8, 1.3) * f)
    elif r < .74: esp3('Vegetacao/Grass_Wispy_Short', x, z, rnd3.uniform(.8, 1.4) * f)
    elif r < .84: esp3('Vegetacao/Clover_1', x, z, rnd3.uniform(.8, 1.2))
    elif r < .89: esp3('Vegetacao/Flower_3_Group', x, z, rnd3.uniform(.8, 1.2))
    elif r < .93: esp3('Vegetacao/Flower_4_Group', x, z, rnd3.uniform(.8, 1.2))
    elif r < .95: esp3('Vegetacao/Pebble_Round_2', x, z, rnd3.uniform(.5, .8))
    elif r < .975: esp3('Vegetacao/Mushroom_Common', x, z, rnd3.uniform(.7, 1.0))
    elif x < 6 or x > 50 or z > 71:
        esp3('Vegetacao/Bush_Common_Flowers', x, z, rnd3.uniform(.7, 1.0))
# beira do açude: pedrinhas e capim alto
cx, cz, rx, rz = ACUDE
for k in range(90):
    a = rnd3.uniform(0, math.tau)
    rr = 1 + rnd3.uniform(.03, .16)
    x, z = cx + math.cos(a) * rx * rr, cz + math.sin(a) * rz * rr
    if na_trilha_sul(x, z, .2):
        continue
    if rnd3.random() < .4:
        esp3('Margens/Pebble_Round_1', x, z, rnd3.uniform(.6, 1.1))
    else:
        esp3('Vegetacao/Grass_Wispy_Short', x, z, rnd3.uniform(1.4, 2.2))
# mato, tocos e pedras na lavoura do sul (entram no fim da lista de obstáculos)
for r in SUL:
    area = r[2] * r[3]
    for _ in range(int(area * 2.2)):
        x, z = rnd3.uniform(r[0] + .2, r[0] + r[2] - .2), rnd3.uniform(r[1] + .2, r[1] + r[3] - .2)
        q = rnd3.random()
        if q < .55: esp3('Vegetacao/Grass_Wispy_Short', x, z, rnd3.uniform(1.6, 2.6))
        elif q < .8: esp3('Vegetacao/Grass_Common_Short', x, z, rnd3.uniform(1.5, 2.3))
        elif q < .93: esp3('Vegetacao/Fern_1', x, z, rnd3.uniform(.8, 1.1))
        else: esp3('Vegetacao/Plant_1_Big', x, z, rnd3.uniform(.8, 1.1))
    for _ in range(int(area / 12)):
        x, z = rnd3.uniform(r[0] + .5, r[0] + r[2] - .5), rnd3.uniform(r[1] + .5, r[1] + r[3] - .5)
        if rnd3.random() < .45:
            esp3('Misto/Toco', x, z, rnd3.uniform(.75, 1.0)); obst.append(('toco', x, z))
        else:
            esp3('Misto/Pedra' + rnd3.choice('14'), x, z, rnd3.uniform(.65, .95)); obst.append(('pedra', x, z))

# onde era o canteiro já arado (começo do jogo): agora é mato como o resto da lavoura de cá, sem toco nem pedra
# (o jogador começa a arar por ali). Sorteio próprio (rnd4): o resto do mapa não muda.
rnd4 = random.Random(2512)
def esp4(tipo, x, z, f=1.0):
    k = kit[tipo]
    e = k[0]['esc'] * f
    g = rnd4.uniform(0, 6.28)
    for n in range(len(k)):
        por(f'{tipo}#{n}', x, 0, z, g, (e, e, e))
    moita(tipo, x, z, f)
for _ in range(int(CANTEIRO[2] * CANTEIRO[3] * 2.2)):
    x, z = rnd4.uniform(CANTEIRO[0] + .2, CANTEIRO[0] + CANTEIRO[2] - .2), rnd4.uniform(CANTEIRO[1] + .2, CANTEIRO[1] + CANTEIRO[3] - .2)
    q = rnd4.random()
    if q < .55: esp4('Vegetacao/Grass_Wispy_Short', x, z, rnd4.uniform(1.6, 2.6))
    elif q < .8: esp4('Vegetacao/Grass_Common_Short', x, z, rnd4.uniform(1.5, 2.3))
    elif q < .93: esp4('Vegetacao/Fern_1', x, z, rnd4.uniform(.8, 1.1))
    else: esp4('Vegetacao/Plant_1_Big', x, z, rnd4.uniform(.8, 1.1))

# ------------------------------------------------------------------ plantas do Pampa (direção artística 2026-12-29)
# Butiá, espinilho, salgueiro, figueira e capim-dos-pampas (blender/scripts/natureza/pampa.py).
# Sorteio próprio (rnd5): o resto do mapa não muda. Três variações de cada, tamanho e giro sorteados.
rnd5 = random.Random(2912)
def planta_pampa(nome, n, area, raio, f=(.85, 1.15), solido_r=0.0, tentativas=80, extra=None):
    for _ in range(n):
        for _ in range(tentativas):
            x, z = rnd5.uniform(area[0], area[2]), rnd5.uniform(area[1], area[3])
            if no_acude(x, z, .35 if solido_r else -.1) or (extra and not extra(x, z)):
                continue
            if livre_capao(x, z, raio):
                v = rnd5.randint(1, 3)
                tipo = f'Pampa/{nome}{v}'
                e = kit[tipo][0]['esc'] * rnd5.uniform(*f)
                por(f'{tipo}#0', x, 0, z, rnd5.uniform(0, 6.28), (e, e, e))
                postos.append((x, z, raio))
                if solido_r:
                    solido(x - solido_r, z - solido_r, x + solido_r, z + solido_r)
                break
# salgueiros na beira do açude, figueira à sombra do potreiro, espinilhos e butiás nas bordas, capim em touceiras
planta_pampa('Salgueiro', 4, (ACUDE[0] - ACUDE[2] - 1.5, ACUDE[1] - ACUDE[3] - 1.8, ACUDE[0] + ACUDE[2] + 1.5, ACUDE[1] + ACUDE[3] + 1.8), 1.6, (.9, 1.1), .3)
planta_pampa('Figueira', 1, (POTREIRO[0] + 3, POTREIRO[1] + 2, POTREIRO[0] + POTREIRO[2] - 3, POTREIRO[1] + POTREIRO[3] - 3), 3.0, (.9, 1.05), .5)
planta_pampa('Espinilho', 4, (POTREIRO[0], POTREIRO[1], POTREIRO[0] + POTREIRO[2] - 1, POTREIRO[1] + POTREIRO[3] - 1.5), 2.0, (.85, 1.1), .25)
planta_pampa('Butia', 4, (MW - 3.5, 20, MW - .8, 46), 1.8, (.9, 1.2), .25)
planta_pampa('Butia', 2, (.8, 20, 3.0, 46), 1.8, (.9, 1.2), .25)
planta_pampa('CapimPampas', 14, (.5, 17, MW - .5, MH - 2), .8, (.8, 1.3), 0.0,
             extra=lambda x, z: x < 3.2 or x > MW - 4.2 or z > 50)

# ------------------------------------------------------------------ chão (textura, só para o mapa do HUD)
W, H = MW * PX, MH * PX
img = Image.new('RGB', (W, H), '#7F9831')
d = ImageDraw.Draw(img)
TONS = ['#8BA238', '#869E36', '#7F9831', '#788F2F', '#6F862B', '#738C2D']
for _ in range(2600):
    x, y = rnd.uniform(0, W), rnd.uniform(0, H)
    rx, ry = rnd.uniform(.6, 2.6) * PX, rnd.uniform(.4, 1.6) * PX
    d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=rnd.choice(TONS))
img = img.filter(ImageFilter.GaussianBlur(PX * .35))
d = ImageDraw.Draw(img)
def R(x, z):
    return (x * PX, z * PX)
# sombra da mata e do capão
for (ax, az, t, s, g) in arvores:
    rr = 1.6 * s * PX
    d.ellipse([ax * PX - rr, az * PX - rr * .8, ax * PX + rr, az * PX + rr * .8], fill='#4F6623')
img = img.filter(ImageFilter.GaussianBlur(PX * .3))
d = ImageDraw.Draw(img)
# barranco e leito do arroio
for (meia, cor) in [(RIO_MEIA + .55, '#A67C48'), (RIO_MEIA + .3, '#7E5D3A'), (RIO_MEIA, '#3F2711')]:
    pts_a = [R(x, z - meia) for (x, z) in RIO]
    pts_b = [R(x, z + meia) for (x, z) in reversed(RIO)]
    d.polygon(pts_a + pts_b, fill=cor)
# lavouras: mato (terra e capim misturados)
def mato(r, bloq):
    x0, y0 = R(r[0], r[1]); x1, y1 = R(r[0] + r[2], r[1] + r[3])
    d.rectangle([x0, y0, x1, y1], fill='#6E7A2C' if not bloq else '#5E6B28')
    for _ in range(int(r[2] * r[3] * 3)):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        rr = rnd.uniform(.15, .45) * PX
        d.ellipse([x - rr, y - rr * .7, x + rr, y + rr * .7], fill=rnd.choice(['#76802F', '#666F2A', '#6E7A2C', '#7A7A34', '#857C3C', '#7E6A3A', '#5E6B28']))
for r in CA: mato(r, False)
for r in LA: mato(r, True)
for r in SUL: mato(r, True)
# açude e potreiro (campo do sul)
cx, cz, rx, rz = ACUDE
for (m, cor) in [(.55, '#A67C48'), (.3, '#7E5D3A'), (0, '#3F6F8A')]:
    d.ellipse([(cx - rx - m) * PX, (cz - rz - m) * PX, (cx + rx + m) * PX, (cz + rz + m) * PX], fill=cor)
d.ellipse([(cx - rx * .7) * PX, (cz - rz * .7) * PX, (cx + rx * .7) * PX, (cz + rz * .7) * PX], fill='#2E647A')
img2 = img.filter(ImageFilter.GaussianBlur(PX * .12))
img.paste(img2)
d = ImageDraw.Draw(img)
# horta da avó
x0, y0 = R(HORTA[0], HORTA[1]); x1, y1 = R(HORTA[0] + HORTA[2], HORTA[1] + HORTA[3])
d.rounded_rectangle([x0, y0, x1, y1], radius=10, fill='#592F1B')
# chão batido dos currais
for r in [MANGUEIRA, PIQUETE, (5, 7.4, 6, 2.5), (13.6, 6.8, 4.2, 2.6)]:
    x0, y0 = R(r[0], r[1]); x1, y1 = R(r[0] + r[2], r[1] + r[3])
    for _ in range(int(r[2] * r[3] * 4)):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        rr = rnd.uniform(.2, .6) * PX
        d.ellipse([x - rr, y - rr * .7, x + rr, y + rr * .7], fill=rnd.choice(['#A67C48', '#937549', '#7F9831', '#8C8A3A']))
# pátio na frente da casa e do celeiro
for (cx, cz, rx, rz) in [(26.5, 11.0, 2.4, 1.2), (39, 9.9, 2.6, .7), (15.6, 9.9, 1.4, .5)]:
    d.ellipse([(cx - rx) * PX, (cz - rz) * PX, (cx + rx) * PX, (cz + rz) * PX], fill='#B5A06A')
# trilhas
for (x1, z1, x2, z2, w) in TRILHAS + TRILHAS_SUL + [(12.3, -1, 12.3, TRILHA_Z, 1.2)]:   # a última: saída norte
    for (m, cor) in [(.16, '#AE8A4A'), (0, '#D1B07A')]:
        if x1 == x2:
            d.rounded_rectangle([(x1 - w / 2 - m) * PX, (z1 - m) * PX, (x1 + w / 2 + m) * PX, (z2 + m) * PX], radius=int(w * PX / 2), fill=cor)
        else:
            d.rounded_rectangle([(x1 - m) * PX, (z1 - w / 2 - m) * PX, (x2 + m) * PX, (z1 + w / 2 + m) * PX], radius=int(w * PX / 2), fill=cor)
# pedrinhas e capim invadindo as trilhas (abandono)
for _ in range(1400):
    x, z = rnd.uniform(0, MW), rnd.uniform(3, MH)
    if na_trilha(x, z) or na_trilha_sul(x, z):
        if rnd.random() < .5:
            rr = rnd.uniform(.15, .45) * PX
            d.ellipse([x * PX - rr, z * PX - rr * .6, x * PX + rr, z * PX + rr * .6], fill=rnd.choice(['#96AF3E', '#7F9831', '#8C8A3A']))
        else:
            rr = rnd.uniform(.03, .07) * PX
            d.ellipse([x * PX - rr, z * PX - rr, x * PX + rr, z * PX + rr], fill=rnd.choice(['#B7A86D', '#938752', '#A4A596']))
img = img.filter(ImageFilter.GaussianBlur(1.2))
# granulado fino (pintado à mão)
px = img.load()
for _ in range(W * H // 18):
    x, y = rnd.randrange(W), rnd.randrange(H)
    c = px[x, y]
    f = rnd.uniform(.88, 1.12)
    px[x, y] = tuple(max(0, min(255, int(v * f))) for v in c)
img.save(os.path.join(PROJ, 'assets/texturas/chao.png'))

# ------------------------------------------------------------------ água (malha em faixa)
agua = []
for (x, z) in RIO:
    agua.append([x, z - RIO_MEIA, x, z + RIO_MEIA])
acude = dict(x=ACUDE[0], z=ACUDE[1], rx=ACUDE[2] + .35, rz=ACUDE[3] + .35)

# ------------------------------------------------------------------ mapa.json
antigo = json.load(open(os.path.join(PROJ, 'dados/mapa.json')))
zonas = [
    ('Casa', (23, 4, 7, 6.2), 'A casinha de madeira onde a avó mora. O telhado tem telhas quebradas e a varanda está torta, mas é o lar do Juca de novo. As ferramentas velhas do avô ficam no caixote da varanda.', 'Dormir, salvar o dia e pegar as ferramentas'),
    ('Horta da avó', HORTA, 'Três canteiros de couve, cenoura e tomate que a avó ainda consegue cuidar sozinha.', 'Temperos e verduras para receitas'),
    ('Poço', (31.5, 9, 1.5, 1.5), 'O poço funciona, mas o balde está furado: enche o regador só pela metade.', 'Encher o regador'),
    ('Casinha do Pingo', (31.2, 5.4, 1.2, 1.2), 'A casinha do Pingo, cachorro da família.', 'Fazer carinho no Pingo'),
    #('Primeiro canteiro', CANTEIRO, 'Terra arada pelo avô antes de adoecer: 6 × 6 m, que dá 4 sacos de semente (cada saco planta 3 × 3).', 'Arar, plantar, regar e colher'),
    ('Lavoura de cá', (7, 17, 42, 12), 'Tomada pelo capim alto, com tocos e pedras. Limpando tudo, cabem 52 sacos de semente.', 'Limpar o mato e abrir canteiros'),
    ('Galinheiro', (13.5, 4.5, 4.5, 5), 'Casinha sobre pés com a tela rasgada e a portinhola caída. Não tem galinha nenhuma.', 'Consertar: 10 tábuas e 1 rolo de tela'),
    ('Chiqueiro', (5, 5, 6, 5), 'Abrigo de pedra com o telhado caído e o muro derrubado num canto.', 'Consertar com pedras e telhas'),
    ('Celeiro', (35, 3.5, 8, 6), 'O celeiro das vacas e das ovelhas. O portão de correr emperrou e o telhado tem furos. Um joão-de-barro fez ninho no beiral.', 'Consertar para criar vacas e ovelhas'),
    ('Mangueira', MANGUEIRA, 'O curral na frente do celeiro, com tábuas caídas e a porteira no chão.', 'Volta a funcionar junto com o celeiro'),
    ('Estábulo', (46, 4.5, 5, 4.5), 'Uma baia só, vazia. O arreio do avô ainda está pendurado na parede.', 'Consertar para ter um cavalo'),
    ('Piquete', PIQUETE, 'O cercadinho do cavalo, tomado pelo mato.', 'Volta a funcionar junto com o estábulo'),
    ('Ponte quebrada', (25.4, 29, 2.2, 5), 'A ponte de madeira perdeu as tábuas do meio e o corrimão. Não dá para passar.', 'Consertar: 12 tábuas e 20 pregos'),
    ('Lavoura de lá', (7, 34, 42, 12), 'Do outro lado do arroio, só capim. Mais 52 sacos de semente quando a ponte voltar.', 'Abre quando consertar a ponte'),
    ('Caixa de remessa', (51, 15.8, 1, .8), 'Caixote na porteira. O que o Juca deixa aqui é vendido no fim do dia.', 'Vender a colheita'),
    ('Saída leste', (54.2, 13.3, 1.8, 2.4), 'A porteira principal. A estrada de chão leva à Vila do Pampa.', 'Passar pela porteira: Vila do Pampa'),
    ('Saída oeste', (0, 13.3, 3.2, 2.4), 'Porteira dos fundos, do lado do capão. O caminho entra na Mata da Cascata.', 'Passar pela porteira: Mata da Cascata'),
    ('Saída norte', (11.2, 0, 2.2, 3.4), 'A porteira entre o chiqueiro e o galinheiro. O caminho sobe para o Acampamento Farroupilha.', 'Passar pela porteira: Acampamento Farroupilha'),
    ('Saída sul', (25.2, 47.3, 2.6, 1.7), 'Porteira fechada com corrente, do outro lado do arroio.', 'Abre quando consertar a ponte'),
    ('Umbu velho', (50.3, 37.8, 4.4, 4.4), 'O umbu que o avô plantou. Dá uma sombra boa no verão.', 'Descansar na sombra'),
    ('Capão', (0.8, 16, 5, 30), 'Mato nativo na divisa oeste. Dá lenha e passarinho.', 'Juntar galhos'),
    ('Campo do vizinho', (.8, 49.2, 54.4, 25), 'O campo do vizinho, do outro lado da porteira sul. Ele anda querendo vender.', 'Comprar na caixa de remessa (aba Obras)'),
    ('Açude', (ACUDE[0] - ACUDE[2], ACUDE[1] - ACUDE[3], 2 * ACUDE[2], 2 * ACUDE[3]), 'O açude do vizinho, de água parada e limpa.', 'É do vizinho'),
    ('Potreiro', POTREIRO, 'O potreiro do vizinho, pasto aberto com capim alto e uma árvore de sombra.', 'É do vizinho'),
    ('Lavoura do sul', SUL[0], 'Terra boa tomada pelo capim, com tocos e pedras. Cabem 12 sacos de semente.', 'É do vizinho'),
]
lavouras = [dict(nome='Lavoura de cá', r=list(r), arado=False, bloqueada=False) for r in CA] + \
    [dict(nome='Lavoura de lá', r=list(r), arado=False, bloqueada=True) for r in LA] + \
    [dict(nome='Lavoura do sul', r=list(r), arado=False, bloqueada=True) for r in SUL]
leaf_spots = [[a[0], a[1]] for a in arvores if 3.5 < a[1] < MH and 0 < a[0] < MW][:14] + [[a[0], a[1] + 1.5] for a in arvores if a[1] < 3][::4]
cores_f = ['9dc46e', 'f07f21', '558323', 'E3C030']
# moitas, pedras e tocos de enfeite e os postes do varal (no fim: não mexem no sorteio)
for k in _sem_cerca:   # cerca do potreiro tirada: o chão volta a ser livre
    col[k] = 0
for (x, z, r) in moitas:
    solido(x - r, z - r, x + r, z + r)
for vx in (18.6, 20.9):
    solido(vx - .1, 10.2, vx + .1, 10.4)

# ------------------------------------------------------------------ saída norte (caminho do Acampamento)
# Aberta só no fim, sem sortear nada: tira a cerca, as árvores e o capim do caminho, entre o chiqueiro e o galinheiro.
NORTE_X, NORTE_W = 12.3, 2.2
for j in range(0, 7):
    for i in range(int((NORTE_X - NORTE_W / 2) * 2), int(math.ceil((NORTE_X + NORTE_W / 2) * 2))):
        col[j * CW + i] = 0
def _no_caminho(tipo, x, z):
    dx = abs(x - NORTE_X)
    if tipo.startswith('Arvores/'): return dx < 2.3 and z < 3.2
    if tipo in ('pecas/Mourao', 'pecas/Ripa', 'pecas/Arame'): return dx < NORTE_W / 2 + .75 and 2.6 < z < 4.1
    return dx < .85 and z < TRILHA_Z - .6
for tipo, l in inst.items():
    inst[tipo] = [v for k in range(0, len(l), 12) if not _no_caminho(tipo, l[k + 3], l[k + 11]) for v in l[k:k + 12]]
for s in (-1, 1):
    por('pecas/Mourao', NORTE_X + s * NORTE_W / 2, 0, 3.2, 0, (1.3, 1.2, 1.3))
for h in (.35, .7, 1.05):                    # folha encostada aberta, para fora
    por('pecas/Ripa', NORTE_X - NORTE_W / 2 + .1, h, 3.2 - NORTE_W * .45, math.pi / 2, (NORTE_W * .9, 1.2, 1.2))
M_R = np.maximum(M_R, np.clip(.5 + (.6 - _dist_seg(NORTE_X, -1, NORTE_X, TRILHA_Z)) / 2.0, 0, 1))
Image.fromarray((np.stack([M_R, M_G, M_B, M_A], -1) * 255).round().astype(np.uint8), 'RGBA').save(os.path.join(PROJ, 'assets/texturas/terreno_mascara.png'))

mapa = {
    'largura': MW, 'altura': MH, 'versao': 'sitio-1',
    'zones': [dict(nome=n, ret=list(r), descricao=de, no_jogo=nj) for (n, r, de, nj) in zonas],
    'lavouras': lavouras, 'grade': dict(tamanho=1, saco=3),
    'obstaculos': [[t, round(x, 2), round(z, 2)] for (t, x, z) in obst],
    'bridges': [dict(x=26.5, z=31.5, a=math.pi / 2, l=5.0, w=1.8, quebrada=True)],
    'river': [[round(x, 2), round(z, 2)] for (x, z) in RIO[::2]],
    'pond': None, 'orchardStops': [],
    'leafSpots': leaf_spots,
    'leaves': [dict(color=cores_f[i % 4], idx=i % 4, t=rnd.uniform(0, 9), src=leaf_spots[i % len(leaf_spots)], o=rnd.uniform(0, 6)) for i in range(10)],
    'lamps': [[27.25, 2.05, 9.45]],
    'keys': antigo['keys'], 'sunoff': antigo['sunoff'],
    'npcs': [dict(n='Avó', kind='mae', x=21.4, z=13.75, f=-math.pi / 2)],
    'player': dict(x=26.5, z=11.2, f=-math.pi / 2),
    'animals': [dict(type='cavalo', b=[46, 9.5, 52, 13], x=49, z=11.3, w=2.0, ph=0.7, face=3.1416)],
    'flies': [dict(x=21.7, z=12, o=1.3), dict(x=10, z=12.5, o=4.2), dict(x=44, z=15.8, o=2.7), dict(x=52, z=36, o=5.1), dict(x=19.5, z=56.5, o=3.3)],
    'buildings': [dict(x=x, z=z, w=w, d=d_, h=h, telhado=t) for (n, x, z, w, d_, h, t) in PREDIOS],
    'colisao': ''.join(chr(48 + v) for v in col),   # moitas e postes do varal já entram (acima)
    # campo do sul: o que muda ao comprar (obras.gd abrir_campo_sul)
    'sul': {
        'potreiro': [1.5, 50.0, 54.5, 73.5],   # sem cerca: os bichos andam pelo campo do sul todo (desviam do açude e da lavoura)
        'livre': [[25.4, 48.2, 27.6, 48.8]],
        'esconder': [[25.6, 48.1, 27.4, 48.95]],
        'zonas': {
            'Saída sul': ['Porteira sul', 'A porteira sul, agora aberta. Leva ao campo novo: o açude, o potreiro e a lavoura do sul.', 'Ir para o campo do sul'],
            'Campo do vizinho': ['Campo do sul', 'O campo que era do vizinho e agora é do Juca.', 'Açude, potreiro e lavoura do sul'],
            'Açude': ['Açude', 'O açude do campo do sul. Água parada e limpa; no inverno congela junto com o arroio.', 'Encher o balde na beira'],
            'Potreiro': ['Potreiro', 'Pasto aberto para as vacas e as ovelhas, que andam soltas por ele. Fora do inverno elas comem o pasto e não precisam de trato.', 'Ligar ou desligar o pasto (F)'],
            'Lavoura do sul': ['Lavoura do sul', 'Terra boa, tomada pelo capim, com tocos e pedras. Cabem 12 sacos de semente.', 'Limpar o mato e abrir canteiros'],
        },
    },
}
json.dump(mapa, open(os.path.join(PROJ, 'dados/mapa.json'), 'w'), ensure_ascii=False)

# ------------------------------------------------------------------ cena para o Godot
grupos = {}
for tipo, dados in inst.items():
    if tipo.startswith('pecas/'):
        grupos.setdefault('Cercas' if tipo in ('pecas/Mourao', 'pecas/Ripa', 'pecas/Arame') else ('Caminhos' if tipo == 'pecas/PedraPasso' else 'Lavouras'), []).append(
            dict(nome=tipo.split('/')[1], peca=tipo.split('/')[1], dados=[round(v, 4) for v in dados]))
    else:
        base, n = tipo.split('#')
        g, nome = base.split('/')
        k = kit[base][int(n)]
        grupo = {'Arvores': 'Arvores', 'Margens': 'Arroio', 'Lavouras': 'Horta', 'Horta': 'Horta'}.get(g, 'Vegetacao')
        if g == 'Vegetacao' and nome in ('Rock_Medium_1', 'Rock_Medium_2', 'Rock_Medium_3'):
            grupo = 'Lavouras'
        if g == 'Misto':
            grupo = 'Natureza'
        mat = 'res://assets/materiais/mat_capim_vento.tres' if nome.startswith('Grass_') else k['mat']
        grupos.setdefault(grupo, []).append(dict(nome=nome + ('' if n == '0' else f'_{n}'), malha=k['malha'], mat=mat,
                                                 cor=k['cor'], sombra=k['sombra'], dados=[round(v, 4) for v in dados]))
cena = dict(largura=MW, altura=MH, agua=agua, acude=acude,
            modelos=[dict(no=n, glb=f'res://assets/modelos/sitio/{m}.glb', pos=[p[0], 0, p[1]], predio=i) for (n, m, p, i) in MODELOS],
            grupos=grupos, varal=dict(x1=18.6, x2=20.9, z=10.3))
json.dump(cena, open(os.path.join(PROJ, 'ferramentas/cena_sitio.json'), 'w'))
print('instâncias:', {k: len(v) // 12 for k, v in inst.items() if len(v) // 12 > 40})
print('obstáculos', len(obst), 'árvores', len(arvores))
