import bpy, sys, os
sys.path.insert(0, '/home/claude/blender'); import lib
T, R, out = sys.argv[-3], sys.argv[-2], sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/home/claude/juca/saida3/juca.glb')
x = 0.4
for pasta, n, esc in ((T,'shovel',.55),(T,'bucket_metal',.4),(T,'lantern',.35),(T,'axe',.5),(R,'Wood_Planks_Stack_Medium',.6),(R,'Wood_Log_Stack',.6),(R,'Fuel_A_Barrel',.8),(R,'Stone_Bricks_Stack_Medium',.6),(R,'Pallet_Wood',.6)):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(pasta, n + '.gltf'))
    novos = [o for o in bpy.data.objects if o not in antes and o.parent is None]
    for o in novos:
        o.scale = (esc,) * 3
    bpy.context.view_layer.update()
    ms = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH']
    from mathutils import Vector
    vs = [o.matrix_world @ Vector(c) for o in ms for c in o.bound_box]
    w = max(v.x for v in vs) - min(v.x for v in vs)
    cx = (max(v.x for v in vs) + min(v.x for v in vs)) / 2
    mz = min(v.z for v in vs)
    for o in novos: o.location.x += x + 0.6 + w / 2 - cx; o.location.z -= mz
    x += w + 0.35
lib.render_previa(out, alvo=(x / 2 - 0.4, 0, 0.6), dist=x * 1.15 + 3, yaw=0, pitch=18, tam=(1400, 420))
