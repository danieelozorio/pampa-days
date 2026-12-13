"""Separa 1 vaca da folha do Tripo (4 vacas iguais, 2 por andar em diagonal),
alinha olhando para -Y, põe no chão e na escala. uso: base.py -- VACA.glb saida.blend"""
import bpy, bmesh, sys, math, numpy as np
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
ob.parent = None
bm = bmesh.new(); bm.from_mesh(ob.data)
fora = [v for v in bm.verts if not (v.co.z < .48 and v.co.x < 0)]
bmesh.ops.delete(bm, geom=fora, context='VERTS')
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
P = np.array([v.co[:] for v in bm.verts])
c = P[:, :2] - P[:, :2].mean(0); w, V = np.linalg.eigh(c.T @ c); eixo = V[:, -1]
topo = P[P[:, 2] > P[:, 2].max() - .03].mean(0)
if np.dot(topo[:2] - P[:, :2].mean(0), eixo) < 0: eixo = -eixo   # eixo aponta para a cabeça
ang = math.atan2(eixo[1], eixo[0])
R = Matrix.Rotation(-math.pi / 2 - ang, 4, 'Z')
bmesh.ops.transform(bm, matrix=R, verts=bm.verts)
P = np.array([v.co[:] for v in bm.verts])
cx, cy = (P[:, 0].min() + P[:, 0].max()) / 2, (P[:, 1].min() + P[:, 1].max()) / 2
ALT = float(a[2]) if len(a) > 2 else 1.2
s = ALT / (P[:, 2].max() - P[:, 2].min())
bmesh.ops.transform(bm, matrix=Matrix.Scale(s, 4) @ Matrix.Translation((-cx, -cy, -P[:, 2].min())), verts=bm.verts)
# ilhas
ilhas = []; vis = set()
for v in bm.verts:
    if v.index in vis: continue
    pilha = [v]; grupo = []
    vis.add(v.index)
    while pilha:
        x = pilha.pop(); grupo.append(x)
        for e in x.link_edges:
            o = e.other_vert(x)
            if o.index not in vis: vis.add(o.index); pilha.append(o)
    ilhas.append(grupo)
bm.verts.index_update()
print('ilhas', len(ilhas), sorted([len(i) for i in ilhas], reverse=True)[:12])
for g in sorted(ilhas, key=len, reverse=True)[:12]:
    Q = np.array([v.co[:] for v in g]); print(len(g), Q.min(0).round(2), Q.max(0).round(2))
bm.to_mesh(ob.data); bm.free()
ob.name = 'Vaca'; ob.data.name = 'Vaca'
for o in list(bpy.context.scene.objects):
    if o != ob: bpy.data.objects.remove(o)
P = np.array([v.co[:] for v in ob.data.vertices])
print('final', P.min(0).round(3), P.max(0).round(3), len(P))
bpy.ops.wm.save_as_mainfile(filepath=a[1])
