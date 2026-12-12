import bpy, sys, math
argv=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=argv[0])
ob=[o for o in bpy.context.scene.objects if o.type=='MESH'][0]
bpy.context.view_layer.objects.active=ob
m=ob.modifiers.new("d","DECIMATE"); m.ratio=0.004
bpy.ops.object.modifier_apply(modifier="d")
print("TRIS",sum(len(p.vertices)-2 for p in ob.data.polygons))
bpy.ops.wm.save_as_mainfile(filepath="/tmp/borb/dec.blend")
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=16; sc.render.resolution_x=900; sc.render.resolution_y=300
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[1].default_value=1.5
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
for i,(loc,rot) in enumerate([((0,-2.5,0.45),(90,0,0)),((0,0,3),(0,0,0)),((2.5,0,0.45),(90,0,90))]):
  cam.location=loc; cam.rotation_euler=[math.radians(a) for a in rot]
  sc.render.resolution_x=300; sc.render.filepath=f"/tmp/borb/v{i}.png"; bpy.ops.render.render(write_still=True)
