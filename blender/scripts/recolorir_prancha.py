"""Recolore com a prancha do jogo a textura de um .glb já pronto (ida e volta no Blender).

Uso: python3 recolorir_prancha.py -- <casa|celeiro> <entrada.glb> <saida.glb> [--previa <png>]
Rodar uma vez só em cada modelo: rodar de novo puxa as cores outra vez.
Os scripts das casas e do celeiro (casas_tripo/casa_hunyuan*.py, celeiro_hunyuan.py) já chamam a prancha
ao gerar do modelo bruto; este serve para o que já está no jogo (a casa do nível 1, cujo bruto é do Daniel).
"""
import bpy, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prancha import recolorir_imagem_bpy

args = sys.argv[sys.argv.index('--') + 1:]
TIPO, ENTRADA, SAIDA = args[0], args[1], args[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
for img in bpy.data.images:
    if img.size[0] > 0:
        recolorir_imagem_bpy(img, TIPO)
        print('recolorida', img.name, img.size[:])
if '--previa' in args:
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'casas_tripo'))
    from render import render
    render(args[args.index('--previa') + 1], (0, -.5, 2.6), 20, 20, 25, 11, (900, 650))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_image_format='JPEG', export_jpeg_quality=85, export_apply=True)
print('exportado', SAIDA)
