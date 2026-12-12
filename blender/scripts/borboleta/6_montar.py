import bpy, bmesh, math, numpy as np
from mathutils import Vector, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
x0,x1,ym,rw,rh=np.load("/tmp/borb/quad.npy")
S=0.17  # escala: envergadura ~0.36 m
img=bpy.data.images.load("/tmp/borb/asa_tex.png"); img.pack()
img.name="borboleta_asa"
def mat_asa():
    m=bpy.data.materials.new("mat_borboleta_asa"); m.use_nodes=True
    nt=m.node_tree; p=nt.nodes["Principled BSDF"]; t=nt.nodes.new("ShaderNodeTexImage"); t.image=img
    nt.links.new(t.outputs[0],p.inputs["Base Color"]); nt.links.new(t.outputs[1],p.inputs["Alpha"])
    p.inputs["Roughness"].default_value=0.8
    m.blend_method='CLIP' if hasattr(m,'blend_method') else None
    m.use_backface_culling=False
    return m
MA=mat_asa()
def asa(nome,lado):
    me=bpy.data.meshes.new(nome); bm=bmesh.new()
    # x0..x1 along X (body), y 0..-ym*lado
    pts=[(x0,0),(x1,0),(x1,-ym),(x0,-ym)]
    vs=[bm.verts.new((x*S,y*S*lado,0)) for x,y in pts]
    f=bm.faces.new(vs if lado>0 else vs[::-1])
    uv=bm.loops.layers.uv.new()
    for l in f.loops:
        x=l.vert.co.x/S; y=l.vert.co.y/S*lado
        u=(y+ym)/ym; v=1-(x-x0)/(x1-x0)
        l[uv].uv=(u,v)
    bm.to_mesh(me); bm.free(); me.materials.append(MA)
    ob=bpy.data.objects.new(nome,me); bpy.context.scene.collection.objects.link(ob); return ob
asa("AsaE",1); asa("AsaD",-1)
# corpo simples: cabeca, torax, abdomen, antenas
mc=bpy.data.materials.new("mat_borboleta_corpo"); mc.use_nodes=True
mc.node_tree.nodes["Principled BSDF"].inputs[0].default_value=(0.035,0.03,0.028,1)
mc.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=0.6
bm=bmesh.new()
def elip(c,r,seg=8,ring=5):
    g=bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=ring,radius=1)
    for v in g['verts']: v.co=Vector((v.co.x*r[0]+c[0],v.co.y*r[1]+c[1],v.co.z*r[2]+c[2]))
L=0.17*S/0.17  # unidade
elip((0.22*S,0,0.0),(0.07*S,0.06*S,0.06*S),6,4)      # cabeca
elip((0.08*S,0,0.0),(0.13*S,0.075*S,0.08*S),8,5)     # torax
elip((-0.22*S,0,-0.03*S),(0.24*S,0.055*S,0.06*S),8,5) # abdomen
for lado in (1,-1):
    g=bmesh.ops.create_cone(bm,cap_ends=False,segments=3,radius1=0.01*S,radius2=0.006*S,depth=0.3*S)
    rot=Matrix.Rotation(math.radians(-60),4,'Y')@Matrix.Rotation(math.radians(20*lado),4,'X')
    for v in g['verts']: v.co=rot@v.co+Vector((0.3*S,0.03*S*lado,0.12*S))
    tp=rot@Vector((0,0,0.15*S))+Vector((0.3*S,0.03*S*lado,0.12*S))
    elip(tuple(tp),(0.018*S,0.018*S,0.018*S),4,3)
me=bpy.data.meshes.new("Corpo"); bm.to_mesh(me); bm.free(); me.materials.append(mc)
for p in me.polygons: p.use_smooth=True
oc=bpy.data.objects.new("Corpo",me); bpy.context.scene.collection.objects.link(oc)
for o in bpy.context.scene.objects: print(o.name, sum(len(p.vertices)-2 for p in o.data.polygons))
bpy.ops.wm.save_as_mainfile(filepath="/tmp/borb/borboleta.blend")
bpy.ops.export_scene.gltf(filepath="/tmp/borb/borboleta.glb",export_format='GLB',export_image_format="NONE",export_materials="NONE")
# previa
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.render.resolution_x=600; sc.render.resolution_y=400
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(0.75,0.85,0.7,1); w.node_tree.nodes["Background"].inputs[1].default_value=1.5
bpy.data.objects["AsaE"].rotation_euler.x=math.radians(-35); bpy.data.objects["AsaD"].rotation_euler.x=math.radians(35)
sun=bpy.data.objects.new("s",bpy.data.lights.new("s","SUN")); sun.data.energy=3; sun.rotation_euler=(0.6,0.3,0); sc.collection.objects.link(sun)
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.location=(0.35,-0.45,0.35); 
d=Vector((0,0,0))-cam.location; cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
sc.render.filepath="/tmp/borb/previa.png"; bpy.ops.render.render(write_still=True)
