"""Galinha do Tripo: esqueleto de ave (corpo, pescoço, cabeça, rabo, duas pernas)
com pesos por região e animações parado, pastar (ciscar e bicar), olhar e andar.
Entrada: base.blend (malha 'Galinha', olhando para -Y, 0,6 m, UV da g_cor).
uso: python galinha_rig.py -- base.blend saida [--previa]"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion
args = sys.argv[sys.argv.index('--') + 1:]
BASE, SAIDA = args[0], args[1]
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BASE)
corpo = bpy.data.objects['Galinha']
def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)
MX = -0.015                       # meio da galinha em x
HC = np.array([-.02, -.17, .48])  # centro da cabeça (entre crista e bico)
PERNA = {'l': 0.065, 'r': -0.085}
bpy.ops.object.armature_add(location=(0, 0, 0))
arm = bpy.context.active_object; arm.name = 'Esqueleto'; arm.data.name = 'Esqueleto'
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones; eb.remove(eb[0])
def osso(nome, a, b, pai=None):
    o = eb.new(nome); o.head = Vector(a); o.tail = Vector(b); o.roll = 0
    if pai: o.parent = eb[pai]
osso('raiz', (0, 0, 0), (0, -0.2, 0))
osso('corpo', (MX, 0.02, 0.16), (MX, -0.10, 0.30), 'raiz')
osso('pescoco', (MX, -0.10, 0.34), (MX, -0.16, 0.44), 'corpo')
osso('cabeca', (MX, -0.16, 0.44), (MX, -0.29, 0.44), 'pescoco')
osso('cauda', (MX, 0.12, 0.30), (MX, 0.24, 0.46), 'corpo')
for n, x in PERNA.items():
    osso(f'coxa.{n}', (x, -0.03, 0.15), (x, -0.02, 0.045), 'raiz')
    osso(f'pe.{n}', (x, -0.02, 0.045), (x + (0.02 if n == 'l' else 0.0), -0.10, 0.0), f'coxa.{n}')
bpy.ops.object.mode_set(mode='OBJECT')
def pesos(p):
    x, y, z = p; w = {}; resto = 1.0
    k = 1 - ss(0.10, 0.155, z)
    if k > 0:
        n = 'l' if x > MX else 'r'
        pe = 1 - ss(0.03, 0.06, z)
        w[f'coxa.{n}'] = k * (1 - pe); w[f'pe.{n}'] = k * pe; resto -= k
    if resto <= 0: return w
    c = ss(0.07, 0.15, y) * ss(0.26, 0.34, z) * resto
    if c > 0: w['cauda'] = c; resto -= c
    d = np.linalg.norm(np.array(p) - HC)
    pc = (1 - ss(0.13, 0.20, d)) * ss(0.30, 0.38, z) * ss(-0.02, -0.08, y) * resto
    if pc > 0:
        h = 1 - ss(0.08, 0.13, d)
        w['pescoco'] = pc * (1 - h); w['cabeca'] = pc * h; resto -= pc
    if resto > 0: w['corpo'] = resto
    return w
grupos = {b.name: corpo.vertex_groups.new(name=b.name) for b in arm.data.bones}
for v in corpo.data.vertices:
    for n, f in pesos(tuple(v.co)).items():
        if f > 1e-4: grupos[n].add([v.index], f, 'REPLACE')
corpo.modifiers.new('Esqueleto', 'ARMATURE').object = arm
corpo.parent = arm
bpy.context.scene.render.fps = 30
for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
def r(nome, graus, eixo='X'):
    M = arm.data.bones[nome].matrix_local.to_3x3()
    return (M.inverted() @ Matrix.Rotation(math.radians(graus), 3, eixo) @ M).to_quaternion()
def loc(nome, v):   # deslocamento em coordenadas do mundo
    M = arm.data.bones[nome].matrix_local.to_3x3()
    return ('loc', M.inverted() @ Vector(v))
def acao(nome, quadros, pose):
    a = bpy.data.actions.new(nome)
    arm.animation_data_create(); arm.animation_data.action = a
    for f in range(quadros + 1):
        for on, val in pose(f / quadros).items():
            pb = arm.pose.bones[on]
            if isinstance(val, tuple):
                pb.location = val[1]; pb.keyframe_insert('location', frame=f + 1)
            else:
                pb.rotation_quaternion = val; pb.keyframe_insert('rotation_quaternion', frame=f + 1)
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion(); pb.location = Vector()
    return a
def S(t, k=1, f=0.0): return math.sin(2 * math.pi * (k * t + f))
def degrau(t, marcas, dur=0.06):   # vira rápido (galinha mexe a cabeça aos trancos)
    v = 0.0
    for t0, alvo in marcas:
        v += (alvo - v) * ss(t0, t0 + dur, t)
    return v
def pernas(a=0.0, b=0.0):
    return {'coxa.l': r('coxa.l', a), 'coxa.r': r('coxa.r', b), 'pe.l': r('pe.l', -a * .5), 'pe.r': r('pe.r', -b * .5)}
def parado(t):
    d = pernas()
    d['corpo'] = r('corpo', 1.5 * S(t, 2))
    d['pescoco'] = r('pescoco', degrau(t, [(.2, 8), (.45, -4), (.7, 0)]))
    d['cabeca'] = r('cabeca', degrau(t, [(.15, 20), (.4, -15), (.65, 0)]), 'Z')
    d['cauda'] = r('cauda', 4 * S(t, 2, .2))
    return d
def pastar(t):
    # inclina, bica duas vezes, cisca com o pé, levanta
    d = pernas()
    inc = ss(0.0, 0.15, t) * (1 - ss(0.8, 0.95, t))
    bica = sum(math.exp(-((t - c) / 0.035) ** 2) for c in (0.3, 0.45, 0.62))
    d['corpo'] = r('corpo', 24 * inc)
    d['pescoco'] = r('pescoco', (8 + 18 * bica) * inc)
    d['cabeca'] = r('cabeca', (4 + 10 * bica) * inc)
    d['cauda'] = r('cauda', -10 * inc)
    cis = math.sin(math.pi * ss(0.68, 0.8, t))
    d['coxa.r'] = r('coxa.r', -25 * cis); d['pe.r'] = r('pe.r', 20 * cis)
    return d
def olhar(t):
    d = parado(t * 2 % 1)
    d['cabeca'] = r('cabeca', degrau(t, [(.1, 45), (.35, 40), (.5, -35), (.75, 0)], .05), 'Z')
    d['pescoco'] = r('pescoco', degrau(t, [(.1, 10), (.5, 10), (.75, 0)]), 'Z')
    return d
def andar(t):
    a = 28 * S(t); lev = max(0.0, S(t, 1, .25)); lev2 = max(0.0, S(t, 1, .75))
    d = {'coxa.l': r('coxa.l', a - 10 * lev), 'coxa.r': r('coxa.r', -a - 10 * lev2),
         'pe.l': r('pe.l', 30 * lev), 'pe.r': r('pe.r', 30 * lev2)}
    d['raiz'] = ('loc', Vector())
    d['corpo'] = r('corpo', 6 * S(t, 1), 'Y')
    # cabeça vai para a frente e volta duas vezes por passo
    d['pescoco'] = r('pescoco', 10 + 12 * S(t, 2))
    d['cabeca'] = r('cabeca', -10 - 12 * S(t, 2))
    d['cauda'] = r('cauda', 6 * S(t, 1, .2), 'Z')
    return d
acoes = [acao('parado', 60, parado), acao('pastar', 75, pastar), acao('olhar', 90, olhar), acao('andar', 20, andar)]
arm.animation_data.action = acoes[3]
pb = arm.pose.bones['corpo']
for f in range(21):
    pb.location = arm.data.bones['corpo'].matrix_local.to_3x3().inverted() @ Vector((0, 0, 0.015 * abs(math.sin(2 * math.pi * f / 20))))
    pb.keyframe_insert('location', frame=f + 1)
pb.location = Vector()
arm.animation_data.action = None
for a in acoes:
    tr = arm.animation_data.nla_tracks.new(); tr.name = a.name
    st = tr.strips.new(a.name, 1, a)
    if a.slots: st.action_slot = a.slots[0]
    tr.mute = True
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'galinha.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'galinha.glb'), export_format='GLB', export_yup=True,
                          export_animations=True, export_animation_mode='NLA_TRACKS', export_image_format='NONE',
                          export_cameras=False, export_lights=False, export_skins=True, export_force_sampling=True)
print('ok')
if '--previa' in sys.argv:
    sys.path.insert(0, '/home/claude/pampa-days/blender/scripts'); import lib
    for a, fr in (('parado', 20), ('pastar', 25), ('pastar', 35), ('olhar', 25), ('andar', 6), ('andar', 16)):
        arm.animation_data.action = bpy.data.actions[a]
        arm.animation_data.action_slot = bpy.data.actions[a].slots[0]
        bpy.context.scene.frame_set(fr)
        lib.render_previa(os.path.join(SAIDA, f'p_{a}_{fr}.png'), alvo=(0, 0, 0.3), dist=2.2, yaw=90, pitch=8, tam=(320, 300))
