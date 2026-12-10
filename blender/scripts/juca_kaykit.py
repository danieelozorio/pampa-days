# Juca com o esqueleto e as animações da KayKit (Rig_Medium, CC0, Kay Lousberg).
# Parte da malha já reduzida do Juca (juca.py), deixa os braços na horizontal
# (pose T, igual ao Rig_Medium), cria o esqueleto com os mesmos nomes, hierarquia
# e orientação dos ossos da KayKit, encaixado nas juntas do Juca, pesa a malha
# por regiões e copia as animações escolhidas.
# uso: python juca_kaykit.py -- <juca_base.blend> <pasta KayKit_Character_Animations_1.1> <saida> [--previa]
import bpy, sys, os, math
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index('--') + 1:]
BASE, KK, SAIDA = args[0], args[1], args[2]
os.makedirs(SAIDA, exist_ok=True)

# animações que vão para o jogo: nome na KayKit -> nome no jogo
ANIM = {
    'Idle_A': 'parado', 'Walking_A': 'andar', 'Running_A': 'correr',
    'Idle_B': 'Idle_B', 'Walking_B': 'Walking_B', 'Jump_Full_Short': 'pular',
    'Interact': 'interagir', 'PickUp': 'colher', 'Use_Item': 'usar_item', 'Throw': 'jogar',
    'Dig': 'cavar', 'Digging': 'cavando', 'Hammering': 'martelando', 'Sawing': 'serrando',
    'Chopping': 'cortando', 'Work_A': 'trabalhar', 'Working_A': 'trabalhando',
    'Holding_A': 'segurando', 'Fishing_Cast': 'pescar_lancar', 'Fishing_Idle': 'pescar_esperar',
    'Fishing_Reeling': 'pescar_recolher', 'Fishing_Catch': 'pescar_fisgar',
    'Waving': 'acenar', 'Cheering': 'comemorar', 'Sit_Floor_Idle': 'sentado_chao',
    'Sit_Chair_Idle': 'sentado_cadeira',
}
LOOP = ['parado', 'andar', 'correr', 'Idle_B', 'Walking_B', 'cavando', 'martelando', 'serrando',
        'cortando', 'trabalhando', 'segurando', 'pescar_esperar', 'pescar_recolher', 'acenar',
        'comemorar', 'sentado_chao', 'sentado_cadeira']

bpy.ops.wm.open_mainfile(filepath=BASE)
corpo = bpy.data.objects['Juca']
for o in list(bpy.data.objects):
    if o != corpo:
        bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)
corpo.parent = None
corpo.modifiers.clear()
corpo.vertex_groups.clear()
corpo.matrix_world = Matrix.Identity(4)

def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

# ---- medidas do Juca (1,5 m, olhando para -Y)
vs = [v.co.copy() for v in corpo.data.vertices]
xmax = max(v.x for v in vs)
zmao = sum(v.z for v in vs if v.x > xmax - 0.05) / max(1, len([v for v in vs if v.x > xmax - 0.05]))
OMBRO = Vector((0.18, 0.0, 0.80))
AXILA_Z = 0.72
MAO = Vector((xmax, 0, zmao))

# ---- braços na horizontal (como a pose T da KayKit): gira o braço inteiro
# para cima em torno do ombro, com transição curta só no ombro
inclin = math.degrees(math.atan2(OMBRO.z - MAO.z, MAO.x - OMBRO.x))
def fator_braco(p):
    ax = abs(p.x)
    if p.z < 0.54:
        return 0.0
    axila = ss(AXILA_Z - 0.05, AXILA_Z, p.z) if ax < OMBRO.x + 0.06 else 1.0
    cabeca = ss(OMBRO.z + 0.08, OMBRO.z + 0.13, p.z)
    return ss(OMBRO.x - 0.04, OMBRO.x + 0.04, ax) * axila * (1 - cabeca)
def girar(p, ang):
    s = 1 if p.x >= 0 else -1
    piv = Vector((s * OMBRO.x, p.y, OMBRO.z))
    return piv + Matrix.Rotation(math.radians(-s * ang), 3, 'Y') @ (p - piv)
for v, p in zip(corpo.data.vertices, vs):
    f = fator_braco(p)
    if f > 0:
        v.co = girar(p, inclin * f)
corpo.data.update()
print('braços levantados', round(inclin, 1), 'graus')
vs = [v.co.copy() for v in corpo.data.vertices]
xmax = max(v.x for v in vs)
BZ = OMBRO.z

# ---- esqueleto da KayKit
bpy.ops.import_scene.gltf(filepath=os.path.join(KK, 'Mannequin Character/characters/Mannequin_Medium.glb'))
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o != corpo:
        bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)
arm.name = 'Esqueleto'
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# juntas do Juca: osso -> (cabeça do osso, comprimento). A direção e o giro
# (roll) de cada osso ficam iguais aos da KayKit, para as animações servirem.
Q = 0.53           # quadril (topo das pernas)
J = 0.30           # joelho
T = 0.11           # tornozelo
PX = 0.09          # afastamento das pernas
juntas = {
    'root': ((0, 0, 0), 0.2), 'hips': ((0, 0, Q + 0.03), 0.09), 'spine': ((0, 0, 0.64), 0.11),
    'chest': ((0, 0, 0.75), 0.09), 'head': ((0, 0, 0.84), 0.66),
}
for s, l in ((1, 'l'), (-1, 'r')):
    juntas.update({
        f'upperleg.{l}': ((s * PX, 0, Q), Q - J), f'lowerleg.{l}': ((s * PX, 0, J), J - T),
        f'foot.{l}': ((s * PX, 0, T), 0.11), f'toes.{l}': ((s * PX, -0.08, 0.03), 0.07),
        f'upperarm.{l}': ((s * OMBRO.x, 0, BZ), 0.19), f'lowerarm.{l}': ((s * 0.37, 0, BZ), 0.13),
        f'wrist.{l}': ((s * 0.50, 0, BZ), 0.03), f'hand.{l}': ((s * 0.53, 0, BZ), xmax - 0.53),
    })
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
for b in eb:
    b.use_connect = False
for nome, (cab, comp) in juntas.items():
    b = eb[nome]
    d = (b.tail - b.head).normalized()
    roll = b.roll
    b.head = Vector(cab)
    b.tail = Vector(cab) + d * comp
    b.roll = roll
# encaixe das ferramentas na mão (como na KayKit)
PUNHO = (0.515, -0.05, 0.79)   # centro do punho do Juca medido na malha (braço na horizontal)
for l in ('l', 'r'):
    # encaixe no meio do punho fechado, cabo da ferramenta (eixo Y) atravessando
    # o punho para a frente (polegar), como a KayKit espera
    if f'handslot.{l}' in eb:
        eb.remove(eb[f'handslot.{l}'])
    h = eb[f'hand.{l}']
    sx = 1 if l == 'l' else -1
    sl = eb.new(f'handslot.{l}')
    sl.head = Vector((sx * PUNHO[0], PUNHO[1], PUNHO[2]))
    sl.tail = sl.head + Vector((0, -0.05, 0))
    sl.align_roll(Vector((0, 0, 1)) if l == 'r' else Vector((0, 0, -1)))
    sl.parent = h
bpy.ops.object.mode_set(mode='OBJECT')

# ---- pesos por região
corpo.parent = arm
md = corpo.modifiers.new('Esqueleto', 'ARMATURE')
md.object = arm
PESCOCO = 0.84
def pesos(p):
    w = {}
    ax = abs(p.x)
    l = 'l' if p.x >= 0 else 'r'
    resto = 1.0
    # braços (horizontais, z ≈ 0,80)
    if p.z > AXILA_Z - 0.06 and p.z < BZ + 0.12:
        axila = ss(AXILA_Z - 0.05, AXILA_Z, p.z) if ax < OMBRO.x + 0.06 else 1.0
        b = ss(OMBRO.x - 0.04, OMBRO.x + 0.05, ax) * axila
        if b > 0:
            e = ss(0.35, 0.39, ax)
            m = ss(0.49, 0.53, ax)
            w[f'upperarm.{l}'] = b * (1 - e)
            w[f'lowerarm.{l}'] = b * e * (1 - m)
            w[f'hand.{l}'] = b * e * m
            resto -= b
    if resto <= 0:
        return w
    # cabeça (inclui cabelo e chapéu)
    h = ss(PESCOCO - 0.03, PESCOCO + 0.03, p.z) * resto
    if h > 0:
        w['head'] = h
        resto -= h
    # pernas
    pe = (1 - ss(Q - 0.06, Q + 0.03, p.z)) * resto
    if pe > 0:
        meio = ss(-0.03, 0.03, p.x)
        for ll, f in (('l', meio), ('r', 1 - meio)):
            if f <= 0:
                continue
            c = ss(J - 0.03, J + 0.04, p.z)
            pp = 1 - ss(T - 0.02, T + 0.03, p.z)
            dedo = ss(-0.05, -0.09, p.y) if p.z < T else 0.0
            w[f'upperleg.{ll}'] = w.get(f'upperleg.{ll}', 0) + pe * f * c
            w[f'lowerleg.{ll}'] = w.get(f'lowerleg.{ll}', 0) + pe * f * (1 - c) * (1 - pp)
            w[f'foot.{ll}'] = w.get(f'foot.{ll}', 0) + pe * f * (1 - c) * pp * (1 - dedo)
            w[f'toes.{ll}'] = w.get(f'toes.{ll}', 0) + pe * f * (1 - c) * pp * dedo
        resto -= pe
    if resto > 0:
        c = ss(0.72, 0.78, p.z)
        sp = ss(0.60, 0.66, p.z)
        w['chest'] = w.get('chest', 0) + resto * c
        w['spine'] = w.get('spine', 0) + resto * sp * (1 - c)
        w['hips'] = w.get('hips', 0) + resto * (1 - sp) * (1 - c)
    return w
grupos = {b.name: corpo.vertex_groups.new(name=b.name) for b in arm.data.bones}
for v in corpo.data.vertices:
    for nome, peso in pesos(v.co).items():
        if peso > 0.001:
            grupos[nome].add([v.index], peso, 'REPLACE')
print('vertices sem peso', sum(1 for v in corpo.data.vertices if not v.groups))

# ---- animações da KayKit
arquivos = ['MovementBasic', 'General', 'Tools', 'Simulation']
for f in arquivos:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(KK, f'Animations/gltf/Rig_Medium/Rig_Medium_{f}.glb'))
    for o in set(bpy.data.objects) - antes:
        bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.actions):
    if a.name in ANIM:
        a.name = ANIM[a.name]
        a.use_fake_user = True
    else:
        bpy.data.actions.remove(a)
print('animações', sorted(a.name for a in bpy.data.actions))

# ---- braços retos no parado/andar/correr (pedido do Ozório): baixa mais o
# braço e endireita o cotovelo, mantendo o balanço da animação
from mathutils import Quaternion, Matrix
BRACO_EXTRA = 26     # graus a mais para baixo
COTOVELO = 0.15      # quanto da dobra do cotovelo fica (0 = reto)
def curvas(a):
    try:
        return a.fcurves
    except Exception:
        return [f for l in a.layers for st in l.strips for cb in st.channelbags for f in cb.fcurves]
BAIXO = 82           # graus abaixo da horizontal (braço quase colado ao corpo)
BALANCO_MAX = 30     # balanço para frente/trás, em graus
GINGA = {'andar': (1.0, 35), 'correr': (1.3, 50), 'Walking_B': (1.0, 35)}   # (fator da perna, limite)
def corrigir(a):
    """Braço reto para baixo: refaz a rotação do upperarm no espaço do
    esqueleto (só guarda o balanço frente/trás da animação original) e
    quase zera a dobra do cotovelo."""
    fc = {}
    for f in curvas(a):
        fc[(f.data_path, f.array_index)] = f
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = a
    if a.slots:
        ad.action_slot = a.slots[0]
    sc = bpy.context.scene
    for l in ('l', 'r'):
        s = 1 if l == 'l' else -1
        osso = f'upperarm.{l}'
        cs = [fc.get((f'pose.bones["{osso}"].rotation_quaternion', i)) for i in range(4)]
        if None in cs:
            continue
        b = arm.data.bones[osso]
        pb = arm.pose.bones[osso]
        rest = b.matrix_local.to_3x3()
        rest_pai = b.parent.matrix_local.to_3x3()
        baixa = Matrix.Rotation(math.radians(s * BAIXO), 3, 'Y')
        novos = []
        for k in range(len(cs[0].keyframe_points)):
            fr = cs[0].keyframe_points[k].co[0]
            sc.frame_set(int(round(fr)))
            bpy.context.view_layer.update()
            if a.name in GINGA:
                # braço vai contra a perna do mesmo lado (perna atrás, braço à frente)
                dl = arm.pose.bones[f'upperleg.{l}'].matrix.to_3x3().col[1].normalized()
                th = math.atan2(dl.y, -dl.z)
                bal = -GINGA[a.name][0] * th
                lim = math.radians(GINGA[a.name][1])
            else:
                d = pb.matrix.to_3x3().col[1].normalized()
                bal = math.atan2(d.y, -d.z) if d.z < 0.3 else 0.0
                lim = math.radians(BALANCO_MAX)
            bal = max(-lim, min(lim, bal))
            des = Matrix.Rotation(bal, 3, 'X') @ baixa @ rest
            pai = pb.parent.matrix.to_3x3()
            base = (pai @ rest_pai.inverted() @ rest).inverted() @ des
            novos.append(base.to_quaternion().normalized())
        for k, q2 in enumerate(novos):
            for i in range(4):
                kp = cs[i].keyframe_points[k]
                kp.co[1] = kp.handle_left[1] = kp.handle_right[1] = q2[i]
        cs2 = [fc.get((f'pose.bones["lowerarm.{l}"].rotation_quaternion', i)) for i in range(4)]
        if None not in cs2:
            for k in range(len(cs2[0].keyframe_points)):
                q = Quaternion([c.keyframe_points[k].co[1] for c in cs2])
                q2 = Quaternion().slerp(q, COTOVELO).normalized()
                for i in range(4):
                    kp = cs2[i].keyframe_points[k]
                    kp.co[1] = kp.handle_left[1] = kp.handle_right[1] = q2[i]
        for c in cs + (cs2 if None not in cs2 else []):
            c.update()
    ad.action = None
for nome in ('parado', 'andar', 'correr', 'Idle_B', 'Walking_B'):
    corrigir(bpy.data.actions[nome])

arm.animation_data_create()
for a in sorted(bpy.data.actions, key=lambda x: x.name):
    tr = arm.animation_data.nla_tracks.new()
    tr.name = a.name
    st = tr.strips.new(a.name, int(a.frame_range[0]), a)
    if a.slots:
        try:
            st.action_slot = a.slots[0]
        except Exception as e:
            print('slot', e)
    tr.mute = True
arm.animation_data.action = None

bpy.context.scene.render.fps = 30
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'juca.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'juca.glb'), export_format='GLB', export_yup=True,
                          export_apply=False, export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='JPEG', export_jpeg_quality=88, export_cameras=False,
                          export_lights=False, export_skins=True, export_def_bones=False,
                          export_force_sampling=True)
print('ok')

if '--previa' in sys.argv:
    sys.path.insert(0, '/home/claude/blender')
    from lib import render_previa
    def mostrar(nome, quadro, arq, yaw=35):
        for tr in arm.animation_data.nla_tracks:
            tr.mute = True
        arm.animation_data.action = bpy.data.actions[nome]
        if bpy.data.actions[nome].slots:
            arm.animation_data.action_slot = bpy.data.actions[nome].slots[0]
        bpy.context.scene.frame_set(quadro)
        render_previa(os.path.join(SAIDA, arq), alvo=(0, 0, 0.75), dist=4.2, yaw=yaw, pitch=12, tam=(500, 600))
    for nome, q in (('parado', 1), ('andar', 8), ('correr', 6), ('cavando', 20), ('colher', 25), ('pescar_lancar', 20)):
        mostrar(nome, q, f'kk_{nome}.png')
