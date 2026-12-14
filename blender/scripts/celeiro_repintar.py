"""Repinta o celeiro do nível 2 (celeiro_n2.glb) sem mudar a forma nem o tamanho: pintura limpa com a prancha e telhado
novo e inteiro.
1. Cada face ganha uma classe (telhado, parede, arremate, pedra, madeira) pela forma e pela cor antiga da textura.
2. Telhado: acha os planos das águas (picos de área por direção e distância), apaga as telhas soltas, levantadas e
   tortas que estão a até 25 cm deles e põe no lugar uma água inteira, em grade de quadradinhos de 17 cm.
3. Paredes: as faces grandes são cortadas em tiras de 17 cm para as tábuas em pé aparecerem.
4. Textura nova: uma célula de 2x2 pixels por face (UV no centro da célula), com o tom da prancha mais uma variação
   pequena (telhas em fileiras alternadas, tábuas alternadas). Faces ordenadas por classe e tom, para os mipmaps
   não misturarem tons diferentes. A textura sai PNG dentro do .glb.

Uso: python3 -I celeiro_repintar.py -- <celeiro_n2.glb entrada> <saida.glb> [--previa <pasta>]
"""
import bpy, bmesh, sys, os, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import PAL, hex2srgb

args = sys.argv[sys.argv.index('--') + 1:]
ENTRADA, SAIDA = args[0], args[1]
PREVIA = args[args.index('--previa') + 1] if '--previa' in args else ''
BEIRAL = float(os.environ.get('BEIRAL', 2.1))   # acima disso, o que olha para cima é telhado
GRADE = .17
TOL = float(os.environ.get("TOL", .6))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
me = o.data
img = bpy.data.images[0]
W = img.size[0]
old = np.array(img.pixels[:], dtype=np.float32).reshape(W, W, 4)[:, :, :3]   # linha 0 embaixo
uv = me.uv_layers[0].data

# ---------------------------------------------------------------- classes
def cor_antiga(p):
    pts = np.array([uv[l].uv[:] for l in p.loop_indices])
    m = pts.mean(0)
    amostras = [m] + [m + (q - m) * .5 for q in pts]
    cs = []
    for u, v in amostras:
        c = old[min(W - 1, max(0, int(v * W))), min(W - 1, max(0, int(u * W)))]
        if c.max() > .08:
            cs.append(c)
    return np.median(cs, 0) if cs else np.zeros(3)

def classe(p, tel):
    r, g, b = cor_antiga(p)
    mx, mn = max(r, g, b), min(r, g, b)
    sat = (mx - mn) / (mx + 1e-6)
    z, nz = p.center[2], p.normal[2]
    if nz < -.5:
        return 'madeira_sombra' if z > .5 else 'pedra_escura'
    if tel[p.index]:
        return 'telhado'
    if sat < .22 and mx > .55:
        return 'branco'
    if z < .35 and sat < .35:
        return 'pedra'
    if sat < .3:
        return 'pedra' if mx > .3 else 'madeira_sombra'
    if mx < .22:
        return 'madeira_sombra'
    if r > g * 1.8 and sat > .5 and mx > .3 and abs(nz) < .5:
        return 'galpao'
    return 'madeira'

cen = np.array([p.center[:] for p in me.polygons]); nor = np.array([p.normal[:] for p in me.polygons])
area = np.array([p.area for p in me.polygons])
tel = (nor[:, 2] > .15) & (cen[:, 2] > BEIRAL)
cls = [classe(p, tel) for p in me.polygons]

# ---------------------------------------------------------------- planos das águas
dirs = []
soma = {}
for k_, a_ in zip(map(tuple, np.round(nor[tel] * 20).astype(int)), area[tel]):
    soma[k_] = soma.get(k_, 0) + a_
for k_, a_ in sorted(soma.items(), key=lambda x: -x[1])[:4]:
    nk = np.array(k_) / 20.; dirs.append(nk / np.linalg.norm(nk))
planos = []
for nk in dirs:
    s_ = tel & ((nor @ nk) > .985)
    dist = cen[s_] @ nk
    h, e = np.histogram(dist, bins=int((dist.max() - dist.min()) / .04) + 1, weights=area[s_])
    for i in range(len(h)):
        if h[i] > .12 * h.sum() and h[i] >= h[max(0, i - 1)] and h[i] >= h[min(len(h) - 1, i + 1)]:
            d_ = (e[i] + e[i + 1]) / 2
            if not any((nk @ q[0]) > .99 and abs(d_ - q[1]) < .15 for q in planos):
                planos.append((nk, d_))
print('planos', len(planos))

import mathutils
from scipy.ndimage import binary_closing
apagar, caixa = [], {}
for p in me.polygons:
    if not tel[p.index]:
        continue
    c = np.array(p.center[:]); best = None
    for i, (nk, d_) in enumerate(planos):
        dd = c @ nk - d_
        if abs(dd) < .03 and np.array(p.normal[:]) @ nk > .97 and (best is None or abs(dd) < abs(best[1])):
            best = (i, dd)
    if best is None:
        continue
    rente = abs(best[1]) < .03 and np.array(p.normal[:]) @ planos[best[0]][0] > .97
    if not rente:
        apagar.append(p.index)       # telha solta, levantada ou torta
    if rente:
        caixa.setdefault(best[0], []).append(np.array([me.vertices[v].co[:] for v in p.vertices]))
print('telhas apagadas', len(apagar), 'de', int(tel.sum()))

# retângulo de cada água (no plano) e tudo o que está dentro dele, de qualquer classe, sai: telhas, caibros, cata-ventos
retas = {}
for i, lista in caixa.items():
    nk, d_ = planos[i]
    t1 = np.cross(nk, [0, 1, 0]); t1 /= np.linalg.norm(t1)
    t2 = np.cross(nk, t1)
    pts = np.concatenate(lista)
    retas[i] = (t1, t2, (pts @ t1).min(), (pts @ t1).max(), (pts @ t2).min(), (pts @ t2).max())
apagar = set()
cen = np.array([p.center[:] for p in me.polygons])
for i, (t1, t2, a1, b1, a2, b2) in retas.items():
    nk, d_ = planos[i]
    x1, x2, dd = cen @ t1, cen @ t2, cen @ nk - d_
    alinha = nor @ nk
    dentro = (x1 > a1 + .08) & (x1 < b1 - .08) & (x2 > a2 + .08) & (x2 < b2 - .08) & (abs(dd) < TOL) \
        & (dd > -.03)     # o que está na água ou sobe dela; o que fica abaixo (paredes, vigas) fica
    miolo = (x1 > a1 + .35) & (x1 < b1 - .35) & (x2 > a2 + .35) & (x2 < b2 - .35)
    apagar |= set(np.nonzero(dentro & ((np.array(cls) != 'branco') | miolo))[0].tolist())
print('faces apagadas no telhado', len(apagar))
bm = bmesh.new(); bm.from_mesh(me)
bm.faces.ensure_lookup_table()
paredes = [bm.faces[i] for i, k in enumerate(cls) if k in ('galpao', 'madeira') and abs(nor[i, 2]) < .5 and i not in apagar]
bmesh.ops.delete(bm, geom=[bm.faces[i] for i in apagar], context='FACES')
paredes = [f for f in paredes if f.is_valid]
for i, (t1, t2, a1, b1, a2, b2) in retas.items():
    nk, d_ = planos[i]
    base = nk * d_
    n1 = int(np.ceil((b1 - a1) / GRADE)); n2 = int(np.ceil((b2 - a2) / GRADE))
    g1 = np.linspace(a1, b1, n1 + 1); g2 = np.linspace(a2, b2, n2 + 1)
    for i1 in range(n1):
        for i2 in range(n2):
            q = [base + t1 * g1[x] + t2 * g2[y] for x, y in ((i1, i2), (i1 + 1, i2), (i1 + 1, i2 + 1), (i1, i2 + 1))]
            bm.faces.new([bm.verts.new(v) for v in q])
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
for _ in range(2):
    arestas = list({e for f in paredes if f.is_valid for e in f.edges if e.calc_length() > GRADE * 1.6})
    if not arestas:
        break
    r = bmesh.ops.subdivide_edges(bm, edges=arestas, cuts=1, use_grid_fill=True)
    paredes = [f for f in r['geom'] if isinstance(f, bmesh.types.BMFace) and f.is_valid]
bm.to_mesh(me); bm.free(); me.update()
uv = me.uv_layers[0].data

# ---------------------------------------------------------------- de novo: classes e textura
cen = np.array([p.center[:] for p in me.polygons]); nor = np.array([p.normal[:] for p in me.polygons])
tel = (nor[:, 2] > .15) & (cen[:, 2] > BEIRAL)
cls = [classe(p, tel) for p in me.polygons]
print('faces', len(me.polygons), {k: cls.count(k) for k in set(cls)})

BASE = {'telhado': 'telhado', 'galpao': 'galpao_luz', 'branco': 'branco_luz', 'pedra': 'pedra',
        'madeira': 'madeira', 'madeira_sombra': 'madeira_sombra', 'pedra_escura': 'pedra_escura'}
rng = np.random.default_rng(7)
tons = []
for p, k in zip(me.polygons, cls):
    cx, cy, cz = cen[p.index]
    f = 1 + rng.uniform(-.015, .015)
    if k == 'telhado':
        s_ = cz / .34 if abs(nor[p.index, 0]) > .7 or abs(nor[p.index, 2]) > .95 else (cx * .53 - cz * .85) / .34
        fila = np.floor(s_); col = np.floor((cy + .15 * (fila % 2)) / .3)
        f += .05 * np.sin(fila * 12.9 + col * 78.2)
        if s_ % 1 < .2:
            f *= .86
    elif k == 'galpao':
        t = cx if abs(nor[p.index, 1]) > .5 else cy
        f += .06 * np.sin(np.floor(t / .17) * 37.1)
    tons.append(f)
ordem = sorted(range(len(cls)), key=lambda i: (cls[i], tons[i]))
cel = 2
por_linha = W // cel
nova = np.zeros((W, W, 3), np.uint8)
nova[:] = [int(x * 255) for x in hex2srgb(PAL['galpao'])]
for pos, i in enumerate(ordem):
    r_, c_ = divmod(pos, por_linha)
    cor = np.clip(np.array(hex2srgb(PAL[BASE[cls[i]]])) * tons[i], 0, 1) * 255
    nova[r_ * cel:(r_ + 1) * cel, c_ * cel:(c_ + 1) * cel] = cor.astype(np.uint8)
    u = (c_ * cel + cel / 2) / W; v = 1 - (r_ * cel + cel / 2) / W
    for l in me.polygons[i].loop_indices:
        uv[l].uv = (u, v)
assert len(ordem) <= por_linha * por_linha
caminho = os.path.join(os.path.dirname(os.path.abspath(SAIDA)), 'celeiro_n2_textura_nova.png')
Image.fromarray(nova).save(caminho)
bpy.data.images.remove(img)
novo = bpy.data.images.load(caminho); novo.pack(); novo.colorspace_settings.name = 'sRGB'
mat = me.materials[0]
for n in mat.node_tree.nodes:
    if n.type == 'TEX_IMAGE':
        n.image = novo; n.interpolation = 'Closest' if False else 'Linear'
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, use_selection=True, export_format='GLB', export_yup=True,
                          export_image_format='AUTO', export_apply=True)
if PREVIA:
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'casas_tripo'))
    from render import render
    render(os.path.join(PREVIA, 'celeiro_n2_cima.png'), (0.65, -.7, 2), 30, 20, 50, 14, (1100, 650))
