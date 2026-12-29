"""Biblioteca dos bichos do campo (quero-quero, capivara, tatu, ema).
Cada bicho é UMA malha arredondada feita de metabolas (elipsóides e cápsulas que se fundem), com
UV, textura pintada de 1K (cor assada a partir da posição de cada pixel + oclusão), esqueleto simples
com pesos por distância e animações. O bicho olha para +X (o jogo anda em +X), Z para cima, metros.
Uso (pelos scripts de cada bicho): python ema.py -- <pasta_saida>"""
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Quaternion, Euler, Matrix

K = .56   # a superfície da metabola fica a ~0,56 do "raio x tamanho" (limiar .6, rigidez 2)

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

class Blob:
    def __init__(self, res=.012):
        self.mb = bpy.data.metaballs.new('blob')
        self.mb.resolution = res
        self.mb.render_resolution = res
        self.mb.threshold = .6
        self.ob = bpy.data.objects.new('blob', self.mb)
        bpy.context.collection.objects.link(self.ob)

    def elipse(self, co, semi, rot=(0, 0, 0), rig=2.0):
        """Elipsóide com semieixos (x, y, z) em metros; rot em graus (euler XYZ)."""
        e = self.mb.elements.new(type='ELLIPSOID')
        m = max(semi)
        e.co = co
        e.radius = m / K
        e.size_x, e.size_y, e.size_z = (s / m for s in semi)
        e.stiffness = rig
        e.rotation = Euler([math.radians(a) for a in rot]).to_quaternion()
        return e

    def capsula(self, a, b, espessura, rig=2.0):
        """Cápsula entre os pontos a e b com a espessura (raio) dada."""
        a, b = Vector(a), Vector(b)
        d = b - a
        e = self.mb.elements.new(type='CAPSULE')
        e.co = (a + b) / 2
        e.size_x = d.length / 2
        e.radius = espessura / .54
        e.stiffness = rig
        e.rotation = Vector((1, 0, 0)).rotation_difference(d.normalized())
        return e

    def malha(self, alvo_tris=7000, nome='Corpo'):
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(self.ob.evaluated_get(dg))
        me.name = nome
        ob = bpy.data.objects.new(nome, me)
        bpy.context.collection.objects.link(ob)
        bpy.data.objects.remove(self.ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        # triângulos e redução
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        if len(me.polygons) > alvo_tris:
            md = ob.modifiers.new('red', 'DECIMATE')
            md.ratio = alvo_tris / len(me.polygons)
            bpy.ops.object.modifier_apply(modifier='red')
        for p in me.polygons:
            p.use_smooth = True
        return ob

# ---------------------------------------------------------------- UV e textura
def uv(ob):
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.004)
    bpy.ops.object.mode_set(mode='OBJECT')

def _bake(ob, tam, material_emissao, nome):
    """Assa a emissão do material dado numa imagem float; devolve array (tam, tam, 4)."""
    img = bpy.data.images.new(nome, tam, tam, alpha=False, float_buffer=True)
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    saida = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    material_emissao(nt, em)
    nt.links.new(em.outputs[0], saida.inputs[0])
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    nt.nodes.active = tex
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.view_settings.view_transform = 'Standard'
    bpy.ops.object.bake(type='EMIT', margin=6, use_clear=True)
    px = np.array(img.pixels[:], dtype=np.float32).reshape(tam, tam, 4)
    return px

def assar_posicao(ob, tam, lo, hi):
    """Posição (objeto) de cada texel, normalizada de lo a hi (assada como cor)."""
    lo = Vector(lo); hi = Vector(hi)
    def mat(nt, em):
        g = nt.nodes.new('ShaderNodeNewGeometry')
        m = nt.nodes.new('ShaderNodeVectorMath'); m.operation = 'SUBTRACT'
        m.inputs[1].default_value = lo
        d = nt.nodes.new('ShaderNodeVectorMath'); d.operation = 'DIVIDE'
        d.inputs[1].default_value = hi - lo
        nt.links.new(g.outputs['Position'], m.inputs[0])
        nt.links.new(m.outputs[0], d.inputs[0])
        nt.links.new(d.outputs[0], em.inputs['Color'])
    return _bake(ob, tam, mat, 'pos')

def assar_normal(ob, tam):
    def mat(nt, em):
        g = nt.nodes.new('ShaderNodeNewGeometry')
        m = nt.nodes.new('ShaderNodeVectorMath'); m.operation = 'MULTIPLY_ADD'
        m.inputs[1].default_value = (.5, .5, .5); m.inputs[2].default_value = (.5, .5, .5)
        nt.links.new(g.outputs['Normal'], m.inputs[0])
        nt.links.new(m.outputs[0], em.inputs['Color'])
    return _bake(ob, tam, mat, 'nor')

def assar_ao(ob, tam, amostras=24):
    img = bpy.data.images.new('ao', tam, tam, alpha=False, float_buffer=True)
    mat = bpy.data.materials.new('ao')
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = img
    nt.nodes.active = tex
    ob.data.materials.clear(); ob.data.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    sc.cycles.samples = amostras; sc.cycles.use_denoising = False
    bpy.ops.object.bake(type='AO', margin=6, use_clear=True)
    return np.array(img.pixels[:], dtype=np.float32).reshape(tam, tam, 4)[:, :, 0]

def ruido(p, escala, semente=0):
    """Ruído de valor 3D suave em [0,1] (p: array (...,3))."""
    rng = np.random.RandomState(semente)
    tab = rng.rand(32, 32, 32).astype(np.float32)
    q = p * escala
    i = np.floor(q).astype(int); f = q - i
    f = f * f * (3 - 2 * f)
    def t(dx, dy, dz):
        return tab[(i[..., 0] + dx) % 32, (i[..., 1] + dy) % 32, (i[..., 2] + dz) % 32]
    c00 = t(0, 0, 0) * (1 - f[..., 0]) + t(1, 0, 0) * f[..., 0]
    c10 = t(0, 1, 0) * (1 - f[..., 0]) + t(1, 1, 0) * f[..., 0]
    c01 = t(0, 0, 1) * (1 - f[..., 0]) + t(1, 0, 1) * f[..., 0]
    c11 = t(0, 1, 1) * (1 - f[..., 0]) + t(1, 1, 1) * f[..., 0]
    c0 = c00 * (1 - f[..., 1]) + c10 * f[..., 1]
    c1 = c01 * (1 - f[..., 1]) + c11 * f[..., 1]
    return c0 * (1 - f[..., 2]) + c1 * f[..., 2]

def pintar(ob, tam, funcao, caminho_png, ao_forca=.55, lo=None, hi=None):
    """funcao(P, N, t) -> cor (tam,tam,3) em [0,1] sRGB. P = posição em metros, N = normal, t = dict de ajuda."""
    V = np.array([v.co[:] for v in ob.data.vertices])
    lo = V.min(0) - .01 if lo is None else np.array(lo)
    hi = V.max(0) + .01 if hi is None else np.array(hi)
    pos = assar_posicao(ob, tam, lo, hi)
    nor = assar_normal(ob, tam)
    ao = assar_ao(ob, tam)
    P = pos[:, :, :3] * (hi - lo) + lo
    N = nor[:, :, :3] * 2 - 1
    cor = np.clip(funcao(P, N, {'lo': lo, 'hi': hi}), 0, 1)
    cor = cor * (1 - ao_forca + ao_forca * ao[:, :, None])
    img = bpy.data.images.new('pintura', tam, tam, alpha=False)
    out = np.ones((tam, tam, 4), dtype=np.float32)
    out[:, :, :3] = cor
    img.pixels.foreach_set(out.ravel())
    img.filepath_raw = caminho_png
    img.file_format = 'PNG'
    img.save()
    return caminho_png

def material_final(ob, png, nome):
    img = bpy.data.images.load(png)
    img.colorspace_settings.name = 'sRGB'
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes['Principled BSDF']
    tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = img
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = .85
    ob.data.materials.clear(); ob.data.materials.append(mat)

# ---------------------------------------------------------------- esqueleto
def esqueleto(ob, ossos):
    """ossos: lista de (nome, pai, cabeça, cauda) em metros. Cria a armadura e pesos por distância."""
    arm = bpy.data.armatures.new('Esqueleto')
    ao_ = bpy.data.objects.new('Esqueleto', arm)
    bpy.context.collection.objects.link(ao_)
    bpy.context.view_layer.objects.active = ao_
    bpy.ops.object.mode_set(mode='EDIT')
    for nome, pai, a, b in ossos:
        eb = arm.edit_bones.new(nome)
        eb.head = a; eb.tail = b
        if pai:
            eb.parent = arm.edit_bones[pai]
    bpy.ops.object.mode_set(mode='OBJECT')
    # pesos: cada vértice recebe os 3 ossos mais próximos, ponderados por 1/d^3
    segs = [(n, Vector(a), Vector(b)) for n, _, a, b in ossos]
    V = np.array([v.co[:] for v in ob.data.vertices])
    D = np.zeros((len(V), len(segs)))
    for j, (n, a, b) in enumerate(segs):
        a = np.array(a[:]); b = np.array(b[:]); ab = b - a
        t = np.clip(((V - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        D[:, j] = np.linalg.norm(V - (a + t[:, None] * ab), axis=1)
    for n, _, _, _ in ossos:
        ob.vertex_groups.new(name=n)
    for i in range(len(V)):
        idx = np.argsort(D[i])[:3]
        w = 1.0 / (D[i][idx] + .012) ** 3
        w /= w.sum()
        for k, j in enumerate(idx):
            if w[k] > .02:
                ob.vertex_groups[segs[j][0]].add([i], float(w[k]), 'REPLACE')
    ob.parent = ao_
    md = ob.modifiers.new('Esqueleto', 'ARMATURE')
    md.object = ao_
    return ao_

def gira(arm_ob, osso, eixo, graus):
    """Gira o osso em torno de um eixo do MUNDO (x, y ou z), somando ao que já está na pose."""
    pb = arm_ob.pose.bones[osso]
    pb.rotation_mode = 'QUATERNION'
    B = pb.bone.matrix_local.to_3x3()
    ax = {'x': Vector((1, 0, 0)), 'y': Vector((0, 1, 0)), 'z': Vector((0, 0, 1))}[eixo]
    # o osso filho herda a pose do pai; a rotação do pai em torno de eixos do mundo
    # é pedida em coordenadas do osso na posição de repouso
    loc = B.inverted() @ ax
    q = Quaternion(loc, math.radians(graus))
    pb.rotation_quaternion = q @ pb.rotation_quaternion

def mover(arm_ob, osso, x=0.0, y=0.0, z=0.0):
    """Desloca o osso (metros do mundo)."""
    pb = arm_ob.pose.bones[osso]
    B = pb.bone.matrix_local.to_3x3()
    pb.location = B.inverted() @ Vector((x, y, z))

def animacao(arm_ob, nome, quadros, fn, passo=1):
    """fn(t) com t de 0 a 1 (laço) faz as poses; grava chaves de 1 a quadros+1."""
    if arm_ob.animation_data is None:
        arm_ob.animation_data_create()
    acao = bpy.data.actions.new(nome)
    arm_ob.animation_data.action = acao
    for q in range(0, quadros + 1, passo):
        for pb in arm_ob.pose.bones:
            pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
            pb.scale = (1, 1, 1)
        fn(q / quadros if q < quadros else 0.0)
        bpy.context.view_layer.update()
        for pb in arm_ob.pose.bones:
            pb.keyframe_insert('rotation_quaternion', frame=q + 1)
            pb.keyframe_insert('location', frame=q + 1)
            pb.keyframe_insert('scale', frame=q + 1)
    acao.use_fake_user = True
    return acao

def previa(arm_ob, malha, caminho, acao=None, quadro=1, cam=((1.6, -1.8, .9), (0, 0, .4)), tam=(640, 480)):
    """Renderiza uma prévia com a textura (Workbench)."""
    sc = bpy.context.scene
    if acao is not None:
        arm_ob.animation_data.action = bpy.data.actions[acao]
        sc.frame_set(quadro)
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 12
    sc.cycles.use_denoising = False
    sc.view_settings.view_transform = 'Standard'
    sc.world = sc.world or bpy.data.worlds.new('w')
    sc.world.use_nodes = True
    sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.62, .78, .92, 1)
    sc.world.node_tree.nodes['Background'].inputs[1].default_value = .9
    if 'Sol' not in bpy.data.objects:
        l = bpy.data.objects.new('Sol', bpy.data.lights.new('Sol', 'SUN'))
        l.data.energy = 3.0
        l.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
        bpy.context.collection.objects.link(l)
    if 'Chao' not in bpy.data.objects:
        bpy.ops.mesh.primitive_plane_add(size=20)
        ch = bpy.context.active_object; ch.name = 'Chao'
        m = bpy.data.materials.new('Chao'); m.use_nodes = True
        m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.35, .55, .2, 1)
        ch.data.materials.append(m)
    sc.render.resolution_x, sc.render.resolution_y = tam
    sc.render.film_transparent = False
    if 'Cam' not in bpy.data.objects:
        c = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
        bpy.context.collection.objects.link(c)
    c = bpy.data.objects['Cam']
    c.location = cam[0]
    d = Vector(cam[1]) - Vector(cam[0])
    c.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.camera = c
    sc.render.filepath = caminho
    bpy.ops.render.render(write_still=True)

def exportar(ob_arm, ob_malha, caminho):
    # deixa todas as ações em trilhas
    ad = ob_arm.animation_data
    for a in bpy.data.actions:
        tr = ad.nla_tracks.new(); tr.name = a.name
        tr.strips.new(a.name, 1, a)
    ad.action = None
    bpy.ops.object.select_all(action='DESELECT')
    ob_arm.select_set(True); ob_malha.select_set(True)
    bpy.ops.export_scene.gltf(filepath=caminho, export_format='GLB', use_selection=True,
        export_animations=True, export_animation_mode='NLA_TRACKS', export_image_format='JPEG',
        export_jpeg_quality=92, export_yup=True, export_apply=False)

def saida():
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    return a[0] if a else '/tmp/silvestres'
