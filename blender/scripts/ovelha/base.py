"""Ovelha do Tripo: solda, reduz, alinha (olhando para -Y), chão e escala.
uso: base.py -- ovelha.glb saida.blend [altura]"""
import bpy, bmesh, sys, math, numpy as np
from mathutils import Matrix
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
ob.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bm = bmesh.new(); bm.from_mesh(ob.data)
n0 = len(bm.verts)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
print('solda', n0, '->', len(bm.verts), 'tris', len(bm.faces))
bm.to_mesh(ob.data); bm.free()
mod = ob.modifiers.new('red', 'DECIMATE'); mod.ratio = 9000 / max(1, len(ob.data.polygons))
bpy.ops.object.modifier_apply(modifier='red')
print('reduzida', len(ob.data.polygons))
for o in list(bpy.context.scene.objects):
    if o != ob: bpy.data.objects.remove(o)
P = np.array([v.co[:] for v in ob.data.vertices])
print('bbox', P.min(0).round(3), P.max(0).round(3))
ob.name = 'Ovelha'; ob.data.name = 'Ovelha'
bpy.ops.wm.save_as_mainfile(filepath=a[1])
