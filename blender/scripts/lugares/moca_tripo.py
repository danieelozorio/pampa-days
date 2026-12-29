# Moça feita no Tripo (a partir de uma imagem do Gemini) pronta para o jogo, com o esqueleto e as animações do Juca.
# 1) reduz a malha, 2) levanta os braços da pose A para a pose T do esqueleto do Juca (peça rígida em volta do ombro),
# 3) ajusta as medidas (largura e alturas) para os ossos do Juca, 4) pesos por região (braços, saia, pernas, cabeça),
# 5) textura de cor em 2K, 6) exporta o .glb como pessoas.py faz (mesmos nomes de osso).
# uso: python3 moca_tripo.py -- <entrada.glb> <saida.glb> [triangulos]
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))
ARQ = os.path.join(RAIZ, 'blender', 'modelos', 'juca.blend')
args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
TRIS = int(args[2]) if len(args) > 2 else 16000
TEX = 2048

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

bpy.ops.wm.open_mainfile(filepath=ARQ)
base = bpy.data.objects['Juca']; arm = bpy.data.objects['Esqueleto']
antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
an = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH'][0]
for o in list(bpy.data.objects):
    if o not in antes and o is not an: bpy.data.objects.remove(o)
an.parent = None; an.matrix_world = Matrix.Identity(4)
bpy.context.view_layer.objects.active = an; an.select_set(True)

# ---- reduz
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
n = len(an.data.polygons)
md = an.modifiers.new('d', 'DECIMATE'); md.ratio = min(1.0, TRIS / n); bpy.ops.object.modifier_apply(modifier='d')
print('triangulos', n, '->', len(an.data.polygons))
for p in an.data.polygons: p.use_smooth = True
me = an.data

# ---- medidas dela (altura 1, pose A, olha para -Y). Ombro e ponta da mão, lado +x (medidos na malha adulta do Tripo)
V = np.array([v.co[:] for v in me.vertices])
S = np.array([.12, 0, .67]); H = np.array([.285, 0, .455])
seg = H - S; L2 = float(seg @ seg); TETA = math.atan2(S[2] - H[2], H[0] - S[0])
DELTA = math.radians(12)      # os ossos do braço do Juca pendem 12° para fora nas animações: a malha já nasce 12° abaixo da horizontal e o braço fica reto junto ao corpo
def capsula(p):
    q = np.array([abs(p[0]), p[1], p[2]]) - S
    t = float(np.clip(q @ seg / L2, 0, 1)); d = float(np.linalg.norm(q - t * seg))
    return t, d
F = np.zeros(len(V)); T = np.zeros(len(V)); FW = np.zeros(len(V))
for i, p in enumerate(V):
    t, d = capsula(p); T[i] = t
    F[i] = float(ss(.03, .12, t) * (1 - ss(.055, .10, d)))
    FW[i] = float(ss(-.10, .22, t) * (1 - ss(.07, .13, d)))      # só para os pesos: ombro macio, sem rasgo na axila
Z0 = V[:, 2].copy(); X0 = V[:, 0].copy(); Y0 = V[:, 1].copy()
# braços sobem até ficar na horizontal (pose T), cada um como peça rígida em volta do ombro
for i, p in enumerate(V):
    if F[i] <= 0: continue
    s = 1 if p[0] >= 0 else -1
    piv = np.array([s * S[0], 0, S[2]])
    a = -(TETA - DELTA) * F[i] * s
    c, sn = math.cos(a), math.sin(a)
    r = p - piv
    V[i] = piv + np.array([r[0] * c + r[2] * sn, r[1], -r[0] * sn + r[2] * c])
    g = float(ss(.76, .88, T[i])) * min(1.0, F[i] * 2)      # mãos um pouco menores: o Tripo faz mãos grandes
    if g > 0:
        P = np.array([s * (S[0] + .8 * math.sqrt(L2)), 0, S[2]]); V[i] = P + (V[i] - P) * (1 - .15 * g)
# ---- tamanho: escala só uniforme (proporção de adulta), o ombro dela cai no osso do ombro do Juca (z 0,80; x 0,18)
SC = .80 / S[2]
V *= SC
for i in range(len(V)):      # o ombro dela é mais estreito que o do Juca: empurra o braço para fora até o osso
    if F[i] > 0: V[i, 0] += (1 if V[i, 0] >= 0 else -1) * (.18 - S[0] * SC) * F[i]
V[:, 2] -= V[:, 2].min()
for i, v in enumerate(me.vertices): v.co = Vector(V[i])
me.update()

# ---- textura: só a cor, 2K
mat = me.materials[0]; mat.name = 'pele_moca_tripo'
nt = mat.node_tree
bs = [x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED'][0]
cor = [i for i in bpy.data.images if 'basecolor' in i.name][0]
for l in list(nt.links):
    if l.to_node == bs and l.to_socket.name in ('Normal', 'Roughness', 'Metallic'): nt.links.remove(l)
for nd in list(nt.nodes):
    if nd.type in ('NORMAL_MAP', 'SEPARATE_COLOR', 'SEPRGB') or (nd.type == 'TEX_IMAGE' and nd.image != cor): nt.nodes.remove(nd)
bs.inputs['Roughness'].default_value = .85; bs.inputs['Metallic'].default_value = 0
cor.scale(TEX, TEX); cor.name = 'moca_tripo_cor'
os.makedirs('/tmp/moca_tripo', exist_ok=True)
cor.filepath_raw = '/tmp/moca_tripo/cor.jpg'; cor.file_format = 'JPEG'; cor.save()
for i in list(bpy.data.images):
    if i not in (cor,) and ('normal' in i.name or '_rm' in i.name): bpy.data.images.remove(i)

# ---- pesos por região, nos ossos do Juca
for g in list(an.vertex_groups): an.vertex_groups.remove(g)
grupos = {b.name: an.vertex_groups.new(name=b.name) for b in arm.data.bones}
def pesos(zo, xo, yo, f, t):
    """zo, xo: altura e lado na malha original (altura 1). f: peso de braço."""
    ax = abs(xo); lado = 'l' if xo >= 0 else 'r'
    w = {}
    h = float(ss(.74, .80, zo)); resto = 1 - h
    if h > 0: w['head'] = h
    a = f * resto
    if a > 0:
        e = float(ss(.40, .55, t)); m = float(ss(.78, .90, t))
        w[f'upperarm.{lado}'] = a * (1 - e); w[f'lowerarm.{lado}'] = a * e * (1 - m); w[f'wrist.{lado}'] = a * e * m      # o osso hand do Juca gira à toa nas animações (palma): a mão segue o pulso
        resto -= a
    if resto > 0:
        # botas: abaixo da barra da saia (z 0,08); só aí o pé e a canela mandam por inteiro
        bota = float((1 - ss(.05, .09, zo)) * (ax < .13)) * resto
        if bota > 0:
            b = float(1 - ss(.02, .05, zo))
            w[f'lowerleg.{lado}'] = w.get(f'lowerleg.{lado}', 0) + bota * (1 - b)
            w[f'foot.{lado}'] = w.get(f'foot.{lado}', 0) + bota * b
            resto -= bota
        if resto > 0:
            # saia e tronco: quadril manda; as pernas puxam pouco e de forma contínua pelo lado (sem rasgo no meio)
            ts = float(np.clip((.52 - zo) / .37, 0, 1)) * .6
            lado_f = float(ss(-.20, .20, xo)); up = float(ss(.15, .30, zo))
            quad = 1 - float(ss(.50, .58, zo))
            w['hips'] = w.get('hips', 0) + resto * quad * (1 - ts)
            for ld, fr in (('l', lado_f), ('r', 1 - lado_f)):
                w[f'upperleg.{ld}'] = w.get(f'upperleg.{ld}', 0) + resto * quad * ts * fr * up
                w[f'lowerleg.{ld}'] = w.get(f'lowerleg.{ld}', 0) + resto * quad * ts * fr * (1 - up)
            top = resto * (1 - quad); c = float(ss(.60, .68, zo))
            w['spine'] = w.get('spine', 0) + top * (1 - c); w['chest'] = w.get('chest', 0) + top * c
    return w
for i, v in enumerate(me.vertices):
    w = pesos(Z0[i], X0[i], Y0[i], FW[i], T[i])
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]; s = sum(k for _, k in top) or 1
    for nome, k in top:
        if k / s > .01: grupos[nome].add([i], k / s, 'REPLACE')

# ---- liga ao esqueleto do Juca (igual ao pessoas.py) e exporta
an.name = 'Pessoa'
an.parent = arm; an.matrix_parent_inverse = base.matrix_parent_inverse.copy()
mod = an.modifiers.new('Armature', 'ARMATURE'); mod.object = arm
bpy.ops.object.select_all(action='DESELECT'); an.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
os.makedirs(os.path.dirname(os.path.abspath(SAIDA)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', use_selection=True, export_animations=False,
                          export_image_format='JPEG', export_jpeg_quality=90, export_yup=True)
print('MOCA_TRIPO', len(me.vertices), os.path.getsize(SAIDA) // 1024, 'KB')
