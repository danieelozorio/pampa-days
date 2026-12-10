# Juca (jogador): prepara o modelo gerado no Tripo para o jogo.
# 1) reduz a malha (5 milhões de triângulos -> ~16 mil), 2) escala para 1,5 m,
# 3) textura de cor em 1K (sem normal/rugosidade, para pesar pouco na web),
# 4) esqueleto simples com pesos automáticos, 5) animações parado/andar/correr.
# uso: python juca.py -- <Juca.glb> <pasta_saida>
import bpy, sys, os, math
from mathutils import Vector, Matrix, Quaternion, Euler

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
TRIS = int(args[2]) if len(args) > 2 else 16000
ALT = 1.5
os.makedirs(SAIDA, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
corpo = [o for o in bpy.data.objects if o.type == 'MESH'][0]
corpo.name = 'Juca'
corpo.data.name = 'Juca'
bpy.context.view_layer.objects.active = corpo
corpo.select_set(True)

# ---- reduzir a malha
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.0001)
bpy.ops.object.mode_set(mode='OBJECT')
n = len(corpo.data.polygons)
md = corpo.modifiers.new('dec', 'DECIMATE')
md.ratio = min(1.0, TRIS / n)
bpy.ops.object.modifier_apply(modifier='dec')
print('triangulos', n, '->', len(corpo.data.polygons))
for p in corpo.data.polygons:
    p.use_smooth = True

# ---- escala para 1,5 m (pés em z=0)
k = ALT / corpo.dimensions.z
corpo.scale = (k, k, k)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
zmin = min(v.co.z for v in corpo.data.vertices)
corpo.data.transform(Matrix.Translation((0, 0, -zmin)))

# ---- textura de cor em 1K, material simples
mat = corpo.data.materials[0]
mat.name = 'juca'
nt = mat.node_tree
bsdf = [x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED'][0]
cor = None
for img in list(bpy.data.images):
    if 'basecolor' in img.name:
        cor = img
for l in list(nt.links):
    if l.to_node == bsdf and l.to_socket.name in ('Normal', 'Roughness', 'Metallic'):
        nt.links.remove(l)
for nd in list(nt.nodes):
    if nd.type in ('NORMAL_MAP', 'SEPARATE_COLOR', 'SEPRGB') or (nd.type == 'TEX_IMAGE' and nd.image != cor):
        nt.nodes.remove(nd)
bsdf.inputs['Roughness'].default_value = 0.85
bsdf.inputs['Metallic'].default_value = 0.0
cor.scale(1024, 1024)
cor.name = 'juca_cor'
cor.filepath_raw = os.path.join(SAIDA, 'juca_cor.png')
cor.file_format = 'PNG'
cor.save()
for img in list(bpy.data.images):
    if img != cor:
        bpy.data.images.remove(img)

# ---- medidas do corpo (para posicionar os ossos)
vs = [v.co.copy() for v in corpo.data.vertices]
xmax = max(v.x for v in vs)               # ponta da mão (pose em T)
def faixa(z0, z1):
    s = [v for v in vs if z0 <= v.z < z1]
    return (min(v.x for v in s), max(v.x for v in s)) if s else (0, 0)
print('mao', xmax, 'largura pernas', faixa(0.15, 0.3), 'braço z', [round(v.z, 3) for v in vs if v.x > xmax - 0.03][:5])
zmao = sum(v.z for v in vs if v.x > xmax - 0.05) / max(1, len([v for v in vs if v.x > xmax - 0.05]))
# proporções medidas na imagem do Juca (altura 1,5)
Q = 0.56          # quadril
J = 0.30          # joelho
T = 0.09          # tornozelo
PE = 0.10         # afastamento das pernas
# ombro medido na malha: o braço sai do tronco em x≈0,18 com o centro em z≈0,80;
# a axila fica em z≈0,72 e o tronco tem meia largura ≈0,16 (bombacha 0,185)
MAO = Vector((xmax, 0.0, zmao))
OMBRO = Vector((0.18, 0.0, 0.80))
AXILA_Z = 0.72
COTOV = OMBRO.lerp(MAO, 0.5)
PULSO = OMBRO.lerp(MAO, 0.86)
print('ombro', OMBRO, 'pulso', PULSO)

def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

# ---- pose A: baixa os braços na própria malha antes do esqueleto.
# O braço gira inteiro em torno do ombro; só a faixa do ombro faz a transição.
ORIG = [v.co.copy() for v in corpo.data.vertices]
# o braço inteiro gira como peça rígida até ficar quase vertical (10° para fora,
# para não entrar na bombacha); só o ombro faz a transição, numa faixa curta
inclin = math.degrees(math.atan2(OMBRO.z - MAO.z, MAO.x - OMBRO.x))
BAIXA_A = 80 - inclin
print('braço inclinado', round(inclin, 1), 'graus; gira', round(BAIXA_A, 1))
def fator_braco(p):
    ax = abs(p.x)
    if p.z < Q - 0.02:
        return 0.0
    axila = ss(AXILA_Z - 0.05, AXILA_Z, p.z) if ax < OMBRO.x + 0.06 else 1.0
    cabeca = ss(OMBRO.z + 0.08, OMBRO.z + 0.13, p.z)   # pescoço, cabeça e chapéu não giram
    return ss(OMBRO.x - 0.04, OMBRO.x + 0.04, ax) * axila * (1 - cabeca)
def girar(p, ang):
    s = 1 if p.x >= 0 else -1
    piv = Vector((s * OMBRO.x, p.y, OMBRO.z))
    r = Matrix.Rotation(math.radians(s * ang), 3, 'Y')
    return piv + r @ (p - piv)
for v, p in zip(corpo.data.vertices, ORIG):
    f = fator_braco(p)
    if f > 0:
        v.co = girar(p, BAIXA_A * f)
corpo.data.update()
COTOV_A = girar(COTOV, BAIXA_A)
PULSO_A = girar(PULSO, BAIXA_A)
MAO_A = girar(MAO + (MAO - OMBRO).normalized() * 0.02, BAIXA_A)

# ---- esqueleto
bpy.ops.object.armature_add(location=(0, 0, 0))
arm = bpy.context.active_object
arm.name = 'Esqueleto'
arm.data.name = 'Esqueleto'
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
eb.remove(eb[0])
def osso(nome, a, b, pai=None, roll=0.0):
    o = eb.new(nome)
    o.head, o.tail = Vector(a), Vector(b)
    o.roll = roll
    if pai:
        o.parent = eb[pai]
        o.use_connect = False
    return o
osso('raiz', (0, 0, 0), (0, 0.2, 0))
osso('quadril', (0, 0, Q), (0, 0, Q + 0.12), 'raiz')
osso('tronco', (0, 0, Q + 0.12), (0, 0, OMBRO.z + 0.02), 'quadril')
osso('cabeca', (0, 0, OMBRO.z + 0.06), (0, 0, ALT), 'tronco')
for lado, s in (('E', 1), ('D', -1)):
    osso(f'coxa.{lado}', (s * PE * 0.7, 0, Q), (s * PE * 0.8, 0, J), 'quadril')
    osso(f'canela.{lado}', (s * PE * 0.8, 0, J), (s * PE * 0.8, 0, T), f'coxa.{lado}')
    osso(f'pe.{lado}', (s * PE * 0.8, 0, T), (s * PE * 0.8, -0.1, 0.02), f'canela.{lado}')
    osso(f'braco.{lado}', (s * OMBRO.x, 0, OMBRO.z), (s * COTOV_A.x, 0, COTOV_A.z), 'tronco')
    osso(f'antebraco.{lado}', (s * COTOV_A.x, 0, COTOV_A.z), (s * PULSO_A.x, 0, PULSO_A.z), f'braco.{lado}')
    osso(f'mao.{lado}', (s * PULSO_A.x, 0, PULSO_A.z), (s * MAO_A.x, 0, MAO_A.z), f'antebraco.{lado}')
bpy.ops.object.mode_set(mode='OBJECT')

# ---- pesos por regiões do corpo, com transição suave nas juntas
# (o "pesos automáticos" do Blender falha nesta malha gerada por IA)
bpy.ops.object.select_all(action='DESELECT')
corpo.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type='ARMATURE_NAME')
PESCOCO = OMBRO.z + 0.05
def pesos(p):
    w = {}
    ax = abs(p.x)
    lado = 'E' if p.x >= 0 else 'D'
    # cabeça x tronco
    h = ss(PESCOCO - 0.03, PESCOCO + 0.04, p.z)
    resto = 1 - h
    if h > 0:
        w['cabeca'] = h
    # braços (faixa lateral)
    if resto > 0 and p.z > Q - 0.02:
        axila = ss(AXILA_Z - 0.05, AXILA_Z, p.z) if ax < OMBRO.x + 0.06 else 1.0
        b = ss(OMBRO.x - 0.04, OMBRO.x + 0.04, ax) * axila * resto
        if b > 0:
            e = ss(COTOV.x - 0.04, COTOV.x + 0.04, ax)
            m = ss(PULSO.x - 0.02, PULSO.x + 0.03, ax)
            w[f'braco.{lado}'] = b * (1 - e)
            w[f'antebraco.{lado}'] = b * e * (1 - m)
            w[f'mao.{lado}'] = b * e * m
            resto -= b
    # pernas x quadril/tronco
    if resto > 0:
        pe = (1 - ss(Q - 0.08, Q + 0.01, p.z)) * resto
        if pe > 0:
            meio = ss(-0.03, 0.03, p.x)          # 0 = direita, 1 = esquerda
            for ld, f in (('E', meio), ('D', 1 - meio)):
                if f <= 0:
                    continue
                c = ss(J - 0.03, J + 0.04, p.z)    # 1 = coxa
                pp = 1 - ss(T - 0.02, T + 0.03, p.z)
                w[f'coxa.{ld}'] = w.get(f'coxa.{ld}', 0) + pe * f * c
                w[f'canela.{ld}'] = w.get(f'canela.{ld}', 0) + pe * f * (1 - c) * (1 - pp)
                w[f'pe.{ld}'] = w.get(f'pe.{ld}', 0) + pe * f * (1 - c) * pp
            resto -= pe
        if resto > 0:
            t = ss(Q + 0.06, Q + 0.14, p.z)
            w['tronco'] = w.get('tronco', 0) + resto * t
            w['quadril'] = w.get('quadril', 0) + resto * (1 - t)
    return w
grupos = {b.name: (corpo.vertex_groups.get(b.name) or corpo.vertex_groups.new(name=b.name)) for b in arm.data.bones}
for v, p0 in zip(corpo.data.vertices, ORIG):
    for nome, peso in pesos(p0).items():
        if peso > 0.001:
            grupos[nome].add([v.index], peso, 'REPLACE')
print('vertices sem peso', sum(1 for v in corpo.data.vertices if not v.groups))

# ---- animações (rotação de cada osso nos eixos do esqueleto)
pb = arm.pose.bones
def rot(nome, eixo, graus):
    """Gira o osso em torno de um eixo do esqueleto (X lado, Y frente/trás, Z cima)."""
    b = arm.data.bones[nome]
    M = b.matrix_local.to_3x3()
    q = Quaternion(Vector(eixo), math.radians(graus))
    return (M.inverted() @ q.to_matrix() @ M).to_quaternion()

def pose(t, quadros):
    """quadros: {osso: [(eixo, graus), ...]} compostos em ordem."""
    for nome in pb.keys():
        q = Quaternion()
        for eixo, g in quadros.get(nome, []):
            q = rot(nome, eixo, g) @ q
        p = pb[nome]
        p.rotation_mode = 'QUATERNION'
        p.rotation_quaternion = q
        p.keyframe_insert('rotation_quaternion', frame=t)
    pb['quadril'].location = quadros.get('_desloc', (0, 0, 0))
    pb['quadril'].keyframe_insert('location', frame=t)

BAIXA = 0   # braços já estão retos para baixo na malha
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
def base(braco_frente_E=0.0, braco_frente_D=0.0, cotov=12):
    # braço desce girando em Y; balanço para frente/trás gira em X (frente = -Y)
    return {
        'braco.E': [(Y, BAIXA), (X, braco_frente_E)],
        'braco.D': [(Y, -BAIXA), (X, braco_frente_D)],
        'antebraco.E': [(X, -cotov)],
        'antebraco.D': [(X, -cotov)],
    }

def acao(nome, fim, chaves):
    a = bpy.data.actions.new(nome)
    a.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = a
    for t, q in chaves:
        pose(t, q)
    a.frame_range = (1, fim)
    try:
        a.use_cyclic = True
    except Exception:
        pass
    return a

# localização do quadril no espaço do osso (Y do osso = cima)
def sobe(h):
    return (0, h, 0)

# parado: respiração leve
def parado(f):
    q = base(0, 0, 0)
    q['tronco'] = [(X, -2 * f)]
    q['cabeca'] = [(X, 2 * f), (Y, 2 * f)]
    q['_desloc'] = sobe(-0.008 * f)
    return q
acao('parado', 49, [(1, parado(0)), (25, parado(1)), (49, parado(0))])

def passo(s, amp=1.0, corrida=False):
    """s = +1 perna esquerda à frente, -1 direita à frente."""
    pa = 28 * amp
    q = base(s * 22 * amp, -s * 22 * amp, 0 if not corrida else 10)
    q['coxa.E'] = [(X, -s * pa)]
    q['coxa.D'] = [(X, s * pa)]
    q['canela.E'] = [(X, 18 * amp if s < 0 else 4)]
    q['canela.D'] = [(X, 18 * amp if s > 0 else 4)]
    q['tronco'] = [(X, -10 if corrida else -3), (Z, s * 5 * amp)]
    q['cabeca'] = [(X, 6 if corrida else 2)]
    q['_desloc'] = sobe(-0.025 * amp)
    return q
def meio(s, amp=1.0, corrida=False):
    q = base(0, 0, 0 if not corrida else 10)
    q['coxa.E'] = [(X, -s * 6 * amp)]
    q['coxa.D'] = [(X, s * 6 * amp)]
    q['canela.E'] = [(X, 40 * amp if s > 0 else 2)]
    q['canela.D'] = [(X, 40 * amp if s < 0 else 2)]
    q['tronco'] = [(X, -10 if corrida else -3)]
    q['cabeca'] = [(X, 6 if corrida else 2)]
    q['_desloc'] = sobe(0.02 * amp)
    return q
# andar: ciclo de 24 quadros (1 s a 24 qps); correr: 16 quadros, passos mais largos
acao('andar', 25, [(1, passo(1)), (7, meio(1)), (13, passo(-1)), (19, meio(-1)), (25, passo(1))])
acao('correr', 17, [(1, passo(1, 1.6, True)), (5, meio(1, 1.6, True)), (9, passo(-1, 1.6, True)), (13, meio(-1, 1.6, True)), (17, passo(1, 1.6, True))])
arm.animation_data.action = bpy.data.actions['parado']
bpy.context.scene.render.fps = 24

# ---- salvar
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'juca.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, 'juca.glb'), export_format='GLB', export_yup=True,
                          export_apply=False, export_animations=True, export_animation_mode='ACTIONS',
                          export_image_format='JPEG', export_jpeg_quality=88,
                          export_cameras=False, export_lights=False, export_skins=True, export_def_bones=False)
print('ok')

# ---- prévias das poses (para conferir)
if '--previa' in sys.argv:
    sys.path.insert(0, '/home/claude/blender')
    from lib import render_previa
    for nome, f in (('parado', 1), ('andar', 1), ('andar', 13), ('correr', 1)):
        arm.animation_data.action = bpy.data.actions[nome]
        bpy.context.scene.frame_set(f)
        render_previa(os.path.join(SAIDA, f'pose_{nome}_{f}.png'), alvo=(0, 0, 0.75), dist=4.2, yaw=35, pitch=12, tam=(500, 600))
