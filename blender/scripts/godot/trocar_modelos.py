# Troca, no texto do Mundo.tscn, os nós de caixas da Casa, do Galpão e dos Silos
# pelos modelos .glb feitos no Blender. Mantém o resto da cena intacto.
# uso: python3 -I trocar_modelos.py <Mundo.tscn>
import re, sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
TROCAS = [  # nó, modelo, posição, prédio (transparência) ou None
    ('Casa', 'res://assets/modelos/casa.glb', (31.5, 0, 4.25), 0),
    ('Galpao', 'res://assets/modelos/galpao.glb', (30.4, 0, 15), 1),
    ('Silos', 'res://assets/modelos/silos.glb', (30.4, 0, 15), None),
]
cab, *blocos = re.split(r'\n(?=\[node )', s)
def pai(b):
    m = re.match(r'\[node [^\]]*parent="([^"]*)"', b)
    return m.group(1) if m else None
alvo = {t[0] for t in TROCAS}
novos = []
for b in blocos:
    pp = pai(b)
    if pp and pp.split('/')[0] in alvo:
        continue
    novos.append(b)
    m = re.match(r'\[node name="([^"]+)" type="Node3D" parent="\."', b)
    if m and m.group(1) in alvo:
        t = next(t for t in TROCAS if t[0] == m.group(1))
        rid = f'glb_{t[0].lower()}'
        x, y, z = t[2]
        nb = f'[node name="Modelo" parent="{t[0]}" instance=ExtResource("{rid}")]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x}, {y}, {z})\n'
        if t[3] is not None:
            nb += f'metadata/predio = {t[3]}\n'
        novos.append(nb)
corpo = '\n'.join(novos)
# recursos externos: tira os que ninguém usa mais e põe os modelos
linhas = cab.split('\n')
usados = set(re.findall(r'ExtResource\("([^"]+)"\)', corpo))
cab2 = []
for l in linhas:
    m = re.match(r'\[ext_resource .*id="([^"]+)"\]', l)
    if m and m.group(1) not in usados:
        continue
    cab2.append(l)
i = max(k for k, l in enumerate(cab2) if l.startswith('[ext_resource'))
for t in TROCAS:
    cab2.insert(i + 1, f'[ext_resource type="PackedScene" path="{t[1]}" id="glb_{t[0].lower()}"]')
out = '\n'.join(cab2) + '\n' + corpo
open(p, 'w', encoding='utf-8').write(out)
print('blocos', len(blocos), '->', len(novos))
