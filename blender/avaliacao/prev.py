import bpy,sys,os,math
sys.path.insert(0,'/home/claude/blender'); import lib
from mathutils import Vector
f,alt_m,eixo,out=sys.argv[-4],float(sys.argv[-3]),sys.argv[-2],sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f)
o=[x for x in bpy.data.objects if x.type=='MESH'][0]
bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
tri=sum(len(p.vertices)-2 for p in o.data.polygons)
m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,30000/tri)
bpy.ops.object.modifier_apply(modifier='d')
vs=[v.co for v in o.data.vertices]
mn=Vector([min(v[i] for v in vs) for i in range(3)]); mx=Vector([max(v[i] for v in vs) for i in range(3)])
dim=mx-mn
s=alt_m/(dim.z if eixo=='z' else max(dim.x,dim.y))
for v in o.data.vertices:
    v.co=Vector(((v.co.x-(mn.x+mx.x)/2)*s,(v.co.y-(mn.y+mx.y)/2)*s,(v.co.z-mn.z)*s))
largura=max(dim.x,dim.y)*s; altura=dim.z*s
bpy.ops.import_scene.gltf(filepath='/home/claude/juca/saida3/juca.glb')
for x in bpy.context.selected_objects:
    if x.parent is None: x.location=(largura/2+0.7,-0.3,0)
H=max(altura,1.5); W=largura+1.6
lib.render_previa(out,alvo=(0.5,0,H*0.45),dist=max(H,W)*2.4+2,yaw=-18,pitch=30,tam=(520,520))
print('ESCALA',os.path.basename(f),round(largura,2),round(altura,2))
