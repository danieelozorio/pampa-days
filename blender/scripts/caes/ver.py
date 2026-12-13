import bpy, sys, os
a = sys.argv[sys.argv.index('--') + 1:]
sys.path.insert(0, '/home/claude/pampa-days/blender/scripts'); import lib
if a[0].endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=a[0])
else:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=a[0])
alvo = (0, 0, float(a[2])); dist = float(a[3])
from PIL import Image
ims = []
for i, yaw in enumerate((0, 90, 180, 270)):
    p = f'/tmp/v{i}.png'; lib.render_previa(p, alvo=alvo, dist=dist, yaw=yaw, pitch=10, tam=(360, 320)); ims.append(Image.open(p))
m = Image.new('RGB', (1440, 320)); [m.paste(im, (i * 360, 0)) for i, im in enumerate(ims)]; m.save(a[1])
