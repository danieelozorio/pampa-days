"""Gira o modelo (saída do otimizar_ia.py) para olhar para -Y e recentra pelos pés.
uso: girar.py -- entrada.blend saida.blend graus nome"""
import bpy, sys, math, numpy as np
from mathutils import Matrix
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
ob.data.transform(Matrix.Rotation(math.radians(float(a[2])), 4, 'Z'))
P = np.array([v.co[:] for v in ob.data.vertices])
pe = P[P[:, 2] < P[:, 2].min() + .03]
ob.data.transform(Matrix.Translation((-pe[:, 0].mean(), -(P[:, 1].min() + P[:, 1].max()) / 2, -P[:, 2].min())))
ob.name = a[3]; ob.data.name = a[3]
P = np.array([v.co[:] for v in ob.data.vertices]); print('bbox', P.min(0).round(3), P.max(0).round(3))
bpy.ops.wm.save_as_mainfile(filepath=a[1])
