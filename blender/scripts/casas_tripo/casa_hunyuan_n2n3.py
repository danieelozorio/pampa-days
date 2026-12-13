"""Casas dos níveis 2 (puxado) e 3 (sobrado) a partir dos modelos Hunyuan3D casa_nivel_2.glb e casa_nivel_3.glb.

Uso: python3 casa_hunyuan_n2n3.py -- <2|3> <casa_nivel_N.glb> <saida.glb> [--previa <pasta>]

Mesmo tratamento da casa do nível 1 (casa_hunyuan.py), para as três trocarem sem pular:
- tira a base de grama e os tufos soltos (ficam roda, banco, vasos e degraus);
- põe a porta dos fundos verde (e no nível 2 duas janelas, porque o verso vem liso);
- reduz para ~40 mil triângulos, escala 4,2 (a porta fica do tamanho da do nível 1);
- não espelha: o puxado fica a leste como no modelo (e a chaminé grande a oeste, como no nível 1);
  cabe entre a casa e a casinha do cachorro;
- guarda os degraus da frente (a limpeza dos tufos apagava como se fosse capim);
- porta da frente no x 0 do nó Construcoes/Casa (mundo 26,5);
- nível 2: parede da frente no mundo z 9,0 (como o nível 1), fundos no z 6,0;
- nível 3: o sobrado é mais raso e tem alpendre fundo: os fundos ficam no z 6,0 (como os outros níveis)
  e a frente do alpendre perto do z 9,0, onde era a parede do nível 1.
Frente do modelo é o -Y do Blender, que vira +Z (sul) no Godot.
"""
import bpy, bmesh, sys, os, numpy as np
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from prancha import recolorir_imagem_bpy

args = sys.argv[sys.argv.index('--') + 1:]
NIVEL, ENTRADA, SAIDA = int(args[0]), args[1], args[2]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''

S = 4.2             # metros por unidade do modelo (porta de ~1,9 m, como no nível 1)
ALVO_TRIS = int(os.environ.get("ALVO_TRIS", 40000))
# medidas no modelo (unidades do Hunyuan, antes de espelhar):
#  chao: topo da base de grama; porta_x: meio da porta da frente;
#  ancora: (y no modelo, y local do Blender) que se casam (mundo z = 7 - y local);
#  dentro: retângulo [x0, x1, y0, y1] da casa, onde o chão rente não é apagado;
#  degraus: retângulo [x0, x1, y0, y1] na frente da porta onde as peças baixas ficam (degraus, vasos);
#  janelas_verso: (x, z centro, largura, altura); porta_verso: (x, largura).
CFG = {
    2: {'chao': -0.69, 'porta_x': -0.07, 'ancora': (-0.32, -2.0), 'dentro': (-.80, .94, -.36, .43), 'degraus': (-.40, .20, -.75, -.30),
        'janelas_verso': [(.10, -.29, .25, .28), (-.62, -.29, .25, .28)], 'porta_verso': (-.30, .24)},
    3: {'chao': -0.705, 'porta_x': -0.06, 'ancora': (0.25, 1.0), 'dentro': (-.80, .94, -.25, .29), 'degraus': (-.40, .20, -.75, -.20),
        'janelas_verso': [], 'porta_verso': (-.10, .24)},
}[NIVEL]
CHAO = CFG['chao']

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
o.name = o.data.name = 'casa_n%d' % NIVEL
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# ---------------------------------------------------------------- base de grama
X0, X1, Y0, Y1 = CFG['dentro']
DX0, DX1, DY0, DY1 = CFG['degraus']
bm = bmesh.new(); bm.from_mesh(o.data)
fora = [f for f in bm.faces if max(v.co.z for v in f.verts) < CHAO + .012
        and not (X0 < f.calc_center_median().x < X1 and Y0 < f.calc_center_median().y < Y1)]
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
    c = sum((g.calc_center_median() for g in ilha), Vector()) / len(ilha)
    if DX0 < c.x < DX1 and DY0 < c.y < DY1:
        continue   # degraus da frente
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
# as mesmas cores do nível 1 (moldura e venezianas marrons, porta verde)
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
bm = bmesh.new(); bm.from_mesh(o.data)
for (x, zc, w, h) in CFG['janelas_verso']:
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
x, w = CFG['porta_verso']
zt = CHAO + 1.85 * m
ys = [parede_y(x + dx, z) for dx in (-w / 3, 0, w / 3) for z in (CHAO + .2 * m, CHAO + 1.0 * m)]
y = max(v for v in ys if v is not None) + .002
caixa(bm, idx['porta'], (x, y + d / 2, (CHAO + zt) / 2), (w * .84, d, zt - CHAO))
for k in range(5):
    caixa(bm, idx['mold'], (x - w * .42 + w * .21 * (k + .5), y + d * 1.2, (CHAO + zt) / 2), (.012 * m, d * .5, zt - CHAO - .04 * m))
for (cx, cz, tw, th) in [(x - w * .47, (CHAO + zt) / 2, .07 * m, zt - CHAO + .04 * m), (x + w * .47, (CHAO + zt) / 2, .07 * m, zt - CHAO + .04 * m),
                         (x, zt + .03 * m, w + .06 * m, .08 * m)]:
    caixa(bm, idx['mold'], (cx, y + d, cz), (tw, d * 1.8, th))
caixa(bm, idx['ferro'], (x + w * .3, y + d * 1.8, CHAO + .95 * m), (.04 * m, d, .03 * m))   # trinco
caixa(bm, idx['mold'], (x, y + .12 * m, CHAO + .06 * m), (w * 1.25, .3 * m, .12 * m))   # degrau
bm.to_mesh(o.data); bm.free()

# ---------------------------------------------------------------- reduzir, escalar, posicionar
n0 = len(o.data.polygons)
dm = o.modifiers.new('red', 'DECIMATE'); dm.ratio = min(1.0, ALVO_TRIS / n0)
bpy.ops.object.modifier_apply(modifier='red')
ym, yl = CFG['ancora']
o.data.transform(Matrix.Translation((0, yl, 0)) @ Matrix.Scale(S, 4)
                 @ Matrix.Translation((-CFG['porta_x'], -ym, -CHAO)))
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
        render(os.path.join(PREVIA, 'casa_hunyuan_n%d_%s.png' % (NIVEL, nome)), (0, -.5, 2.8), 20, yaw, 25, 11, (900, 650))

bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_image_format='JPEG', export_jpeg_quality=85, export_apply=True)
print('exportado', SAIDA)
