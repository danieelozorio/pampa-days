"""Prepara modelos 3D gerados por IA (Tripo, Meshy etc.) para o Pampa Days.

Roda no Blender sem abrir a interface:
  blender -b -P otimizar_ia.py -- <entrada.glb|.fbx|.obj|pasta> <pasta_saida> [opções]
ou, com o módulo bpy do PyPI:
  python otimizar_ia.py -- <entrada> <pasta_saida> [opções]

O que faz, para cada modelo:
  1. importa e junta tudo numa malha só (tira esqueleto, câmeras e luzes);
  2. põe na escala pedida (--altura) e coloca o pé no chão (origem embaixo, no centro da base);
  3. refaz a malha com o limite de triângulos (--tris) e abre UV nova;
  4. cria a versão de longe (LOD1) com --lod da contagem de triângulos;
  5. assa a cor e o relevo (normal map) da malha pesada numa textura --tex (1024) da malha leve;
  6. exporta <nome>.glb e <nome>_lod1.glb, as texturas em PNG, um .blend e um relatório;
  7. (--previa) renderiza original, LOD0 e LOD1 ao lado de um boneco de 1,8 m.

Opções:
  --tris N          triângulos da malha leve (padrão 5000; cenário 2500 a 8000)
  --lod R           LOD1 = R x triângulos do LOD0 (padrão 0.3; 0 desliga)
  --tex N           lado da textura em pixels (padrão 1024); o LOD1 usa metade
  --altura M        altura final em metros (sem isso mantém a escala do arquivo)
  --base caixa      centraliza pela caixa toda (padrão: pelo pé, média dos 10% mais baixos)
  --sem-normal      não assa o relevo (só a cor)
  --img FORMATO     imagem dentro do .glb: JPEG (padrão, bem menor), PNG, WEBP ou FORA (glb sem imagem, PNG ao lado)
  --rugosidade X    rugosidade do material (padrão 0.85)
  --voxel           refaz a malha por voxel antes de reduzir (fecha furos, junta pedaços soltos)
  --previa          gera <nome>_previa.png (mais lento: render em CPU)
"""
import bpy, bmesh, sys, os, math, json, time, warnings
warnings.filterwarnings('ignore', category=DeprecationWarning)
from mathutils import Vector, Matrix

HUMANO = 1.8
EXTS = ('.glb', '.gltf', '.fbx', '.obj')


# ------------------------------------------------------------------ argumentos
def ler_args():
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if len(a) < 2:
        print(__doc__); sys.exit(1)
    op = dict(entrada=a[0], saida=a[1], tris=5000, lod=0.3, tex=1024, altura=None, base='pe',
              normal=True, img='JPEG', rug=0.85, voxel=False, previa=False)
    i = 2
    while i < len(a):
        k = a[i]
        if k == '--tris': op['tris'] = int(a[i + 1].replace('.', '').replace(',', '')); i += 1  # aceita 2.500
        elif k == '--lod': op['lod'] = float(a[i + 1].replace(',', '.')); i += 1
        elif k == '--tex': op['tex'] = int(a[i + 1]); i += 1
        elif k == '--altura': op['altura'] = float(a[i + 1].replace(',', '.')); i += 1
        elif k == '--base': op['base'] = a[i + 1]; i += 1
        elif k == '--img': op['img'] = a[i + 1].upper(); i += 1
        elif k == '--rugosidade': op['rug'] = float(a[i + 1].replace(',', '.')); i += 1
        elif k == '--sem-normal': op['normal'] = False
        elif k == '--voxel': op['voxel'] = True
        elif k == '--previa': op['previa'] = True
        else: print('opção desconhecida:', k); sys.exit(1)
        i += 1
    return op


def mb(caminho):
    return os.path.getsize(caminho) / 1e6 if os.path.exists(caminho) else 0.0


def tris(o):
    # triângulos de área zero não contam: o exportador glTF joga fora
    return sum(len(p.vertices) - 2 for p in o.data.polygons if p.area > 1e-10)


def selecionar(*objs, ativo=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = ativo or objs[0]


# ------------------------------------------------------------------ importar
def importar(caminho):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ext = os.path.splitext(caminho)[1].lower()
    if ext in ('.glb', '.gltf'): bpy.ops.import_scene.gltf(filepath=caminho)
    elif ext == '.fbx': bpy.ops.import_scene.fbx(filepath=caminho)
    elif ext == '.obj': bpy.ops.wm.obj_import(filepath=caminho)
    else: raise SystemExit('formato não suportado: ' + ext)
    malhas = [o for o in bpy.data.objects if o.type == 'MESH']
    if not malhas:
        raise SystemExit('nenhuma malha em ' + caminho)
    # tira modificadores de esqueleto e solta dos pais mantendo a posição
    for o in malhas:
        for m in list(o.modifiers):
            if m.type == 'ARMATURE': o.modifiers.remove(m)
        mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
    for o in list(bpy.data.objects):
        if o.type != 'MESH': bpy.data.objects.remove(o)
    selecionar(*malhas)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(malhas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    for im in bpy.data.images: im.name = 'orig_' + im.name   # não colidir com as texturas novas
    # IA costuma entregar triângulos soltos: soldar antes de reduzir
    bm = bmesh.new(); bm.from_mesh(o.data)
    diag = (Vector(o.dimensions)).length
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=diag * 1e-6)
    bm.to_mesh(o.data); bm.free()
    return o


def assentar(o, altura, base):
    """Escala (se pedido) e põe o pé no chão: origem no centro da base, z=0 embaixo."""
    vs = [v.co.copy() for v in o.data.vertices]
    zmin = min(v.z for v in vs); zmax = max(v.z for v in vs)
    s = altura / (zmax - zmin) if altura else 1.0
    if base == 'caixa':
        cx = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
        cy = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
    else:  # pelo pé: média dos vértices mais baixos (tronco, pernas, base da pedra)
        corte = zmin + 0.10 * (zmax - zmin)
        baixos = [v for v in vs if v.z <= corte]
        cx = sum(v.x for v in baixos) / len(baixos); cy = sum(v.y for v in baixos) / len(baixos)
    m = Matrix.Diagonal((s, s, s, 1)) @ Matrix.Translation((-cx, -cy, -zmin))
    o.data.transform(m)
    o.location = (0, 0, 0)
    o.data.update()


# ------------------------------------------------------------------ malha leve
def reduzir(o, alvo):
    for _ in range(4):  # malha de IA às vezes não reduz tudo de uma vez
        t = tris(o)
        if t <= alvo * 1.05: break
        m = o.modifiers.new('reduzir', 'DECIMATE'); m.ratio = alvo / t; m.use_collapse_triangulate = True
        selecionar(o); bpy.ops.object.modifier_apply(modifier=m.name)


def copiar(o, nome):
    c = o.copy(); c.data = o.data.copy(); c.name = c.data.name = nome
    bpy.context.scene.collection.objects.link(c)
    return c


def por_voxel(b, divisoes):
    m = b.modifiers.new('voxel', 'REMESH'); m.mode = 'VOXEL'
    m.voxel_size = max(b.dimensions) / divisoes; m.use_smooth_shade = True
    selecionar(b); bpy.ops.object.modifier_apply(modifier=m.name)


def malha_leve(alto, nome, alvo, voxel):
    b = copiar(alto, nome)
    b.data.materials.clear()
    if voxel: por_voxel(b, 220)
    reduzir(b, alvo)
    if tris(b) > alvo * 1.3:
        # a redução comum não tira furos nem alças da malha; malha de IA tem centenas
        # (folhas grudadas, galhos cruzados). Aí refaz por voxel, que fecha tudo, e reduz de novo.
        print(f'  {nome}: parou em {tris(b):,} triângulos; refazendo por voxel')
        bpy.data.meshes.remove(b.data)
        b = copiar(alto, nome); b.data.materials.clear()
        por_voxel(b, max(60, min(220, int(alvo ** 0.5 * 2.2))))
        reduzir(b, alvo)
    # a redução mexe um pouco na base: pé de volta em z=0
    zmin = min(v.co.z for v in b.data.vertices)
    b.data.transform(Matrix.Translation((0, 0, -zmin)))
    # UV nova, sem sobreposição, para a textura assada
    while b.data.uv_layers: b.data.uv_layers.remove(b.data.uv_layers[0])
    b.data.uv_layers.new(name='UVMap')
    selecionar(b); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004)
    bpy.ops.uv.pack_islands(margin=0.004, rotate=True)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(60))
    return b


# ------------------------------------------------------------------ assar
def nova_imagem(nome, lado, cor):
    img = bpy.data.images.new(nome, lado, lado, alpha=False, float_buffer=False)
    if not cor: img.colorspace_settings.name = 'Non-Color'
    return img


def material_assado(nome, img_cor, img_nrm, rug):
    m = bpy.data.materials.new(nome)
    try: m.use_nodes = True
    except Exception: pass
    nt = m.node_tree; bsdf = nt.nodes['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = rug; bsdf.inputs['Metallic'].default_value = 0
    tc = nt.nodes.new('ShaderNodeTexImage'); tc.image = img_cor; tc.location = (-500, 300)
    nt.links.new(tc.outputs['Color'], bsdf.inputs['Base Color'])
    if img_nrm:
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = img_nrm; tn.location = (-700, -200)
        nm = nt.nodes.new('ShaderNodeNormalMap'); nm.location = (-350, -200)
        nt.links.new(tn.outputs['Color'], nm.inputs['Color']); nt.links.new(nm.outputs['Normal'], bsdf.inputs['Normal'])
    return m


def alvo_bake(mat, img):
    for n in mat.node_tree.nodes: n.select = False
    n = [x for x in mat.node_tree.nodes if x.type == 'TEX_IMAGE' and x.image == img][0]
    n.select = True; mat.node_tree.nodes.active = n


def cor_para_emissao(mats):
    """Liga a cor base direto na saída (emissão) para assar a cor exata, sem luz.
    Devolve o que precisa para desfazer."""
    desfazer = []
    for m in mats:
        if not m or not m.node_tree: continue
        nt = m.node_tree
        saida = [n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL']
        bsdf = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED']
        if not saida or not bsdf: continue
        saida = saida[0]; bsdf = bsdf[0]
        antigo = [l.from_socket for l in nt.links if l.to_socket == saida.inputs['Surface']]
        em = nt.nodes.new('ShaderNodeEmission')
        bc = bsdf.inputs['Base Color']
        if bc.is_linked: nt.links.new(bc.links[0].from_socket, em.inputs['Color'])
        else: em.inputs['Color'].default_value = bc.default_value
        nt.links.new(em.outputs['Emission'], saida.inputs['Surface'])
        desfazer.append((nt, saida, em, antigo))
    return desfazer


def desfazer_emissao(desfazer):
    for nt, saida, em, antigo in desfazer:
        nt.nodes.remove(em)
        if antigo: nt.links.new(antigo[0], saida.inputs['Surface'])


def assar(alto, baixo, op, nome, lado):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    sc.cycles.samples = 1; sc.cycles.use_denoising = False
    bk = sc.render.bake
    diag = Vector(alto.dimensions).length
    bk.use_selected_to_active = True; bk.cage_extrusion = diag * 0.01; bk.max_ray_distance = diag * 0.03
    bk.margin = max(4, lado // 128); bk.use_clear = True
    img_cor = nova_imagem(nome + '_cor', lado, True)
    img_nrm = nova_imagem(nome + '_normal', lado, False) if op['normal'] else None
    mat = material_assado(nome, img_cor, img_nrm, op['rug'])
    baixo.data.materials.append(mat)
    selecionar(alto, baixo, ativo=baixo)
    if img_nrm:
        alvo_bake(mat, img_nrm); t = time.time()
        bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT')
        print(f'  relevo assado em {time.time() - t:.0f} s')
    d = cor_para_emissao(alto.data.materials)
    alvo_bake(mat, img_cor); t = time.time()
    bpy.ops.object.bake(type='EMIT')
    print(f'  cor assada em {time.time() - t:.0f} s')
    desfazer_emissao(d)
    return mat, img_cor, img_nrm


# ------------------------------------------------------------------ exportar
def salvar_png(img, pasta):
    img.filepath_raw = os.path.join(pasta, img.name + '.png'); img.file_format = 'PNG'; img.save()
    return img.filepath_raw


def exportar(o, caminho, fmt):
    selecionar(o)
    img = {'PNG': 'AUTO', 'JPEG': 'JPEG', 'WEBP': 'WEBP', 'FORA': 'NONE'}.get(fmt, 'AUTO')
    bpy.ops.export_scene.gltf(filepath=caminho, export_format='GLB', use_selection=True, export_yup=True,
                              export_apply=True, export_image_format=img, export_cameras=False,
                              export_lights=False, export_animations=False)
    return caminho


# ------------------------------------------------------------------ prévia
def material_simples(nome, cor):
    m = bpy.data.materials.new(nome)
    try: m.use_nodes = True
    except Exception: pass
    b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Roughness'].default_value = 0.8
    return m


def boneco(x):
    """Boneco de 1,8 m (corpo + cabeça) para comparar a escala."""
    mat = material_simples('boneco', (0.55, 0.35, 0.25))
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=0.2, radius2=0.24, depth=1.5,
                          matrix=Matrix.Translation((0, 0, 0.75)))
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=12, radius=0.15, matrix=Matrix.Translation((0, 0, 1.65)))
    me = bpy.data.meshes.new('Humano_1.8m'); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    o = bpy.data.objects.new('Humano_1.8m', me); o.location.x = x
    bpy.context.scene.collection.objects.link(o)
    return o


def rotulo(texto, x, tam):
    cu = bpy.data.curves.new('rot', 'FONT'); cu.body = texto; cu.size = tam; cu.align_x = 'CENTER'
    o = bpy.data.objects.new('rot', cu); o.location = (x, 0, -tam * 1.6); o.rotation_euler = (math.radians(90), 0, 0)
    o.data.materials.append(material_simples('rot', (0.05, 0.05, 0.05)))
    bpy.context.scene.collection.objects.link(o)


def previa(alto, baixo, lod, caminho, info):
    sc = bpy.context.scene
    larg = max(alto.dimensions.x, alto.dimensions.y, 0.6); gap = larg * 0.35
    itens = [(alto, f"original\n{info['tris_original']:,} tri".replace(',', '.')),
             (baixo, f"LOD0\n{tris(baixo):,} tri".replace(',', '.'))]
    if lod: itens.append((lod, f"LOD1\n{tris(lod):,} tri".replace(',', '.')))
    x = 0.0
    xs = []
    for o, txt in itens:
        o.location.x = x; o.hide_render = False; xs.append(x)
        h = boneco(x + larg / 2 + 0.35)
        x += larg + 0.7 + gap
    alt = max(alto.dimensions.z, HUMANO)
    tam = max(0.12, alt * 0.05)
    for (o, txt), xx in zip(itens, xs): rotulo(txt, xx, tam)
    total = x - gap
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; alto_quadro = alt * 1.15 + tam * 4; cam.data.ortho_scale = max(total * 1.06, alto_quadro)
    cx = (total - 0.7 - larg / 2) / 2
    cam.location = (cx, -50, (alt * 1.1 - tam * 3.6) / 2); cam.rotation_euler = (math.radians(90), 0, 0)
    cam.data.clip_end = 200; sc.camera = cam
    sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN')); sc.collection.objects.link(sol)
    sol.data.energy = 3.5; sol.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    w = bpy.data.worlds.new('w'); sc.world = w
    try: w.use_nodes = True
    except Exception: pass
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.75, 0.78, 0.8, 1)
    w.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.9
    # chão
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=total * 2)
    me = bpy.data.meshes.new('chao'); bm.to_mesh(me); bm.free()
    me.materials.append(material_simples('chao', (0.45, 0.5, 0.3)))
    ch = bpy.data.objects.new('chao', me); ch.location = (cx, 0, 0); sc.collection.objects.link(ch)
    sc.render.resolution_x = 1800; sc.render.resolution_y = max(500, int(1800 * alto_quadro / cam.data.ortho_scale))
    sc.cycles.samples = 24; sc.cycles.use_denoising = False
    sc.render.filepath = caminho; sc.render.image_settings.file_format = 'PNG'
    bpy.ops.render.render(write_still=True)


# ------------------------------------------------------------------ um modelo
def processar(entrada, op):
    nome = os.path.splitext(os.path.basename(entrada))[0]
    nome = ''.join(c if c.isalnum() or c in '-_' else '_' for c in nome).strip('_').lower()
    pasta = os.path.join(op['saida'], nome); os.makedirs(pasta, exist_ok=True)
    t0 = time.time()
    print(f'\n=== {nome} ===')
    alto = importar(entrada); alto.name = nome + '_original'
    info = dict(arquivo=entrada, mb_entrada=round(mb(entrada), 2), tris_original=tris(alto))
    print(f"  entrada: {info['mb_entrada']} MB, {info['tris_original']:,} triângulos")
    assentar(alto, op['altura'], op['base'])
    baixo = malha_leve(alto, nome, op['tris'], op['voxel'])
    print(f'  LOD0: {tris(baixo):,} triângulos')
    texturas = []
    for img in assar(alto, baixo, op, nome, op['tex'])[1:]:
        if img: texturas.append(salvar_png(img, pasta))
    lod = None
    if op['lod'] > 0:
        # LOD1 sai da malha original (não da LOD0: as costuras da UV travam a redução)
        # e ganha a própria textura, com metade do tamanho
        lod = malha_leve(alto, nome + '_lod1', max(50, int(op['tris'] * op['lod'])), op['voxel'])
        for img in assar(alto, lod, op, nome + '_lod1', max(64, op['tex'] // 2))[1:]:
            if img: texturas.append(salvar_png(img, pasta))
    saidas = [exportar(baixo, os.path.join(pasta, nome + '.glb'), op['img'])]
    if lod:
        saidas.append(exportar(lod, os.path.join(pasta, nome + '_lod1.glb'), op['img']))
        print(f'  LOD1: {tris(lod):,} triângulos')
    d = baixo.dimensions
    info.update(tris_lod0=tris(baixo), tris_lod1=tris(lod) if lod else None,
                medidas_m=dict(largura=round(d.x, 2), profundidade=round(d.y, 2), altura=round(d.z, 2)),
                altura_em_humanos=round(d.z / HUMANO, 2),
                saidas={os.path.basename(s): round(mb(s), 3) for s in saidas},
                texturas={os.path.basename(s): round(mb(s), 3) for s in texturas})
    info['reducao'] = f"{info['mb_entrada']} MB -> {round(mb(saidas[0]), 2)} MB (LOD0)"
    if d.z > 40 or d.z < 0.05:
        info['aviso'] = 'altura estranha: confira a escala ou use --altura'
    # guarda o .blend (sem a malha pesada, para ficar leve)
    if op['previa']:
        previa(alto, baixo, lod, os.path.join(pasta, nome + '_previa.png'), info)
        info['previa'] = nome + '_previa.png'
    bpy.data.objects.remove(alto)
    for o in list(bpy.data.objects):
        if o not in (baixo, lod): bpy.data.objects.remove(o)
    baixo.location.x = 0
    if lod: lod.location.x = max(baixo.dimensions.x, 1) * 1.5
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(pasta, nome + '.blend'), compress=True)
    info['segundos'] = round(time.time() - t0)
    with open(os.path.join(pasta, 'relatorio.json'), 'w', encoding='utf-8') as f:
        json.dump(info, f, ensure_ascii=False, indent=2)
    print(f"  medidas: {d.x:.2f} x {d.y:.2f} x {d.z:.2f} m (altura = {d.z / HUMANO:.2f} humanos de 1,8 m)")
    for k, v in info['saidas'].items(): print(f'  saída {k}: {v} MB')
    print(f"  pronto em {info['segundos']} s -> {pasta}")
    if 'aviso' in info: print('  AVISO:', info['aviso'])
    return info


def main():
    op = ler_args()
    ent = op['entrada']
    if os.path.isdir(ent):
        arquivos = sorted(os.path.join(ent, f) for f in os.listdir(ent) if f.lower().endswith(EXTS))
    else:
        arquivos = [ent]
    os.makedirs(op['saida'], exist_ok=True)
    resumo = []
    for a in arquivos:
        try:
            resumo.append(processar(a, op))
        except Exception as e:  # em lote, um modelo ruim não para os outros
            print(f'  ERRO em {a}: {e}'); resumo.append(dict(arquivo=a, erro=str(e)))
    print('\n=== resumo ===')
    print(f"{'modelo':38} {'antes':>9} {'depois':>9} {'tri antes':>11} {'LOD0':>7} {'LOD1':>7} {'altura':>7}")
    for r in resumo:
        n = os.path.basename(r['arquivo'])[:38]
        if 'erro' in r: print(f'{n:38} ERRO: {r["erro"]}'); continue
        depois = list(r['saidas'].values())[0]
        print(f"{n:38} {r['mb_entrada']:>7.1f}MB {depois:>7.2f}MB {r['tris_original']:>11,} {r['tris_lod0']:>7,} "
              f"{(r['tris_lod1'] or 0):>7,} {r['medidas_m']['altura']:>6.2f}m")
    with open(os.path.join(op['saida'], 'resumo.json'), 'w', encoding='utf-8') as f:
        json.dump(resumo, f, ensure_ascii=False, indent=2)


main()
