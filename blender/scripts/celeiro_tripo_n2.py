"""Celeiro do nível 2 a partir do modelo do Tripo que o Gabriel mandou ("celeiro novo 2.glb"): dois celeiros
de telhado em gambrel ligados por um meio. O modelo vem sem cor nenhuma (branco, sem textura e sem UV), então
cada face ganha uma cor da prancha do jogo (cor de vértice, material "pintado" como as peças do sitio.py):
- rodapé de pedra (até ~30 cm): pedra;
- telhado (faces viradas para cima, acima do beiral): telhado `#7A563B` (o das casas e do celeiro 1);
- paredes: galpão `#542512`; o que sai da parede (molduras, tábuas em X dos portões, cantos): arremate;
  o que entra na parede (vãos das janelas e da passagem do meio): escuro;
- beirais por baixo: madeira na sombra.
Cada tom varia um pouco por tábua (ruído pela altura e pela posição), como as outras peças pintadas.

Uso: python3 celeiro_tripo_n2.py -- <celeiro_novo_2.glb> <saida.glb> [--previa <pasta>]
Medidas: escala 11,1 (portões com ~2,3 m), do x 34,1 ao 45,2 do mundo (como o celeiro 2 anterior), parede da frente
no z 9,64 e fundos no z 5,0. Portão do celeiro da esquerda no x 36,65 (`fora_n2` em interiores.gd).
Frente do modelo é o -Y do Blender, que vira +Z (sul) no Godot.
"""
import bpy, sys, os, math, numpy as np
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import PAL, hex2srgb, material

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''

S = 11.1
LESTE = 0.5          # ponta leste no x do modelo -> mundo 45,2 (x local 6,2 no nó Construcoes/Celeiro, mundo 39)
FRENTE_M = -0.209    # parede da frente no y do modelo -> y local -3,04 (mundo z 9,64)
BEIRAL = 0.22        # acima disso o que olha para cima é telhado
RODAPE = 0.027       # pedra até aqui

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
o.name = o.data.name = 'celeiro_n2'
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = o.data

c = np.array([p.center[:] for p in me.polygons])
n = np.array([p.normal[:] for p in me.polygons])
a = np.array([p.area for p in me.polygons])

# ---------------------------------------------------------------- relevo de cada face na parede
# para cada lado (frente, fundos, oeste, leste), os planos de parede são os picos de área virada para fora
# (cada um com 4% ou mais da área do lado). Relevo de uma face: distância ao plano mais perto atrás dela;
# perto de zero é parede, um pouco à frente é moldura, longe (ou sem plano atrás) é vão
relevo = np.full(len(c), 9.0)
lados = [(1, -1), (1, 1), (0, -1), (0, 1)]    # (eixo, sentido)
for eixo, sinal in lados:
    sel = n[:, eixo] * sinal > .7
    h, e = np.histogram(c[sel, eixo] * sinal, bins=200, weights=a[sel])
    meio = (e[:-1] + e[1:]) / 2
    planos = [meio[i] for i in range(len(h)) if h[i] > .04 * a[sel].sum()
              and h[i] >= h[max(0, i - 1)] and h[i] >= h[min(len(h) - 1, i + 1)]]
    pos = c[sel, eixo] * sinal
    d = np.stack([pos - p_ for p_ in planos], 1)
    d[d < -.003] = 9.0
    relevo[sel] = d.min(1)
    print('lado', eixo, sinal, 'planos', np.round(planos, 3))

def ruido(p):
    return (math.sin(p[0] * 91.7 + p[2] * 13.1) * .5 + math.sin(p[2] * 173.0 + p[1] * 37.3) * .5)

COR = {k: np.array(hex2srgb(PAL[k])) for k in PAL}
COR['escuro'] = np.array(hex2srgb('#2E1C14'))
COR['telhado_n'] = np.array(hex2srgb('#7A563B'))
classe = []
for i in range(len(c)):
    nz = n[i, 2]
    if nz < -.5:
        k = 'madeira_sombra' if c[i, 2] > BEIRAL else 'pedra_escura'
    elif nz > .2 and c[i, 2] > BEIRAL:
        k = 'telhado'
    elif c[i, 2] < RODAPE:
        k = 'pedra'
    elif nz > .5:
        k = 'branco'          # peitoris e degraus
    elif .003 < relevo[i] < .035:
        k = 'branco'          # molduras, cantos e tábuas em X
    elif relevo[i] >= .035 and abs(n[i, 2]) < .5 and max(abs(n[i, 0]), abs(n[i, 1])) > .7:
        k = 'escuro'          # vãos
    else:
        k = 'galpao'
    classe.append(k)

if 'Col' not in me.color_attributes:
    me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
at = me.color_attributes['Col']
for i, p in enumerate(me.polygons):
    k = classe[i]
    base = {'telhado': COR['telhado'], 'galpao': COR['galpao_luz'], 'branco': COR['branco_luz'], 'pedra': COR['pedra'],
            'pedra_escura': COR['pedra_escura'], 'madeira_sombra': COR['madeira_sombra'], 'escuro': COR['escuro']}[k]
    t = 1 + .07 * ruido(c[i])
    if k == 'pedra':
        t = 1 + .12 * ruido(c[i] * 1.7)
    col = np.clip(base * t, 0, 1)
    for li in p.loop_indices:
        at.data[li].color = (col[0], col[1], col[2], 1)
me.materials.clear()
me.materials.append(material('pintado'))
for k in sorted(set(classe)):
    print('%-15s %5.1f%% da área' % (k, 100 * a[np.array(classe) == k].sum() / a.sum()))

# ---------------------------------------------------------------- escalar e posicionar
o.data.transform(Matrix.Translation((6.2, -3.04, 0)) @ Matrix.Scale(S, 4) @ Matrix.Translation((-LESTE, -FRENTE_M, 0)))
o.data.update()
v = np.array([p.co[:] for p in o.data.vertices])
print('mundo x', (39 + v[:, 0].min()).round(2), (39 + v[:, 0].max()).round(2),
      'mundo z', (6.6 - v[:, 1].max()).round(2), (6.6 - v[:, 1].min()).round(2), 'altura', v[:, 2].max().round(2))

if PREVIA:
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'casas_tripo'))
    from render import render
    for lado, yaw in (('frente', 20), ('verso', 200)):
        render(os.path.join(PREVIA, 'celeiro_tripo_n2_%s.png' % lado), (.7, -.5, 2.6), 20, yaw, 25, 13, (900, 650))

bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_apply=True, export_vertex_color='ACTIVE', export_animations=False)
print('exportado', SAIDA)
