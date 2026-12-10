import bpy, sys
from mathutils.bvhtree import BVHTree
BLEND=sys.argv[-1]
bpy.ops.wm.open_mainfile(filepath=BLEND)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
me=[o for o in bpy.data.objects if o.type=='MESH'][0]
antes=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath='/home/claude/ferr/saida/ferramentas.glb')
ferr={o.name.split('.')[0]:o for o in bpy.data.objects if o not in antes and o.type=='MESH'}
casos=[('martelar',22,'Martelo')]
dg=bpy.context.evaluated_depsgraph_get()
for acao,n,fn in casos:
  a=bpy.data.actions[acao]; arm.animation_data.action=a; arm.animation_data.action_slot=a.slots[0]
  tool=ferr[fn]; pts=[v.co.copy() for v in tool.data.vertices]
  piores=[]
  for fr in range(1,n+1):
    bpy.context.scene.frame_set(fr); dg=bpy.context.evaluated_depsgraph_get()
    bvh=BVHTree.FromObject(me,dg)
    M=arm.matrix_world@arm.pose.bones['handslot.r'].matrix
    dentro=0; chapeu=0
    for p in pts:
      w=M@p
      loc,nor,i,d=bvh.find_nearest(w)
      if loc is not None and (w-loc).dot(nor)<0 and d<0.2:
        if (w-M.to_translation()).length>0.07: dentro+=1
        if w.z>1.12: chapeu+=1
    if dentro: piores.append((fr,dentro,chapeu))
  print(acao,fn,len(pts),'quadros com colisao:',piores)
