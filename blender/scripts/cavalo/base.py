# Passo 1: tira o cavalo (0,2) da folha do Tripo, alinha, escala e recorta a textura
import bpy, bmesh, sys, math, numpy as np
from mathutils import Vector, Matrix
bpy.ops.wm.open_mainfile(filepath='/home/claude/cavalo/um.blend')
o=[x for x in bpy.data.objects if x.type=='MESH'][0]
o.name='Cavalo'; o.data.name='Cavalo'
ALT=1.55
bm=bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.rotate(bm, verts=bm.verts, cent=(0,0,0), matrix=Matrix.Rotation(math.radians(21),3,'Z'))
vs=[v.co for v in bm.verts]
mn=Vector([min(v[i] for v in vs) for i in range(3)]); mx=Vector([max(v[i] for v in vs) for i in range(3)])
s=ALT/(mx.z-mn.z)
for v in bm.verts:
    v.co=Vector(((v.co.x-(mn.x+mx.x)/2)*s,(v.co.y-(mn.y+mx.y)/2)*s,(v.co.z-mn.z)*s))
bm.to_mesh(o.data); bm.free()
# textura: a folha do Tripo espalha os 9 cavalos pelo atlas inteiro, então
# reprojeta UV novo e assa a cor numa textura 1K só deste cavalo
me=o.data
velho_nome=me.uv_layers.active.name
novo=me.uv_layers.new(name='UVNovo')
me.uv_layers.active=novo
bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004)
bpy.ops.object.mode_set(mode='OBJECT')
nova=bpy.data.images.new('cavalo_cor',1024,1024)
mat=o.data.materials[0]; mat.name='cavalo'
nt=mat.node_tree
tex=[n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.size[0]>0][0]
uvn=nt.nodes.new('ShaderNodeUVMap'); uvn.uv_map=velho_nome
nt.links.new(uvn.outputs['UV'],tex.inputs['Vector'])
alvo=nt.nodes.new('ShaderNodeTexImage'); alvo.image=nova
for n in nt.nodes: n.select=False
alvo.select=True; nt.nodes.active=alvo
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=4
sc.render.bake.margin=8
sc.render.bake.use_pass_direct=False; sc.render.bake.use_pass_indirect=False
bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_clear=True)
nova.filepath_raw='/home/claude/cavalo/cavalo_cor.png'; nova.file_format='PNG'; nova.save()
# troca: material só com a textura nova no UV novo
tex.image=nova
nt.nodes.remove(uvn); nt.nodes.remove(alvo)
me.uv_layers.remove(me.uv_layers[velho_nome])
for n in nt.nodes:
    if n.type=='BSDF_PRINCIPLED':
        n.inputs['Roughness'].default_value=0.85; n.inputs['Metallic'].default_value=0
    if n.type=='TEX_IMAGE' and n.image!=nova:
        nt.nodes.remove(n)
for i in list(bpy.data.images):
    if i!=nova: bpy.data.images.remove(i)
print('dim',o.dimensions[:], len(o.data.polygons))
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/cavalo/base.blend')
