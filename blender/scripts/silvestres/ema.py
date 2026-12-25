"""Ema (Rhea americana) do campo do sul: uma malha só, pescoço longo em S, corpo de penas soltas, pernas compridas.
python ema.py -- <pasta_saida>   (saída: ema.glb com as animações parado, andar, fugir, alerta)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

limpar()
b = Blob(.014)
cor = (.2, 0)
# corpo: barril alongado, garupa alta e fofa
b.elipse((-.02, 0, .66), (.40, .21, .23))
b.elipse((-.22, 0, .70), (.30, .24, .26))        # garupa
b.elipse((.22, 0, .70), (.26, .17, .20))         # peito
# penas soltas caindo dos lados e atrás (silhueta desgrenhada)
for i, (x, y, z, rx, ry, rz, rr) in enumerate([
        (-.30, .17, .60, .20, .05, .12, 14), (-.30, -.17, .60, .20, .05, .12, -14),
        (-.05, .20, .58, .22, .05, .11, 8), (-.05, -.20, .58, .22, .05, .11, -8),
        (-.44, .10, .48, .22, .07, .05, 0), (-.44, -.10, .48, .22, .07, .05, 0), (-.50, 0, .40, .24, .09, .05, 0), (-.36, .17, .42, .20, .06, .05, 0), (-.36, -.17, .42, .20, .06, .05, 0), (-.30, 0, .44, .26, .16, .07, 0),
        (.12, .17, .62, .16, .04, .10, 5), (.12, -.17, .62, .16, .04, .10, -5)]):
    b.elipse((x, y, z), (rx, ry, rz), rot=(rr, 0, 0), rig=3.0)
# pescoço em S: sobe, curva para trás, depois para a frente
pts = [(.30, 0, .80), (.39, 0, .98), (.35, 0, 1.12), (.40, 0, 1.25), (.48, 0, 1.33)]
esp = [.080, .070, .062, .056, .052]
for i in range(len(pts) - 1):
    b.capsula(pts[i], pts[i + 1], (esp[i] + esp[i + 1]) / 2, rig=3.0)
b.elipse((.54, 0, 1.37), (.090, .058, .058))      # cabeça
b.capsula((.60, 0, 1.36), (.70, 0, 1.345), .022, rig=3.0)   # bico curto e achatado
# pernas: coxa escondida nas penas, joelho, canela longa, pé com dedos
for s in (1, -1):
    y = s * .105
    b.capsula((.02, y, .55), (-.02, y * 1.05, .30), .036, rig=3.0)
    b.capsula((-.02, y * 1.05, .30), (.05, y * 1.05, .04), .028, rig=3.0)
    for dy in (-.045, 0, .045):
        b.capsula((.05, y * 1.05, .035), (.16, y * 1.05 + dy, .02), .016, rig=3.0)
ob = b.malha(7500, 'Ema')
ob.location = (0, 0, 0)
uv(ob)

def pintura(P, N, t):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    base = np.array([.52, .45, .36])
    escuro = np.array([.22, .19, .16])
    claro = np.array([.82, .76, .64])
    pele = np.array([.83, .72, .60])
    # penas: fios finos ao longo do corpo + manchas largas suaves
    fio = ruido(np.stack([x * 4, y * 70, z * 70], -1), 1.0, 1)
    fio2 = ruido(np.stack([x * 7, y * 130, z * 130], -1), 1.0, 5)
    larga = ruido(P, 5.0, 2)
    c = base * (.80 + .45 * fio[..., None] * .6 + .3 * fio2[..., None] * .5 + .2 * larga[..., None])
    pena = np.clip((ruido(np.stack([x * 8, y * 16, z * 16], -1), 1.0, 3) - .55) * 4, 0, 1)
    c = c * (1 - pena[..., None] * .5) + escuro * pena[..., None] * .5
    borda = np.clip((ruido(np.stack([x * 8, y * 16, z * 16], -1), 1.0, 3) - .38) * 6, 0, 1) * (1 - pena)
    c = c * (1 - borda[..., None] * .35) + claro * borda[..., None] * .35
    manchas = ruido(P * 3.0, 1.0, 9)
    c = c * (.8 + .4 * manchas[..., None]) * np.array([1.0, .98 + .06 * manchas.mean(), .94])
    dorso = np.clip((N[..., 2] + .1) * 1.3, 0, 1)
    c = c * (1 - dorso[..., None] * .25) + escuro * dorso[..., None] * .25
    c = c + (claro - base) * np.clip(-N[..., 2] * .9 + .1, 0, 1)[..., None] * .6
    pesc = np.clip((z - .88) / .12, 0, 1) * (x > .25)
    cinza = np.array([.78, .74, .66]) * (.92 + .16 * fio[..., None])
    c = c * (1 - pesc[..., None]) + cinza * pesc[..., None]
    nuca = pesc * np.clip((.42 - x) * 14, 0, 1) * np.clip(-N[..., 0] + .3, 0, 1)
    c = c * (1 - nuca[..., None] * .6) + escuro * nuca[..., None] * .6
    perna = np.clip((.50 - z) / .1, 0, 1)
    c = c * (1 - perna[..., None]) + pele * (.92 + .16 * fio[..., None]) * perna[..., None]
    bico = np.clip((x - .62) * 40, 0, 1) * (z > 1.30)
    c = c * (1 - bico[..., None]) + np.array([.50, .42, .36]) * bico[..., None]
    for s in (1, -1):
        d = np.sqrt((x - .565) ** 2 + (y - s * .048) ** 2 + (z - 1.405) ** 2)
        k = np.clip((.036 - d) * 70, 0, 1)
        c = c * (1 - k[..., None]) + np.array([.97, .93, .80]) * k[..., None]       # contorno claro do olho
        k1 = np.clip((.027 - d) * 90, 0, 1)
        c = c * (1 - k1[..., None]) + np.array([.90, .52, .08]) * k1[..., None]    # íris laranja
        k2 = np.clip((.016 - d) * 140, 0, 1)
        c = c * (1 - k2[..., None]) + np.array([.02, .02, .02]) * k2[..., None]    # pupila
        d3 = np.sqrt((x - .574) ** 2 + (y - s * .052) ** 2 + (z - 1.416) ** 2)
        k3 = np.clip((.006 - d3) * 300, 0, 1)
        c = c * (1 - k3[..., None]) + k3[..., None]                                 # brilho
    return c

pasta = saida(); os.makedirs(pasta, exist_ok=True)
png = pintar(ob, 1024, pintura, os.path.join(pasta, 'ema_cor.png'))
material_final(ob, png, 'Ema')

ossos = [
    ('raiz', None, (0, 0, .5), (0, 0, .6)),
    ('corpo', 'raiz', (-.3, 0, .66), (.25, 0, .70)),
    ('pescoco1', 'corpo', (.30, 0, .80), (.38, 0, 1.0)),
    ('pescoco2', 'pescoco1', (.38, 0, 1.0), (.38, 0, 1.19)),
    ('cabeca', 'pescoco2', (.38, 0, 1.19), (.72, 0, 1.34)),
]
for lado, s in (('l', 1), ('r', -1)):
    y = s * .105
    ossos += [('coxa.' + lado, 'raiz', (.02, y, .56), (-.02, y * 1.05, .30)),
              ('canela.' + lado, 'coxa.' + lado, (-.02, y * 1.05, .30), (.05, y * 1.05, .05)),
              ('pe.' + lado, 'canela.' + lado, (.05, y * 1.05, .05), (.17, y * 1.05, .02))]
arm = esqueleto(ob, ossos)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')

def passo_pernas(t, amp, alt):
    for lado, fase in (('l', 0.0), ('r', .5)):
        a = math.sin((t + fase) * 2 * math.pi)
        gira(arm, 'coxa.' + lado, 'y', -a * amp)
        gira(arm, 'canela.' + lado, 'y', max(0, -a) * alt + max(0, a) * 4)
        gira(arm, 'pe.' + lado, 'y', a * amp * .4)

def parado(t):
    s = math.sin(t * 2 * math.pi)
    mover(arm, 'corpo', 0, 0, s * .006)
    gira(arm, 'pescoco1', 'y', 20 + s * 2.5)     # pescoço inclinado: lê melhor de cima
    gira(arm, 'pescoco2', 'y', 8 - s * 3.5)
    gira(arm, 'cabeca', 'y', s * 2 + (6 if t > .55 and t < .7 else 0))
def andar(t):
    passo_pernas(t, 24, 28)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .02 - .01)
    gira(arm, 'pescoco1', 'y', 24 + math.sin(t * 4 * math.pi + 1) * 4)
    gira(arm, 'pescoco2', 'y', 10 - math.sin(t * 4 * math.pi + 1) * 8)
    gira(arm, 'corpo', 'z', math.sin(t * 2 * math.pi) * 3)
def fugir(t):
    passo_pernas(t, 42, 50)
    mover(arm, 'corpo', 0, 0, abs(math.sin(t * 2 * math.pi)) * .04 - .03)
    gira(arm, 'corpo', 'y', -8)
    gira(arm, 'pescoco1', 'y', 28)      # pescoço esticado para a frente
    gira(arm, 'pescoco2', 'y', 32)
    gira(arm, 'cabeca', 'y', -10)
    gira(arm, 'corpo', 'z', math.sin(t * 2 * math.pi) * 6)
def alerta(t):
    s = math.sin(t * 2 * math.pi)
    gira(arm, 'pescoco1', 'y', -14)
    gira(arm, 'pescoco2', 'y', -12)
    gira(arm, 'cabeca', 'y', 24 + s * 2)
    gira(arm, 'pescoco2', 'z', math.sin(t * 4 * math.pi) * 6)

animacao(arm, 'parado', 48, parado, 4)
animacao(arm, 'andar', 24, andar, 2)
animacao(arm, 'fugir', 16, fugir, 2)
animacao(arm, 'alerta', 36, alerta, 4)
bpy.ops.object.mode_set(mode='OBJECT')
previa(arm, ob, os.path.join(pasta, 'ema_a.png'), 'parado', 1, ((2.6, -3.2, 1.2), (.2, 0, .75)))
previa(arm, ob, os.path.join(pasta, 'ema_b.png'), 'andar', 7, ((.8, -3.6, 1.3), (.15, 0, .75)))
previa(arm, ob, os.path.join(pasta, 'ema_c.png'), 'fugir', 5, ((2.6, -3.2, 1.2), (.2, 0, .75)))
exportar(arm, ob, os.path.join(pasta, 'ema.glb'))
print('feito', len(ob.data.polygons), 'triângulos')
