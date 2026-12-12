import bpy, bmesh, sys, numpy as np
sys.path.insert(0,'/tmp/casas')
from render import render
from mathutils import Vector
ZB = float(sys.argv[-1]) if sys.argv[-1].startswith('-0') else -0.205
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/mnt/user-data/uploads/20261212_170737_590107/Fontes/casas.glb')
o=[o for o in bpy.data.objects if o.type=='MESH'][0]
bpy.context.view_layer.objects.active=o; o.select_set(True)
# espelha em X: o puxado/chaminé vai para o oeste (lado do puxado no mapa)
o.scale.x=-1
bpy.ops.object.transform_apply(scale=True)
bm=bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.reverse_faces(bm, faces=bm.faces)
# tira a base de grama: faces inteiras abaixo de ZB
dele=[f for f in bm.faces if max(v.co.z for v in f.verts) < ZB]
bmesh.ops.delete(bm, geom=dele, context='FACES')
# pedaços soltos pequenos e baixos (tufos de capim cortados)
bm.faces.ensure_lookup_table()
vist=set(); ilhas=[]
for f in bm.faces:
    if f.index in vist: continue
    pilha=[f]; ilha=[]; vist.add(f.index)
    while pilha:
        g=pilha.pop(); ilha.append(g)
        for e in g.edges:
            for h in e.link_faces:
                if h.index not in vist: vist.add(h.index); pilha.append(h)
    ilhas.append(ilha)
apagar=[]
for il in ilhas:
    zs=[v.co.z for f in il for v in f.verts]
    if len(il) < 400 and max(zs) < -0.12:
        apagar += il
print('ilhas', len(ilhas), 'apagadas faces', len(apagar))
bmesh.ops.delete(bm, geom=list(set(apagar)), context='FACES')
bm.to_mesh(o.data); bm.free()
# separa em 3 pelo x do centro de cada face
cortes = [-0.30, 0.40]   # depois do espelho
me=o.data
import math
for nome, (a,b) in [('casa_n3',(-2,cortes[0])),('casa_n2',(cortes[0],cortes[1])),('casa_n1',(cortes[1],2))]:
    n=o.copy(); n.data=me.copy(); n.name=nome; bpy.context.collection.objects.link(n)
    bm=bmesh.new(); bm.from_mesh(n.data)
    fora=[f for f in bm.faces if not (a <= f.calc_center_median().x < b)]
    bmesh.ops.delete(bm, geom=fora, context='FACES')
    bm.to_mesh(n.data); bm.free()
    v=np.array([x.co[:] for x in n.data.vertices])
    print(nome, len(n.data.polygons), 'x %.3f %.3f y %.3f %.3f z %.3f %.3f'%(v[:,0].min(),v[:,0].max(),v[:,1].min(),v[:,1].max(),v[:,2].min(),v[:,2].max()))
bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/casas/p1.blend')
render('/tmp/casas/p1_frente.png',(0,0,0),5,0,5,2.1,(1400,500))
render('/tmp/casas/p1_verso.png',(0,0,0),5,180,5,2.1,(1400,500))
