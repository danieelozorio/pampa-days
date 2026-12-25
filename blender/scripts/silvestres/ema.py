"""Ema (Rhea americana) do campo do sul: uma malha só, pescoço longo em S, corpo de penas soltas, pernas compridas.
python ema.py -- <pasta_saida>   (saída: ema.glb com as animações parado, andar, fugir, alerta)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

limpar()
b = Blob(.014)
# corpo menor e alto, em cima de pernas muito compridas
b.elipse((-.02, 0, .98), (.30, .17, .19))
b.elipse((-.18, 0, 1.00), (.24, .19, .21))        # garupa
b.elipse((.16, 0, 1.00), (.20, .14, .16))         # peito
# penas soltas caindo dos lados e atrás (silhueta desgrenhada)
for (x, y, z, rx, ry, rz, rr) in [
        (-.24, .14, .90, .16, .04, .10, 14), (-.24, -.14, .90, .16, .04, .10, -14),
        (-.04, .16, .88, .17, .04, .09, 8), (-.04, -.16, .88, .17, .04, .09, -8),
        (-.36, .08, .80, .16, .04, .035, 0), (-.36, -.08, .80, .16, .04, .035, 0), (-.40, 0, .72, .17, .045, .04, 0),
        (-.30, .12, .72, .14, .035, .03, 0), (-.30, -.12, .72, .14, .035, .03, 0), (-.22, 0, .76, .20, .12, .05, 0),
        (.10, .14, .90, .13, .035, .08, 5), (.10, -.14, .90, .13, .035, .08, -5)]:
    b.elipse((x, y, z), (rx, ry, rz), rot=(rr, 0, 0), rig=3.0)
# pescoço longo em S
pts = [(.20, 0, 1.08), (.30, 0, 1.30), (.26, 0, 1.50), (.32, 0, 1.68), (.40, 0, 1.80)]
esp = [.062, .054, .048, .043, .040]
for i in range(len(pts) - 1):
    b.capsula(pts[i], pts[i + 1], (esp[i] + esp[i + 1]) / 2, rig=3.0)
b.elipse((.46, 0, 1.86), (.085, .056, .056))      # cabeça
b.capsula((.52, 0, 1.855), (.61, 0, 1.84), .018, rig=3.0)   # bico curto
# pernas muito compridas: coxa escondida nas penas, joelho, canela, pé com dedos
for s_ in (1, -1):
    y = s_ * .095
    b.capsula((.02, y, .86), (-.01, y * 1.05, .46), .030, rig=3.0)
    b.capsula((-.01, y * 1.05, .46), (.04, y * 1.05, .04), .022, rig=3.0)
    for dy in (-.04, 0, .04):
        b.capsula((.04, y * 1.05, .035), (.14, y * 1.05 + dy, .02), .014, rig=3.0)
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
    pesc = np.clip((z - 1.10) / .10, 0, 1) * (x > .12)
    cinza = np.array([.78, .74, .66]) * (.92 + .16 * fio[..., None])
    c = c * (1 - pesc[..., None]) + cinza * pesc[..., None]
    nuca = pesc * np.clip((.34 - x) * 14, 0, 1) * np.clip(-N[..., 0] + .3, 0, 1)
    c = c * (1 - nuca[..., None] * .6) + escuro * nuca[..., None] * .6
    perna = np.clip((.80 - z) / .08, 0, 1)
    c = c * (1 - perna[..., None]) + pele * (.92 + .16 * fio[..., None]) * perna[..., None]
    bico = np.clip((x - .53) * 40, 0, 1) * (z > 1.78)
    c = c * (1 - bico[..., None]) + np.array([.50, .42, .36]) * bico[..., None]
    for s in (1, -1):
        d = np.sqrt((x - .455) ** 2 + (y - s * .046) ** 2 + (z - 1.876) ** 2)
        k = np.clip((.048 - d) * 70, 0, 1)
        c = c * (1 - k[..., None]) + np.array([.97, .93, .80]) * k[..., None]
        k1 = np.clip((.036 - d) * 90, 0, 1)
        c = c * (1 - k1[..., None]) + np.array([.92, .50, .06]) * k1[..., None]
        k2 = np.clip((.022 - d) * 140, 0, 1)
        c = c * (1 - k2[..., None]) + np.array([.02, .02, .02]) * k2[..., None]
        d3 = np.sqrt((x - .466) ** 2 + (y - s * .05) ** 2 + (z - 1.89) ** 2)
        k3 = np.clip((.009 - d3) * 300, 0, 1)
        c = c * (1 - k3[..., None]) + k3[..., None]
    return c

pasta = saida(); os.makedirs(pasta, exist_ok=True)
png = pintar(ob, 1024, pintura, os.path.join(pasta, 'ema_cor.png'))
material_final(ob, png, 'Ema')

ossos = [
    ('raiz', None, (0, 0, .85), (0, 0, .95)),
    ('corpo', 'raiz', (-.25, 0, .98), (.20, 0, 1.00)),
    ('pescoco1', 'corpo', (.20, 0, 1.08), (.30, 0, 1.40)),
    ('pescoco2', 'pescoco1', (.30, 0, 1.40), (.32, 0, 1.68)),
    ('cabeca', 'pescoco2', (.32, 0, 1.68), (.60, 0, 1.84)),
]
for lado, s_ in (('l', 1), ('r', -1)):
    y = s_ * .095
    ossos += [('coxa.' + lado, 'raiz', (.02, y, .88), (-.01, y * 1.05, .46)),
              ('canela.' + lado, 'coxa.' + lado, (-.01, y * 1.05, .46), (.04, y * 1.05, .05)),
              ('pe.' + lado, 'canela.' + lado, (.04, y * 1.05, .05), (.15, y * 1.05, .02))]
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
    mover(arm, 'corpo', 0, 0, s * .008)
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
previa(arm, ob, os.path.join(pasta, 'ema_a.png'), 'parado', 1, ((3.4, -4.2, 1.5), (.2, 0, .95)))
previa(arm, ob, os.path.join(pasta, 'ema_b.png'), 'andar', 7, ((1.0, -4.6, 1.6), (.15, 0, .95)))
previa(arm, ob, os.path.join(pasta, 'ema_c.png'), 'fugir', 5, ((3.4, -4.2, 1.5), (.2, 0, .95)))
exportar(arm, ob, os.path.join(pasta, 'ema.glb'))
print('feito', len(ob.data.polygons), 'triângulos')
