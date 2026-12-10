import bpy,sys
sys.path.insert(0,'/home/claude/blender')
import lib
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[-3])
cx,cz=int(sys.argv[-2]),int(sys.argv[-1])
o=[x for x in bpy.data.objects if x.type=='MESH'][0]
bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
import bmesh
bm=bmesh.new(); bm.from_mesh(o.data)
fora=[f for f in bm.faces if not (int((f.calc_center_median().x+0.5)//0.334)==cx and int(f.calc_center_median().z//0.334)==cz)]
bmesh.ops.delete(bm,geom=fora,context='FACES')
bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5)
vs=[v.co for v in bm.verts]
mn=Vector([min(v[i] for v in vs) for i in range(3)]); mx=Vector([max(v[i] for v in vs) for i in range(3)])
c=(mn+mx)/2
for v in bm.verts: v.co-=Vector((c.x,c.y,mn.z))
print('tam',mx-mn, len(bm.faces))
bm.to_mesh(o.data); bm.free()
d=max(mx-mn)
for nome,yaw,p in (('lado',90,5),('frente',0,5),('cima',-18,50)):
    lib.render_previa(f'/home/claude/cavalo/u_{nome}.png',alvo=(0,0,(mx-mn).z/2),dist=d*3.2,yaw=yaw,pitch=p,tam=(450,450))
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/cavalo/um.blend')
