# Ferramentas comuns para modelar as peças do Pampa Days no Blender (bpy).
# Convenção: Z para cima no Blender; a frente das construções olha para -Y
# (vira +Z no Godot, de frente para a câmera). 1 unidade = 1 tile ≈ 1 m.
import bpy, bmesh, math, random, os
from mathutils import Vector, Matrix, Euler

PAL = {
    # Cores: prancha de tons do conceito (pampa-days/arte/paleta-conceito.json) é a
    # referência; onde ela não cobre (casa, metal, vidro), vale a especificação visual.
    'grama': '#7F9831',
    'galpao_luz': '#643320', 'galpao': '#542512', 'galpao_sombra': '#4A281C',
    'branco_luz': '#B9B6AB', 'branco': '#B3A28F', 'branco_sombra': '#9F927F',
    'telha_cinza_luz': '#6B645B', 'telha_cinza': '#635C54', 'telha_cinza_sombra': '#4D473F',
    'metal_luz': '#A9ABAD', 'metal': '#8A8C8E', 'metal_sombra': '#6A6866', 'metal_escuro': '#343539',
    'telhado_luz': '#8D6547', 'telhado': '#7A563B', 'telhado_sombra': '#6A4930',
    'creme': '#E9DCC0', 'madeira_casa': '#A6794F', 'madeira_casa_sombra': '#8D6C41',
    'madeira_luz': '#BA8A5B', 'madeira': '#96663D', 'madeira_sombra': '#5B391A',
    'pedra_luz': '#A4A596', 'pedra': '#888773', 'pedra_sombra': '#6E6E5D', 'pedra_escura': '#545647',
    'tijolo_luz': '#633427', 'tijolo': '#54271A', 'tijolo_sombra': '#46291F',
    'vidro': '#5D8FB0', 'feno': '#F0C44D', 'feno_sombra': '#C29B3C',
    'copa': '#4F6C21', 'flor_vermelha': '#D9453A', 'flor_amarela': '#F2C14E', 'flor_rosa': '#E58FB0',
}

def hex2lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]

def hex2srgb(h):
    h = h.lstrip('#')
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for c in (bpy.data.meshes, bpy.data.materials, bpy.data.objects):
        for x in list(c):
            c.remove(x)

_mats = {}
def material(nome, rough=0.9, metal=0.0):
    """Material que usa a cor de vértice (Col) como cor base. A cor fica no
    vértice para cada peça ganhar seu próprio tom (efeito pintado à mão)."""
    if nome in _mats:
        return _mats[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes['Principled BSDF']
    ca = nt.nodes.new('ShaderNodeVertexColor')
    ca.layer_name = 'Col'
    # a cor de vértice guarda o valor sRGB (é o que o Godot espera ao ler o
    # glTF); a Gama 2,2 faz o Blender mostrar a mesma cor
    ga = nt.nodes.new('ShaderNodeGamma')
    ga.inputs['Gamma'].default_value = 2.2
    nt.links.new(ca.outputs['Color'], ga.inputs['Color'])
    nt.links.new(ga.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = rough
    bsdf.inputs['Metallic'].default_value = metal
    _mats[nome] = m
    return m

# --------------------------------------------------------------- peças
_pecas = []  # (obj, cor_hex, variação)

def _registrar(o, cor, var, mat):
    o.data.materials.clear()
    o.data.materials.append(material(mat) if isinstance(mat, str) else mat)
    o['cor'] = cor
    o['var'] = var
    _pecas.append(o)
    return o

def _obj(bm, nome='peca', suave=False):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me); bm.free()
    if suave:
        for p in me.polygons:
            p.use_smooth = True
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    return o

def _bevel(bm, bevel, seg=1):
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bevel, segments=seg,
                        profile=0.5, affect='EDGES', clamp_overlap=True)

def _xf(pos, rot, esc=(1, 1, 1)):
    r = Euler([math.radians(a) for a in rot], 'XYZ').to_matrix().to_4x4()
    return Matrix.Translation(Vector(pos)) @ r @ Matrix.Diagonal((*esc, 1))

def caixa(cor, tam, pos, rot=(0, 0, 0), bevel=0.03, seg=1, var=0.06, mat='pintado'):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(tam), verts=bm.verts)
    _bevel(bm, min(bevel, min(tam) * 0.45), seg)
    bmesh.ops.transform(bm, matrix=_xf(pos, rot), verts=bm.verts)
    return _registrar(_obj(bm), cor, var, mat)

def cilindro(cor, r, h, pos, rot=(0, 0, 0), lados=16, bevel=0.0, var=0.05, mat='pintado', r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lados, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if bevel:
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if not e.smooth or True], offset=bevel, segments=1,
                        affect='EDGES', clamp_overlap=True)
    bmesh.ops.transform(bm, matrix=_xf(pos, rot), verts=bm.verts)
    o = _obj(bm)
    return _registrar(o, cor, var, mat)

def esfera(cor, r, pos, esc=(1, 1, 1), seg=16, anel=10, var=0.05, mat='pintado', rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anel, radius=r)
    bmesh.ops.transform(bm, matrix=_xf(pos, rot, esc), verts=bm.verts)
    return _registrar(_obj(bm, suave=True), cor, var, mat)

def malha(cor, verts, faces, var=0.05, mat='pintado', bevel=0.0, suave=False):
    me = bpy.data.meshes.new('m')
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new('peca', me)
    bpy.context.collection.objects.link(o)
    if suave:
        for p in me.polygons:
            p.use_smooth = True
    return _registrar(o, cor, var, mat)

def prisma(cor, perfil, prof, pos=(0, 0, 0), var=0.05, mat='pintado', bevel=0.0):
    """Extruda um perfil 2D (pontos x,z) ao longo de Y, centrado em pos."""
    n = len(perfil)
    vs = [(pos[0] + x, pos[1] + s * prof / 2, pos[2] + z) for s in (-1, 1) for (x, z) in perfil]
    fs = [list(range(n))[::-1], list(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        fs.append([i, j, n + j, n + i])
    o = malha(cor, vs, fs, var, mat, bevel)
    # garante normais para fora
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data); bm.free()
    return o

# --------------------------------------------------------------- cor
def pintar(o, cor, var, base_z=0.0, escurece_base=0.16, altura_grad=1.4, rnd=None):
    """Cor de vértice = cor da peça × tom aleatório da peça × leve
    escurecimento perto do chão (como sombra de contato pintada)."""
    rnd = rnd or random
    me = o.data
    if 'Col' not in me.color_attributes:
        me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
    at = me.color_attributes['Col']
    c = hex2srgb(cor)
    t = 1 + rnd.uniform(-var, var)
    mw = o.matrix_world
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            z = (mw @ v).z - base_z
            k = 1 - escurece_base * max(0.0, 1 - z / altura_grad)
            at.data[li].color = (min(1, c[0] * t * k), min(1, c[1] * t * k), min(1, c[2] * t * k), 1)

def finalizar(nome, base_z=0.0, semente=7, escurece_base=0.16, juntar=True):
    """Pinta todas as peças e junta numa malha só (uma superfície por material)."""
    rnd = random.Random(semente)
    for o in _pecas:
        if o.get('kit'):
            continue   # peça de kit: cor de vértice já gravada em kit.peca
        pintar(o, o['cor'], o['var'], base_z, escurece_base, rnd=rnd)
    obs = list(_pecas)
    _pecas.clear()
    if not juntar:
        return obs
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    j = bpy.context.active_object
    j.name = nome
    j.data.name = nome
    bpy.ops.object.select_all(action='DESELECT')
    return j

def origem_em(o, ponto):
    """Move a origem do objeto para 'ponto' (coordenada do mundo)."""
    d = Vector(ponto) - o.location
    o.data.transform(Matrix.Translation(-d))
    o.location = Vector(ponto)

# --------------------------------------------------------------- saída
def exportar(caminho_glb, caminho_blend, objetos=None):
    os.makedirs(os.path.dirname(caminho_glb), exist_ok=True)
    if caminho_blend: os.makedirs(os.path.dirname(caminho_blend), exist_ok=True)
    if caminho_blend:
        bpy.ops.wm.save_as_mainfile(filepath=caminho_blend)
    bpy.ops.object.select_all(action='DESELECT')
    for o in (objetos or []):
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=caminho_glb, export_format='GLB', export_yup=True,
                              export_apply=True, export_vertex_color='ACTIVE',
                              export_animations=False, use_selection=bool(objetos),
                              export_cameras=False, export_lights=False)

def render_previa(caminho_png, alvo=(0, 0, 2), dist=22, yaw=-18, pitch=40, tam=(1100, 800), orto=None):
    """Prévia rápida com EEVEE, ângulo parecido com a câmera do jogo."""
    cena = bpy.context.scene
    cena.render.engine = 'CYCLES'
    cena.cycles.device = 'CPU'
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    cena.cycles.max_bounces = 3
    cena.render.resolution_x, cena.render.resolution_y = tam
    cena.render.film_transparent = False
    w = bpy.data.worlds.new('mundo'); cena.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (*hex2lin('#BFD8E6'), 1)
    w.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.9
    # chão
    bpy.ops.mesh.primitive_plane_add(size=60, location=(alvo[0], alvo[1], -0.001))
    ch = bpy.context.active_object
    mc = bpy.data.materials.new('chao_previa'); mc.use_nodes = True
    mc.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*hex2lin('#8BA231'), 1)
    mc.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1
    ch.data.materials.append(mc)
    # sol (alto à esquerda)
    bpy.ops.object.light_add(type='SUN', rotation=(math.radians(40), math.radians(-25), math.radians(-30)))
    sol = bpy.context.active_object
    sol.data.energy = 3.2
    sol.data.color = (1, 0.96, 0.88)
    sol.data.angle = math.radians(6)
    # câmera
    p, y = math.radians(pitch), math.radians(yaw)
    d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    bpy.ops.object.camera_add(location=Vector(alvo) + d * dist)
    cam = bpy.context.active_object
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    if orto:
        cam.data.type = 'ORTHO'; cam.data.ortho_scale = orto
    else:
        cam.data.lens = 50
    cena.camera = cam
    cena.view_settings.view_transform = 'Standard'
    cena.render.filepath = caminho_png
    bpy.ops.render.render(write_still=True)
    # remove os itens da prévia para não irem para o glTF
    for o in (ch, sol, cam):
        bpy.data.objects.remove(o, do_unlink=True)
