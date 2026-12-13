"""Casa principal (nível 1) a partir do modelo Hunyuan3D do Daniel (casa_nivel_1.glb).

Uso: python3 casa_hunyuan.py -- <casa_nivel_1.glb> <saida.glb> [--previa <pasta>]

- tira a base de grama e os tufos soltos (ficam a roda e o banco da frente);
- no verso (sem nada além de uma tábua pregada) põe duas janelas e a porta dos fundos;
- reduz para ~40 mil triângulos (com menos o telhado abre frestas; a pintura fica na textura 2048, JPEG);
- escala 4,2 (porta com ~1,8 m) e posição no nó Construcoes/Casa (mundo 26,5; 7):
  porta no x 0 (mundo 26,5), parede da frente no mundo z 9,0, chão em z 0.
Frente do modelo é o -Y do Blender, que vira +Z (sul) no Godot.
"""
import bpy, bmesh, sys, os, numpy as np
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from prancha import recolorir_imagem_bpy

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''

S = 4.2             # metros por unidade do modelo
CHAO = -0.715       # topo da base de grama (fica um pouco enterrado)
FRENTE_M = -0.315   # parede da frente no y do modelo
FRENTE = -2.0       # parede da frente no y local do Blender (mundo z = 7 - y = 9,0)
ALVO_TRIS = int(os.environ.get("ALVO_TRIS", 40000))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
o.name = o.data.name = 'casa_n1'
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# ---------------------------------------------------------------- base de grama
bm = bmesh.new(); bm.from_mesh(o.data)
fora = [f for f in bm.faces if max(v.co.z for v in f.verts) < CHAO + .012
        and not (-.77 < f.calc_center_median().x < .77 and -.33 < f.calc_center_median().y < .41)]
fora += [f for f in bm.faces if max(v.co.z for v in f.verts) < CHAO - .004]
bmesh.ops.delete(bm, geom=list(set(fora)), context='FACES')
bm.faces.ensure_lookup_table()
vist = set(); apagar = []
for f in bm.faces:
    if f.index in vist:
        continue
    pilha = [f]; ilha = []; vist.add(f.index)
    while pilha:
        g = pilha.pop(); ilha.append(g)
        for e in g.edges:
            for h in e.link_faces:
                if h.index not in vist:
                    vist.add(h.index); pilha.append(h)
    if len(ilha) < 600 and max(v.co.z for g in ilha for v in g.verts) < CHAO + .08:
        apagar += ilha   # tufos de capim que estavam na base
print('tufos apagados (faces):', len(apagar))
bmesh.ops.delete(bm, geom=list(set(apagar)), context='FACES')
bm.to_mesh(o.data); bm.free()

# ---------------------------------------------------------------- verso: janelas e porta
def mat(nome, cor, rug=.85):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    h = cor.lstrip('#'); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rug
    return m
# cores tiradas da frente do modelo (moldura e venezianas marrons, porta verde)
M = {'mold': mat('casa_moldura', '#6B4A30'), 'vid': mat('casa_vidro', '#262E30', .35), 'ven': mat('casa_veneziana', '#6E4A2E'),
     'porta': mat('casa_porta', '#5F7A52'), 'ferro': mat('casa_ferro', '#2B2B2B', .5)}
base_mats = len(o.data.materials)
for k in M:
    o.data.materials.append(M[k])
idx = {k: base_mats + i for i, k in enumerate(M)}

def caixa(bm, mat_i, c, t):
    r = bmesh.ops.create_cube(bm, size=1)
    for v in r['verts']:
        v.co = Vector((c[0] + v.co.x * t[0], c[1] + v.co.y * t[1], c[2] + v.co.z * t[2]))
    for f in {f for v in r['verts'] for f in v.link_faces}:
        f.material_index = mat_i

def parede_y(x, z):
    ok, loc, nor, i = o.ray_cast(Vector((x, 1.5, z)), Vector((0, -1, 0)))
    return loc.y if ok else None

m = 1 / S           # 1 metro em unidades do modelo
d = .025 * m        # espessura das peças
JANELAS = [(.45, -.32, .27, .30), (-.45, -.32, .27, .30)]   # x, z centro, largura, altura (como as da frente)
PORTA = (0.0, .24)                                            # x, largura
bm = bmesh.new(); bm.from_mesh(o.data)
for (x, zc, w, h) in JANELAS:
    ys = [parede_y(x + dx, zc + dz) for dx in (-w / 2, 0, w / 2) for dz in (-h / 2, h / 2)]
    y = max(v for v in ys if v is not None) + .002
    caixa(bm, idx['vid'], (x, y + d / 2, zc), (w * .8, d, h * .8))
    for (cx, cz, tw, th) in [(x, zc + h * .44, w * .92, .05 * m), (x, zc - h * .44, w * .98, .07 * m),
                             (x - w * .43, zc, .05 * m, h * .9), (x + w * .43, zc, .05 * m, h * .9),
                             (x, zc, .035 * m, h * .82), (x, zc, w * .82, .035 * m)]:
        caixa(bm, idx['mold'], (cx, y + d, cz), (tw, d * 1.6, th))
    for s in (-1, 1):   # venezianas abertas
        cx = x + s * (w * .46 + w * .2)
        caixa(bm, idx['ven'], (cx, y + d / 2, zc), (w * .38, d, h * .92))
        for k in range(5):
            caixa(bm, idx['mold'], (cx, y + d * 1.3, zc - h * .34 + k * h * .17), (w * .34, d * .6, .02 * m))
x, w = PORTA
zt = CHAO + 1.85 * m
ys = [parede_y(x + dx, z) for dx in (-w / 3, 0, w / 3) for z in (CHAO + .2 * m, CHAO + 1.0 * m)]
y = max(v for v in ys if v is not None) + .002
caixa(bm, idx['porta'], (x, y + d / 2, (CHAO + zt) / 2), (w * .84, d, zt - CHAO))
for k in range(5):
    caixa(bm, idx['mold'], (x - w * .42 + w * .21 * (k + .5), y + d * 1.2, (CHAO + zt) / 2), (.012 * m, d * .5, zt - CHAO - .04 * m))
for (cx, cz, tw, th) in [(x - w * .47, (CHAO + zt) / 2, .07 * m, zt - CHAO + .04 * m), (x + w * .47, (CHAO + zt) / 2, .07 * m, zt - CHAO + .04 * m),
                         (x, zt + .03 * m, w + .06 * m, .08 * m)]:
    caixa(bm, idx['mold'], (cx, y + d, cz), (tw, d * 1.8, th))
caixa(bm, idx['ferro'], (x + w * .3, y + d * 1.8, CHAO + .95 * m), (.04 * m, d, .03 * m))
caixa(bm, idx['mold'], (x, y + .12 * m, CHAO + .06 * m), (w * 1.25, .3 * m, .12 * m))   # degrau
bm.to_mesh(o.data); bm.free()

# ---------------------------------------------------------------- reduzir, escalar, posicionar
n0 = len(o.data.polygons)
dm = o.modifiers.new('red', 'DECIMATE'); dm.ratio = min(1.0, ALVO_TRIS / n0)
bpy.ops.object.modifier_apply(modifier='red')
o.data.transform(Matrix.Translation((0, FRENTE, 0)) @ Matrix.Scale(S, 4) @ Matrix.Translation((0, -FRENTE_M, -CHAO)))
o.data.update()
v = np.array([p.co[:] for p in o.data.vertices])
print('triângulos', n0, '->', len(o.data.polygons))
print('x', v[:, 0].min().round(2), v[:, 0].max().round(2), 'y', v[:, 1].min().round(2), v[:, 1].max().round(2), 'z max', v[:, 2].max().round(2))
print('mundo x', (26.5 + v[:, 0].min()).round(2), (26.5 + v[:, 0].max()).round(2), 'mundo z', (7 - v[:, 1].max()).round(2), (7 - v[:, 1].min()).round(2))

# cores puxadas para a prancha do jogo (telhado, creme da casa, madeira e pedra; ../prancha.py)
for img in bpy.data.images:
    if img.size[0] > 0:
        recolorir_imagem_bpy(img, 'casa')

if PREVIA:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from render import render
    for nome, yaw in (('frente', 20), ('verso', 200)):
        render(os.path.join(PREVIA, 'casa_hunyuan_%s.png' % nome), (0, -.5, 2.4), 20, yaw, 25, 9.5, (900, 650))

bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_image_format='JPEG', export_jpeg_quality=85, export_apply=True)
print('exportado', SAIDA)
