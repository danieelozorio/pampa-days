"""Ferramentas da KayKit RPG Tools Bits (CC0) para a mão do Juca: escala e
cor ajustadas, cabo na origem (encaixe handslot da KayKit).
uso: python ferramentas.py -- <pasta gltf> <saida>"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
args = sys.argv[sys.argv.index('--') + 1:]
T, SAIDA = args[0], args[1]; os.makedirs(SAIDA, exist_ok=True)
FERR = [('shovel', 'Pa', .5), ('axe', 'Machado', .62), ('hammer', 'Martelo', .62),
        ('saw', 'Serrote', .45), ('pickaxe', 'Picareta', .58), ('bucket_metal', 'Balde', .34)]
bpy.ops.wm.read_factory_settings(use_empty=True)
objs = []
for arq, nome, esc in FERR:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(T, arq + '.gltf'))
    novos = [x for x in bpy.data.objects if x not in antes and x.type == 'MESH']
    o = novos[0]
    if len(novos) > 1:   # o balde vem com a alça separada: junta numa peça
        for x in bpy.data.objects: x.select_set(x in novos)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.join()
    o.name = nome; o.data.name = nome
    o.rotation_mode = 'QUATERNION'
    bpy.context.view_layer.objects.active = o
    for x in bpy.data.objects: x.select_set(x == o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # no Blender o eixo do cabo (Y do glTF) é Z
    # encaixe no punho (handslot.r do Juca): eixo Y do glTF (Z aqui) = polegar,
    # X = ao longo do braço, para os dedos (para baixo com o braço caído)
    if nome == 'Pa':        # lâmina para baixo/frente, cabo em T para cima
        o.data.transform(Matrix.Rotation(math.pi, 4, 'X'))
    if nome == 'Balde':     # segura pela alça e o balde pende ao longo do braço
        o.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'Y'))
        xmin = min(v.co.x for v in o.data.vertices)
        for v in o.data.vertices: v.co.x -= xmin + 0.02
    for v in o.data.vertices: v.co *= esc
    objs.append(o)
# cor: metal azulado da KayKit vira o metal neutro da prancha
mat = objs[0].data.materials[0]
img = [n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE'][0]
w, h = img.size
px = np.array(img.pixels[:]).reshape(h, w, 4)
rgb = px[..., :3]
mx = rgb.max(-1); mn = rgb.min(-1); sat = (mx - mn) / np.maximum(mx, 1e-4)
azul = (rgb[..., 2] > rgb[..., 0] + 0.03) & (sat < 0.45)
cinza = rgb.mean(-1, keepdims=True)
novo = rgb.copy()
novo[azul] = (cinza[azul] * np.array([1.0, 0.99, 0.96]) * 0.95)
px[..., :3] = novo
img.pixels[:] = px.ravel()
img.filepath_raw = os.path.join(SAIDA, 'ferramentas_cor.png'); img.file_format = 'PNG'; img.save()
for o in objs:
    for i, m in enumerate(o.data.materials): o.data.materials[i] = mat
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'ferramentas.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'ferramentas.glb'), export_format='GLB', export_yup=True,
                          export_image_format='AUTO', export_cameras=False, export_lights=False)
print('ok', [(o.name, len(o.data.polygons)) for o in objs])
