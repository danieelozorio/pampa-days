# Dá relevo às peças "lisas" (só cor de vértice, sem textura nem normal map).
#
# Para cada .glb da pasta:
#   1. confere o material: tem normal map? tem textura de cor? ou só cor de vértice?
#   2. as que já têm textura ou relevo ficam como estão (nada é tocado);
#   3. nas lisas: abre UV, assa no Blender (Cycles) um mapa a partir da própria
#      geometria (não existe normal map para usar) e grava <nome>_relevo.png:
#        canal G = oclusão (escurece frestas e encostos)
#        canal R = quinas (clareia as arestas vivas)
#   4. no Godot: cria materiais próprios da peça (cópia de mat_pintado/metal/janela
#      com o mapa ligado: AO no canal verde e "detail" somando brilho nas quinas)
#      e aponta o .glb.import para eles.
#
# Rodar de novo é seguro: peça já tratada tem UV e é pulada.
# Precisa do Blender como módulo Python (pip install bpy, Python 3.13).
#
# uso:  python relevo.py <pasta_das_pecas> [--so casa,celeiro] [--tam 1024] [--amostras 32]
#                                          [--so-conferir]
# ex.:  python relevo.py projeto/assets/modelos
import sys, os, json, struct, argparse, math, re, shutil

# ---------------------------------------------------------------- conferência

def ler_glb(caminho):
    b = open(caminho, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    return json.loads(b[20:20 + n])

def conferir(caminho):
    """Diz o que o material da peça usa: 'relevo', 'textura' ou 'lisa'."""
    j = ler_glb(caminho)
    normal = textura = False
    for m in j.get('materials', []):
        normal |= 'normalTexture' in m or 'occlusionTexture' in m
        textura |= 'baseColorTexture' in m.get('pbrMetallicRoughness', {})
    attrs = set()
    for me in j.get('meshes', []):
        for p in me['primitives']:
            attrs |= set(p['attributes'])
    uv = 'TEXCOORD_0' in attrs
    cor_vertice = 'COLOR_0' in attrs
    if normal:
        return 'relevo', 'tem normal map'
    if textura:
        return 'textura', 'textura de cor própria (sombreado já pintado)'
    if uv:
        # sem textura no .glb, mas com UV: ou é peça que já passou por aqui,
        # ou recebe textura pelo material do Godot (natureza do Tripo)
        return 'textura', 'tem UV (textura ligada no Godot ou já tratada)'
    if cor_vertice:
        return 'lisa', 'só cor de vértice, nenhum mapa'
    return 'lisa', 'só cor do material, nenhum mapa'

# ---------------------------------------------------------------- Godot

def achar_projeto(pasta):
    d = os.path.abspath(pasta)
    while True:
        if os.path.exists(os.path.join(d, 'project.godot')):
            return d
        pai = os.path.dirname(d)
        if pai == d:
            return None
        d = pai

def res(projeto, caminho):
    return 'res://' + os.path.relpath(os.path.abspath(caminho), projeto).replace(os.sep, '/')

def ler_subresources(texto):
    """Acha o bloco _subresources={...} (pode ocupar várias linhas)."""
    i = texto.find('_subresources=')
    if i < 0:
        return None, None, None
    k = texto.index('{', i)
    nivel = 0
    for f in range(k, len(texto)):
        if texto[f] == '{':
            nivel += 1
        elif texto[f] == '}':
            nivel -= 1
            if nivel == 0:
                return i, f + 1, json.loads(texto[k:f + 1])
    return None, None, None

def corpo_material(projeto, pasta_modelos, nome_mat, sub):
    """Texto do material externo que a peça usa hoje (para copiar)."""
    alvo = (sub.get('materials', {}).get(nome_mat, {}) or {}).get('use_external/path')
    candidatos = []
    if alvo:
        candidatos.append(os.path.join(projeto, alvo.replace('res://', '')))
    candidatos.append(os.path.join(pasta_modelos, f'mat_{nome_mat}.tres'))
    for c in candidatos:
        if os.path.exists(c):
            t = open(c).read()
            return t.split('[resource]', 1)[1].strip().splitlines()
    return ['vertex_color_use_as_albedo = true', 'roughness = 0.9']

BRILHO_QUINA = 0.4    # cor somada nas quinas (sRGB), pesada pelo canal R do mapa
AO_NA_LUZ = 0.75      # quanto a oclusão também escurece a luz do sol (0 = só a luz ambiente)

def ligar_no_godot(glb, png, materiais, pasta_modelos):
    projeto = achar_projeto(glb)
    imp = glb + '.import'
    if not projeto or not os.path.exists(imp):
        print('   (sem projeto Godot ou .import ao lado: mapa gerado, material não ligado)')
        return
    texto = open(imp).read()
    a, b, sub = ler_subresources(texto)
    if sub is None:
        sub = {}
    pasta_rel = os.path.join(os.path.dirname(glb), 'relevo')
    os.makedirs(pasta_rel, exist_ok=True)
    brilho = os.path.join(pasta_rel, 'brilho_quina.png')
    if not os.path.exists(brilho):
        import bpy
        im = bpy.data.images.new('brilho', 4, 4)
        v = BRILHO_QUINA
        im.pixels = [v, v, v, 1.0] * 16
        im.filepath_raw = brilho
        im.file_format = 'PNG'
        im.save()
    nome = os.path.splitext(os.path.basename(glb))[0]
    novo = dict(sub)
    novo['materials'] = dict(sub.get('materials', {}))
    for m in materiais:
        linhas = [l for l in corpo_material(projeto, pasta_modelos, m, sub)
                  if not re.match(r'(resource_name|ao_|detail_)', l)]
        caminho = os.path.join(pasta_rel, f'{nome}_{m}.tres')
        open(caminho, 'w').write(
            '[gd_resource type="StandardMaterial3D" load_steps=3 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="{res(projeto, png)}" id="1_relevo"]\n'
            f'[ext_resource type="Texture2D" path="{res(projeto, brilho)}" id="2_brilho"]\n\n'
            '[resource]\n'
            f'resource_name = "{m}"\n' + '\n'.join(linhas) + '\n'
            'ao_enabled = true\n'
            f'ao_light_affect = {AO_NA_LUZ}\n'
            'ao_texture = ExtResource("1_relevo")\n'
            'ao_texture_channel = 1\n'
            'detail_enabled = true\n'
            'detail_mask = ExtResource("1_relevo")\n'
            'detail_blend_mode = 1\n'
            'detail_albedo = ExtResource("2_brilho")\n')
        novo['materials'][m] = {'use_external/enabled': True,
                                'use_external/path': res(projeto, caminho)}
    linha = '_subresources=' + json.dumps(novo, indent=0)
    if a is None:
        texto = texto.replace('[params]\n', '[params]\n\n' + linha + '\n', 1)
    else:
        texto = texto[:a] + linha + texto[b:]
    open(imp, 'w').write(texto)
    print('   materiais no Godot:', ', '.join(f'relevo/{nome}_{m}.tres' for m in materiais))

# ---------------------------------------------------------------- Blender

def assar(glb, tam, amostras, distancia):
    import bpy, numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    if not objs:
        return None, []
    # cor de vértice: a importada é a ativa e é a que volta no export
    for o in objs:
        ca = o.data.color_attributes
        if len(ca):
            ca.active_color_index = 0
            ca.render_color_index = 0

    # tamanho da peça decide o raio das quinas e o alcance da oclusão
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    diag = math.dist(lo, hi)
    dist_ao = distancia or max(0.08, min(0.6, diag * 0.06))
    raio_quina = max(0.004, min(0.025, diag * 0.002))

    # UV própria do relevo, todas as malhas numa folha só
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
        if not o.data.uv_layers:
            o.data.uv_layers.new(name='relevo')
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004,
                             area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')

    cena = bpy.context.scene
    cena.render.engine = 'CYCLES'
    cena.cycles.device = 'CPU'
    cena.cycles.samples = amostras
    cena.render.bake.margin = max(4, tam // 128)
    cena.render.bake.use_clear = True

    def imagem(n):
        im = bpy.data.images.new(n, tam, tam, float_buffer=True)
        im.colorspace_settings.name = 'Non-Color'
        return im
    im_ao, im_q = imagem('ao'), imagem('quinas')

    mats = []
    for o in objs:
        for s in o.material_slots:
            if s.material and s.material not in mats:
                mats.append(s.material)
    sem_mat = [o for o in objs if not o.material_slots]
    if sem_mat:
        m = bpy.data.materials.new('pintado')
        for o in sem_mat:
            o.data.materials.append(m)
        mats.append(m)
    guardado = {}
    for m in mats:
        m.use_nodes = True
        nt = m.node_tree
        guardado[m.name] = [(l.from_node.name, l.from_socket.identifier, l.to_node.name, l.to_socket.identifier)
                            for l in nt.links if l.to_node.type == 'OUTPUT_MATERIAL']
        saida = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None) or nt.nodes.new('ShaderNodeOutputMaterial')
        emi = nt.nodes.new('ShaderNodeEmission'); emi.name = '_relevo_emi'
        ao = nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.name = '_relevo_ao'
        ao.samples = 16; ao.only_local = False
        ao.inputs['Distance'].default_value = dist_ao
        bev = nt.nodes.new('ShaderNodeBevel'); bev.name = '_relevo_bev'
        bev.samples = 8; bev.inputs['Radius'].default_value = raio_quina
        geo = nt.nodes.new('ShaderNodeNewGeometry'); geo.name = '_relevo_geo'
        dot = nt.nodes.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'; dot.name = '_relevo_dot'
        nt.links.new(bev.outputs['Normal'], dot.inputs[0])
        nt.links.new(geo.outputs['True Normal'], dot.inputs[1])
        q = nt.nodes.new('ShaderNodeMath'); q.operation = 'MULTIPLY_ADD'; q.name = '_relevo_q'
        q.use_clamp = True
        nt.links.new(dot.outputs['Value'], q.inputs[0])
        q.inputs[1].default_value = -4.0     # 1 - cos(ângulo) ampliado
        q.inputs[2].default_value = 4.0
        alvo = nt.nodes.new('ShaderNodeTexImage'); alvo.name = '_relevo_alvo'
        for l in list(nt.links):
            if l.to_node == saida:
                nt.links.remove(l)
        nt.links.new(emi.outputs[0], saida.inputs['Surface'])
        nt.nodes.active = alvo
    def ligar(saida_no, imagem_alvo):
        for m in mats:
            nt = m.node_tree
            emi = nt.nodes['_relevo_emi']
            nt.links.new(nt.nodes[saida_no[0]].outputs[saida_no[1]], emi.inputs['Color'])
            nt.nodes['_relevo_alvo'].image = imagem_alvo
            nt.nodes.active = nt.nodes['_relevo_alvo']

    ligar(('_relevo_ao', 'AO'), im_ao)
    bpy.ops.object.bake(type='EMIT')
    ligar(('_relevo_q', 'Value'), im_q)
    bpy.ops.object.bake(type='EMIT')

    ao = np.array(im_ao.pixels[:], dtype=np.float32).reshape(tam, tam, 4)[..., 0]
    qn = np.array(im_q.pixels[:], dtype=np.float32).reshape(tam, tam, 4)[..., 0]
    # oclusão mais suave (frestas escuras, paredes abertas quase brancas)
    ao = np.clip(ao, 0, 1) ** 0.8
    # quina só onde está descoberta (aresta côncava = fresta, não brilha)
    qn = np.clip(qn, 0, 1) * np.clip((ao - 0.55) / 0.35, 0, 1)
    px = np.zeros((tam, tam, 4), dtype=np.float32)
    px[..., 0] = qn; px[..., 1] = ao; px[..., 2] = ao; px[..., 3] = 1
    final = bpy.data.images.new('relevo', tam, tam)
    final.colorspace_settings.name = 'Non-Color'
    final.pixels = px.ravel()
    pasta_rel = os.path.join(os.path.dirname(glb), 'relevo')
    os.makedirs(pasta_rel, exist_ok=True)
    png = os.path.join(pasta_rel, os.path.splitext(os.path.basename(glb))[0] + '_relevo.png')
    final.filepath_raw = png
    final.file_format = 'PNG'
    final.save()

    # tira os nós do bake e devolve o material como estava antes de exportar
    for m in mats:
        nt = m.node_tree
        for n in [n for n in nt.nodes if n.name.startswith('_relevo')]:
            nt.nodes.remove(n)
        for fn, fs, tn, ts in guardado[m.name]:
            de = next(x for x in nt.nodes[fn].outputs if x.identifier == fs)
            para = next(x for x in nt.nodes[tn].inputs if x.identifier == ts)
            nt.links.new(de, para)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', export_yup=True,
                              export_vertex_color='ACTIVE', export_image_format='NONE',
                              export_animations=True, export_cameras=False, export_lights=False)
    return png, [m.name for m in mats]

# ---------------------------------------------------------------- principal

def main():
    ap = argparse.ArgumentParser(description='Dá relevo às peças lisas da pasta.')
    ap.add_argument('pasta')
    ap.add_argument('--so', default='', help='só estas peças (nomes sem .glb, separados por vírgula)')
    ap.add_argument('--tam', type=int, default=1024, help='lado do mapa em pixels')
    ap.add_argument('--amostras', type=int, default=32)
    ap.add_argument('--distancia', type=float, default=0, help='alcance da oclusão em metros (0 = automático)')
    ap.add_argument('--so-conferir', action='store_true', help='só mostra o que cada peça usa')
    ap.add_argument('--sem-copia', action='store_true', help='não guarda cópia do .glb original')
    a = ap.parse_args()
    so = {s.strip() for s in a.so.split(',') if s.strip()}

    pasta = os.path.abspath(a.pasta)
    glbs = []
    for raiz, _, arqs in os.walk(pasta):
        if '.godot' in raiz or os.sep + 'originais' in raiz:
            continue
        glbs += [os.path.join(raiz, f) for f in sorted(arqs) if f.lower().endswith('.glb')]

    print(f'{"peça":34} {"situação":9} detalhe')
    lisas = []
    for g in glbs:
        tipo, det = conferir(g)
        nome = os.path.relpath(g, pasta)
        print(f'{nome:34} {tipo:9} {det}')
        if tipo == 'lisa' and (not so or os.path.splitext(os.path.basename(g))[0] in so):
            lisas.append(g)
    if a.so_conferir:
        return
    if not lisas:
        print('\nNenhuma peça lisa para tratar.')
        return
    print(f'\nTratando {len(lisas)} peça(s) lisa(s):')
    for g in lisas:
        print(' -', os.path.relpath(g, pasta))
        if not a.sem_copia:
            cop = os.path.join(pasta, 'originais', os.path.relpath(g, pasta))
            os.makedirs(os.path.dirname(cop), exist_ok=True)
            # .gdignore: o Godot não importa (nem exporta) as cópias
            open(os.path.join(pasta, 'originais', '.gdignore'), 'w').close()
            if not os.path.exists(cop):
                shutil.copy2(g, cop)
        png, mats = assar(g, a.tam, a.amostras, a.distancia)
        if not png:
            print('   sem malha, pulada')
            continue
        print('   mapa:', os.path.relpath(png, pasta))
        ligar_no_godot(g, png, mats, pasta)
    print('\nPronto. Abra o projeto no Godot para ele reimportar as peças.')

if __name__ == '__main__':
    main()
