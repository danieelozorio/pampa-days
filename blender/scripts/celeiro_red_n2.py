"""Celeiro do nível 2 a partir do "red barn 3d model.glb" do Gabriel (Tripo, 2026-12-14): a mesma malha do
"celeiro novo 2" (dois celeiros de telhado em gambrel ligados por um meio), agora com a textura pintada do Tripo.

- Malha reduzida (decimate) para pesar menos no navegador.
- Textura recolorida com a prancha do jogo (prancha.py), guardando o desenho do Tripo (tábuas, telhas, pedras).
  O vermelho da parede e o laranja da telha são parecidos, então a textura é separada pela forma: o que está nas
  faces do telhado (viradas para cima, acima do beiral) usa as regras do telhado, o resto as da parede.
- Mesmas medidas do celeiro_tripo_n2.py: escala 11,1, do x 34,1 ao 45,2 do mundo, parede da frente no z 9,64,
  fundos no z 4,5; portão do celeiro da esquerda no x 36,65 (`fora_n2` em interiores.gd). Sem espelhar.

Uso: python3 celeiro_red_n2.py -- <red_barn_3d_model.glb> <saida.glb> [--previa <pasta>] [--faces 9000]
"""
import bpy, sys, os, math, numpy as np
from mathutils import Matrix
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import prancha
from prancha import lch

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''
FACES = int(args[args.index('--faces') + 1]) if '--faces' in args else 9000

S = 11.1
LESTE = 0.5
FRENTE_M = -0.209
BEIRAL = 0.22

# tons do Tripo (medidos na textura) -> prancha. A parede fica no galpão 1,5x mais claro (#964C30), como no
# celeiro_tripo_n2.py: a frente do celeiro fica na sombra (o sol vem do norte)
prancha.REGRAS['red_parede'] = [
    (lch(37, 38, 40), '#964C30', .5),     # parede vermelha -> galpão claro
    (lch(27, 37, 37), '#783D26', .5),     # parede na sombra
    (lch(40, 17, 80), '#96663D', .5),     # madeira (venezianas, meio do portão, bancos) -> madeira
    (lch(30, 13, 75), '#5B391A', .6),     # madeira escura -> madeira (sombra)
    (lch(80, 14, 81), '#B9B6AB', .6),     # arremate branco -> arremate (luz)
    (lch(66, 16, 73), '#B3A28F', .5),     # arremate na sombra -> arremate
    (lch(50, 17, 69), '#888773', .5),     # pedra do rodapé -> pedra
    (lch(33, 17, 113), None, 1),          # folhas: ficam como estão
]
prancha.REGRAS['red_telhado'] = [
    (lch(37, 38, 47), '#8D6547', .2),     # telha laranja -> telhado (luz), o das casas
    (lch(34, 27, 51), '#7A563B', .2),    # telha -> telhado
    (lch(27, 37, 38), '#6A4930', .3),     # telha na sombra -> telhado (sombra)
    (lch(50, 17, 69), '#8D6547', .2),    # telha clara
    (lch(80, 14, 81), '#B9B6AB', .6),     # cumeeira e cata-vento brancos -> arremate
    (lch(40, 17, 80), '#96663D', .5),     # madeira das lanternas
]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
o.name = o.data.name = 'celeiro_n2'
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = o.data
img = me.materials[0].node_tree.nodes['Image Texture'].image if 'Image Texture' in me.materials[0].node_tree.nodes \
    else [n for n in me.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE'][0].image
W, H = img.size

# ---------------------------------------------------------------- máscara do telhado na textura
uv = me.uv_layers.active.data
mascara = Image.new('L', (W, H), 0)
dr = ImageDraw.Draw(mascara)
for p in me.polygons:
    if p.normal.z > .2 and p.center.z > BEIRAL:
        dr.polygon([(uv[li].uv[0] * W, (1 - uv[li].uv[1]) * H) for li in p.loop_indices], fill=255)
telhado = np.asarray(mascara)[::-1].reshape(-1) > 127          # o bpy guarda as linhas de baixo para cima
print('telhado: %.0f%% da textura' % (100 * telhado.mean()))

px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
rgb = px[:, :3].astype(np.float64)
rgb[telhado] = prancha.recolorir(rgb[telhado], 'red_telhado')
rgb[~telhado] = prancha.recolorir(rgb[~telhado], 'red_parede')
px[:, :3] = rgb
img.pixels[:] = px.ravel()
img.update()

# ---------------------------------------------------------------- reduzir a malha
antes = sum(len(p.vertices) - 2 for p in me.polygons)
if antes > FACES:
    dec = o.modifiers.new('reduzir', 'DECIMATE')
    dec.ratio = FACES / antes
    bpy.ops.object.modifier_apply(modifier=dec.name)
print('triângulos', antes, '->', sum(len(p.vertices) - 2 for p in o.data.polygons))

# ---------------------------------------------------------------- escalar e posicionar
o.data.transform(Matrix.Translation((6.2, -3.04, 0)) @ Matrix.Scale(S, 4) @ Matrix.Translation((-LESTE, -FRENTE_M, 0)))
o.data.update()
v = np.array([p.co[:] for p in o.data.vertices])
print('mundo x', (39 + v[:, 0].min()).round(2), (39 + v[:, 0].max()).round(2),
      'mundo z', (6.6 - v[:, 1].max()).round(2), (6.6 - v[:, 1].min()).round(2), 'altura', v[:, 2].max().round(2))

mat = me.materials[0]
mat.name = 'celeiro_n2'
bs = [n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0]
bs.inputs['Roughness'].default_value = .9
bs.inputs['Metallic'].default_value = 0
img.name = 'celeiro_n2'

if PREVIA:
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'casas_tripo'))
    from render import render
    for lado, yaw in (('frente', 20), ('verso', 200)):
        render(os.path.join(PREVIA, 'celeiro_red_n2_%s.png' % lado), (.7, -.5, 2.6), 20, yaw, 25, 13, (900, 650))

bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_apply=True, export_image_format='JPEG', export_jpeg_quality=88,
                          export_vertex_color='NONE', export_animations=False)
print('exportado', SAIDA)
