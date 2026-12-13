"""Cachorro do Tripo: o esqueleto de quadrúpede da ovelha (ovelha/ovelha.py) medido
para cada cachorro (CAES: pastor adulto, Pingo e filhote). Animações parado (abana o rabo), pastar (fareja o chão),
olhar, andar e galope. uso: python cao_rig.py -- modelo.blend saida adulto|pingo|filhote [--previa]"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion
args = sys.argv[sys.argv.index('--') + 1:]
BASE, SAIDA = args[0], args[1]
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BASE)
corpo = bpy.data.objects['Cao']
P = np.array([v.co[:] for v in corpo.data.vertices])

def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

# ---- medidas (vaca olhando para -Y; esquerda dela = +X)
CAES = {
    # adulto: pastor alemão de 0,8 m (pintar_adulto.py)
    'adulto': dict(ZB=0.22, YC=0.27, SEM={'mao.l': (0.088, -0.30), 'mao.r': (-0.085, -0.30), 'pata.l': (0.105, 0.16), 'pata.r': (-0.10, 0.16)},
                   HC=(0.0, -.42, .58), HZ=.55, CAB=(.17, .26, .10, .17, .38, .46), YPERNA=-0.42, JOELHO=0.11, CASCO=0.04, RABO_Z=None,
                   OSSOS=dict(corpo=((0, 0.20, 0.40), (0, -0.20, 0.45)), pescoco=((0, -0.20, 0.45), (0, -0.33, 0.56)),
                              cabeca=((0, -0.33, 0.56), (0, -0.58, 0.58)), cauda1=((0, 0.27, 0.38), (0, 0.40, 0.24)),
                              cauda2=((0, 0.40, 0.24), (0, 0.58, 0.22))), B=(.37, .43), ALVO=.4, DIST=3),
    # pingo: o cachorro peludo do sítio, 0,5 m, rabo para cima
    'pingo': dict(ZB=0.12, YC=0.25, SEM={'mao.l': (0.075, -0.14), 'mao.r': (-0.072, -0.14), 'pata.l': (0.088, 0.19), 'pata.r': (-0.085, 0.19)},
                  HC=(0.0, -.27, .37), HZ=.8, CAB=(.13, .19, .07, .12, .24, .30), YPERNA=-0.30, JOELHO=0.06, CASCO=0.025, RABO_Z=.27,
                  OSSOS=dict(corpo=((0, 0.20, 0.28), (0, -0.15, 0.32)), pescoco=((0, -0.15, 0.32), (0, -0.22, 0.38)),
                             cabeca=((0, -0.22, 0.38), (0, -0.36, 0.36)), cauda1=((0, 0.25, 0.33), (0, 0.31, 0.40)),
                             cauda2=((0, 0.31, 0.40), (0, 0.36, 0.43))), B=(.29, .33), ALVO=.25, DIST=2),
    # filhote de pastor alemão, 0,45 m (um pouco torto para a esquerda dele)
    'filhote': dict(ZB=0.13, YC=0.22, SEM={'mao.l': (0.025, -0.13), 'mao.r': (-0.06, -0.12), 'pata.l': (0.10, 0.15), 'pata.r': (-0.025, 0.12)},
                    HC=(-.02, -.25, .32), HZ=.8, CAB=(.11, .17, .06, .11, .17, .23), YPERNA=-0.30, JOELHO=0.065, CASCO=0.025, RABO_Z=None,
                    OSSOS=dict(corpo=((-.02, 0.18, 0.18), (-.02, -0.13, 0.22)), pescoco=((-.02, -0.13, 0.22), (-.02, -0.20, 0.30)),
                               cabeca=((-.02, -0.20, 0.30), (-.02, -0.33, 0.30)), cauda1=((-.02, 0.20, 0.17), (-.02, 0.26, 0.13)),
                               cauda2=((-.02, 0.26, 0.13), (-.02, 0.31, 0.09))), B=(.25, .28), ALVO=.22, DIST=1.8),
}
NOME = args[2]
K = CAES[NOME]
ZB = K['ZB']; Y_CAUDA = K['YC']; SEMENTES = K['SEM']; HC = np.array(K['HC'])
SINO = None
def eh_perna(p):
    return p[2] < ZB + 0.06 and p[1] > K['YPERNA'] and not (p[1] > Y_CAUDA - 0.02)
# linha central de cada perna, por faixa de altura
ZS = np.arange(0.03, ZB + 0.06, 0.03)
centro = {}
pernas = P[[eh_perna(p) for p in P]]
for nome, s in SEMENTES.items():
    c = np.array(s, float); linha = []
    for z in ZS:
        fx = pernas[np.abs(pernas[:, 2] - z) < 0.04]
        if len(fx):
            d = np.linalg.norm(fx[:, :2] - c, axis=1)
            perto = fx[d < 0.12]
            if len(perto):
                c = 0.5 * c + 0.5 * perto[:, :2].mean(0)
        linha.append(c.copy())
    centro[nome] = np.array(linha)
    print(nome, 'chão', centro[nome][0].round(3), 'topo', centro[nome][-1].round(3))
def centro_em(nome, z):
    return np.array([np.interp(z, ZS, centro[nome][:, i]) for i in (0, 1)])
CX = 0.0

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
for n_, pai_ in (('corpo', 'raiz'), ('pescoco', 'corpo'), ('cabeca', 'pescoco'), ('cauda1', 'corpo'), ('cauda2', 'cauda1')):
    osso(n_, *K['OSSOS'][n_], pai_)
JOELHO = K['JOELHO']; CASCO = K['CASCO']
for nome in SEMENTES:
    t = centro_em(nome, ZB); j = centro_em(nome, JOELHO); c = centro_em(nome, CASCO); f = centro_em(nome, 0.0)
    osso(f'coxa.{nome}', (t[0], t[1], ZB + 0.04), (j[0], j[1], JOELHO), 'raiz')
    osso(f'canela.{nome}', (j[0], j[1], JOELHO), (c[0], c[1], CASCO), f'coxa.{nome}')
    osso(f'casco.{nome}', (c[0], c[1], CASCO), (f[0], f[1] - 0.04, 0.0), f'canela.{nome}')
bpy.ops.object.mode_set(mode='OBJECT')

# ---- pesos por região (heat weights falha em malha de IA)
def pesos(p):
    w = {}; resto = 1.0
    x, y, z = p
    # pernas
    if eh_perna(p):
        k = 1 - ss(ZB - ZB * .27, ZB + ZB * .18, z)
        if k > 0:
            dist = {n: np.linalg.norm(np.array((x, y)) - centro_em(n, z)) for n in SEMENTES}
            n = min(dist, key=dist.get)
            jo = ss(JOELHO - JOELHO * .35, JOELHO + JOELHO * .35, z)
            ca = 1 - ss(CASCO * .6, CASCO * 1.4, z)
            w[f'coxa.{n}'] = k * jo
            w[f'canela.{n}'] = k * (1 - jo) * (1 - ca)
            w[f'casco.{n}'] = k * (1 - jo) * ca
            resto -= k
    if resto <= 0: return w
    # rabo
    r = ss(Y_CAUDA - 0.02, Y_CAUDA + 0.03, y) * (ss(K['RABO_Z'], K['RABO_Z'] + .04, z) if K['RABO_Z'] else 1 - ss(0.40, 0.44, z)) * resto
    if r > 0:
        b = ss(*K['B'], y)
        w['cauda1'] = r * (1 - b); w['cauda2'] = r * b
        resto -= r
    # cabeça e pescoço
    # cabeça: bola em volta do centro medido (inclui orelhas e topete)
    d = np.linalg.norm((np.array(p) - HC) * [1, 1, K['HZ']])
    c0, c1, h0, h1, z0, z1 = K['CAB']
    pc = (1 - ss(c0, c1, d)) * ss(z0, z1, z) * resto
    if pc > 0:
        h = 1 - ss(h0, h1, d)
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
    topo = b.head_local; casco = arm.data.bones[f'casco.{n}'].tail_local + Vector((0, 0.04, 0))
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
    d['corpo'] = ('loc', Vector((0, 0.005 * S(t), 0)))   # respiração (y local = ao longo do osso)
    d['pescoco'] = rx('pescoco', 3 * S(t, 1, 0.1))
    d['cabeca'] = rx('cabeca', 4 * S(t, 1, 0.3))
    d['cauda1'] = rx('cauda1', 25 * S(t, 6), 'Z')   # abana o rabo
    d['cauda2'] = rx('cauda2', 20 * S(t, 6, 0.15), 'Z')
    return d
def pastar(t):
    d = pernas_em_pe()
    d['pescoco'] = rx('pescoco', 24 + 3 * S(t, 2))   # fareja o chão
    d['cabeca'] = rx('cabeca', 10 + 4 * S(t, 6))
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
                  A=22, joelho=35, casco=0, bob=0.02, cabeca=4, tronco=0)
def galope(t):
    return marcha(t, {'pata.r': 0.0, 'pata.l': 0.1, 'mao.r': 0.45, 'mao.l': 0.55},
                  A=24, joelho=60, casco=0, bob=0.06, cabeca=9, tronco=6)
def olhar(t):
    # vira a cabeça para o lado (como veio do Tripo), espera e volta
    d = parado(t * 2 % 1)
    k = ss(0.08, 0.28, t) * (1 - ss(0.62, 0.82, t))
    d['pescoco'] = rx('pescoco', 28 * k, 'Z')
    d['cabeca'] = rx('cabeca', 34 * k + 3 * S(t, 2) * k, 'Z')
    return d
acoes = [acao('parado', 60, parado), acao('pastar', 60, pastar), acao('olhar', 150, olhar),
         acao('andar', 30, andar), acao('galope', 18, galope)]
# sobe/desce do corpo no andar e no galope (loc no osso raiz move tudo: usa
# o corpo, que não carrega as pernas)
for a, bob, k in ((acoes[3], 0.02, 2), (acoes[4], 0.05, 1)):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, NOME + '.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, NOME + '.glb'), export_format='GLB', export_yup=True,
                          export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='NONE', export_cameras=False,
                          export_lights=False, export_skins=True, export_force_sampling=True)
print('ok')

if '--previa' in sys.argv:
    sys.path.insert(0, '/home/claude/pampa-days/blender/scripts'); import lib
    for a, fr in (('parado', 1), ('pastar', 15), ('olhar', 70), ('andar', 8), ('galope', 4), ('galope', 12)):
        arm.animation_data.action = bpy.data.actions[a]
        arm.animation_data.action_slot = bpy.data.actions[a].slots[0]
        bpy.context.scene.frame_set(fr)
        lib.render_previa(os.path.join(SAIDA, f'p_{a}_{fr}.png'), alvo=(0, 0, K['ALVO']), dist=K['DIST'], yaw=90, pitch=8, tam=(420, 380))
