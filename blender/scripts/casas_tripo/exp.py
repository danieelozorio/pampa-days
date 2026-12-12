import bpy
bpy.ops.wm.open_mainfile(filepath='/tmp/casas/p2.blend')
for o in bpy.data.objects: print(o.name, o.type, tuple(round(v,2) for v in o.location), [m.name for m in o.data.materials] if o.type=='MESH' else '')
for im in bpy.data.images: print('img', im.name, im.size[:])
import bmesh
for n in ('casa_n1','casa_n2','casa_n3'):
    o = bpy.data.objects[n]; bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if f.material_index == 0])
    bm.to_mesh(o.data); bm.free()
for n in ('casa_n1','casa_n2','casa_n3'):
    bpy.ops.object.select_all(action='DESELECT')
    o = bpy.data.objects[n]; o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=f'/tmp/casas/glb/{n}.glb', use_selection=True, export_format='GLB',
        export_yup=True, export_image_format='JPEG', export_jpeg_quality=85, export_apply=True)
