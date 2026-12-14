"""Tesoura de tosquia do Juca: pinta a malha branca (white_mesh do Gabriel, sem cor) com as cores
da imagem de referência puxadas para a prancha, reduz e exporta para a mão do Juca.
Partes: lâminas e mola de aço com ferrugem, cabos de madeira (onde a peça é grossa) com rebites.
uso: python3 tesoura.py -- <white_mesh.glb> <pasta_saida>
sai tesoura.glb (vai para projeto/assets/modelos/ferramentas/) e tesoura.blend."""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, noise, kdtree
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import lib

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
os.makedirs(SAIDA, exist_ok=True)
COMPRIMENTO = 0.34   # da ponta das lâminas à mola, em metros (um pouco maior que a de verdade, para ler na tela)

lib.limpar()
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = o
for x in bpy.data.objects: x.select_set(x == o)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = o.data
co = np.array([v.co[:] for v in me.vertices])
# no arquivo: comprimento no X (pontas no -X, mola no +X), as duas lâminas lado a lado no Y, espessura no Z
x0, x1 = co[:, 0].min(), co[:, 0].max()
L = x1 - x0

# espessura da peça em volta de cada ponto (no plano XY): madeira é grossa, aço é chapa
kd = kdtree.KDTree(len(co))
for i, c in enumerate(co): kd.insert(Vector((c[0], c[1], 0)), i)
kd.balance()
def espessura(p):
    zs = [co[i][2] for (_, i, _) in kd.find_range(Vector((p.x, p.y, 0)), .012 * L)]
    return (max(zs) - min(zs)) if zs else 0

def parte(c):
    """0 aço (lâminas e mola), 1 madeira dos cabos."""
    h = (c.x - x0) / L
    if .43 < h < .79 and espessura(c) > .07 * L:
        return 1
    return 0

PARTES = [  # nome, material (aspereza, metal), cor base, cor das manchas
    ('Aco', 'tesoura_aco', .45, .5, '#8A8C8E', '#8A5230'),
    ('Cabo', 'tesoura_madeira', .75, 0., '#86593A', '#5B391A'),
]
partes_f = [parte(p.center) for p in me.polygons]
objs = []
for k, (nome, mat, rough, metal, _, _) in enumerate(PARTES):
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f, pk in zip(bm.faces, partes_f) if pk != k], context='FACES')
    nm = bpy.data.meshes.new(nome); bm.to_mesh(nm); bm.free()
    nm.materials.append(lib.material(mat, rough, metal))
    ob = bpy.data.objects.new(nome, nm); bpy.context.collection.objects.link(ob)
    # triângulos por parte (uns 1.800 no total)
    alvo = {0: 1000, 1: 800}[k]
    n = len(nm.polygons)
    if n > alvo:
        md = ob.modifiers.new('red', 'DECIMATE'); md.ratio = alvo / n
        bpy.context.view_layer.objects.active = ob
        for x in bpy.data.objects: x.select_set(x == ob)
        bpy.ops.object.modifier_apply(modifier='red')
    objs.append(ob)
bpy.data.objects.remove(o)

# rebites: dois por cabo, nos centros das metades de cada cabo (cor de aço escuro)
mad = co[[(.45 < (c[0] - x0) / L < .77) for c in co]]
rebites = []
for lado in (mad[:, 1] < np.median(mad[:, 1]), mad[:, 1] >= np.median(mad[:, 1])):
    m = mad[lado]
    for t in (.3, .75):
        xr = m[:, 0].min() + t * (m[:, 0].max() - m[:, 0].min())
        perto = m[np.abs(m[:, 0] - xr) < .01 * L]
        rebites.append(Vector((xr, perto[:, 1].mean(), 0)))

for k, ob in enumerate(objs):
    _, _, _, _, base, mancha = PARTES[k]
    cb, cm = np.array(lib.hex2srgb(base)), np.array(lib.hex2srgb(mancha))
    escuro = np.array(lib.hex2srgb('#4A4B4D'))
    m = ob.data
    at = m.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
    for poly in m.polygons:
        for li in poly.loop_indices:
            v = m.vertices[m.loops[li].vertex_index].co
            q = (v - Vector((x0, 0, 0))) / L
            if k == 0:
                # ferrugem em manchas, mais nas lâminas; fio mais claro fica limpo
                t = .5 + .5 * noise.noise(q * 9.0 + Vector((1.3, 2.1, .7))) + .2 * noise.noise(q * 30.0)
                t = min(.75, max(0., (t - .45) * 2.2))
                c = cb * (1 - t) + cm * t
            else:
                # veio da madeira: ruído esticado ao longo do cabo
                t = .5 + .5 * noise.noise(Vector((q.x * 3.0, q.y * 40.0, q.z * 40.0)))
                c = cb * (1 - .6 * t) + cm * .6 * t
                if any((Vector((v.x, v.y, 0)) - r).length < .012 * L for r in rebites) and abs(v.z) > .03 * L:
                    c = escuro
            at.data[li].color = (*c, 1)

for x in bpy.data.objects: x.select_set(x in objs)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.object.join()
j = bpy.context.active_object
j.name = j.data.name = 'Tesoura'
# medidas: COMPRIMENTO de ponta a ponta; a mão segura no meio dos cabos (origem).
# Para a mão do Juca (como as ferramentas.py): o eixo do cabo é o Z, com as pontas para +Z.
esc = COMPRIMENTO / L
meio = mad[:, 0].min() + .5 * (mad[:, 0].max() - mad[:, 0].min())
j.data.transform(Matrix.Translation((-meio, -np.median(mad[:, 1]), 0)))
j.data.transform(Matrix.Scale(esc, 4))
j.data.transform(Matrix.Rotation(math.pi / 2, 4, 'Y'))   # -X (pontas) vira +Z
for p in j.data.polygons: p.use_smooth = True
print('ok triângulos', sum(len(p.vertices) - 2 for p in j.data.polygons), 'materiais', [m.name for m in j.data.materials])
lib.exportar(os.path.join(SAIDA, 'tesoura.glb'), os.path.join(SAIDA, 'tesoura.blend'), [j])
