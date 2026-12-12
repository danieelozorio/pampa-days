import bpy, sys
sys.path.insert(0,'/tmp/casas')
from render import render
bpy.ops.wm.open_mainfile(filepath='/tmp/casas/p2.blend')
nomes=['casa_n1','casa_n2','casa_n3']
for n in nomes:
    for m in nomes: bpy.data.objects[m].hide_render = (m != n)
    render(f'/tmp/casas/r_{n}_frente.png',(-.5,0,2.2),30,-15,35,9.5,(700,560))
    render(f'/tmp/casas/r_{n}_verso.png',(-.5,0,2.2),30,180,15,9.5,(700,560))
