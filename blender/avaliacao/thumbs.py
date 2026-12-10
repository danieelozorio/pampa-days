import bpy, sys, os, math
sys.path.insert(0, '/home/claude/blender'); import lib
from mathutils import Vector
base, saida = sys.argv[-3], sys.argv[-2]; nomes = sys.argv[-1].split(',')
for n in nomes:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(base, n + '.gltf'))
    ms = [o for o in bpy.data.objects if o.type == 'MESH']
    vs = [o.matrix_world @ Vector(c) for o in ms for c in o.bound_box]
    mn = Vector([min(v[i] for v in vs) for i in range(3)]); mx = Vector([max(v[i] for v in vs) for i in range(3)])
    for o in bpy.data.objects:
        if o.parent is None: o.location.z -= mn.z
    mx.z -= mn.z; mn.z = 0
    d = (mx - mn).length
    bpy.context.scene.cycles.samples = 16
    lib.render_previa(os.path.join(saida, n + '.png'), alvo=tuple((mn + mx) / 2), dist=d * 2.2 + 0.05, yaw=-25, pitch=35, tam=(240, 240))
    print('DIM', n, [round(x, 3) for x in (mx - mn)])
