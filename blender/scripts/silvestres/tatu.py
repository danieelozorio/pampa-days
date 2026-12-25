"""Tatu-galinha: casco em faixas, focinho pontudo, orelhas, rabo fino, patas curtas; vira bola.
python tatu.py -- <pasta_saida>   (animações: parado, andar, correr, bola)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

limpar()
b = Blob(.0055)
b.elipse((0, 0, .125), (.20, .125, .095), rig=2.0)           # carapaça (cúpula)
# faixas em relevo: anéis ligeiramente maiores no meio do casco
for i in range(8):
    x = -.14 + i * .04
    k = 1.0 - abs(x) * .9
    b.elipse((x, 0, .122), (.017, .136 * k + .01, .105 * k + .005), rig=4.0)
b.elipse((.17, 0, .125), (.07, .10, .08))                    # escudo da frente (ombro)
b.elipse((-.17, 0, .115), (.07, .095, .075))                 # escudo de trás
b.elipse((.235, 0, .105), (.065, .045, .045))                # cabeça
b.capsula((.27, 0, .098), (.325, 0, .078), .024, rig=3.0)    # focinho
b.capsula((-.20, 0, .105), (-.30, 0, .07), .028, rig=3.0)    # rabo
b.capsula((-.30, 0, .07), (-.40, 0, .035), .018, rig=3.0)
for s in (1, -1):
    b.elipse((.205, s * .045, .160), (.016, .011, .040), rot=(s * 10, 0, 0), rig=3.5)   # orelha
    b.capsula((.13, s * .085, .065), (.14, s * .09, .018), .025, rig=3.5)               # pata da frente
    b.capsula((-.13, s * .085, .065), (-.14, s * .09, .018), .026, rig=3.5)
    b.elipse((.16, s * .09, .012), (.035, .026, .014), rig=3.5)
    b.elipse((-.11, s * .09, .012), (.035, .026, .014), rig=3.5)
ob = b.malha(7000, 'Tatu')
uv(ob)

def pintura(P, N, t):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ay = np.abs(y)
    fio = ruido(P * 40, 1.0, 1)
    larga = ruido(P * 6, 1.0, 2)
    casco = np.array([.48, .40, .34])
    escuro = np.array([.25, .20, .17])
    pele = np.array([.80, .66, .58])
    c = casco * (.82 + .3 * fio[..., None] * .5 + .2 * larga[..., None])
    # faixas: alterna tom claro/escuro a cada 4 cm e escurece as frestas; escamas finas
    fx = np.sin((x + .14) / .04 * 2 * math.pi - math.pi / 2) * .5 + .5
    c = c * (.78 + .30 * fx[..., None])
    esc = np.clip((ruido(np.stack([x * 120, y * 120, z * 120], -1), 1.0, 5) - .5) * 3, 0, 1)
    c = c * (1 - esc[..., None] * .18)
    topo = np.clip((N[..., 2] + .05) * 3, 0, 1) * (z > .09)
    lat = 1 - topo
    # laterais e barriga: pele rosada
    ladeira = np.clip(1 - (N[..., 2] + .05) * 3, 0, 1)
    c = c * (1 - ladeira[..., None] * .75) + pele * (.9 + .2 * larga[..., None]) * ladeira[..., None] * .75
    # cabeça, focinho, patas e rabo: pele (rabo com anéis escuros)
    cab = np.clip((x - .20) * 40, 0, 1)
    c = c * (1 - cab[..., None] * .85) + pele * (.9 + .2 * fio[..., None]) * cab[..., None] * .85
    # orelha: parte de dentro rosa-escura
    for s in (1, -1):
        d = np.sqrt((x - .21) ** 2 + (y - s * .043) ** 2 + (z - .16) ** 2)
        k = np.clip((.022 - d) * 80, 0, 1)
        c = c * (1 - k[..., None] * .7) + np.array([.62, .38, .36]) * k[..., None] * .7
        e = np.sqrt((x - .262) ** 2 + (y - s * .033) ** 2 + (z - .122) ** 2)
        k2 = np.clip((.0105 - e) * 250, 0, 1)
        c = c * (1 - k2[..., None]) + np.array([.04, .03, .03]) * k2[..., None]
        e2 = np.sqrt((x - .267) ** 2 + (y - s * .035) ** 2 + (z - .128) ** 2)
        k3 = np.clip((.004 - e2) * 600, 0, 1)
        c = c * (1 - k3[..., None]) + k3[..., None]
    rabo = np.clip((-x - .19) * 40, 0, 1)
    ane = .65 + .35 * (np.sin(x * 140) * .5 + .5)
    c = c * (1 - rabo[..., None]) + (casco * .9 * ane[..., None]) * rabo[..., None]
    pata = np.clip((.07 - z) * 35, 0, 1)
    c = c * (1 - pata[..., None]) + pele * .8 * pata[..., None] * (1 - np.clip(rabo * 0, 0, 1))[..., None]
    nariz = np.clip((x - .32) * 150, 0, 1)
    c = c * (1 - nariz[..., None]) + np.array([.55, .32, .32]) * nariz[..., None]
    return c

pasta = saida(); os.makedirs(pasta, exist_ok=True)
png = pintar(ob, 1024, pintura, os.path.join(pasta, 'tatu_cor.png'))
material_final(ob, png, 'Tatu')

ossos = [('raiz', None, (0, 0, .08), (0, 0, .13)),
         ('corpo', 'raiz', (-.18, 0, .12), (.15, 0, .13)),
         ('cabeca', 'corpo', (.17, 0, .11), (.33, 0, .08)),
         ('cauda1', 'corpo', (-.18, 0, .105), (-.30, 0, .07)),
         ('cauda2', 'cauda1', (-.30, 0, .07), (-.41, 0, .03))]
for lado, s in (('l', 1), ('r', -1)):
    ossos += [('braco.' + lado, 'raiz', (.13, s * .085, .065), (.14, s * .09, .015)),
              ('coxa.' + lado, 'raiz', (-.13, s * .085, .065), (-.14, s * .09, .015))]
arm = esqueleto(ob, ossos)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')

def pernas(t, amp):
    for lado, fd, ft in (('l', 0.0, .5), ('r', .5, 0.0)):
        a = math.sin((t + fd) * 2 * math.pi)
        b2 = math.sin((t + ft) * 2 * math.pi)
        gira(arm, 'braco.' + lado, 'y', -a * amp)
        gira(arm, 'coxa.' + lado, 'y', -b2 * amp)

def parado(t):
    s = math.sin(t * 2 * math.pi)
    gira(arm, 'cabeca', 'y', s * 3 + (8 if .4 < t < .6 else 0))   # fuça
    gira(arm, 'cauda1', 'z', s * 4)
    gira(arm, 'cauda2', 'z', s * 6)
def andar(t):
    pernas(t, 32)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .005)
    gira(arm, 'cabeca', 'y', 12 + math.sin(t * 4 * math.pi) * 4)    # focinho no chão
    gira(arm, 'cauda1', 'z', math.sin(t * 2 * math.pi) * 8)
    gira(arm, 'cauda2', 'z', math.sin(t * 2 * math.pi + 1) * 10)
def correr(t):
    pernas(t, 50)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .012 - .004)
    gira(arm, 'cabeca', 'y', 6)
    gira(arm, 'cauda1', 'z', math.sin(t * 4 * math.pi) * 10)
def bola(t):
    # se enrola: cabeça e rabo para baixo e para dentro, patas recolhidas, corpo abaixa
    mover(arm, 'corpo', 0, 0, -.035)
    gira(arm, 'cabeca', 'y', 78)
    gira(arm, 'cauda1', 'y', -80)
    gira(arm, 'cauda2', 'y', -70)
    for lado in ('l', 'r'):
        gira(arm, 'braco.' + lado, 'y', 30)
        gira(arm, 'coxa.' + lado, 'y', -30)

animacao(arm, 'parado', 48, parado, 4)
animacao(arm, 'andar', 20, andar, 2)
animacao(arm, 'correr', 10, correr, 1)
animacao(arm, 'bola', 4, bola, 4)
bpy.ops.object.mode_set(mode='OBJECT')
previa(arm, ob, os.path.join(pasta, 'tatu_a.png'), 'parado', 1, ((.7, -.9, .5), (.05, 0, .1)))
previa(arm, ob, os.path.join(pasta, 'tatu_b.png'), 'bola', 1, ((.7, -.9, .5), (.05, 0, .1)))
exportar(arm, ob, os.path.join(pasta, 'tatu.glb'))
print('feito', len(ob.data.polygons), 'triângulos')
