import bpy, numpy as np, math
from mathutils import Vector, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="/mnt/project-files/borboleta de prato 3d modelo.glb")
ob=[o for o in bpy.context.scene.objects if o.type=='MESH'][0]; me=ob.data
me.transform(ob.matrix_world); ob.matrix_world=Matrix.Identity(4)
e=np.load("/tmp/borb/eixo.npy"); c=e[:3]; d=e[3:]
a0=np.cross(d,[0,0,1]); a0/=np.linalg.norm(a0); b0=np.cross(d,a0)
ab=math.radians(-92.5); up=math.cos(ab)*a0+math.sin(ab)*b0
if up[2]<0: up=-up
R=np.array([d,np.cross(up,d),up])
co=np.empty(len(me.vertices)*3); me.vertices.foreach_get("co",co)
L=(co.reshape(-1,3)-c)@R.T; dist=np.hypot(L[:,1],L[:,2]); ang=np.arctan2(L[:,1],L[:,2])
ap=math.radians(19.64); an=math.radians(-31.41)
N=L.copy()
pos=ang>=0
for side,a0,rot in [(pos,ap,math.pi/2-ap),(~pos,an,-(math.pi/2+an))]:
  y=L[side,1]; z=L[side,2]; c=math.cos(rot); s=math.sin(rot)
  # rotate about X so that wing angle goes to +-90deg (horizontal)
  # angle measured from +Z toward +Y; rotating by rot increases the angle
  N[side,1]=y*c+z*s; N[side,2]=-y*s+z*c
body=(dist<0.045)|pos
me.vertices.foreach_set('co',N.ravel()); me.update()
# hide body verts: delete
import bmesh
bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[bm.verts[i] for i in np.where(body)[0]],context='VERTS'); bm.to_mesh(me); bm.free()
co=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',co); V=co.reshape(-1,3)
print("flat bounds",V.min(0),V.max(0))
np.save("/tmp/borb/bounds.npy",np.array([V.min(0),V.max(0)]))
# emission material
mat=me.materials[0]; nt=mat.node_tree
img=[n for n in nt.nodes if n.type=='TEX_IMAGE' and 'basecolor' in n.image.name][0]
out=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]
em=nt.nodes.new('ShaderNodeEmission'); nt.links.new(img.outputs[0],em.inputs[0]); nt.links.new(em.outputs[0],out.inputs[0])
mat.use_backface_culling=False
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.render.film_transparent=True
sc.view_settings.view_transform='Standard'
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[1].default_value=0
mn,mx=V.min(0),V.max(0)
ym=-mn[1]+0.01; x0,x1=mn[0]-0.01,mx[0]+0.01
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'
# image: horizontal = Y (wingspan), vertical = X (body). Camera rotated so image right = +Y? Default top camera: right=+X, up=+Y. rotate 90deg about Z: right=+Y, up=-X
cam.rotation_euler=(0,0,math.radians(90)); cam.location=((x0+x1)/2,-ym/2,2)
W=ym; H=x1-x0
cam.data.ortho_scale=max(W,H)
res=1024
sc.render.resolution_x=res if W>=H else int(res*W/H); sc.render.resolution_y=int(res*H/W) if W>=H else res
sc.render.filepath="/tmp/borb/asas_hi.png"; bpy.ops.render.render(write_still=True)
np.save("/tmp/borb/quad.npy",np.array([x0,x1,ym,sc.render.resolution_x,sc.render.resolution_y]))
print("img",sc.render.resolution_x,sc.render.resolution_y,"x",x0,x1,"ym",ym)
