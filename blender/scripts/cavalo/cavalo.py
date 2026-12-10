"""Cavalo crioulo: esqueleto de quadrúpede, pesos por região e animações
(parado, pastar, andar, galope). Entrada: base.blend (malha já separada da
folha do Tripo, alinhada, 1,55 m e com textura 1K própria; ver base.py).
uso: python cavalo.py -- <base.blend> <saida> [--previa]"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion
args = sys.argv[sys.argv.index('--') + 1:]
BASE, SAIDA = args[0], args[1]
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BASE)
corpo = bpy.data.objects['Cavalo']
P = np.array([v.co[:] for v in corpo.data.vertices])

def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

# ---- medidas (cavalo olhando para -Y; esquerda dele = +X)
ZB = 0.58          # barriga: abaixo disso são as pernas
Y_CAUDA = 0.72     # atrás disso, abaixo de 0,85 m, é rabo
SEMENTES = {'mao.l': (0.10, -0.55), 'mao.r': (-0.25, -0.35),
            'pata.l': (0.25, 0.25), 'pata.r': (-0.25, 0.55)}
def eh_perna(p):
    return p[2] < ZB + 0.06 and not (p[1] > Y_CAUDA - 0.04 and p[0] < 0.05)
# linha central de cada perna, por faixa de altura
ZS = np.arange(0.03, ZB + 0.06, 0.05)
centro = {}
pernas = P[[eh_perna(p) for p in P]]
for nome, s in SEMENTES.items():
    c = np.array(s, float); linha = []
    for z in ZS:
        fx = pernas[np.abs(pernas[:, 2] - z) < 0.04]
        if len(fx):
            d = np.linalg.norm(fx[:, :2] - c, axis=1)
            perto = fx[d < 0.14]
            if len(perto):
                c = 0.5 * c + 0.5 * perto[:, :2].mean(0)
        linha.append(c.copy())
    centro[nome] = np.array(linha)
    print(nome, 'chão', centro[nome][0].round(3), 'topo', centro[nome][-1].round(3))
def centro_em(nome, z):
    return np.array([np.interp(z, ZS, centro[nome][:, i]) for i in (0, 1)])
cauda = P[(P[:, 1] > Y_CAUDA) & (P[:, 2] < 0.85)]
CX = float(cauda[:, 0].mean())
print('rabo x', round(CX, 3), 'y', cauda[:, 1].min().round(3), cauda[:, 1].max().round(3))

# ---- esqueleto
bpy.ops.object.armature_add(location=(0, 0, 0))
arm = bpy.context.active_object; arm.name = 'Esqueleto'; arm.data.name = 'Esqueleto'
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
eb.remove(eb[0])
def osso(nome, a, b, pai=None):
    o = eb.new(nome); o.head = Vector(a); o.tail = Vector(b); o.roll = 0
    if pai: o.parent = eb[pai]
    return o
osso('raiz', (0, 0, 0), (0, -0.3, 0))
osso('corpo', (0, 0.35, 0.78), (0, -0.30, 0.82), 'raiz')
osso('pescoco', (0, -0.42, 0.88), (0, -0.85, 1.20), 'corpo')
osso('cabeca', (0, -0.85, 1.20), (0, -1.20, 1.05), 'pescoco')
osso('cauda1', (CX, 0.72, 0.78), (CX, 0.95, 0.55), 'corpo')
osso('cauda2', (CX, 0.95, 0.55), (CX, 1.10, 0.25), 'cauda1')
JOELHO = 0.30
for nome in SEMENTES:
    t = centro_em(nome, ZB); j = centro_em(nome, JOELHO); c = centro_em(nome, 0.08); f = centro_em(nome, 0.0)
    osso(f'coxa.{nome}', (t[0], t[1], ZB + 0.04), (j[0], j[1], JOELHO), 'raiz')
    osso(f'canela.{nome}', (j[0], j[1], JOELHO), (c[0], c[1], 0.08), f'coxa.{nome}')
    osso(f'casco.{nome}', (c[0], c[1], 0.08), (f[0], f[1] - 0.06, 0.0), f'canela.{nome}')
bpy.ops.object.mode_set(mode='OBJECT')

# ---- pesos por região (heat weights falha em malha de IA)
def pesos(p):
    w = {}; resto = 1.0
    x, y, z = p
    # pernas
    if eh_perna(p):
        k = 1 - ss(ZB - 0.12, ZB + 0.06, z)
        if k > 0:
            dist = {n: np.linalg.norm(np.array((x, y)) - centro_em(n, z)) for n in SEMENTES}
            n = min(dist, key=dist.get)
            jo = ss(JOELHO - 0.04, JOELHO + 0.04, z)
            ca = 1 - ss(0.05, 0.11, z)
            w[f'coxa.{n}'] = k * jo
            w[f'canela.{n}'] = k * (1 - jo) * (1 - ca)
            w[f'casco.{n}'] = k * (1 - jo) * ca
            resto -= k
    if resto <= 0: return w
    # rabo
    r = ss(Y_CAUDA - 0.05, Y_CAUDA + 0.03, y) * (1 - ss(0.85, 0.95, z)) * resto
    if r > 0:
        b = ss(0.88, 1.0, y)
        w['cauda1'] = r * (1 - b); w['cauda2'] = r * b
        resto -= r
    # cabeça e pescoço
    pc = ss(-0.48, -0.60, y) * ss(0.70, 0.82, z) * resto
    if pc > 0:
        h = ss(-0.88, -0.98, y)
        w['pescoco'] = pc * (1 - h); w['cabeca'] = pc * h
        resto -= pc
    if resto > 0:
        w['corpo'] = w.get('corpo', 0) + resto
    return w
grupos = {b.name: corpo.vertex_groups.new(name=b.name) for b in arm.data.bones}
for v in corpo.data.vertices:
    for n, f in pesos(tuple(v.co)).items():
        if f > 1e-4: grupos[n].add([v.index], f, 'REPLACE')
mod = corpo.modifiers.new('Esqueleto', 'ARMATURE'); mod.object = arm
corpo.parent = arm

# ---- animações
FPS = 30
bpy.context.scene.render.fps = FPS
for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
def rx(nome, graus, eixo='X'):
    M = arm.data.bones[nome].matrix_local.to_3x3()
    R = Matrix.Rotation(math.radians(graus), 3, eixo)
    return (M.inverted() @ R @ M).to_quaternion()
# ângulo que deixa cada perna em pé (casco embaixo do ombro/quadril)
RETA = {}
for n in SEMENTES:
    b = arm.data.bones[f'coxa.{n}']
    topo = b.head_local; casco = arm.data.bones[f'casco.{n}'].tail_local + Vector((0, 0.06, 0))
    RETA[n] = -math.degrees(math.atan2(casco.y - topo.y, topo.z - casco.z))
    print('endireitar', n, round(RETA[n], 1))
def acao(nome, quadros, pose):
    a = bpy.data.actions.new(nome)
    arm.animation_data_create(); arm.animation_data.action = a
    for f in range(quadros + 1):
        t = f / quadros
        for osso_n, val in pose(t).items():
            pb = arm.pose.bones[osso_n]
            if isinstance(val, tuple) and val[0] == 'loc':
                pb.location = val[1]; pb.keyframe_insert('location', frame=f + 1)
            else:
                pb.rotation_quaternion = val; pb.keyframe_insert('rotation_quaternion', frame=f + 1)
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion(); pb.location = Vector()
    return a
def S(t, k=1, fase=0.0): return math.sin(2 * math.pi * (k * t + fase))
def C(t, k=1, fase=0.0): return math.cos(2 * math.pi * (k * t + fase))
def pernas_em_pe(extra=None):
    d = {}
    for n in SEMENTES:
        ex = (extra or {}).get(n, (0, 0, 0))
        d[f'coxa.{n}'] = rx(f'coxa.{n}', RETA[n] + ex[0])
        d[f'canela.{n}'] = rx(f'canela.{n}', ex[1])
        d[f'casco.{n}'] = rx(f'casco.{n}', ex[2])
    return d
def parado(t):
    d = pernas_em_pe()
    d['corpo'] = ('loc', Vector((0, 0.006 * S(t), 0)))   # respiração (y local = ao longo do osso)
    d['pescoco'] = rx('pescoco', 3 * S(t, 1, 0.1))
    d['cabeca'] = rx('cabeca', 4 * S(t, 1, 0.3))
    d['cauda1'] = rx('cauda1', 12 * S(t, 2), 'Z')
    d['cauda2'] = rx('cauda2', 10 * S(t, 2, 0.15), 'Z')
    return d
def pastar(t):
    d = pernas_em_pe()
    d['pescoco'] = rx('pescoco', 52 + 3 * S(t, 2))
    d['cabeca'] = rx('cabeca', 28 + 4 * S(t, 4))
    d['cauda1'] = rx('cauda1', 12 * S(t, 2, 0.3), 'Z')
    d['cauda2'] = rx('cauda2', 10 * S(t, 2, 0.45), 'Z')
    return d
def marcha(t, fases, A, joelho, casco, bob, cabeca, tronco):
    ex = {}
    for n, ph in fases.items():
        sw = C(t, 1, ph)                 # >0 perna atrás, <0 perna na frente
        sobe = max(0.0, S(t, 1, ph))     # perna indo para a frente: no ar
        dob = joelho * sobe
        # mão (dianteira) dobra o joelho para trás; pata (traseira) dobra o jarrete
        if n.startswith('mao'):
            ex[n] = (A * sw - 0.3 * dob, dob, -0.4 * dob)
        else:
            ex[n] = (A * sw - 0.5 * dob, dob * 0.9, -0.3 * dob)
    d = pernas_em_pe(ex)
    d['raiz'] = ('loc', Vector((0, 0, 0)))
    d['corpo'] = rx('corpo', tronco * S(t, 1, 0.1))
    d['pescoco'] = rx('pescoco', cabeca * S(t, 2 if tronco == 0 else 1, 0.2))
    d['cabeca'] = rx('cabeca', 0.5 * cabeca * S(t, 2, 0.35))
    d['cauda1'] = rx('cauda1', -15 + 8 * S(t, 2), 'X')
    d['cauda2'] = rx('cauda2', 10 * S(t, 1, 0.2), 'Z')
    return d
def andar(t):
    return marcha(t, {'pata.l': 0.0, 'mao.l': 0.25, 'pata.r': 0.5, 'mao.r': 0.75},
                  A=16, joelho=40, casco=0, bob=0.02, cabeca=4, tronco=0)
def galope(t):
    return marcha(t, {'pata.r': 0.0, 'pata.l': 0.1, 'mao.r': 0.45, 'mao.l': 0.55},
                  A=24, joelho=60, casco=0, bob=0.06, cabeca=9, tronco=6)
acoes = [acao('parado', 60, parado), acao('pastar', 60, pastar),
         acao('andar', 30, andar), acao('galope', 18, galope)]
# sobe/desce do corpo no andar e no galope (loc no osso raiz move tudo: usa
# o corpo, que não carrega as pernas)
for a, bob, k in ((acoes[2], 0.025, 2), (acoes[3], 0.07, 1)):
    arm.animation_data.action = a
    n = int(a.frame_range[1]) - 1
    for f in range(n + 1):
        t = f / n
        pb = arm.pose.bones['corpo']
        # y local do osso corpo aponta para a frente; z local ≈ para cima
        pb.location = Vector((0, 0, bob * (0.5 + 0.5 * C(t, k))))
        pb.keyframe_insert('location', frame=f + 1)
    pb.location = Vector()
arm.animation_data.action = None
for a in acoes:
    tr = arm.animation_data.nla_tracks.new(); tr.name = a.name
    st = tr.strips.new(a.name, 1, a)
    if a.slots:
        st.action_slot = a.slots[0]
    tr.mute = True
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'cavalo.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'cavalo.glb'), export_format='GLB', export_yup=True,
                          export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='JPEG', export_jpeg_quality=88, export_cameras=False,
                          export_lights=False, export_skins=True, export_force_sampling=True)
print('ok')

if '--previa' in sys.argv:
    sys.path.insert(0, '/home/claude/blender'); import lib
    for a, fr in (('parado', 1), ('pastar', 15), ('andar', 8), ('andar', 23), ('galope', 4), ('galope', 12)):
        arm.animation_data.action = bpy.data.actions[a]
        arm.animation_data.action_slot = bpy.data.actions[a].slots[0]
        bpy.context.scene.frame_set(fr)
        lib.render_previa(os.path.join(SAIDA, f'p_{a}_{fr}.png'), alvo=(0, 0, 0.7), dist=6, yaw=90, pitch=8, tam=(420, 380))
