import bpy, bmesh, sys, math, numpy as np
from mathutils import Matrix
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
ob = bpy.data.objects['Ovelha']
bm = bmesh.new(); bm.from_mesh(ob.data)
P = np.array([v.co[:] for v in bm.verts])
L = P[P[:, 2] < .1]; m = L.mean(0)
fr = L[L[:, 1] < m[1]][:, :2].mean(0); tr = L[L[:, 1] >= m[1]][:, :2].mean(0)
d = fr - tr; ang = math.atan2(d[1], d[0])
bmesh.ops.transform(bm, matrix=Matrix.Rotation(-math.pi / 2 - ang, 4, 'Z'), verts=bm.verts)
P = np.array([v.co[:] for v in bm.verts])
L = P[P[:, 2] < .1]
cx, cy = L[:, 0].mean(), L[:, 1].mean()
s = float(a[2]) / (P[:, 2].max() - P[:, 2].min())
bmesh.ops.transform(bm, matrix=Matrix.Scale(s, 4) @ Matrix.Translation((-cx, -cy, -P[:, 2].min())), verts=bm.verts)
bm.to_mesh(ob.data); bm.free()
P = np.array([v.co[:] for v in ob.data.vertices]); print('rot', round(math.degrees(-math.pi/2-ang),1), 'bbox', P.min(0).round(3), P.max(0).round(3))
bpy.ops.wm.save_as_mainfile(filepath=a[1])
