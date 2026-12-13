# Prepara um personagem gerado por IA (Tripo, Meshy etc.) para subir no Mixamo.
#
# O que faz, na ordem:
#  1) importa o modelo (.glb, .gltf, .fbx ou .obj);
#  2) apaga o que sobra (câmeras, luzes, ossos antigos, vazios), tira pesos e
#     formas antigas e junta todas as malhas numa só;
#  3) solda os vértices repetidos (malha de IA chega em triângulos soltos) e
#     reduz para o número de triângulos pedido, mantendo o mapa UV e a textura;
#  4) deixa de pé, olhando para a frente (-Y no Blender, que vira +Z no FBX,
#     o "de frente" do Mixamo), centralizado na origem, pés no chão e na altura
#     pedida em metros;
#  5) guarda só a textura de cor (o Mixamo não usa as outras), no tamanho pedido,
#     e exporta um FBX com a textura embutida.
#
# Uso (com o Blender instalado):
#   blender -b -P preparar_mixamo.py -- <entrada> <saida.fbx> [opções]
# ou, com o módulo bpy do Python:
#   python preparar_mixamo.py -- <entrada> <saida.fbx> [opções]
#
# Opções:
#   --tris N          triângulos no final (padrão 30000; 0 = não reduz)
#   --altura M        altura final em metros (padrão 1.5, a do Juca no jogo)
#   --textura PX      lado da textura de cor (padrão 2048; 0 = não mexe)
#   --frente auto|-y|+y|-x|+x   para onde o personagem olha no arquivo original
#                     (padrão auto: descobre pelos pés e pelos braços)
#   --deitado         o modelo veio deitado (gira 90° para ficar de pé)
#   --girar G         giro extra em graus em torno do eixo vertical, aplicado no fim
#   --facetado        não suaviza o sombreado
#   --previa          salva <saida>_previa.png (frente e lado) para conferir
import bpy, bmesh, sys, os, math, tempfile
from mathutils import Vector, Matrix

# ------------------------------------------------------------------ argumentos
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if len(args) < 2:
    sys.exit('uso: preparar_mixamo.py -- <entrada> <saida.fbx> [--tris N] [--altura M] '
             '[--textura PX] [--frente auto|-y|+y|-x|+x] [--deitado] [--girar G] [--facetado] [--previa]')
ENTRADA, SAIDA = os.path.abspath(args[0]), os.path.abspath(args[1])
if not SAIDA.lower().endswith('.fbx'):
    SAIDA += '.fbx'
opc = args[2:]
def opcao(nome, padrao, tipo=str):
    if nome in opc:
        return tipo(opc[opc.index(nome) + 1])
    return padrao
TRIS = opcao('--tris', 30000, int)
ALTURA = opcao('--altura', 1.5, float)
TEX = opcao('--textura', 2048, int)
FRENTE = opcao('--frente', 'auto').lower()
GIRAR = opcao('--girar', 0.0, float)
DEITADO = '--deitado' in opc
FACETADO = '--facetado' in opc
PREVIA = '--previa' in opc
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)

def aviso(*t):
    print('[mixamo]', *t, flush=True)

# ------------------------------------------------------------------ 1) importar
bpy.ops.wm.read_factory_settings(use_empty=True)
ext = os.path.splitext(ENTRADA)[1].lower()
if ext in ('.glb', '.gltf'):
    bpy.ops.import_scene.gltf(filepath=ENTRADA)
elif ext == '.fbx':
    bpy.ops.import_scene.fbx(filepath=ENTRADA)
elif ext == '.obj':
    bpy.ops.wm.obj_import(filepath=ENTRADA)
else:
    sys.exit('formato não suportado: ' + ext)

# ------------------------------------------------------------------ 2) limpar e juntar
malhas = [o for o in bpy.data.objects if o.type == 'MESH' and len(o.data.polygons) > 0]
if not malhas:
    sys.exit('nenhuma malha no arquivo')
for o in malhas:                       # solta do pai guardando a posição no mundo
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
apagados = [o for o in bpy.data.objects if o not in malhas]
aviso('apagando', len(apagados), 'objetos que não são malha:',
      ', '.join(sorted({o.type for o in apagados})) or 'nenhum')
for o in apagados:
    bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.armatures):
    bpy.data.armatures.remove(a)

for o in malhas:
    for m in list(o.modifiers):        # armadura antiga e afins
        o.modifiers.remove(m)
    o.vertex_groups.clear()            # pesos antigos (o Mixamo faz os dele)
    if o.data.shape_keys:              # formas (blend shapes) atrapalham a redução
        o.shape_key_clear()
    if o.data.users > 1:
        o.data = o.data.copy()
bpy.ops.object.select_all(action='DESELECT')
for o in malhas:
    o.select_set(True)
bpy.context.view_layer.objects.active = malhas[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(malhas) > 1:
    bpy.ops.object.join()
corpo = bpy.context.view_layer.objects.active
corpo.name = corpo.data.name = 'Personagem'
aviso('malhas juntadas:', len(malhas))

# ------------------------------------------------------------------ 3) soldar e reduzir
me = corpo.data
if me.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
n0 = len(me.polygons)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4 * max(corpo.dimensions))
soltos = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=soltos, context='VERTS')
bmesh.ops.triangulate(bm, faces=bm.faces)
bm.to_mesh(me)
bm.free()
n1 = len(me.polygons)
if TRIS and n1 > TRIS:
    md = corpo.modifiers.new('reduzir', 'DECIMATE')
    md.decimate_type = 'COLLAPSE'
    md.ratio = TRIS / n1
    bpy.ops.object.modifier_apply(modifier=md.name)
aviso('triângulos:', n0, '-> soldado', n1, '-> final', len(me.polygons))
for p in me.polygons:
    p.use_smooth = not FACETADO

# ------------------------------------------------------------------ 4) de pé, de frente, centro, escala
def aplicar(mat):
    me.transform(mat)
    me.update()

def verts():
    return [v.co for v in me.vertices]

if DEITADO:
    # deitado: o maior lado está na horizontal; põe esse lado em Z
    d = corpo.dimensions
    if d.y >= d.x:
        aplicar(Matrix.Rotation(math.radians(90), 4, 'X'))
    else:
        aplicar(Matrix.Rotation(math.radians(90), 4, 'Y'))
    vs = verts()
    # se a cabeça ficou para baixo (metade de baixo mais larga que a de cima), vira
    zmin, zmax = min(v.z for v in vs), max(v.z for v in vs)
    meio = (zmin + zmax) / 2
    if sum(1 for v in vs if v.z > meio) < sum(1 for v in vs if v.z < meio) * 0.6:
        aplicar(Matrix.Rotation(math.pi, 4, 'X'))

def para_frente(frente):
    """gira em Z para que o personagem olhe para -Y"""
    ang = {'-y': 0, '+x': -90, '+y': 180, '-x': 90}[frente]
    if ang:
        aplicar(Matrix.Rotation(math.radians(ang), 4, 'Z'))

def descobrir_frente():
    vs = verts()
    zmin = min(v.z for v in vs)
    alt = max(v.z for v in vs) - zmin
    xs = [v.x for v in vs]; ys = [v.y for v in vs]
    # braços (pose T/A) ficam no eixo mais largo; a frente fica no outro
    eixo = 'y' if (max(xs) - min(xs)) >= (max(ys) - min(ys)) else 'x'
    def media(z0, z1):
        s = [v for v in vs if zmin + z0 * alt <= v.z < zmin + z1 * alt]
        if not s:
            return 0.0, 0
        return sum(getattr(v, eixo) for v in s) / len(s), len(s)
    pes, npes = media(0.0, 0.05)        # pés: a ponta do pé vai para a frente
    canela, ncan = media(0.08, 0.2)
    dif = pes - canela
    aviso(f'frente automática: eixo {eixo}, pés {pes:+.3f} x canela {canela:+.3f}')
    if npes == 0 or ncan == 0 or abs(dif) < 0.004 * alt:
        aviso('AVISO: não deu para ter certeza da frente pelos pés; mantive -y. '
              'Se ficar de costas, rode de novo com --frente +y (ou --girar 180).')
        return '-y' if eixo == 'y' else ('+x' if dif >= 0 else '-x')
    return ('+' if dif > 0 else '-') + eixo

frente = descobrir_frente() if FRENTE == 'auto' else FRENTE
aviso('o personagem olhava para', frente, '-> agora olha para -y (frente do Mixamo)')
para_frente(frente)
if GIRAR:
    aplicar(Matrix.Rotation(math.radians(GIRAR), 4, 'Z'))

# escala para a altura pedida
vs = verts()
zmin, zmax = min(v.z for v in vs), max(v.z for v in vs)
k = ALTURA / (zmax - zmin)
aplicar(Matrix.Scale(k, 4))
# centro: x no meio da caixa, y no meio do quadril, pés em z = 0
vs = verts()
zmin = min(v.z for v in vs)
xc = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
quadril = [v.y for v in vs if zmin + 0.4 * ALTURA <= v.z < zmin + 0.6 * ALTURA] or [v.y for v in vs]
yc = (min(quadril) + max(quadril)) / 2
aplicar(Matrix.Translation((-xc, -yc, -zmin)))
corpo.location = (0, 0, 0)
corpo.rotation_euler = (0, 0, 0)
corpo.scale = (1, 1, 1)
vs = verts()
dx, dy, dz = (max(getattr(v, e) for v in vs) - min(getattr(v, e) for v in vs) for e in 'xyz')
aviso(f'medidas finais (m): largura {dx:.2f}, profundidade {dy:.2f}, altura {dz:.2f}')

# ------------------------------------------------------------------ 5) textura de cor
pasta_tex = tempfile.mkdtemp(prefix='mixamo_tex_')
base = os.path.splitext(os.path.basename(SAIDA))[0]

def imagem_da_cor(mat):
    """acha a imagem ligada (direto ou por nós no caminho) à Base Color"""
    if not mat or not mat.node_tree:
        return None
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if not bsdf or not bsdf.inputs['Base Color'].is_linked:
        return None
    fila = [bsdf.inputs['Base Color'].links[0].from_node]
    vistos = set()
    while fila:
        n = fila.pop(0)
        if n.name in vistos:
            continue
        vistos.add(n.name)
        if n.type == 'TEX_IMAGE' and n.image:
            return n
        for i in n.inputs:
            for l in i.links:
                fila.append(l.from_node)
    return None

usadas = {}
for i, mat in enumerate(me.materials):
    if mat is None:
        continue
    nt = mat.node_tree
    tex = imagem_da_cor(mat)
    if nt is None:
        continue
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        continue
    # material simples: só a cor (normal, rugosidade e metal o Mixamo ignora)
    for nd in list(nt.nodes):
        if nd not in (bsdf, tex) and nd.type != 'OUTPUT_MATERIAL':
            nt.nodes.remove(nd)
    bsdf.inputs['Metallic'].default_value = 0.0
    bsdf.inputs['Roughness'].default_value = 0.8
    if tex is None:
        aviso(f'material {mat.name}: sem textura, fica a cor {tuple(round(c, 2) for c in bsdf.inputs["Base Color"].default_value[:3])}')
        continue
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    img = tex.image
    if img.name not in usadas:
        if TEX and max(img.size) > TEX:
            img.scale(TEX, TEX)
        nome = f'{base}_cor{len(usadas) or ""}.png'
        img.filepath_raw = os.path.join(pasta_tex, nome)
        img.file_format = 'PNG'
        img.save()
        if img.packed_file:
            img.unpack(method='REMOVE')
        img.filepath = img.filepath_raw
        img.name = os.path.splitext(nome)[0]
        usadas[img.name] = img
        aviso(f'textura de cor: {img.name} {img.size[0]}x{img.size[1]}')
for img in list(bpy.data.images):
    if img.name not in usadas:
        bpy.data.images.remove(img)
for m in list(bpy.data.materials):
    if m.users == 0:
        bpy.data.materials.remove(m)
if not usadas:
    aviso('AVISO: nenhuma textura de cor achada; o FBX vai só com as cores dos materiais.')

# ------------------------------------------------------------------ 6) exportar FBX
bpy.ops.object.select_all(action='DESELECT')
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.export_scene.fbx(
    filepath=SAIDA, use_selection=True, object_types={'MESH'},
    apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE',
    axis_forward='-Z', axis_up='Y', use_mesh_modifiers=True,
    mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=False,
    path_mode='COPY', embed_textures=True)
mb = os.path.getsize(SAIDA) / 1e6
aviso(f'FBX salvo: {SAIDA} ({mb:.1f} MB, {len(me.polygons)} triângulos, {len(me.vertices)} vértices)')

# ------------------------------------------------------------------ conferência: reabre o FBX
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SAIDA)
ob = [o for o in bpy.data.objects if o.type == 'MESH']
imgs = [i for i in bpy.data.images if i.size[0] > 0]
aviso('conferência do FBX: malhas', len(ob), '| texturas embutidas', len(imgs),
      '| altura', round(ob[0].dimensions.z if ob else 0, 3))
if len(ob) != 1 or (usadas and not imgs):
    aviso('AVISO: o FBX não reabriu como esperado; confira o arquivo.')

# ------------------------------------------------------------------ prévia (opcional)
if PREVIA and ob:
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 24
    sc.render.resolution_x, sc.render.resolution_y = 1200, 900
    sc.render.film_transparent = False
    w = bpy.data.worlds.new('mundo'); sc.world = w
    if not w.node_tree:
        w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.85, 0.87, 0.9, 1)
    w.node_tree.nodes['Background'].inputs['Strength'].default_value = 1.0
    o = ob[0]
    # segunda cópia de lado, à direita
    lado = o.copy(); sc.collection.objects.link(lado)
    h = o.dimensions.z
    lado.location.x = o.location.x + max(o.dimensions.x, h * 0.6) * 0.9
    lado.rotation_euler.z += math.radians(90)
    o.location.x -= max(o.dimensions.x, h * 0.6) * 0.3
    sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN'))
    sol.data.energy = 2.5
    sol.rotation_euler = (math.radians(50), 0, math.radians(25))
    sc.collection.objects.link(sol)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = h * 1.9
    cam.location = ((o.location.x + lado.location.x) / 2, -10, h * 0.5)
    cam.rotation_euler = (math.radians(90), 0, 0)
    sc.collection.objects.link(cam); sc.camera = cam
    sc.render.filepath = os.path.splitext(SAIDA)[0] + '_previa.png'
    bpy.ops.render.render(write_still=True)
    aviso('prévia salva:', sc.render.filepath)
