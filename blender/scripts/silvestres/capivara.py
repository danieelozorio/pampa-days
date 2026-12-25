"""Capivara: corpo de barril, cabeça grande de focinho quadrado, orelhinhas, patas curtas.
python capivara.py -- <pasta_saida>   (animações: parado, andar, correr, nadar)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

limpar()
b = Blob(.011)
b.elipse((0, 0, .33), (.40, .235, .245))                    # barril
b.elipse((-.22, 0, .335), (.28, .245, .26))                 # garupa
b.elipse((.24, 0, .36), (.26, .22, .245))                   # ombros
b.elipse((.52, 0, .40), (.165, .135, .15))                  # crânio
b.elipse((.65, 0, .365), (.115, .125, .105), rig=3.0)       # focinho quadrado
b.elipse((.72, 0, .35), (.05, .105, .095), rig=3.5)         # ponta chata
for s in (1, -1):
    b.elipse((.45, s * .10, .55), (.034, .024, .048), rot=(s * 15, 0, 0), rig=3.0)   # orelha
    b.capsula((.30, s * .14, .30), (.31, s * .15, .045), .068, rig=3.0)     # pata da frente
    b.capsula((-.28, s * .15, .30), (-.30, s * .16, .045), .072, rig=3.0)   # pata de trás
    b.elipse((.33, s * .15, .03), (.06, .05, .03), rig=3.0)
    b.elipse((-.27, s * .16, .03), (.07, .05, .03), rig=3.0)
ob = b.malha(7000, 'Capivara')
uv(ob)

def pintura(P, N, t):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ay = np.abs(y)
    fio = ruido(np.stack([x * 5, y * 90, z * 90], -1), 1.0, 1)
    fio2 = ruido(np.stack([x * 9, y * 150, z * 150], -1), 1.0, 2)
    larga = ruido(P * 3, 1.0, 3)
    base = np.array([.50, .33, .21])
    escuro = np.array([.28, .18, .11])
    claro = np.array([.72, .55, .38])
    manchas = ruido(P * 5.0, 1.0, 7)
    ruivo = np.array([.62, .38, .20]); acinz = np.array([.42, .33, .27])
    mist = np.clip((manchas - .35) * 2.2, 0, 1)
    base2 = base * (1 - mist[..., None]) + ruivo * mist[..., None] * (1 - larga[..., None] * .5) + acinz * (larga[..., None] * .35)
    c = base2 * (.62 + .55 * fio[..., None] + .35 * fio2[..., None] * .5 + .15 * larga[..., None])
    # pelos individuais e tufos: fios finos escuros e claros por cima, para dar relevo
    fino = ruido(np.stack([x * 30, y * 260, z * 260], -1), 1.0, 11)
    fino2 = ruido(np.stack([x * 14, y * 160, z * 160], -1), 1.0, 12)
    c = c * (.62 + .75 * fino[..., None]) * (.8 + .4 * fino2[..., None])
    tufo = np.clip((ruido(P * 38, 1.0, 13) - .62) * 5, 0, 1)
    c = c * (1 - tufo[..., None] * .45) + np.array([.78, .58, .36]) * tufo[..., None] * .2
    listra = np.clip(1 - np.abs(y) * 6, 0, 1) * np.clip(N[..., 2], 0, 1)      # faixa escura no meio do dorso
    c = c * (1 - listra[..., None] * .28)
    dorso = np.clip((N[..., 2] + .1) * 1.2, 0, 1)
    c = c * (1 - dorso[..., None] * .3) + escuro * dorso[..., None] * .3 * (.8 + .4 * fio[..., None])
    barriga = np.clip(-N[..., 2] * 1.6 + .15, 0, 1)
    c = c + (claro - base) * barriga[..., None] * .55
    # focinho mais claro, nariz e boca escuros, narinas, olho
    foc = np.clip((x - .62) * 25, 0, 1)
    c = c * (1 - foc[..., None] * .35) + np.array([.62, .46, .32]) * foc[..., None] * .35
    nariz = np.clip((x - .765) * 160, 0, 1) * (z > .31)
    c = c * (1 - nariz[..., None]) + np.array([.10, .07, .06]) * nariz[..., None]
    for s in (1, -1):
        d = np.sqrt((x - .60) ** 2 + (y - s * .108) ** 2 + (z - .462) ** 2)
        k0 = np.clip((.056 - d) * 50, 0, 1)
        c = c * (1 - k0[..., None] * .85) + np.array([.80, .62, .42]) * k0[..., None] * .85     # pálpebra clara
        k = np.clip((.040 - d) * 90, 0, 1)
        c = c * (1 - k[..., None]) + np.array([.03, .02, .02]) * k[..., None]
        d3 = np.sqrt((x - .614) ** 2 + (y - s * .114) ** 2 + (z - .478) ** 2)
        k3 = np.clip((.015 - d3) * 250, 0, 1)
        c = c * (1 - k3[..., None]) + k3[..., None]
        # ouvido por dentro mais escuro
        do = np.sqrt((x - .45) ** 2 + (y - s * .105) ** 2 + (z - .55) ** 2)
        c = c * (1 - np.clip((.026 - do) * 60, 0, .6)[..., None]) + np.array([.18, .1, .08]) * np.clip((.026 - do) * 60, 0, .6)[..., None]
    # patas: um pouco mais escuras
    pata = np.clip((.10 - z) * 14, 0, 1)
    c = c * (1 - pata[..., None] * .35) + escuro * pata[..., None] * .35
    return c

pasta = saida(); os.makedirs(pasta, exist_ok=True)
png = pintar(ob, 1024, pintura, os.path.join(pasta, 'capivara_cor.png'), ao_forca=.7)
material_final(ob, png, 'Capivara')

ossos = [('raiz', None, (0, 0, .3), (0, 0, .4)),
         ('corpo', 'raiz', (-.4, 0, .34), (.3, 0, .36)),
         ('pescoco', 'corpo', (.30, 0, .38), (.46, 0, .40)),
         ('cabeca', 'pescoco', (.46, 0, .40), (.74, 0, .36))]
for lado, s in (('l', 1), ('r', -1)):
    ossos += [('braco.' + lado, 'raiz', (.30, s * .14, .30), (.31, s * .15, .045)),
              ('mao.' + lado, 'braco.' + lado, (.31, s * .15, .045), (.38, s * .15, .02)),
              ('coxa.' + lado, 'raiz', (-.28, s * .15, .30), (-.30, s * .16, .045)),
              ('pata.' + lado, 'coxa.' + lado, (-.30, s * .16, .045), (-.22, s * .16, .02))]
arm = esqueleto(ob, ossos)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')

def pernas(t, amp):
    for lado, fd, ft in (('l', 0.0, .5), ('r', .5, 0.0)):
        a = math.sin((t + fd) * 2 * math.pi)
        b2 = math.sin((t + ft) * 2 * math.pi)
        gira(arm, 'braco.' + lado, 'y', -a * amp)
        gira(arm, 'mao.' + lado, 'y', max(0, -a) * amp * .6)
        gira(arm, 'coxa.' + lado, 'y', -b2 * amp)
        gira(arm, 'pata.' + lado, 'y', max(0, -b2) * amp * .6)

def parado(t):
    s = math.sin(t * 2 * math.pi)
    mover(arm, 'corpo', 0, 0, s * .004)
    gira(arm, 'pescoco', 'y', s * 2)
    gira(arm, 'cabeca', 'y', math.sin(t * 4 * math.pi) * 3)
def andar(t):
    pernas(t, 22)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .012 - .006)
    gira(arm, 'corpo', 'z', math.sin(t * 2 * math.pi) * 2)
    gira(arm, 'cabeca', 'y', math.sin(t * 4 * math.pi) * 3)
def correr(t):
    pernas(t, 38)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .03 - .02)
    gira(arm, 'corpo', 'y', math.sin(t * 4 * math.pi) * 3)
    gira(arm, 'pescoco', 'y', 8)
def nadar(t):
    s = math.sin(t * 2 * math.pi)
    # só a cabeça fora d'água: as patas remam devagar
    for lado, fd in (('l', 0.0), ('r', .5)):
        a = math.sin((t + fd) * 2 * math.pi)
        gira(arm, 'braco.' + lado, 'y', -a * 14)
        gira(arm, 'coxa.' + lado, 'y', -a * 14)
    gira(arm, 'pescoco', 'y', s * 2)

animacao(arm, 'parado', 48, parado, 4)
animacao(arm, 'andar', 24, andar, 2)
animacao(arm, 'correr', 12, correr, 1)
animacao(arm, 'nadar', 36, nadar, 3)
bpy.ops.object.mode_set(mode='OBJECT')
previa(arm, ob, os.path.join(pasta, 'capivara_a.png'), 'parado', 1, ((1.6, -2.0, 1.0), (.1, 0, .3)))
previa(arm, ob, os.path.join(pasta, 'capivara_c.png'), 'correr', 4, ((1.6, -2.0, 1.0), (.1, 0, .3)))
exportar(arm, ob, os.path.join(pasta, 'capivara.glb'))
print('feito', len(ob.data.polygons), 'triângulos')
