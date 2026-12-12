import bpy, bmesh, numpy as np, math, mathutils
from mathutils import Vector, Matrix
bpy.ops.wm.open_mainfile(filepath="/tmp/borb/dec.blend")
ob=[o for o in bpy.data.objects if o.type=='MESH'][0]
e=np.load("/tmp/borb/eixo.npy"); c=e[:3]; d=e[3:]
a0=np.cross(d,[0,0,1]); a0/=np.linalg.norm(a0); b0=np.cross(d,a0)
ab=math.radians(-92.5); up=math.cos(ab)*a0+math.sin(ab)*b0
if up[2]<0: up=-up
Y=np.cross(up,d)
R=np.array([d,Y,up])  # rows: local axes
M=Matrix.Translation((0,0,0))
me=ob.data
ob.data.transform(ob.matrix_world); ob.matrix_world=Matrix.Identity(4)
v=np.array([x.co for x in me.vertices]); L=(v-c)@R.T
for i,x in enumerate(me.vertices): x.co=Vector(L[i])
me.update()
# classify
dist=np.hypot(L[:,1],L[:,2]); ang=np.degrees(np.arctan2(L[:,1],L[:,2]))  # angle from up toward +Y
w=dist>0.12
print("wing angles +Y side", np.median(ang[w&(ang>0)]), " -Y side", np.median(ang[w&(ang<0)]))
print("t range body", L[dist<0.05,0].min(), L[dist<0.05,0].max(), "wing x", L[w,0].min(), L[w,0].max())
np.save("/tmp/borb/L.npy",L)
bpy.ops.wm.save_as_mainfile(filepath="/tmp/borb/local.blend")
