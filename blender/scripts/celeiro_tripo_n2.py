"""Celeiro do nível 2 a partir do modelo do Tripo que o Gabriel mandou ("celeiro novo 2.glb"): dois celeiros
de telhado em gambrel ligados por um meio. O modelo vem sem cor nenhuma (branco, sem textura e sem UV), então
cada face ganha uma parte pela forma, e cada parte uma cor da prancha do jogo com um desenho:
- rodapé de pedra (até ~30 cm, e as pedras saltadas): pedras com rejunte;
- telhado (faces viradas para cima, acima do beiral): fileiras de telhas, `#7A563B` (o das casas e do celeiro 1);
- paredes: tábuas em pé com fresta, galpão (luz) mais claro; o que sai da parede (molduras, tábuas em X dos
  portões, cantos): arremate; o que entra na parede (vãos das janelas e da passagem do meio): escuro;
- beirais por baixo: madeira na sombra.
Uma face sozinha no meio de outra parte segue a vizinhança. O Cycles assa cor, desenho e a sombra das frestas
numa textura 2048 (UV automático), que vai dentro do .glb.

Uso: python3 celeiro_tripo_n2.py -- <celeiro_novo_2.glb> <saida.glb> [--previa <pasta>]
Medidas: escala 11,1 (portões com ~2,3 m), do x 34,1 ao 45,2 do mundo (como o celeiro 2 anterior), parede da frente
no z 9,64 e fundos no z 4,5. Portão do celeiro da esquerda no x 36,65 (`fora_n2` em interiores.gd).
Frente do modelo é o -Y do Blender, que vira +Z (sul) no Godot.
"""
import bpy, sys, os, math, numpy as np
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import PAL, hex2lin

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''

S = 11.1
LESTE = 0.5          # ponta leste no x do modelo -> mundo 45,2 (x local 6,2 no nó Construcoes/Celeiro, mundo 39)
FRENTE_M = -0.209    # parede da frente no y do modelo -> y local -3,04 (mundo z 9,64)
BEIRAL = 0.22        # acima disso o que olha para cima é telhado
RODAPE = 0.027       # pedra até aqui

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
o.name = o.data.name = 'celeiro_n2'
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = o.data

c = np.array([p.center[:] for p in me.polygons])
n = np.array([p.normal[:] for p in me.polygons])
a = np.array([p.area for p in me.polygons])

# ---------------------------------------------------------------- relevo de cada face na parede
# para cada lado (frente, fundos, oeste, leste), os planos de parede são os picos de área virada para fora
# (cada um com 4% ou mais da área do lado). Relevo de uma face: distância ao plano mais perto atrás dela;
# perto de zero é parede, um pouco à frente é moldura, longe (ou sem plano atrás) é vão
relevo = np.full(len(c), 9.0)
lados = [(1, -1), (1, 1), (0, -1), (0, 1)]    # (eixo, sentido)
for eixo, sinal in lados:
    sel = n[:, eixo] * sinal > .7
    h, e = np.histogram(c[sel, eixo] * sinal, bins=200, weights=a[sel])
    meio = (e[:-1] + e[1:]) / 2
    planos = [meio[i] for i in range(len(h)) if h[i] > .04 * a[sel].sum()
              and h[i] >= h[max(0, i - 1)] and h[i] >= h[min(len(h) - 1, i + 1)]]
    pos = c[sel, eixo] * sinal
    d = np.stack([pos - p_ for p_ in planos], 1)
    d[d < -.003] = 9.0
    relevo[sel] = d.min(1)
    print('lado', eixo, sinal, 'planos', np.round(planos, 3))

classe = []
for i in range(len(c)):
    nz = n[i, 2]
    if nz < -.5:
        k = 'madeira_sombra' if c[i, 2] > BEIRAL else 'pedra_escura'
    elif nz > .2 and c[i, 2] > BEIRAL:
        k = 'telhado'
    elif c[i, 2] < RODAPE:
        k = 'pedra'
    elif nz > .5:
        k = 'pedra' if c[i, 2] < .05 else 'branco'      # topo das pedras do rodapé; acima, peitoris
    elif .003 < relevo[i] < .035:
        k = 'pedra' if c[i, 2] < .04 else 'branco'      # pedras saltadas; acima, molduras, cantos e tábuas em X
    elif relevo[i] >= .035 and abs(n[i, 2]) < .5 and max(abs(n[i, 0]), abs(n[i, 1])) > .7:
        k = 'escuro'          # vãos
    else:
        k = 'galpao'
    classe.append(k)

# ---------------------------------------------------------------- limpar a classificação
# a malha do Tripo é cheia de facetas tortas: uma face sozinha no meio de outra cor vira a cor da vizinhança
viz = [[] for _ in me.polygons]
dono = {}
for p in me.polygons:
    for ek in p.edge_keys:
        dono.setdefault(ek, []).append(p.index)
for fs in dono.values():
    for f in fs:
        viz[f].extend(x for x in fs if x != f)
for _ in range(2):
    novo = list(classe)
    for i, vs in enumerate(viz):
        if len(vs) < 2:
            continue
        conta = {}
        for v_ in vs:
            conta[classe[v_]] = conta.get(classe[v_], 0) + 1
        k_, q = max(conta.items(), key=lambda t: t[1])
        if k_ != classe[i] and q >= 2 and conta.get(classe[i], 0) == 0:
            novo[i] = k_
    classe = novo
# arremate é coisa fina (molduras, cantos, tábuas em X). Uma mancha branca cheia e grande é o fundo de um vão
# (parede de dentro vista pela abertura): vira escuro. O grupo junta só faces viradas para o mesmo lado
visto = [False] * len(classe)
lado = [int(np.argmax(np.abs(v_))) * 2 + int(v_[np.argmax(np.abs(v_))] > 0) for v_ in n]   # para onde a face olha
for i0 in range(len(classe)):
    if visto[i0] or classe[i0] != 'branco':
        continue
    grupo, pilha = [], [i0]
    visto[i0] = True
    while pilha:
        f = pilha.pop()
        grupo.append(f)
        for v_ in viz[f]:
            if not visto[v_] and classe[v_] == 'branco' and lado[v_] == lado[i0]:
                visto[v_] = True
                pilha.append(v_)
    g = np.array(grupo)
    area = a[g].sum()
    if area < .002:
        continue
    eixo = int(np.argmax(np.abs((n[g] * a[g, None]).sum(0))))
    outros = [e_ for e_ in range(3) if e_ != eixo]
    caixa = np.prod(c[g][:, outros].max(0) - c[g][:, outros].min(0))
    plano = np.abs((n[g] * a[g, None]).sum(0))[eixo] / area      # 1 = tudo virado para o mesmo lado
    if caixa > 0 and .5 < area / caixa < 1.3 and plano > .85:
        for f in grupo:
            classe[f] = 'escuro'
        print('vão cheio virou escuro: área %.4f, ocupa %.0f%% da caixa' % (area, 100 * area / caixa))
for k in sorted(set(classe)):
    print('%-15s %5.1f%% da área' % (k, 100 * a[np.array(classe) == k].sum() / a.sum()))

# ---------------------------------------------------------------- escalar e posicionar
o.data.transform(Matrix.Translation((6.2, -3.04, 0)) @ Matrix.Scale(S, 4) @ Matrix.Translation((-LESTE, -FRENTE_M, 0)))
o.data.update()
v = np.array([p.co[:] for p in o.data.vertices])
print('mundo x', (39 + v[:, 0].min()).round(2), (39 + v[:, 0].max()).round(2),
      'mundo z', (6.6 - v[:, 1].max()).round(2), (6.6 - v[:, 1].min()).round(2), 'altura', v[:, 2].max().round(2))

# ---------------------------------------------------------------- materiais de cada parte (desenho procedural)
def lin(h):
    return (*hex2lin(h), 1)

def _no(nt, tipo, **kw):
    n_ = nt.nodes.new(tipo)
    for k_, v_ in kw.items():
        setattr(n_, k_, v_)
    return n_

def _mat(nt, op, a_, b_=None, c_=None):
    m_ = _no(nt, 'ShaderNodeMath', operation=op)
    for idx, x in enumerate((a_, b_, c_)):
        if x is None:
            continue
        if isinstance(x, (int, float)):
            m_.inputs[idx].default_value = x
        else:
            nt.links.new(x, m_.inputs[idx])
    return m_.outputs[0]

def _ruido1(nt, w):
    r = _no(nt, 'ShaderNodeTexWhiteNoise', noise_dimensions='1D')
    nt.links.new(w, r.inputs['W'])
    return r.outputs['Value']

def parte(nome, cor, desenho):
    """Material de assar: cor da prancha * desenho (tábuas, telhas, pedras) * oclusão, numa emissão."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tc = _no(nt, 'ShaderNodeTexCoord')
    sep = _no(nt, 'ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], sep.inputs[0])
    x, y, z = sep.outputs[0], sep.outputs[1], sep.outputs[2]
    h = _mat(nt, 'ADD', x, y)                           # anda na horizontal em qualquer parede
    tom = None
    if desenho == 'tabuas':                             # tábuas em pé de 22 cm, cada uma num tom, fresta escura
        u = _mat(nt, 'DIVIDE', h, .22)
        id_ = _mat(nt, 'FLOOR', u)
        fr = _mat(nt, 'FRACT', u)
        tinta = _mat(nt, 'MULTIPLY_ADD', _ruido1(nt, id_), .22, .88)
        fresta = _mat(nt, 'MULTIPLY_ADD', _mat(nt, 'GREATER_THAN', fr, .07), .42, .58)
        veio = _no(nt, 'ShaderNodeTexNoise')
        veio.inputs['Scale'].default_value = 1.0
        esc = _no(nt, 'ShaderNodeVectorMath', operation='MULTIPLY')
        esc.inputs[1].default_value = (40, 40, 1.5)
        nt.links.new(tc.outputs['Object'], esc.inputs[0])
        nt.links.new(esc.outputs[0], veio.inputs['Vector'])
        grao = _mat(nt, 'MULTIPLY_ADD', veio.outputs['Fac'], .25, .87)
        tom = _mat(nt, 'MULTIPLY', _mat(nt, 'MULTIPLY', tinta, fresta), grao)
    elif desenho == 'telhas':                           # fileiras de telhas de 16 cm, desencontradas
        r = _mat(nt, 'DIVIDE', z, .16)
        fila = _mat(nt, 'FLOOR', r)
        fr = _mat(nt, 'FRACT', r)
        col = _mat(nt, 'ADD', _mat(nt, 'DIVIDE', h, .3), _mat(nt, 'MULTIPLY', _mat(nt, 'MODULO', fila, 2), .5))
        id_ = _mat(nt, 'ADD', _mat(nt, 'MULTIPLY', fila, 37.0), _mat(nt, 'FLOOR', col))
        tinta = _mat(nt, 'MULTIPLY_ADD', _ruido1(nt, id_), .3, .82)
        sombra = _mat(nt, 'MULTIPLY_ADD', _mat(nt, 'GREATER_THAN', fr, .16), .35, .65)
        junta = _mat(nt, 'MULTIPLY_ADD', _mat(nt, 'GREATER_THAN', _mat(nt, 'FRACT', col), .05), .2, .8)
        tom = _mat(nt, 'MULTIPLY', _mat(nt, 'MULTIPLY', tinta, sombra), junta)
    elif desenho == 'pedras':                           # pedras irregulares com rejunte
        vo = _no(nt, 'ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE')
        vo.inputs['Scale'].default_value = 5.0
        nt.links.new(tc.outputs['Object'], vo.inputs['Vector'])
        vc = _no(nt, 'ShaderNodeTexVoronoi')
        vc.inputs['Scale'].default_value = 5.0
        nt.links.new(tc.outputs['Object'], vc.inputs['Vector'])
        tinta = _mat(nt, 'MULTIPLY_ADD', vc.outputs['Distance'], .35, .8)
        rejunte = _mat(nt, 'MULTIPLY_ADD', _mat(nt, 'GREATER_THAN', vo.outputs['Distance'], .05), .4, .6)
        tom = _mat(nt, 'MULTIPLY', tinta, rejunte)
    else:                                               # liso com um leve manchado
        mn = _no(nt, 'ShaderNodeTexNoise')
        mn.inputs['Scale'].default_value = 6.0
        nt.links.new(tc.outputs['Object'], mn.inputs['Vector'])
        tom = _mat(nt, 'MULTIPLY_ADD', mn.outputs['Fac'], .14, .93)
    ao = _no(nt, 'ShaderNodeAmbientOcclusion', samples=16)
    ao.inputs['Distance'].default_value = .7
    luz = _mat(nt, 'MULTIPLY_ADD', ao.outputs['AO'], .35, .65)
    f = _mat(nt, 'MULTIPLY', tom, luz)
    rgb = _no(nt, 'ShaderNodeRGB')
    rgb.outputs[0].default_value = lin(cor)
    mix = _no(nt, 'ShaderNodeVectorMath', operation='SCALE')
    nt.links.new(rgb.outputs[0], mix.inputs[0])
    nt.links.new(f, mix.inputs['Scale'])
    em = _no(nt, 'ShaderNodeEmission')
    nt.links.new(mix.outputs[0], em.inputs['Color'])
    out = _no(nt, 'ShaderNodeOutputMaterial')
    nt.links.new(em.outputs[0], out.inputs['Surface'])
    img = _no(nt, 'ShaderNodeTexImage')
    img.image = IMAGEM
    nt.nodes.active = img
    return m

TAM = 2048
IMAGEM = bpy.data.images.new('celeiro_n2', TAM, TAM)
IMAGEM.colorspace_settings.name = 'sRGB'
def CLARO(h, f):
    """O tom da prancha um pouco mais claro: a frente do celeiro fica na sombra (o sol vem do norte)."""
    h = h.lstrip('#')
    return '#' + ''.join('%02X' % min(255, round(int(h[i:i + 2], 16) * f)) for i in (0, 2, 4))

PARTES = {   # classe -> (cor da prancha, desenho)
    'galpao': (CLARO(PAL['galpao_luz'], 1.5), 'tabuas'), 'telhado': (PAL['telhado'], 'telhas'),
    'branco': (PAL['branco_luz'], 'liso'), 'pedra': (PAL['pedra'], 'pedras'),
    'pedra_escura': (PAL['pedra_escura'], 'liso'), 'madeira_sombra': (PAL['madeira_sombra'], 'tabuas'),
    'escuro': ('#2E1C14', 'liso'),
}
ordem = list(PARTES)
me.materials.clear()
for k in ordem:
    me.materials.append(parte('assar_' + k, *PARTES[k]))
for i, p in enumerate(me.polygons):
    p.material_index = ordem.index(classe[i])

# ---------------------------------------------------------------- UV e assar a textura
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.003)
bpy.ops.object.mode_set(mode='OBJECT')
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 24
sc.render.bake.margin = 6
bpy.ops.object.select_all(action='DESELECT')
o.select_set(True)
bpy.context.view_layer.objects.active = o
bpy.ops.object.bake(type='EMIT')
caminho_img = os.path.splitext(SAIDA)[0] + '_textura.png'
IMAGEM.filepath_raw = caminho_img
IMAGEM.file_format = 'PNG'
IMAGEM.save()
print('textura assada', caminho_img)

# material final: a textura assada, fosca
fim = bpy.data.materials.new('celeiro_n2')
fim.use_nodes = True
bs = fim.node_tree.nodes['Principled BSDF']
bs.inputs['Roughness'].default_value = .9
ti = fim.node_tree.nodes.new('ShaderNodeTexImage')
ti.image = IMAGEM
fim.node_tree.links.new(ti.outputs['Color'], bs.inputs['Base Color'])
me.materials.clear()
me.materials.append(fim)

if PREVIA:
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'casas_tripo'))
    from render import render
    for lado, yaw in (('frente', 20), ('verso', 200)):
        render(os.path.join(PREVIA, 'celeiro_tripo_n2_%s.png' % lado), (.7, -.5, 2.6), 20, yaw, 25, 13, (900, 650))

bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_apply=True, export_image_format='JPEG', export_jpeg_quality=90,
                          export_vertex_color='NONE', export_animations=False)
print('exportado', SAIDA)
