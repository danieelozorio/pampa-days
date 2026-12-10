# Configura a importação dos .glb no Godot: materiais externos com cor de vértice.
# uso: python3 -I config_import.py <pasta_projeto>
import sys, os, json
proj = sys.argv[1]
d = os.path.join(proj, 'assets/modelos')
mats = {
 'pintado': 'vertex_color_use_as_albedo = true\nroughness = 0.9\n',
 'metal': 'vertex_color_use_as_albedo = true\nroughness = 0.55\nmetallic_specular = 0.6\n',
 'janela': 'vertex_color_use_as_albedo = true\nroughness = 0.3\nemission_enabled = true\nemission = Color(1, 0.8117647, 0.4392157, 1)\nemission_energy_multiplier = 0.0\nmetadata/janela = true\n',
}
for n, corpo in mats.items():
    open(os.path.join(d, f'mat_{n}.tres'), 'w').write(
        f'[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\nresource_name = "{n}"\n{corpo}')
for f in os.listdir(d):
    if not f.endswith('.glb.import'):
        continue
    p = os.path.join(d, f)
    s = open(p).read()
    sub = {'materials': {n: {'use_external/enabled': True, 'use_external/path': f'res://assets/modelos/mat_{n}.tres'} for n in mats}}
    lines = []
    for l in s.splitlines():
        if l.startswith('_subresources='):
            l = '_subresources=' + json.dumps(sub)
        elif l.startswith('meshes/ensure_tangents='):
            l = 'meshes/ensure_tangents=false'
        elif l.startswith('meshes/light_baking='):
            l = 'meshes/light_baking=0'
        lines.append(l)
    open(p, 'w').write('\n'.join(lines) + '\n')
    print('ok', f)
