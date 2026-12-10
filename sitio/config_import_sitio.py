# Materiais externos (cor de vértice) para os .glb do sítio.
# uso: python3 -I config_import_sitio.py <pasta_projeto>
import sys, os, json
proj = sys.argv[1]
d = os.path.join(proj, 'assets/modelos/sitio')
sub = {'materials': {n: {'use_external/enabled': True, 'use_external/path': f'res://assets/modelos/mat_{n}.tres'} for n in ('pintado', 'metal', 'janela')}}
for f in os.listdir(d):
    if not f.endswith('.glb.import'):
        continue
    p = os.path.join(d, f)
    out = []
    for l in open(p).read().splitlines():
        if l.startswith('_subresources='):
            l = '_subresources=' + json.dumps(sub)
        elif l.startswith('meshes/ensure_tangents='):
            l = 'meshes/ensure_tangents=false'
        elif l.startswith('meshes/light_baking='):
            l = 'meshes/light_baking=0'
        out.append(l)
    open(p, 'w').write('\n'.join(out) + '\n')
    print('ok', f)
