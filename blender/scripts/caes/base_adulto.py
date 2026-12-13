"""Pastor alemão adulto do Tripo (sem cor): aplica a transformação, olha para -Y,
põe com 0,8 m de altura e reduz. uso: base_adulto.py -- entrada.glb saida.blend"""
import bpy, sys
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
o = [o for o in bpy.data.objects if o.type == 'MESH'][0]
for x in list(bpy.data.objects):
    if x != o: bpy.data.objects.remove(x)
o.parent = None
bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
S = 0.8 / o.dimensions.z
o.scale = (S, S, S); bpy.ops.object.transform_apply(scale=True)
m = o.modifiers.new('d', 'DECIMATE'); m.ratio = 0.6
bpy.ops.object.modifier_apply(modifier='d')
o.name = 'Cao'; o.data.name = 'Cao'
o.data.materials.clear()
print('escala', S, 'faces', len(o.data.polygons), o.dimensions[:])
bpy.ops.wm.save_as_mainfile(filepath=a[1])
