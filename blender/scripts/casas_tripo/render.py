import bpy, math
from mathutils import Vector
def render(path, alvo, dist, yaw, pitch, orto, res=(900,600)):
    sc=bpy.context.scene
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=12; sc.cycles.use_denoising=False
    sc.render.resolution_x, sc.render.resolution_y = res
    if not sc.world:
        w=bpy.data.worlds.new('w'); sc.world=w
    sc.world.use_nodes=True
    sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.8,.85,.9,1)
    sc.world.node_tree.nodes['Background'].inputs[1].default_value=1.2
    cam=bpy.data.objects.get('CamR')
    if not cam:
        cd=bpy.data.cameras.new('CamR'); cam=bpy.data.objects.new('CamR',cd); sc.collection.objects.link(cam)
    sc.camera=cam
    cam.data.type='ORTHO'; cam.data.ortho_scale=orto
    a=Vector(alvo); y=math.radians(yaw); p=math.radians(pitch)
    d=Vector((math.sin(y)*math.cos(p), -math.cos(y)*math.cos(p), math.sin(p)))
    cam.location=a+d*dist
    cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
    sun=bpy.data.objects.get('SolR')
    if not sun:
        ld=bpy.data.lights.new('SolR','SUN'); ld.energy=3; sun=bpy.data.objects.new('SolR',ld); sc.collection.objects.link(sun)
        sun.rotation_euler=(math.radians(40),0,math.radians(30))
    sc.render.filepath=path
    bpy.ops.render.render(write_still=True)
