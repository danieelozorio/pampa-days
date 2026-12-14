"""Cuia de chimarrão do Juca: pinta a malha branca (white_mesh do Gabriel, sem cor) com as
cores da foto de referência puxadas para a prancha, reduz e exporta para a mão do Juca.
Partes, separadas pela altura e pela distância ao eixo: pé de madeira entalhada, cabaça
(caramelo com manchas escuras, lustrosa), borda de prata, erva em monte e bomba de prata.
uso: python3 cuia.py -- <white_mesh.glb> <pasta_saida>
sai cuia.glb (vai para projeto/assets/modelos/ferramentas/) e cuia.blend."""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, noise
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import lib

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
os.makedirs(SAIDA, exist_ok=True)
ALTURA = 0.26        # da base do pé à ponta da bomba, em metros: um pouco maior que a de verdade, para ler na tela

lib.limpar()
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = o
for x in bpy.data.objects: x.select_set(x == o)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = o.data
co = np.array([v.co[:] for v in me.vertices])

# eixo da cuia: o centro das fatias da cabaça (bem vertical no arquivo)
z0, z1 = co[:, 2].min(), co[:, 2].max()
cab = co[(co[:, 2] > z0 + .3 * (z1 - z0)) & (co[:, 2] < z0 + .45 * (z1 - z0))]
eixo = (cab[:, :2].min(0) + cab[:, :2].max(0)) / 2
# bomba: reta pelos centros das fatias finas lá em cima
alto = co[co[:, 2] > z0 + .73 * (z1 - z0)]
zs = np.linspace(z0 + .74 * (z1 - z0), z1 - .03 * (z1 - z0), 10)
cent = np.array([alto[np.abs(alto[:, 2] - z) < .02][:, :2].mean(0) for z in zs])
ax = np.polyfit(zs, cent[:, 0], 1); ay = np.polyfit(zs, cent[:, 1], 1)
def dist_bomba(p):
    return math.hypot(p[0] - (ax[0] * p[2] + ax[1]), p[1] - (ay[0] * p[2] + ay[1]))

H = z1 - z0
def parte(c):
    """0 pé, 1 cabaça, 2 borda, 3 erva, 4 bomba (proporções medidas no white_mesh)."""
    h = (c.z - z0) / H                 # 0 na base, 1 na ponta da bomba
    r = math.hypot(c.x - eixo[0], c.y - eixo[1])
    if h > .60 and (dist_bomba(c) < .045 * H or h > .97):
        return 4
    if h < .095:
        return 0
    if h < .545:
        return 1
    if h < .615 and r > .155 * H:
        return 2
    if h < .58:
        return 1
    return 3

PARTES = [  # nome, material (aspereza, metal), cor base, cor das manchas
    ('Pe', 'cuia_madeira', .7, 0., '#5B391A', '#3F2711'),
    ('Cabaca', 'cuia_cabaca', .28, 0., '#A36A30', '#4F3018'),
    ('Borda', 'cuia_prata', .3, .55, '#C9CBCC', '#A9ABAD'),
    ('Erva', 'cuia_erva', .95, 0., '#8A8A48', '#6B6E35'),
    ('Bomba', 'cuia_prata', .3, .55, '#D2D4D5', '#A9ABAD'),
]
for nome, mat, rough, metal, _, _ in PARTES:
    m = lib.material(mat, rough, metal)
    if m.name not in me.materials: me.materials.append(m)
idx_mat = {m.name: i for i, m in enumerate(me.materials)}
for p in me.polygons:
    p.material_index = idx_mat[PARTES[parte(p.center)][1]]
partes_f = [parte(p.center) for p in me.polygons]

# separa cada parte numa malha, reduz cada uma (a emenda entre elas fica limpa) e junta
objs = []
for k, (nome, *_r) in enumerate(PARTES):
    bm = bmesh.new(); bm.from_mesh(me)
    fora = [f for f, pk in zip(bm.faces, partes_f) if pk != k]
    bmesh.ops.delete(bm, geom=fora, context='FACES')
    nm = bpy.data.meshes.new(nome); bm.to_mesh(nm); bm.free()
    for mt in me.materials: nm.materials.append(mt)
    ob = bpy.data.objects.new(nome, nm); bpy.context.collection.objects.link(ob)
    n = len(nm.polygons)
    # triângulos por parte (uns 2.200 no total: a cuia é pequena na tela e vai para o navegador)
    alvo = {0: 500, 1: 900, 2: 300, 3: 380, 4: 160}[k]
    if n > alvo:
        md = ob.modifiers.new('red', 'DECIMATE'); md.ratio = alvo / n
        bpy.context.view_layer.objects.active = ob
        for x in bpy.data.objects: x.select_set(x == ob)
        bpy.ops.object.modifier_apply(modifier='red')
    objs.append(ob)
bpy.data.objects.remove(o)

# cor de vértice: tom da parte com manchas (ruído 3D) e, na cabaça, mais escura embaixo
for k, ob in enumerate(objs):
    _, _, _, _, base, mancha = PARTES[k]
    cb, cm = np.array(lib.hex2srgb(base)), np.array(lib.hex2srgb(mancha))
    m = ob.data
    at = m.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
    for poly in m.polygons:
        for li in poly.loop_indices:
            v = m.vertices[m.loops[li].vertex_index].co
            q = (v - Vector((eixo[0], eixo[1], z0))) / H
            if k == 1:
                t = .5 + .5 * noise.noise(q * 4.0 + Vector((3.1, 1.7, .4))) + .15 * noise.noise(q * 14.0)
                t = min(.85, max(0., (t - .42) * 2.4))
                t = max(t, .55 * max(0., 1 - ((v.z - z0) / H - .095) / .15))   # fundo mais escuro
                t = max(t, .35 * max(0., ((v.z - z0) / H - .45) / .1))         # sombra da borda
            elif k == 0:
                t = .5 + .5 * noise.noise(q * 22.0)            # entalhe
            elif k == 3:
                t = .5 + .5 * noise.noise(q * 30.0)            # erva moída
            else:
                t = .3 * (.5 + .5 * noise.noise(q * 8.0))
            c = cb * (1 - t) + cm * t
            at.data[li].color = (*c, 1)

for x in bpy.data.objects: x.select_set(x in objs)
bpy.context.view_layer.objects.active = objs[1]
bpy.ops.object.join()
j = bpy.context.active_object
j.name = j.data.name = 'Cuia'
# medidas: base no zero, eixo da cuia no centro, ALTURA de ponta a ponta;
# depois a origem vai para o meio da cabaça, onde a mão segura
esc = ALTURA / H
j.data.transform(Matrix.Translation((-eixo[0], -eixo[1], -z0)))
j.data.transform(Matrix.Scale(esc, 4))
j.data.transform(Matrix.Translation((0, 0, -.30 * ALTURA)))
for p in j.data.polygons: p.use_smooth = True
print('ok triângulos', sum(len(p.vertices) - 2 for p in j.data.polygons), 'materiais', [m.name for m in j.data.materials])
lib.exportar(os.path.join(SAIDA, 'cuia.glb'), os.path.join(SAIDA, 'cuia.blend'), [j])
