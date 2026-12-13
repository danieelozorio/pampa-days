"""Renderiza vistas de um .blend: ver.py -- arquivo.blend saida.png [tam]"""
import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = True
T = int(a[2]) if len(a) > 2 else 360
sc.render.resolution_x = sc.render.resolution_y = T
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (.55, .62, .7, 1)
w.node_tree.nodes['Background'].inputs['Strength'].default_value = 1.2
bpy.ops.object.light_add(type='SUN', rotation=(math.radians(35), math.radians(10), math.radians(-30)))
bpy.context.active_object.data.energy = 3
bpy.ops.object.camera_add(); cam = bpy.context.active_object; sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.9
alvo = Vector((0, 0, .6))
import os
outs = []
for i, (yaw, pitch) in enumerate([(90, 0), (0, 0), (180, 0), (35, 25), (-145, 25), (0, 89)]):
    y, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    cam.location = alvo + d * 6
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    f = f'/tmp/_v{i}.png'; sc.render.filepath = f; bpy.ops.render.render(write_still=True); outs.append(f)
from PIL import Image
W = Image.new('RGB', (T * 3, T * 2))
for i, f in enumerate(outs):
    W.paste(Image.open(f).convert('RGB'), ((i % 3) * T, (i // 3) * T))
W.save(a[1])
