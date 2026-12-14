"""Balde, foice e vara de pesca do Gabriel (modelos com textura, 120 mil triângulos cada) para a mão do Juca.
Reduz a malha (a UV fica), diminui a textura para 512 e põe na posição de pegar, como em ferramentas.py:
eixo do cabo no Z, a mão na origem, a ponta da ferramenta para +Z.
- Balde: pendurado pela pegada de madeira da alça, o balde desce ao longo do braço (+X).
- Foice (de cabo comprido): a mão no cabo, logo acima do manete do meio; a lâmina no fim do cabo (+Z).
- Vara de pesca: a mão no meio do cabo de madeira; a ponta da vara para +Z, a boia pendurada.
uso: python3 itens_gabriel.py -- <balde.glb> <foice.glb> <vara.glb> <pasta_saida>
sai balde.glb, foice.glb e vara.glb (vão para projeto/assets/modelos/ferramentas/)."""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index('--') + 1:]
BALDE, FOICE, VARA, SAIDA = args
os.makedirs(SAIDA, exist_ok=True)
TRIANGULOS = {'Balde': 2500, 'Foice': 6000, 'Vara': 6000}
TEXTURA = 512

def abrir(caminho, nome):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=caminho)
    o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
    for x in bpy.data.objects: x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = o.data.name = nome
    md = o.modifiers.new('red', 'DECIMATE'); md.ratio = TRIANGULOS[nome] / len(o.data.polygons)
    bpy.ops.object.modifier_apply(modifier='red')
    for p in o.data.polygons: p.use_smooth = True
    for im in bpy.data.images:
        if im.size[0] > TEXTURA:
            im.scale(TEXTURA, TEXTURA)
    for m in o.data.materials:
        b = m.node_tree.nodes.get('Principled BSDF')
        if b:   # sem brilho de plástico
            b.inputs['Roughness'].default_value = .7
            for l in list(m.node_tree.links):
                if l.to_socket in (b.inputs['Roughness'], b.inputs['Metallic']):
                    m.node_tree.links.remove(l)
            b.inputs['Metallic'].default_value = .3 if nome == 'Balde' else 0.
            # opaco: o alfa da textura do Tripo virava pontinhos transparentes no Godot
            for l in list(m.node_tree.links):
                if l.to_socket == b.inputs['Alpha']:
                    m.node_tree.links.remove(l)
            b.inputs['Alpha'].default_value = 1.0
    return o

def exportar(o):
    for x in bpy.data.objects: x.select_set(x == o)
    caminho = os.path.join(SAIDA, o.name.lower() + '.glb')
    bpy.ops.export_scene.gltf(filepath=caminho, export_format='GLB', export_yup=True, use_selection=True,
                              export_image_format='JPEG', export_jpeg_quality=85, export_cameras=False, export_lights=False)
    print('ok', o.name, len(o.data.polygons), 'triângulos', os.path.getsize(caminho) // 1024, 'KB')

def pontos(o):
    return np.array([v.co[:] for v in o.data.vertices])

# ---------------------------------------------------------------- balde
o = abrir(BALDE, 'Balde')
co = pontos(o)
z0, z1 = co[:, 2].min(), co[:, 2].max()
esc = .36 / (z1 - z0)                       # 36 cm do fundo à pegada
o.data.transform(Matrix.Scale(esc, 4))
co = pontos(o)
# a pegada de madeira: o que está no alto da alça
topo = co[co[:, 2] > co[:, 2].max() - .02]
pega = Vector((topo[:, 0].mean(), topo[:, 1].mean(), co[:, 2].max() - .012))
o.data.transform(Matrix.Translation(-pega))
# boca para -X: o balde pende ao longo do braço (+X), a pegada (eixo X do modelo) vira o eixo Z do cabo
o.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'Y'))
exportar(o)

# ---------------------------------------------------------------- foice
o = abrir(FOICE, 'Foice')
co = pontos(o)
# no arquivo: cabo ao longo do Y (lâmina no -Y), deitada no plano XY
y0, y1 = co[:, 1].min(), co[:, 1].max()
esc = 1.0 / (y1 - y0)                       # 1 m de ponta a ponta (a Juca é baixinho)
o.data.transform(Matrix.Scale(esc, 4))
co = pontos(o)
# manete do meio: a fatia em Y mais larga em X, longe das pontas
ys = np.linspace(co[:, 1].min() + .25, co[:, 1].max() - .25, 60)
larg = [np.ptp(co[np.abs(co[:, 1] - y) < .01][:, 0]) if (np.abs(co[:, 1] - y) < .01).any() else 0 for y in ys]
ym = ys[int(np.argmax(larg))]
cabo = co[np.abs(co[:, 1] - (ym + .05)) < .01]   # o cabo logo acima do manete (para o lado oposto à lâmina)
pega = Vector((np.median(cabo[:, 0]), ym + .05, np.median(cabo[:, 2])))
o.data.transform(Matrix.Translation(-pega))
# cabo no Z, lâmina (no -Y) para +Z
o.data.transform(Matrix.Rotation(math.pi / 2, 4, 'X'))   # Y -> Z, então -Y (lâmina) vai para -Z
o.data.transform(Matrix.Rotation(math.pi, 4, 'X'))       # vira: lâmina para +Z
exportar(o)

# ---------------------------------------------------------------- vara de pesca
o = abrir(VARA, 'Vara')
co = pontos(o)
# no arquivo: deitada no plano XZ, cabo embaixo à esquerda (-X, -Z), ponta em cima à direita
d = co[:, 0] + co[:, 2]
cabo = co[d < d.min() + .35 * (d.max() - d.min()) * .5]          # o pé da vara: o cabo de madeira
base = cabo[np.argmin(cabo[:, 0] + cabo[:, 2])]
eixo = Vector(cabo.mean(0) - base).normalized()                 # direção do cabo
pega = Vector(cabo.mean(0))
esc = 1.1 / np.ptp(d / math.sqrt(2))                             # 1,1 m de ponta a ponta na diagonal
o.data.transform(Matrix.Translation(-pega))
o.data.transform(eixo.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4())
o.data.transform(Matrix.Scale(esc, 4))
exportar(o)
