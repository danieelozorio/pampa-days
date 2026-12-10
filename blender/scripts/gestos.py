"""Gestos com ferramenta do Juca, com as duas mãos (pedido do Ozório 2026-12-10):
golpe (machado/picareta erguidos acima da cabeça e golpe), martelar (de cima
para baixo), serrar (vai e volta) e regar (balde à frente, inclinando).
As mãos seguem alvos de IK; a direita leva a ferramenta (osso handslot.r) e a
esquerda segura o cabo/fundo. Depois assa (bake) em ações normais.
uso: python gestos.py -- <juca.blend entrada> <saida> [--previa]"""
import bpy, sys, os, math
from mathutils import Vector, Matrix, Quaternion
args = sys.argv[sys.argv.index('--') + 1:]
ENT, SAIDA = args[0], args[1]; os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=ENT)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
sc = bpy.context.scene; sc.render.fps = 30
B = arm.data.bones
def ss(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def lerp(a, b, t): return a + (b - a) * t
def quadro(eixo_x, eixo_z):
    """rotação do encaixe dados os eixos X e Z da ferramenta. No Blender o cabo
    da ferramenta (Y do glTF) é o eixo Z; X é o lado da lâmina."""
    x = Vector(eixo_x).normalized(); z = Vector(eixo_z)
    z = (z - x * x.dot(z)).normalized(); y = z.cross(x)
    m = Matrix((x, y, z)).transposed(); return m
SLOT_R = B['handslot.r'].matrix_local; HAND_R = B['hand.r'].matrix_local
SLOT2HAND = SLOT_R.inverted() @ HAND_R
def alvo_mao_direita(pos_cabo, rot_ferr):
    """pos/rotação desejadas do encaixe (= da ferramenta) -> matriz do alvo do IK da mão"""
    M = Matrix.Translation(pos_cabo) @ rot_ferr.to_4x4()
    Mh = M @ SLOT2HAND
    cauda = Mh @ Vector((0, B['hand.r'].length, 0))
    R = Mh.to_3x3()
    return Matrix.Translation(cauda) @ R.to_4x4()
# alvos e constraints
def vazio(nome):
    e = bpy.data.objects.new(nome, None); sc.collection.objects.link(e); e.rotation_mode = 'QUATERNION'; return e
AD, AE = vazio('alvo_mao_d'), vazio('alvo_mao_e')
PD, PE = vazio('polo_d'), vazio('polo_e')
PD.location = (-0.55, 0.45, 0.55); PE.location = (0.55, 0.45, 0.55)
def ik(osso, alvo, polo, rot):
    c = arm.pose.bones[osso].constraints.new('IK')
    c.target = alvo; c.chain_count = 4; c.use_rotation = rot
    c.pole_target = polo; c.pole_angle = math.radians(-90 if osso.endswith('r') else -90)
    return c
for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
def rx(nome, graus):
    M = B[nome].matrix_local.to_3x3()
    return (M.inverted() @ Matrix.Rotation(math.radians(graus), 3, 'X') @ M).to_quaternion()

# ---- descrição dos gestos: para cada quadro t (0..1) devolve
# (pos do cabo, rotação da ferramenta 3x3, pos da mão esquerda, inclinação do tronco)
ERGUE, ERGUE_M = 50, 72
def golpe(t):   # machado / picareta: ergue acima da cabeça e golpeia o toco
    # erguido só até ERGUE graus da vertical para a frente: mais alto que isso o
    # machado atravessa a aba do chapéu (braço chibi não alcança por fora da aba)
    if t < .38: f = ss(t / .38); phi = lerp(80, ERGUE, f); lean = lerp(5, -8, f)
    elif t < .48: phi = ERGUE; lean = -8
    elif t < .60: f = ((t - .48) / .12) ** 2; phi = lerp(ERGUE, 100, f); lean = lerp(-8, 20, f)
    elif t < .72: phi = 100; lean = 20
    else: f = ss((t - .72) / .28); phi = lerp(100, 80, f); lean = lerp(20, 5, f)
    p = math.radians(phi)
    h = Vector((0, -math.sin(p), math.cos(p)))          # cabo, do punho para a cabeça
    tg = Vector((0, -math.cos(p), -math.sin(p)))         # sentido do golpe
    # erguido À FRENTE do rosto (o chapéu esconde o que fica em cima da cabeça);
    # o braço do Juca é curto (chibi): alcance ~0,38 m
    base = Vector((-0.04, -0.10, 0.86))
    cabo = base + h * 0.27
    rot = quadro(-tg, h)                                 # -X da ferramenta (lâmina) para o golpe
    esq = cabo - h * 0.13 + Vector((0.05, 0, 0))
    return cabo, rot, esq, lean
def martelar(t):   # martelo de cima para baixo, mão esquerda segurando o prego
    if t < .45: f = ss(t / .45); phi = lerp(118, ERGUE_M, f)
    elif t < .62: f = ((t - .45) / .17) ** 2; phi = lerp(ERGUE_M, 122, f)
    else: phi = lerp(122, 118, (t - .62) / .38)
    p = math.radians(phi)
    h = Vector((0, -math.sin(p), math.cos(p))); tg = Vector((0, -math.cos(p), -math.sin(p)))
    base = Vector((-0.14, -0.16, 0.80))
    cabo = base + h * 0.24
    rot = quadro(-tg, h)
    esq = Vector((0.06, -0.42, 0.30))
    return cabo, rot, esq, 32
def serrar(t):   # serrote indo e voltando na tábua; lâmina quase deitada para ler de cima
    d = math.sin(2 * math.pi * t) * 0.12
    lam = Vector((0, -0.93, -0.37)).normalized()          # lâmina para a frente, pouco inclinada
    cabo = Vector((-0.10, -0.20, 0.66)) + lam * d
    rot = quadro(-lam, Vector((0, -0.37, 0.93)))          # lâmina = -X da ferramenta
    esq = Vector((0.12, -0.36, 0.50))                     # mão esquerda firmando a tábua
    return cabo, rot, esq, 22
def regar(t):   # balde à frente com as duas mãos: a direita na alça, a esquerda
    # ergue o fundo e o balde tomba para a frente (boca para baixo, à frente do Juca)
    if t < .3: f = ss(t / .3)
    elif t < .75: f = 1 + .08 * math.sin((t - .3) / .45 * 4 * math.pi)
    else: f = 1 - ss((t - .75) / .25)
    r = math.radians(62 * f)
    cima = Vector((0, -math.sin(r), math.cos(r)))         # da boca para cima; tomba para a frente
    centro = Vector((-0.06, -0.22, 0.64))
    cabo = centro + cima * 0.17
    rot = quadro(-cima, Vector((1, 0, 0)))               # corpo do balde fica em +X da ferramenta
    lado = centro + Vector((0.13, 0, 0.02))               # parado: mão esquerda na lateral
    fundo = centro - cima * 0.13 + Vector((0.06, 0, 0))   # tombado: mão esquerda erguendo o fundo
    esq = lado.lerp(fundo, min(1, f))
    return cabo, rot, esq, 8 + 18 * min(1, f)
GESTOS = [('golpe', 36, golpe), ('martelar', 22, martelar), ('serrar', 24, serrar), ('regar', 54, regar)]

def quaternions_continuos(acao):
    """o bake grava quaternions com sinal trocado entre quadros; interpolados
    (Blender, glTF, Godot) dão uma volta errada no meio. Mantém o sinal contínuo."""
    from bpy_extras import anim_utils
    cb = anim_utils.action_get_channelbag_for_slot(acao, acao.slots[0])
    grupos = {}
    for fc in cb.fcurves:
        if fc.data_path.endswith('rotation_quaternion'): grupos.setdefault(fc.data_path, {})[fc.array_index] = fc
    for g in grupos.values():
        if len(g) < 4: continue
        fcs = [g[i] for i in range(4)]; ant = None
        for k in range(len(fcs[0].keyframe_points)):
            q = [fc.keyframe_points[k].co[1] for fc in fcs]
            if ant and sum(a * b for a, b in zip(q, ant)) < 0:
                for fc in fcs:
                    kp = fc.keyframe_points[k]; kp.co[1] = -kp.co[1]
                    kp.handle_left[1] = -kp.handle_left[1]; kp.handle_right[1] = -kp.handle_right[1]
                q = [-x for x in q]
            ant = q
        for fc in fcs: fc.update()
cd = ik('hand.r', AD, PD, True); ce = ik('hand.l', AE, PE, False)
for nome, n, fn in GESTOS:
    arm.animation_data.action = None
    for pb in arm.pose.bones: pb.rotation_quaternion = Quaternion(); pb.location = Vector()
    for e in (AD, AE): e.animation_data_clear()
    a_tmp = bpy.data.actions.new(nome + '_tmp'); arm.animation_data.action = a_tmp
    for f in range(n + 1):
        cabo, rot, esq, lean = fn(f / n)
        M = alvo_mao_direita(cabo, rot)
        AD.location = M.to_translation(); AD.rotation_quaternion = M.to_quaternion()
        AD.keyframe_insert('location', frame=f + 1); AD.keyframe_insert('rotation_quaternion', frame=f + 1)
        AE.location = esq; AE.keyframe_insert('location', frame=f + 1)
        arm.pose.bones['spine'].rotation_quaternion = rx('spine', lean * 0.6)
        arm.pose.bones['chest'].rotation_quaternion = rx('chest', lean * 0.4)
        for o in ('spine', 'chest'): arm.pose.bones[o].keyframe_insert('rotation_quaternion', frame=f + 1)
        # joelhos um pouco dobrados quando o tronco inclina
        k = max(0, lean) / 32
        for l in 'lr':
            arm.pose.bones[f'upperleg.{l}'].rotation_quaternion = rx(f'upperleg.{l}', -18 * k)
            arm.pose.bones[f'lowerleg.{l}'].rotation_quaternion = rx(f'lowerleg.{l}', 30 * k)
            arm.pose.bones[f'foot.{l}'].rotation_quaternion = rx(f'foot.{l}', -12 * k)
            for o in ('upperleg', 'lowerleg', 'foot'): arm.pose.bones[f'{o}.{l}'].keyframe_insert('rotation_quaternion', frame=f + 1)
        arm.pose.bones['hips'].location = Vector((0, 0, 0))
    # assa o resultado (IK incluído) numa ação nova
    bpy.context.view_layer.objects.active = arm
    for o in bpy.data.objects: o.select_set(o == arm)
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.nla.bake(frame_start=1, frame_end=n + 1, only_selected=False, visual_keying=True,
                     clear_constraints=False, use_current_action=False, bake_types={'POSE'})
    bpy.ops.object.mode_set(mode='OBJECT')
    novo = arm.animation_data.action; novo.name = nome
    quaternions_continuos(novo)
    bpy.data.actions.remove(a_tmp)
    print('assado', nome, novo.frame_range[:])
arm.animation_data.action = None
for pb in arm.pose.bones:
    for c in list(pb.constraints): pb.constraints.remove(c)
for e in (AD, AE, PD, PE): bpy.data.objects.remove(e, do_unlink=True)
for nome, n, fn in GESTOS:
    a = bpy.data.actions[nome]
    tr = arm.animation_data.nla_tracks.new(); tr.name = nome
    st = tr.strips.new(nome, 1, a)
    if a.slots: st.action_slot = a.slots[0]
    tr.mute = True
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'juca.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'juca.glb'), export_format='GLB', export_yup=True,
                          export_apply=False, export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='JPEG', export_jpeg_quality=88, export_cameras=False,
                          export_lights=False, export_skins=True, export_def_bones=False, export_force_sampling=True)
print('ok')
