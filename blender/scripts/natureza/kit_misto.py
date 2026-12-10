"""Separa o 'tree (1) misto' (folha com 15 peças) em peças soltas, reduzidas,
com base no chão e escala em metros. uso: python kit_misto.py -- <misto.glb> <saida>"""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
ENT, SAIDA = args[0], args[1]; os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENT)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
P = np.array([v.co[:] for v in o.data.vertices])
# a folha é "de pé": peças em 3 fileiras na altura (Z), lado a lado em X.
# Agrupa pela projeção XZ numa grade de 1 cm.
R = 0.01
x0, z0 = P[:, 0].min(), P[:, 2].min()
I = ((P[:, 0] - x0) / R).astype(int); K = ((P[:, 2] - z0) / R).astype(int)
G = np.zeros((I.max() + 1, K.max() + 1), bool); G[I, K] = True
lab = -np.ones(G.shape, int); n = 0
for i in range(G.shape[0]):
    for k in range(G.shape[1]):
        if G[i, k] and lab[i, k] < 0:
            pilha = [(i, k)]; lab[i, k] = n
            while pilha:
                a, b = pilha.pop()
                for da in (-1, 0, 1):
                    for db in (-1, 0, 1):
                        c, d = a + da, b + db
                        if 0 <= c < G.shape[0] and 0 <= d < G.shape[1] and G[c, d] and lab[c, d] < 0:
                            lab[c, d] = n; pilha.append((c, d))
            n += 1
vl = lab[I, K]
cont = np.bincount(vl)
grandes = [g for g in range(n) if cont[g] > 2000]
print('grupos', n, 'grandes', len(grandes))
# grupos pequenos vão para o grande mais próximo
cent = {g: P[vl == g][:, [0, 2]].mean(0) for g in range(n)}
for g in range(n):
    if g not in grandes:
        alvo = min(grandes, key=lambda h: np.linalg.norm(cent[g] - cent[h]))
        vl[vl == g] = alvo
# o tronco caído e o toco se encostam na projeção: corta pelo x
for g in list(grandes):
    q = P[vl == g]
    if q[:, 2].min() > 0.3 and q[:, 0].min() > 0.1:
        novo = vl.max() + 1
        vl[(vl == g) & (P[:, 0] > 0.345)] = novo; grandes.append(novo)
# ordena: fileira de cima para baixo, depois da esquerda para a direita
info = []
for g in grandes:
    q = P[vl == g]
    info.append((g, q[:, 0].mean(), q[:, 2].max(), q[:, 2].min()))
fil = sorted(info, key=lambda t: -t[2])
linhas = []
for t in fil:
    for L in linhas:
        if abs(L[0][3] - t[3]) < 0.06:
            L.append(t); break
    else:
        linhas.append([t])
ordem = [t[0] for L in sorted(linhas, key=lambda L: -L[0][3]) for t in sorted(L, key=lambda t: t[1])]
NOMES = ['Arvore', 'Pinheiro', 'ArvoreSeca', 'TroncoCaido', 'Toco',
         'Arbusto1', 'Arbusto2', 'ArbustoFlor', 'Touceira', 'ArbustoFrutas',
         'Pedra1', 'Pedra2', 'Pedra3', 'Pedra4', 'Tora']
# (medida: 'alt' = altura, 'lar' = maior lado no chão, metros; triângulos)
MEDIDA = {'Arvore': ('alt', 4.6, 3000), 'Pinheiro': ('alt', 4.8, 2500), 'ArvoreSeca': ('alt', 4.0, 1500),
          'TroncoCaido': ('lar', 3.2, 2000), 'Toco': ('alt', 0.7, 700),
          'Arbusto1': ('alt', 0.9, 900), 'Arbusto2': ('alt', 0.8, 900), 'ArbustoFlor': ('alt', 0.55, 900),
          'Touceira': ('alt', 0.7, 900), 'ArbustoFrutas': ('alt', 0.6, 900),
          'Pedra1': ('lar', 0.9, 500), 'Pedra2': ('lar', 0.6, 400), 'Pedra3': ('lar', 0.4, 300),
          'Pedra4': ('lar', 0.8, 500), 'Tora': ('lar', 1.4, 400)}
print('ordem', len(ordem)); [print(g, round(P[vl==g][:,0].min(),3), round(P[vl==g][:,0].max(),3), round(P[vl==g][:,2].min(),3), round(P[vl==g][:,2].max(),3)) for g in ordem]
assert len(ordem) == len(NOMES), len(ordem)
me = o.data
vgrupo = vl
objs = []
for nome, g in zip(NOMES, ordem):
    bm = bmesh.new(); bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    fora = [f for f in bm.faces if vgrupo[f.verts[0].index] != g]
    bmesh.ops.delete(bm, geom=fora, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    nm = bpy.data.meshes.new(nome); bm.to_mesh(nm); bm.free()
    for mt in me.materials: nm.materials.append(mt)
    ob = bpy.data.objects.new(nome, nm); bpy.context.scene.collection.objects.link(ob)
    vs = np.array([v.co[:] for v in nm.vertices])
    mn, mx = vs.min(0), vs.max(0)
    tipo, val, tris = MEDIDA[nome]
    s = val / ((mx[2] - mn[2]) if tipo == 'alt' else max(mx[0] - mn[0], mx[1] - mn[1]))
    for v in nm.vertices:
        v.co = Vector(((v.co.x - (mn[0] + mx[0]) / 2) * s, (v.co.y - (mn[1] + mx[1]) / 2) * s, (v.co.z - mn[2]) * s))
    atual = len(nm.polygons)
    bpy.context.view_layer.objects.active = ob
    if atual > tris:
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = tris / atual
        bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
        bpy.ops.object.modifier_apply(modifier='d')
    print(nome, 'tris', len(nm.polygons), 'dim', [round(x, 2) for x in ob.dimensions])
    objs.append(ob)
bpy.data.objects.remove(o, do_unlink=True)
# textura de cor 1K, sem normal/rugosidade (estilo liso do jogo)
mat = objs[0].data.materials[0]; mat.name = 'misto'
nt = mat.node_tree
bsdf = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'][0]
cor = None
for l in list(nt.links):
    if l.to_node == bsdf and l.to_socket.name == 'Base Color':
        cor = l.from_node
for l in list(nt.links):
    if l.to_node == bsdf and l.to_socket.name != 'Base Color':
        nt.links.remove(l)
bsdf.inputs['Roughness'].default_value = 0.9; bsdf.inputs['Metallic'].default_value = 0
img = cor.image
img.scale(1024, 1024)
img.filepath_raw = os.path.join(SAIDA, 'misto_cor.png'); img.file_format = 'PNG'; img.save()
for i in list(bpy.data.images):
    if i != img: bpy.data.images.remove(i)
# espalha numa linha para a prévia
x = 0
for ob in objs:
    ob.location = (x + ob.dimensions.x / 2, 0, 0); x += ob.dimensions.x + 0.5
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'kit_misto.blend'))
for ob in objs: ob.location = (0, 0, 0)
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'kit_misto.glb'), export_format='GLB', export_yup=True,
                          export_image_format='NONE', export_cameras=False, export_lights=False)  # textura vai à parte (natureza_misto.png)
print('ok')
