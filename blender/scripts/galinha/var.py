import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'
sc.render.resolution_x = sc.render.resolution_y = 380
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (.55, .62, .7, 1)
bpy.ops.object.light_add(type='SUN', rotation=(math.radians(35), math.radians(10), math.radians(-30))); bpy.context.active_object.data.energy = 3
bpy.ops.object.camera_add(); cam = bpy.context.active_object; sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = float(a[3]) if len(a) > 3 else 1.7
y, p = math.radians(35), math.radians(25)
d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
cam.location = Vector((0, 0, float(a[4]) if len(a) > 4 else .55)) + d * 6; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
img = ob.data.materials[0].node_tree.nodes['Image Texture']
from PIL import Image
outs = []
for i, t in enumerate(a[2].split(',')):
    img.image = bpy.data.images.load(t)
    sc.render.filepath = f'/tmp/_var{i}.png'; bpy.ops.render.render(write_still=True); outs.append(sc.render.filepath)
W = Image.new('RGB', (380 * len(outs), 380))
for i, f in enumerate(outs): W.paste(Image.open(f).convert('RGB'), (i * 380, 0))
W.save(a[1])
