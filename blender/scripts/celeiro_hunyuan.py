"""Celeiro (níveis 1 e 2) a partir dos modelos Hunyuan3D que o Gabriel mandou (celeiro_1.glb, celeiro_2.glb).

Uso: python3 celeiro_hunyuan.py -- <1|2> <celeiro_N.glb> <pasta_saida> [--previa <pasta>]

Nível 2 (dois celeiros ligados por um meio com passagem): sai só celeiro_n2.glb, escala 5,6 (portões de ~2,2 m;
com 4,2 ficava baixo e com 7 não cabia entre a casinha do Pingo e o estábulo), ponta leste no x 45,2 (como o
antigo), oeste no x 34,2, frente no z 9,64 e fundos no z 5,2. O portão do celeiro da esquerda fica no x 36,8.

Nível 1:
Sai em <pasta_saida>:
- celeiro_ok.glb: o celeiro consertado, como no modelo (sem espelhar), com as cores puxadas para a prancha
  do jogo (prancha.py: parede do galpão, arremate, telhado das casas, pedra e madeira);
- celeiro.glb: o mesmo celeiro largado, com a pintura desbotada e mais escura (o modelo já tem
  janela quebrada e veneziana solta).
Medidas: escala 4,2 (a mesma das casas: portão com ~2,8 m), portão no x 0 do nó Construcoes/Celeiro
(mundo 39), parede da frente no y local -3,04 (mundo z 9,64) e fundos no z 3,8, como o celeiro antigo;
o anexo fica a leste (até o x 43) e o estrado dos latões a oeste (até o x 34,8).
Frente do modelo (portão) é o -Y do Blender, que vira +Z (sul, para a mangueira) no Godot.
"""
import bpy, sys, os, numpy as np
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prancha import recolorir, desbotar

args = sys.argv[sys.argv.index('--') + 1:]
NIVEL, ENTRADA, SAIDA = int(args[0]), args[1], args[2]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''

# S: metros por unidade; CHAO: pé das paredes de pedra; PORTAO_X: x do modelo que vai no x 0 do nó (mundo 39);
# FRENTE_M: parede da frente no y do modelo; FRENTE: ela no y local do Blender (mundo z = 6,6 - y)
S, CHAO, PORTAO_X, FRENTE_M = {1: (4.2, -0.79, 0.0, -0.71), 2: (5.6, -0.505, -0.127, -0.32)}[NIVEL]
FRENTE = -3.04
ALVO_TRIS = int(os.environ.get("ALVO_TRIS", 40000))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
o.name = o.data.name = 'celeiro'
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

n0 = len(o.data.polygons)
dm = o.modifiers.new('red', 'DECIMATE'); dm.ratio = min(1.0, ALVO_TRIS / n0)
bpy.ops.object.modifier_apply(modifier='red')
o.data.transform(Matrix.Translation((0, FRENTE, 0)) @ Matrix.Scale(S, 4)
                 @ Matrix.Translation((-PORTAO_X, -FRENTE_M, -CHAO)))
o.data.update()
v = np.array([p.co[:] for p in o.data.vertices])
print('triângulos', n0, '->', len(o.data.polygons))
print('mundo x', (39 + v[:, 0].min()).round(2), (39 + v[:, 0].max()).round(2),
      'mundo z', (6.6 - v[:, 1].max()).round(2), (6.6 - v[:, 1].min()).round(2), 'altura', v[:, 2].max().round(2))

def exportar(nome):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome), use_selection=True, export_format='GLB',
                              export_yup=True, export_image_format='JPEG', export_jpeg_quality=85, export_apply=True)
    print('exportado', nome)

def previa(nome):
    if not PREVIA:
        return
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'casas_tripo'))
    from render import render
    for lado, yaw in (('frente', 20), ('verso', 200)):
        render(os.path.join(PREVIA, '%s_%s.png' % (nome, lado)), (0, -.3, 2.6), 20, yaw, 25, 11, (900, 650))

img = [i for i in bpy.data.images if i.size[0] > 0][0]
px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
px[:, :3] = recolorir(px[:, :3], 'celeiro')
img.pixels[:] = px.ravel(); img.update()
if NIVEL == 2:
    exportar('celeiro_n2.glb')
    previa('celeiro_n2')
    sys.exit(0)
exportar('celeiro_ok.glb')
previa('celeiro_ok')

# largado: pintura desbotada (menos cor) e mais escura, puxada para o marrom de poeira
px[:, :3] = desbotar(px[:, :3])
img.pixels[:] = px.ravel(); img.update()
exportar('celeiro.glb')
previa('celeiro')
