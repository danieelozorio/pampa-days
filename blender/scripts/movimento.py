"""Parado, andar e correr próprios do Juca (pedido do Ozório 2026-12-12: "deixar ele
mais vivo parado e refazer o andar e o correr") e três gestos para quando fica parado.
Tudo é calculado à mão, quadro a quadro, sobre o esqueleto Rig_Medium (KayKit):
  - pernas por IK analítico de dois ossos: o pé segue uma trilha no chão (apoio
    andando para trás em velocidade constante, balanço em arco), joelho para a frente;
  - quadril sobe e desce, gira e balança; peito gira ao contrário; cabeça estabiliza;
  - braços partem da pose do parado da KayKit (braço reto para baixo, pedido antigo
    do Ozório) e balançam contra a perna do mesmo lado.
Substitui as ações parado/andar/correr (as da KayKit ficam como *_kaykit, sem exportar)
e acrescenta parado_olhar, parado_pe e parado_alongar.
uso: python movimento.py -- <juca.blend entrada> <saida> [--previa]"""
import bpy, sys, os, math
from mathutils import Vector, Matrix, Quaternion

args = sys.argv[sys.argv.index('--') + 1:]
ENT, SAIDA = args[0], args[1]; os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=ENT)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
sc = bpy.context.scene; sc.render.fps = 30
B = arm.data.bones; P = arm.pose.bones
for pb in P: pb.rotation_mode = 'QUATERNION'
upd = bpy.context.view_layer.update

def ss(t): t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)
def lerp(a, b, t): return a + (b - a) * t
def Rx(g): return Matrix.Rotation(math.radians(g), 3, 'X')
def Ry(g): return Matrix.Rotation(math.radians(g), 3, 'Y')
def Rz(g): return Matrix.Rotation(math.radians(g), 3, 'Z')
def rest3(n): return B[n].matrix_local.to_3x3()
def dir_rest(n): return (B[n].tail_local - B[n].head_local).normalized()
def arco(a, b):
    """rotação mínima que leva a direção a em b"""
    return a.normalized().rotation_difference(b.normalized()).to_matrix()

# ---------------------------------------------------------------- pose base
# a pose do parado da KayKit no 1º quadro: braços retos para baixo, mãos, cabeça
arm.animation_data.action = bpy.data.actions['parado']
if bpy.data.actions['parado'].slots:
    arm.animation_data.action_slot = bpy.data.actions['parado'].slots[0]
sc.frame_set(1); upd()
BASE = {pb.name: pb.matrix.copy() for pb in P}
def rabs_base(n): return BASE[n].to_3x3() @ rest3(n).inverted()
arm.animation_data.action = None
for tr in arm.animation_data.nla_tracks: tr.mute = True

# ---------------------------------------------------------------- pôr ossos
ATUAL = {}   # rotação absoluta (relativa ao repouso) de cada osso neste quadro
def cabeca_filho(n):
    """onde fica a cabeça do osso n, dada a pose atual do pai"""
    pai = B[n].parent
    Mp = P[pai.name].matrix
    return (Mp @ pai.matrix_local.inverted() @ B[n].matrix_local).translation
def por(n, R, cab=None):
    """põe o osso n com rotação absoluta R (sobre o repouso), na cabeça cab"""
    if cab is None: cab = cabeca_filho(n)
    M = Matrix.Translation(cab) @ (R @ rest3(n)).to_4x4()
    P[n].matrix = M; upd(); ATUAL[n] = R

def seguir(n, pai_base, R_pai_agora):
    """osso n acompanha o pai como na pose base (mantém a pose relativa da KayKit)"""
    return R_pai_agora @ rabs_base(pai_base).inverted() @ rabs_base(n)

L1 = (B['lowerleg.l'].head_local - B['upperleg.l'].head_local).length
L2 = (B['foot.l'].head_local - B['lowerleg.l'].head_local).length
TORNO = B['foot.l'].head_local.z     # altura do tornozelo com o pé no chão

def perna(l, tornozelo, giro_pe, incl_pe, dedos=0.0):
    """IK de dois ossos: joelho para a frente (-Y). giro_pe/incl_pe em graus."""
    H = cabeca_filho(f'upperleg.{l}')
    A = Vector(tornozelo)
    d = A - H; dist = d.length
    dist_ok = min(dist, (L1 + L2) * 0.9995)
    if dist > dist_ok: A = H + d.normalized() * dist_ok; d = A - H
    # ângulo no quadril pela lei dos cossenos, no plano que tem o polo à frente
    cos_a = (L1 * L1 + dist_ok * dist_ok - L2 * L2) / (2 * L1 * dist_ok)
    a = math.acos(max(-1, min(1, cos_a)))
    eixo = d.normalized()
    polo = Vector((0, -1, 0.15)); polo = (polo - eixo * eixo.dot(polo)).normalized()
    K = H + (eixo * math.cos(a) + polo * math.sin(a)) * L1
    R_h = ATUAL['hips']
    R_up = arco(R_h @ dir_rest(f'upperleg.{l}'), K - H) @ R_h
    por(f'upperleg.{l}', R_up, H)
    R_lo = arco(R_up @ dir_rest(f'lowerleg.{l}'), A - K) @ R_up
    por(f'lowerleg.{l}', R_lo)
    R_pe = Rz(giro_pe) @ Rx(incl_pe)
    por(f'foot.{l}', R_pe)
    por(f'toes.{l}', R_pe @ Rx(dedos))

def tronco(alt, frente=0.0, giro=0.0, lado=0.0, incl=0.0, giro_peito=0.0, incl_peito=0.0,
           lado_peito=0.0, cab_giro=0.0, cab_incl=0.0, cab_lado=0.0, x=0.0):
    """quadril (altura, deslocamento, giro/lado/inclinação), coluna, peito e cabeça"""
    P['root'].matrix = B['root'].matrix_local.copy(); upd(); ATUAL['root'] = Matrix.Identity(3)
    R_h = Rz(giro) @ Ry(lado) @ Rx(incl)
    por('hips', R_h, Vector((x, frente, alt)))
    R_s = Rz(giro_peito * .5) @ Ry(lado_peito * .5) @ Rx(incl_peito * .5) @ R_h
    por('spine', R_s)
    R_c = Rz(giro_peito * .5) @ Ry(lado_peito * .5) @ Rx(incl_peito * .5) @ R_s
    por('chest', R_c)
    # cabeça: tira o que o peito girou e põe o olhar dela
    R_cab = Rz(cab_giro) @ Ry(cab_lado) @ Rx(cab_incl)
    por('head', R_cab @ rabs_base('head'))

def bracos(balanco_d, balanco_e, cotovelo_d=0.0, cotovelo_e=0.0, abre_d=0.0, abre_e=0.0, ombro=0.0):
    """balanço em graus (+ = mão vai para a frente); cotovelo dobra a mão para a frente;
    abre = afasta o braço do corpo; ombro = sobe os dois ombros (respiração)"""
    R_c = ATUAL['chest']; R_cb = rabs_base('chest')
    for l, bal, cot, ab in (('r', balanco_d, cotovelo_d, abre_d), ('l', balanco_e, cotovelo_e, abre_e)):
        s = 1 if l == 'r' else -1     # abrir: direita vai para -X, esquerda para +X
        # no espaço do peito: balanço é giro em X (frente = -Y), abrir é giro em Y
        R_u = R_c @ Rx(-bal) @ Ry(s * ab) @ Ry(s * ombro) @ R_cb.inverted() @ rabs_base(f'upperarm.{l}')
        por(f'upperarm.{l}', R_u)
        R_l = R_u @ rabs_base(f'upperarm.{l}').inverted() @ Rx(-cot) @ rabs_base(f'lowerarm.{l}')
        por(f'lowerarm.{l}', R_l)
        for o, pai in ((f'wrist.{l}', f'lowerarm.{l}'), (f'hand.{l}', f'wrist.{l}'), (f'handslot.{l}', f'hand.{l}')):
            por(o, seguir(o, pai, ATUAL[pai]))

def chave(f):
    for pb in P:
        pb.keyframe_insert('rotation_quaternion', frame=f)
        pb.keyframe_insert('location', frame=f)

# ---------------------------------------------------------------- andar e correr
X_PE = 0.095
def pe_no_ciclo(q, s, passo, ergue, alt_cal, ponta_sai, ponta_entra, eleva_cal=0.03, chute=0.0):
    """q 0..1 a partir do toque do calcanhar. Devolve (y, z do tornozelo, inclinação, dedos).
    Apoio (q < s): o pé anda para trás em velocidade constante, da frente (-Y) para trás.
    Balanço: volta pela frente num arco."""
    if q < s:
        u = q / s
        y = -passo / 2 + passo * u
        # calcanhar desce no começo (ponta para cima) e sobe no fim (ponta para baixo)
        if u < .15: inc = lerp(ponta_entra, 0, ss(u / .15)); z = TORNO + 0.012 * (1 - ss(u / .15))
        elif u < .65: inc = 0.0; z = TORNO
        else:
            k = ss((u - .65) / .35); inc = lerp(0, ponta_sai, k); z = TORNO + eleva_cal * k
        dedos = -inc if inc > 0 else 0.0     # dedos ficam no chão quando o calcanhar sobe
        return y, z, inc, dedos
    u = (q - s) / (1 - s)
    y = passo / 2 - passo * (0.5 - 0.5 * math.cos(math.pi * u))
    z = TORNO + eleva_cal * (1 - ss(u / .3)) + ergue * math.sin(math.pi * min(1, u * 1.1)) ** 1.2
    inc = lerp(ponta_sai, ponta_entra, ss(u))
    if chute:   # correndo: o calcanhar sobe atrás logo que o pé sai do chão
        k = math.sin(math.pi * min(1, u / .6)) ** 2
        z += chute * k; inc += 25 * k
    return y, z, inc, 0.0

def ciclo(nome, n, s, passo, ergue, alt, bob, incl, giro_q, lado_q, balanco, cotovelo, ponta_sai=35, ponta_entra=-18, corrida=False, chute=0.0):
    for f in range(n + 1):
        p = f / n
        if corrida:
            # mais baixo no meio do apoio, mais alto no voo
            zq = alt - bob * math.cos(4 * math.pi * (p - s / 2))
        else:
            # mais alto quando a perna de apoio passa embaixo (meio do apoio)
            zq = alt + bob * math.cos(4 * math.pi * (p - s / 2))
        fase = math.sin(2 * math.pi * p)          # +: perna direita à frente no começo
        c = math.cos(2 * math.pi * p)
        # quadril gira para a perna da frente (direita à frente em p=0) e cai do lado
        # da perna no ar; o peito gira ao contrário; a cabeça fica olhando à frente
        tronco(zq, giro=giro_q * c, lado=lado_q * math.cos(2 * math.pi * (p - s / 2)),
               incl=incl, giro_peito=-giro_q * 1.8 * c, incl_peito=incl * .3,
               cab_incl=-incl * .7)
        for l, off in (('r', 0.0), ('l', 0.5)):
            q = (p - off) % 1.0
            y, z, inc, dd = pe_no_ciclo(q, s, passo, ergue, alt, ponta_sai, ponta_entra, chute=chute)
            x = X_PE * (1 if l == 'l' else -1)
            perna(l, (x, y, z), 0.0, inc, dd)
        # braço contra a perna do mesmo lado: perna direita à frente (p=0) -> braço direito atrás
        bal = balanco * math.cos(2 * math.pi * (p - .04))
        bracos(-bal, bal, cotovelo + max(0, -bal) * .35, cotovelo + max(0, bal) * .35, 4, 4)
        chave(f + 1)

# ---------------------------------------------------------------- parado e gestos
def parado_pose(t, n_resp, extra=None):
    """respiração e peso passando de um pé para o outro; extra(t) muda o que quiser"""
    r = math.sin(2 * math.pi * t * n_resp)           # respiração
    w = math.sin(2 * math.pi * t)                     # peso, um vai e vem por ciclo
    o = dict(alt=0.535 - 0.004 * (0.5 + 0.5 * r), x=0.012 * w, lado=1.8 * w, giro=0.0, incl=0.0,
             giro_peito=0.0, incl_peito=-1.6 * r, lado_peito=-1.2 * w,
             cab_giro=2.0 * math.sin(2 * math.pi * t * 2 + .7), cab_incl=1.2 * r, cab_lado=-.8 * w,
             bd=2 + 1.5 * math.sin(2 * math.pi * t * 2), be=2 + 1.5 * math.sin(2 * math.pi * t * 2 + 1.3),
             cd=6 + 2 * r, ce=6 + 2 * r, ad=3 + 1.2 * r, ae=3 + 1.2 * r, ombro=1.6 * r,
             pes={'r': (-0.10, -0.01, TORNO, -6, 0, 0), 'l': (0.10, 0.01, TORNO, 6, 0, 0)})
    if extra: extra(t, o)
    tronco(o['alt'], x=o['x'], giro=o['giro'], lado=o['lado'], incl=o['incl'],
           giro_peito=o['giro_peito'], incl_peito=o['incl_peito'], lado_peito=o['lado_peito'],
           cab_giro=o['cab_giro'], cab_incl=o['cab_incl'], cab_lado=o['cab_lado'])
    for l in 'rl':
        x, y, z, g, inc, dd = o['pes'][l]
        perna(l, (x, y, z), g, inc, dd)
    bracos(o['bd'], o['be'], o['cd'], o['ce'], o['ad'], o['ae'], o['ombro'])

def env(t, a, b, sub=.18, desce=.18):
    """0 fora de [a,b], sobe e desce suave nas bordas"""
    if t <= a or t >= b: return 0.0
    return ss((t - a) / sub) * (1 - ss((t - (b - desce)) / desce))

def olhar(t, o):      # olha para um lado, depois para o outro, como quem confere o tempo
    e1 = env(t, .08, .46, .14, .12); e2 = env(t, .5, .9, .14, .14)
    o['cab_giro'] += 40 * e1 - 44 * e2
    o['giro_peito'] += 14 * e1 - 16 * e2
    o['cab_incl'] += -8 * e1 - 4 * e2          # ergue o queixo para o céu
    o['giro'] += 4 * e1 - 4 * e2
def pe(t, o):         # passa o peso e bate a ponta do pé direito duas vezes
    e = env(t, .05, .95, .2, .2)
    o['x'] = lerp(o['x'], 0.035, e); o['lado'] = lerp(o['lado'], 5, e); o['lado_peito'] -= 3 * e
    bat = max(0, math.sin(2 * math.pi * (t - .3) / .25)) if .3 < t < .8 else 0.0
    x, y, z, g, inc, dd = o['pes']['r']
    o['pes']['r'] = (x - 0.015 * e, y - 0.08 * e, z + 0.05 * e * (1 - .8 * bat), g - 10 * e, 35 * e * (1 - bat * .8), -25 * e)
    o['cab_incl'] += 4 * e; o['cab_giro'] -= 12 * e         # olha de leve para o pé (mais que isso o chapéu tapa o rosto)
def alongar(t, o):    # espreguiça: braços abertos para os lados e para trás, peito estufa
    e = env(t, .06, .9, .28, .3)
    o['bd'] -= 25 * e; o['be'] -= 25 * e
    o['ad'] += 28 * e; o['ae'] += 28 * e
    o['cd'] = lerp(o['cd'], 2, e); o['ce'] = lerp(o['ce'], 2, e)
    o['incl_peito'] -= 12 * e; o['incl'] -= 3 * e; o['cab_incl'] -= 14 * e
    o['ombro'] += 8 * e
    o['alt'] += 0.01 * e

def parado_acao(n, n_resp, extra=None):
    for f in range(n + 1):
        parado_pose(f / n, n_resp, extra)
        chave(f + 1)

# ---------------------------------------------------------------- monta as ações
def quaternions_continuos(acao):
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
        for fc in fcs:
            for kp in fc.keyframe_points: kp.interpolation = 'LINEAR'
            fc.update()

ACOES = [
    # nome, função que anima
    ('parado', lambda: parado_acao(90, 2)),
    ('parado_olhar', lambda: parado_acao(96, 2, olhar)),
    ('parado_pe', lambda: parado_acao(72, 2, pe)),
    ('parado_alongar', lambda: parado_acao(84, 2, alongar)),
    # nome, quadros, apoio, passo(m), ergue(m), altura do quadril, sobe-desce, inclinação,
    # giro do quadril, lado do quadril, balanço dos braços, cotovelo
    ('andar', lambda: ciclo('andar', 14, .45, .42, .08, .51, .014, 5, 7, 3, 32, 14)),
    ('correr', lambda: ciclo('correr', 12, .32, .52, .10, .485, .022, 13, 10, 2.5, 50, 60,
                             ponta_sai=40, ponta_entra=-14, corrida=True, chute=.12)),
]
for nome, _ in ACOES:
    if nome in bpy.data.actions:
        a = bpy.data.actions[nome]; a.name = nome + '_kaykit'; a.use_fake_user = True
        for tr in list(arm.animation_data.nla_tracks):
            if tr.name == nome: arm.animation_data.nla_tracks.remove(tr)
for nome, fn in ACOES:
    acao = bpy.data.actions.new(nome)
    arm.animation_data.action = acao
    fn()
    quaternions_continuos(acao)
    arm.animation_data.action = None
    tr = arm.animation_data.nla_tracks.new(); tr.name = nome
    st = tr.strips.new(nome, 1, acao)
    if acao.slots: st.action_slot = acao.slots[0]
    tr.mute = True
    print('feito', nome, acao.frame_range[:])
for pb in P: pb.rotation_quaternion = Quaternion(); pb.location = Vector()

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'juca.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'juca.glb'), export_format='GLB', export_yup=True,
                          export_apply=False, export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_image_format='JPEG', export_jpeg_quality=88, export_cameras=False,
                          export_lights=False, export_skins=True, export_def_bones=False, export_force_sampling=True)
print('ok')
