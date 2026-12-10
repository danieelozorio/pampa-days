"""Umbu velho a partir do 'ancient tree' (Tripo): reduz, 6 m de altura, só cor 1K.
uso: python umbu.py -- <ancient.glb> <saida>"""
import bpy, bmesh, sys, os
import numpy as np
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
ENT, SAIDA = args[0], args[1]; os.makedirs(SAIDA, exist_ok=True)
ALT = 6.0; TRIS = 12000
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENT)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]; o.name = 'Umbu'
bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bm = bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
vs = np.array([v.co[:] for v in bm.verts]); mn, mx = vs.min(0), vs.max(0)
s = ALT / (mx[2] - mn[2])
# centro no tronco: média dos vértices baixos
base = vs[vs[:, 2] < mn[2] + 0.15 * (mx[2] - mn[2])][:, :2].mean(0)
for v in bm.verts:
    v.co = Vector(((v.co.x - base[0]) * s, (v.co.y - base[1]) * s, (v.co.z - mn[2]) * s))
bm.to_mesh(o.data); bm.free()
m = o.modifiers.new('d', 'DECIMATE'); m.ratio = TRIS / len(o.data.polygons)
bpy.ops.object.modifier_apply(modifier='d')
print('tris', len(o.data.polygons), 'dim', [round(x, 2) for x in o.dimensions])
mat = o.data.materials[0]; mat.name = 'umbu'; nt = mat.node_tree
bsdf = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'][0]
cor = [l.from_node for l in nt.links if l.to_node == bsdf and l.to_socket.name == 'Base Color'][0]
for l in list(nt.links):
    if l.to_node == bsdf and l.to_socket.name != 'Base Color': nt.links.remove(l)
bsdf.inputs['Roughness'].default_value = 0.9; bsdf.inputs['Metallic'].default_value = 0
img = cor.image; img.scale(1024, 1024)
img.filepath_raw = os.path.join(SAIDA, 'umbu_cor.png'); img.file_format = 'PNG'; img.save()
for i in list(bpy.data.images):
    if i != img: bpy.data.images.remove(i)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'umbu.blend'))

# ---- copa mais cheia: tufos arredondados nas pontas dos galhos, cores da prancha
import random, math
sys.path.insert(0, '/home/claude/blender'); import lib
rnd = random.Random(7)
P = np.array([v.co[:] for v in o.data.vertices])
alto = P[P[:, 2] > 3.2]
k = 11
c = alto[rnd.sample(range(len(alto)), k)]
for _ in range(25):
    d = np.linalg.norm(alto[:, None, :] - c[None], axis=2); l = d.argmin(1)
    c = np.array([alto[l == i].mean(0) if (l == i).any() else c[i] for i in range(k)])
bmc = bmesh.new()
cor_l = bmc.loops.layers.color.new('Col')
ESC, MED, CLA = lib.hex2srgb('#4F6C21'), lib.hex2srgb('#6E8A2C'), lib.hex2srgb('#96AF3E')
def mistura(a, b, t): return [a[i] + (b[i] - a[i]) * t for i in range(3)]
for i, cc in enumerate(c):
    r = rnd.uniform(0.85, 1.15) * (1.1 if cc[2] > 4.5 else 0.95)
    for j in range(4):   # cada tufo = 4 bolotas
        off = Vector((rnd.uniform(-.5, .5), rnd.uniform(-.5, .5), rnd.uniform(-.15, .35))) * r
        rr = r * rnd.uniform(.55, .78)
        res = bmesh.ops.create_icosphere(bmc, subdivisions=2, radius=rr)
        for v in res['verts']:
            n = v.co.normalized()
            v.co = v.co * (1 + 0.12 * math.sin(7 * n.x + i) * math.cos(5 * n.y + j))
            v.co.z *= 0.78
            v.co += Vector(cc) + off
        for f in {f for v in res['verts'] for f in v.link_faces}:
            f.smooth = True
            for lp in f.loops:
                t = max(0, min(1, (lp.vert.co.z - (cc[2] + off.z - rr * .6)) / (rr * 1.4)))
                col = mistura(ESC, MED, t * 1.6) if t < .6 else mistura(MED, CLA, (t - .6) / .4)
                lp[cor_l] = (*col, 1)
mc = bpy.data.meshes.new('UmbuCopa'); bmc.to_mesh(mc); bmc.free()
mc.color_attributes.active_color = mc.color_attributes['Col']; mc.color_attributes.render_color_index = 0
copa = bpy.data.objects.new('UmbuCopa', mc); bpy.context.scene.collection.objects.link(copa)
mc.materials.append(lib.material('copa_umbu'))
print('copa tris', sum(len(p.vertices) - 2 for p in mc.polygons))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'umbu.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'umbu.glb'), export_format='GLB', export_yup=True,
                          export_image_format='NONE', export_vertex_color='ACTIVE',  # textura vai à parte (natureza_umbu.png)
                          export_cameras=False, export_lights=False)
