"""Quero-quero (Vanellus chilensis): topete fino, peito preto, asas cinza com ponta preta, pernas vermelhas à vista.
python quero_quero.py -- <pasta_saida>   (animações: parado, andar, correr, voar)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

limpar()
b = Blob(.0045)
b.elipse((0, 0, .215), (.125, .072, .082))                 # corpo
b.elipse((.075, 0, .235), (.085, .068, .085))              # peito
b.elipse((-.13, 0, .205), (.085, .04, .028), rot=(0, -8, 0), rig=3.0)    # cauda
b.elipse((.14, 0, .315), (.05, .04, .045))                  # pescoço
b.elipse((.165, 0, .345), (.058, .045, .046))               # cabeça grande
b.capsula((.20, 0, .342), (.235, 0, .333), .0105, rig=3.0)   # bico
b.capsula((.14, 0, .372), (.04, 0, .445), .0075, rig=3.5)    # topete
b.capsula((.15, .006, .378), (.065, .012, .43), .0055, rig=3.5)
for s in (1, -1):
    b.elipse((-.01, s * .072, .245), (.12, .016, .06), rot=(s * 8, 0, 0), rig=3.0)   # asa dobrada
    b.capsula((.015, s * .035, .185), (.0, s * .036, .075), .0105, rig=3.5)           # coxa/canela
    b.capsula((.0, s * .036, .075), (.006, s * .036, .012), .0075, rig=3.5)
    for dy in (-.012, 0, .012):
        b.capsula((.006, s * .036, .012), (.04, s * .036 + dy, .006), .0055, rig=3.5)
ob = b.malha(5500, 'QueroQuero')
uv(ob)

def pintura(P, N, t):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ay = np.abs(y)
    fio = ruido(np.stack([x * 6, y * 110, z * 110], -1), 1.0, 3)
    larga = ruido(P * 4, 1.0, 4)
    dorso = np.array([.50, .45, .35]) * (.88 + .24 * fio[..., None])
    branco = np.array([.95, .94, .90])
    preto = np.array([.06, .06, .07])
    c = dorso.copy()
    # barriga e flancos brancos
    barriga = np.clip(-N[..., 2] * 2.0 + .35, 0, 1) * (ay < .07)
    c = c * (1 - barriga[..., None]) + branco * barriga[..., None]
    # peito preto (faixa na frente do peito, de baixo do pescoço até a barriga)
    pe = np.clip((x - .04) * 30, 0, 1) * np.clip((.285 - z) * 40, 0, 1) * np.clip((z - .165) * 40, 0, 1) * np.clip(N[..., 0] * 3 + 1.0, 0, 1)
    pe = pe * (ay < .075)
    c = c * (1 - pe[..., None]) + preto * pe[..., None]
    # pescoço e cabeça: branco nas faces, coroa preta
    cab = np.clip((x - .10) * 30, 0, 1) * np.clip((z - .29) * 40, 0, 1)
    face = cab * np.clip(1 - (z - .30) / .05, 0, 1)
    c = c * (1 - cab[..., None] * .95) + (branco * .98) * cab[..., None] * .95
    coroa = np.clip((z - .345) * 80 + .5, 0, 1) * np.clip((x - .10) * 40, 0, 1) * (N[..., 2] > -.1)
    c = c * (1 - coroa[..., None]) + preto * coroa[..., None]
    topete = np.clip((z - .372) * 90, 0, 1)
    c = c * (1 - topete[..., None]) + preto * topete[..., None]
    # garganta preta (liga a coroa ao peito)
    garg = np.clip((x - .13) * 40, 0, 1) * np.clip((.315 - z) * 60 + .6, 0, 1) * np.clip(-N[..., 2] * 3, 0, 1) * (z < .32) * (z > .27)
    c = c * (1 - garg[..., None]) + preto * garg[..., None]
    # asas: ombro cinza-oliva, ponta (para trás) preta, faixa branca no meio
    asa = np.clip((ay - .056) * 80, 0, 1)
    ombro = np.array([.46, .43, .33])
    c = c * (1 - asa[..., None]) + ombro * (.9 + .2 * fio[..., None]) * asa[..., None]
    branca = np.clip(1 - np.abs(x + .02) * 40, 0, 1) * asa * (z < .27)
    c = c * (1 - branca[..., None]) + branco * branca[..., None]
    ponta = np.clip((-x - .045) * 50, 0, 1) * asa
    c = c * (1 - ponta[..., None]) + preto * ponta[..., None]
    # cauda: base branca, faixa preta, ponta branca
    cau = np.clip((-x - .10) * 60, 0, 1)
    c = c * (1 - cau[..., None]) + branco * cau[..., None]
    fx = cau * np.clip(1 - np.abs(x + .175) * 55, 0, 1)
    c = c * (1 - fx[..., None]) + preto * fx[..., None]
    # pernas vermelhas
    perna = np.clip((.17 - z) * 60, 0, 1) * np.clip((.016 - np.abs(ay - .036)) * 200, 0, 1)
    c = c * (1 - perna[..., None]) + np.array([.80, .28, .32]) * perna[..., None]
    # bico: base vermelha, ponta preta
    bico = np.clip((x - .196) * 140, 0, 1) * (z < .35) * (z > .32)
    c = c * (1 - bico[..., None]) + np.array([.82, .22, .22]) * bico[..., None]
    ponta_b = np.clip((x - .222) * 200, 0, 1) * bico
    c = c * (1 - ponta_b[..., None]) + preto * ponta_b[..., None]
    # olho vermelho com pupila e brilho
    for s in (1, -1):
        d = np.sqrt((x - .185) ** 2 + (y - s * .038) ** 2 + (z - .352) ** 2)
        k = np.clip((.0105 - d) * 300, 0, 1)
        c = c * (1 - k[..., None]) + np.array([.78, .08, .08]) * k[..., None]
        k2 = np.clip((.0058 - d) * 400, 0, 1)
        c = c * (1 - k2[..., None]) + np.array([.02, .02, .02]) * k2[..., None]
        d3 = np.sqrt((x - .189) ** 2 + (y - s * .041) ** 2 + (z - .357) ** 2)
        k3 = np.clip((.0028 - d3) * 600, 0, 1)
        c = c * (1 - k3[..., None]) + k3[..., None]
    return c

pasta = saida(); os.makedirs(pasta, exist_ok=True)
png = pintar(ob, 1024, pintura, os.path.join(pasta, 'quero_quero_cor.png'))
material_final(ob, png, 'QueroQuero')

ossos = [('raiz', None, (0, 0, .15), (0, 0, .2)),
         ('corpo', 'raiz', (-.12, 0, .21), (.10, 0, .23)),
         ('pescoco', 'corpo', (.10, 0, .26), (.15, 0, .325)),
         ('cabeca', 'pescoco', (.15, 0, .325), (.24, 0, .335)),
         ('cauda', 'corpo', (-.08, 0, .21), (-.21, 0, .20))]
for lado, s in (('l', 1), ('r', -1)):
    ossos += [('asa.' + lado, 'corpo', (0, s * .05, .27), (-.12, s * .075, .24)),
              ('coxa.' + lado, 'raiz', (.015, s * .036, .185), (0, s * .036, .075)),
              ('canela.' + lado, 'coxa.' + lado, (0, s * .036, .075), (.006, s * .036, .012)),
              ('pe.' + lado, 'canela.' + lado, (.006, s * .036, .012), (.045, s * .036, .006))]
arm = esqueleto(ob, ossos)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')

def pernas(t, amp, joelho):
    for lado, fase in (('l', 0.0), ('r', .5)):
        a = math.sin((t + fase) * 2 * math.pi)
        gira(arm, 'coxa.' + lado, 'y', -a * amp)
        gira(arm, 'canela.' + lado, 'y', max(0, -a) * joelho)
        gira(arm, 'pe.' + lado, 'y', a * amp * .4)

def parado(t):
    s = math.sin(t * 2 * math.pi)
    mover(arm, 'corpo', 0, 0, s * .002)
    gira(arm, 'pescoco', 'y', s * 3)
    gira(arm, 'cabeca', 'y', math.sin(t * 6 * math.pi) * 5 * (1 if .3 < t < .6 else 0))   # olha de lado
    gira(arm, 'cauda', 'y', s * 3)
def andar(t):
    pernas(t, 30, 30)
    gira(arm, 'corpo', 'y', 5)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .006)
    gira(arm, 'pescoco', 'y', math.sin(t * 4 * math.pi) * 6)
    gira(arm, 'cabeca', 'y', -math.sin(t * 4 * math.pi) * 8)
def correr(t):
    pernas(t, 48, 55)
    gira(arm, 'corpo', 'y', 14)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .012 - .008)
    gira(arm, 'pescoco', 'y', 10)
    gira(arm, 'cauda', 'y', -10)
def voar(t):
    s = math.sin(t * 2 * math.pi)
    # asas abertas e batendo; pernas recolhidas para trás
    for lado, sg in (('l', 1), ('r', -1)):
        gira(arm, 'asa.' + lado, 'z', -sg * 84)
        gira(arm, 'asa.' + lado, 'x', sg * (s * 52 + 8))
        arm.pose.bones['asa.' + lado].scale = (1.5, 2.8, 1.5)   # asa aberta: o dobro do comprimento da dobrada
        gira(arm, 'coxa.' + lado, 'y', -40)
        gira(arm, 'canela.' + lado, 'y', 50)
    gira(arm, 'corpo', 'y', -6)
    mover(arm, 'corpo', 0, 0, -s * .02)
    gira(arm, 'cauda', 'y', s * 4)

animacao(arm, 'parado', 48, parado, 4)
animacao(arm, 'andar', 20, andar, 2)
animacao(arm, 'correr', 12, correr, 1)
animacao(arm, 'voar', 12, voar, 1)
bpy.ops.object.mode_set(mode='OBJECT')
previa(arm, ob, os.path.join(pasta, 'quero_a.png'), 'parado', 1, ((.8, -.95, .45), (.02, 0, .2)))
previa(arm, ob, os.path.join(pasta, 'quero_b.png'), 'voar', 4, ((.2, -1.25, .55), (0, 0, .25)))
previa(arm, ob, os.path.join(pasta, 'quero_c.png'), 'correr', 4, ((.8, -.95, .45), (.02, 0, .2)))
exportar(arm, ob, os.path.join(pasta, 'quero_quero.glb'))
print('feito', len(ob.data.polygons), 'triângulos')
