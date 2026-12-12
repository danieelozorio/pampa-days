import bpy, numpy as np
bpy.ops.wm.open_mainfile(filepath="/tmp/borb/dec.blend")
ob=[o for o in bpy.data.objects if o.type=='MESH'][0]
v=np.array([ob.matrix_world@x.co for x in ob.data.vertices])
H=np.array([0.33,-0.21,0.21]); T=np.array([0.21,-0.11,0.02])
c=(H+T)/2; d=(H-T)/np.linalg.norm(H-T)
for it in range(5):
  r=v-c; t=r@d; perp=r-np.outer(t,d); dist=np.linalg.norm(perp,axis=1)
  sel=(dist<0.05)&(np.abs(t)<0.2)
  b=v[sel]; c=b.mean(0); u,s,vt=np.linalg.svd(b-c,full_matrices=False); d=vt[0]*np.sign(vt[0]@(H-T))
  print(it,sel.sum(),c,d,s)
r=v-c; t=r@d; perp=r-np.outer(t,d); dist=np.linalg.norm(perp,axis=1)
print("t range",t[sel].min(),t[sel].max())
w=dist>0.12
# angle around d
a0=np.cross(d,[0,0,1]); a0/=np.linalg.norm(a0); b0=np.cross(d,a0)
ang=np.degrees(np.arctan2(perp[w]@b0,perp[w]@a0))
h,e=np.histogram(ang,bins=36,range=(-180,180))
for hh,ee in zip(h,e): print(int(ee),hh)
np.save("/tmp/borb/eixo.npy",np.concatenate([c,d]))
