"""Endireita o pescoço da ovelha: a cabeça veio do Tripo virada uns 66° para a
esquerda dela. Gira a cabeça (com transição suave na lã do pescoço) para olhar
para a frente (-Y). Roda antes do pintar.py (que já usa a cabeça reta).
uso: endireitar.py -- base.blend base_reta.blend"""
import bpy, sys, math, numpy as np
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
ob = bpy.data.objects['Ovelha']
HC = np.array([.22, -.26, .74])
PIVO = np.array([.02, -.14, .66])
ANG = -66.0
def ss(e0, e1, x): t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
P = np.array([v.co[:] for v in ob.data.vertices])
d = np.linalg.norm((P - HC) * [1, 1, 1.2], axis=1)
w = (1 - ss(.38, .55, d)) * ss(.42, .58, P[:, 2])
for v, k in zip(ob.data.vertices, w):
    if k <= 0: continue
    R = Matrix.Rotation(math.radians(ANG * k), 3, 'Z')
    v.co = Vector(PIVO) + R @ (v.co - Vector(PIVO))
ob.data.update()
# a faixa de transição torce os cachos da lã: suaviza um pouco só ali
import bmesh
bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
faixa = [bm.verts[i] for i in np.where((w > .03) & (w < .97))[0]]
for _ in range(4):
    bmesh.ops.smooth_vert(bm, verts=faixa, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm.to_mesh(ob.data); bm.free()
R = Matrix.Rotation(math.radians(ANG), 3, 'Z')
print('centro novo da cabeça', tuple(round(x, 3) for x in Vector(PIVO) + R @ Vector(HC - PIVO)))
bpy.ops.wm.save_as_mainfile(filepath=a[1])
