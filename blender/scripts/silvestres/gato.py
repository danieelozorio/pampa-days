"""Gato malhado laranja do paiol: uma malha só, orelhas grandes, cauda longa listrada, olhos verdes com brilho.
python gato.py -- <pasta_saida>   (animações: parado, sentado, cochilar, andar, correr, pulo)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

limpar()
b = Blob(.0065)
b.elipse((0, 0, .225), (.19, .095, .10))                    # tronco
b.elipse((.13, 0, .235), (.10, .09, .11))                   # peito
b.elipse((-.12, 0, .22), (.12, .10, .11))                   # quadril
b.elipse((.20, 0, .30), (.065, .055, .075))                 # pescoço
b.elipse((.27, 0, .335), (.075, .07, .062))                 # cabeça
b.elipse((.335, 0, .315), (.032, .03, .024), rig=3.0)       # focinho
for s in (1, -1):
    b.elipse((.255, s * .050, .405), (.030, .016, .052), rot=(s * 14, 0, 0), rig=3.5)    # orelha grande
    b.elipse((.265, s * .060, .375), (.034, .022, .030), rig=3.0)                         # bochecha
    b.capsula((.14, s * .055, .20), (.145, s * .052, .028), .027, rig=3.0)                # pata da frente
    b.elipse((.165, s * .052, .02), (.042, .028, .02), rig=3.0)
    b.elipse((-.13, s * .075, .17), (.075, .045, .085), rig=3.0)                          # coxa
    b.capsula((-.14, s * .065, .13), (-.12, s * .060, .028), .022, rig=3.0)               # pata de trás
    b.elipse((-.10, s * .060, .02), (.045, .028, .02), rig=3.0)
# cauda longa em S
for p0, p1, e in [((-.24, 0, .26), (-.34, 0, .33), .027), ((-.34, 0, .33), (-.41, 0, .45), .025),
                  ((-.41, 0, .45), (-.39, 0, .57), .022), ((-.39, 0, .57), (-.34, 0, .64), .02)]:
    b.capsula(p0, p1, e, rig=3.5)
ob = b.malha(8000, 'Gato')
uv(ob)

def pintura(P, N, t):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ay = np.abs(y)
    fio = ruido(np.stack([x * 8, y * 150, z * 150], -1), 1.0, 1)
    larga = ruido(P * 6, 1.0, 2)
    claro = np.array([.93, .66, .32])         # laranja claro
    listra = np.array([.78, .42, .16])        # listras mais claras que antes
    branco = np.array([.97, .94, .88])
    c = claro * (.9 + .2 * fio[..., None]) * (.95 + .1 * larga[..., None])
    # listras verticais pelos flancos e costas
    ond = np.sin(x * 62 + larga * 3.0)
    est = np.clip((ond - .15) * 4, 0, 1) * np.clip(1 - np.abs(N[..., 2] + .4) * .3, 0, 1) * (x < .24) * (x > -.24) * (z > .13)
    c = c * (1 - est[..., None] * .75) + listra * est[..., None] * .75
    # barriga e peito brancos
    barriga = np.clip(-N[..., 2] * 2.2 + .25, 0, 1) * (x < .22)
    c = c * (1 - barriga[..., None] * .85) + branco * barriga[..., None] * .85
    peito = np.clip((x - .10) * 25, 0, 1) * np.clip((N[..., 0] + .1) * 3, 0, 1) * (z < .30) * (x < .25)
    c = c * (1 - peito[..., None]) + branco * peito[..., None]
    # patas brancas (meias)
    pata = np.clip((.07 - z) * 40, 0, 1)
    c = c * (1 - pata[..., None]) + branco * pata[..., None]
    # cabeça: testa com "M" de listras, focinho branco, orelhas com miolo rosa e borda escura
    cab = np.clip((x - .20) * 40, 0, 1) * np.clip((z - .28) * 40, 0, 1)
    fr = cab * np.clip((N[..., 2] + .2) * 2, 0, 1) * (z > .35)
    ond2 = np.sin(y * 150) * .5 + .5
    c = c * (1 - fr[..., None] * ond2[..., None] * .55) + listra * fr[..., None] * ond2[..., None] * .55
    foc = np.clip((x - .315) * 60, 0, 1) * (z < .35)
    c = c * (1 - foc[..., None]) + branco * foc[..., None]
    nariz = np.clip((x - .362) * 150, 0, 1) * (z > .30) * (z < .335)
    c = c * (1 - nariz[..., None]) + np.array([.90, .45, .50]) * nariz[..., None]
    for s in (1, -1):
        e = np.sqrt((x - .255) ** 2 + (y - s * .050) ** 2 + ((z - .405) * .8) ** 2)
        miolo = np.clip((.040 - e) * 80, 0, 1) * np.clip(N[..., 0] + .6, 0, 1) * (z > .37)
        c = c * (1 - miolo[..., None] * .9) + np.array([.95, .62, .62]) * miolo[..., None] * .9
        borda = np.clip(1 - e / .062, 0, 1) * (z > .40) * (1 - miolo)
        c = c * (1 - borda[..., None] * .55) + np.array([.45, .22, .10]) * borda[..., None] * .55
        # olhos verdes grandes com pupila em fenda e brilho
        d = np.sqrt((x - .318) ** 2 + (y - s * .043) ** 2 + (z - .350) ** 2)
        k = np.clip((.027 - d) * 160, 0, 1)
        c = c * (1 - k[..., None]) + np.array([.12, .45, .16]) * k[..., None]
        k1 = np.clip((.019 - d) * 200, 0, 1)
        c = c * (1 - k1[..., None]) + np.array([.55, .85, .30]) * k1[..., None]
        fen = np.clip((.007 - np.abs(y - s * .043)) * 300, 0, 1) * np.clip((.021 - np.abs(z - .350)) * 200, 0, 1) * (np.abs(x - .318) < .03)
        c = c * (1 - fen[..., None]) + np.array([.02, .02, .02]) * fen[..., None]
        d3 = np.sqrt((x - .327) ** 2 + (y - s * .046) ** 2 + (z - .358) ** 2)
        k3 = np.clip((.0055 - d3) * 400, 0, 1)
        c = c * (1 - k3[..., None]) + k3[..., None]
    # cauda: anéis escuros e ponta escura
    cau = np.clip((-x - .22) * 40, 0, 1)
    an = np.clip((np.sin((z * 1.0 - x * .6) * 95) - .1) * 4, 0, 1)
    c = c * (1 - cau[..., None] * an[..., None] * .75) + np.array([.55, .27, .10]) * cau[..., None] * an[..., None] * .75
    ponta = np.clip((z - .60) * 50, 0, 1) * cau
    c = c * (1 - ponta[..., None] * .8) + np.array([.35, .17, .07]) * ponta[..., None] * .8
    return c

pasta = saida(); os.makedirs(pasta, exist_ok=True)
png = pintar(ob, 1024, pintura, os.path.join(pasta, 'gato_cor.png'), ao_forca=.6)
material_final(ob, png, 'Gato')

ossos = [('raiz', None, (-.12, 0, .22), (-.12, 0, .30)),
         ('corpo', 'raiz', (-.12, 0, .23), (.18, 0, .26)),
         ('pescoco', 'corpo', (.18, 0, .27), (.26, 0, .33)),
         ('cabeca', 'pescoco', (.26, 0, .33), (.36, 0, .32)),
         ('orelha.l', 'cabeca', (.255, .05, .37), (.255, .055, .44)),
         ('orelha.r', 'cabeca', (.255, -.05, .37), (.255, -.055, .44)),
         ('cauda1', 'raiz', (-.22, 0, .25), (-.34, 0, .33)),
         ('cauda2', 'cauda1', (-.34, 0, .33), (-.41, 0, .45)),
         ('cauda3', 'cauda2', (-.41, 0, .45), (-.37, 0, .64))]
for lado, s_ in (('l', 1), ('r', -1)):
    ossos += [('braco.' + lado, 'corpo', (.14, s_ * .055, .20), (.145, s_ * .052, .035)),
              ('mao.' + lado, 'braco.' + lado, (.145, s_ * .052, .035), (.20, s_ * .052, .015)),
              ('coxa.' + lado, 'raiz', (-.13, s_ * .075, .20), (-.14, s_ * .065, .12)),
              ('canela.' + lado, 'coxa.' + lado, (-.14, s_ * .065, .12), (-.12, s_ * .06, .03)),
              ('pe.' + lado, 'canela.' + lado, (-.12, s_ * .06, .03), (-.06, s_ * .06, .015))]
arm = esqueleto(ob, ossos)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')

def respira(t, a=1.0):
    s = math.sin(t * 2 * math.pi)
    mover(arm, 'corpo', 0, 0, s * .004 * a)
    gira(arm, 'pescoco', 'y', s * 1.5 * a)

def cauda(t, amp, vel=1.0, base=0.0):
    f = t * 2 * math.pi * vel
    gira(arm, 'cauda1', 'z', base + math.sin(f) * amp)
    gira(arm, 'cauda2', 'z', base * .6 + math.sin(f - .8) * amp * 1.2)
    gira(arm, 'cauda3', 'z', base * .4 + math.sin(f - 1.6) * amp * 1.4)

def orelhas(t, mexe=True):
    if mexe and .55 < t < .65:
        gira(arm, 'orelha.l', 'x', 14)
    if mexe and .2 < t < .3:
        gira(arm, 'orelha.r', 'x', -14)

def parado(t):
    respira(t)
    cauda(t, 10, 1.0)
    orelhas(t)
    gira(arm, 'cabeca', 'z', math.sin(t * 2 * math.pi) * 4 if .3 < t < .7 else 0)

def sentado(t):
    s = math.sin(t * 2 * math.pi)
    gira(arm, 'corpo', 'y', -38)                 # tronco ergue
    gira(arm, 'braco.l', 'y', 38); gira(arm, 'braco.r', 'y', 38)
    mover(arm, 'raiz', 0, 0, -.075)
    for lado in ('l', 'r'):
        gira(arm, 'coxa.' + lado, 'y', -80)
        gira(arm, 'canela.' + lado, 'y', 150)
        gira(arm, 'pe.' + lado, 'y', -60)
    gira(arm, 'pescoco', 'y', 18 + s * 1.5)
    gira(arm, 'cabeca', 'y', 14)
    cauda(t, 8, 1.0, 40)
    orelhas(t)

def cochilar(t):
    s = math.sin(t * 2 * math.pi)
    mover(arm, 'raiz', 0, 0, -.115 + s * .004)    # barriga no chão, respirando
    for lado in ('l', 'r'):
        gira(arm, 'braco.' + lado, 'y', -70)
        gira(arm, 'mao.' + lado, 'y', 80)
        gira(arm, 'coxa.' + lado, 'y', -85)
        gira(arm, 'canela.' + lado, 'y', 150)
    gira(arm, 'pescoco', 'y', 42)
    gira(arm, 'cabeca', 'y', 28 + s * 1.5)
    # cauda enrola em volta do corpo
    gira(arm, 'cauda1', 'z', 75 + s * 2); gira(arm, 'cauda2', 'z', 60); gira(arm, 'cauda3', 'z', 55)
    gira(arm, 'orelha.l', 'x', 10 * (1 if .6 < t < .7 else 0))

def ciclo(t, amp, joelho):
    for lado, fa, ft in (('l', 0.0, .5), ('r', .5, 0.0)):
        a = math.sin((t + fa) * 2 * math.pi)
        b2 = math.sin((t + ft) * 2 * math.pi)
        gira(arm, 'braco.' + lado, 'y', -a * amp)
        gira(arm, 'mao.' + lado, 'y', max(0, -a) * joelho * .5)
        gira(arm, 'coxa.' + lado, 'y', -b2 * amp)
        gira(arm, 'canela.' + lado, 'y', max(0, -b2) * joelho)

def andar(t):
    ciclo(t, 26, 34)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .006)
    cauda(t, 12, 1.0, 10)
    gira(arm, 'pescoco', 'y', -6)
def correr(t):
    ciclo(t, 52, 62)
    mover(arm, 'raiz', 0, 0, abs(math.sin(t * 2 * math.pi)) * .02 - .01)
    gira(arm, 'corpo', 'y', math.sin(t * 4 * math.pi) * 6)
    gira(arm, 'pescoco', 'y', -10)
    gira(arm, 'cauda1', 'y', -25); gira(arm, 'cauda2', 'y', -10)
def pulo(t):
    # agacha, salta com as patas da frente esticadas e cai
    k = math.sin(t * math.pi)
    mover(arm, 'raiz', 0, 0, k * .09 - .03 * (1 - k))
    gira(arm, 'corpo', 'y', -k * 22)
    for lado in ('l', 'r'):
        gira(arm, 'braco.' + lado, 'y', -k * 70)
        gira(arm, 'coxa.' + lado, 'y', k * 50)
    cauda(t, 6, 2.0, 0)

animacao(arm, 'parado', 48, parado, 4)
animacao(arm, 'sentado', 48, sentado, 4)
animacao(arm, 'cochilar', 60, cochilar, 4)
animacao(arm, 'andar', 20, andar, 2)
animacao(arm, 'correr', 12, correr, 1)
animacao(arm, 'pulo', 12, pulo, 1)
bpy.ops.object.mode_set(mode='OBJECT')
cam1 = ((.9, -1.15, .75), (.0, 0, .22))
previa(arm, ob, os.path.join(pasta, 'gato_a.png'), 'parado', 1, cam1)
previa(arm, ob, os.path.join(pasta, 'gato_b.png'), 'sentado', 1, cam1)
previa(arm, ob, os.path.join(pasta, 'gato_c.png'), 'cochilar', 1, cam1)
previa(arm, ob, os.path.join(pasta, 'gato_d.png'), 'andar', 5, cam1)
exportar(arm, ob, os.path.join(pasta, 'gato.glb'))
print('feito', len(ob.data.polygons), 'triângulos')
