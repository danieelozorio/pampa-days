"""Pinta a vaca numa textura 1K: UV automático e cor calculada por texel a partir
da posição 3D (regiões: focinho, olhos, chifres, orelhas, coleira, sino, cascos,
manchas). uso: pintar.py -- base.blend saida_dir [debug]"""
import bpy, sys, os, math, numpy as np
a = sys.argv[sys.argv.index('--') + 1:]
BASE, SAIDA = a[0], a[1]
DEBUG = 'debug' in a
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BASE)
ob = bpy.data.objects['Vaca']
me = ob.data
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
if not me.uv_layers:
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.006)
    bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.shade_smooth()
me.calc_loop_triangles()
N = 1024
uv = me.uv_layers.active.data
V = np.array([v.co[:] for v in me.vertices]); Nv = np.array([v.normal[:] for v in me.vertices])
# ilhas pequenas = sino e badalo
import collections
adj = collections.defaultdict(list)
for e in me.edges: adj[e.vertices[0]].append(e.vertices[1]); adj[e.vertices[1]].append(e.vertices[0])
ilha = -np.ones(len(V), int); k = 0
for i in range(len(V)):
    if ilha[i] >= 0: continue
    st = [i]; ilha[i] = k
    while st:
        x = st.pop()
        for o in adj[x]:
            if ilha[o] < 0: ilha[o] = k; st.append(o)
    k += 1
tam = np.bincount(ilha); principal = tam.argmax()
SINO = ilha != principal

def hx(h): h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
PELAGENS = {
    'preta': ('#35312f', '#4a4340'), 'caramelo': ('#d7a04f', '#b9853f'),
    'marrom': ('#8b5a3c', '#6f4630'), 'avermelhada': ('#b4603f', '#944b31')}
CREME = hx('#f5eddc'); ROSA = hx('#f0a49b'); NARINA = hx('#c4716d'); OLHO = hx('#231a17')
CHIFRE = hx('#ece0c2'); COLEIRA = hx('#8a4a2a'); SINO_C = hx('#d9a63e'); CASCO = hx('#5b514c')
ORELHA_IN = hx('#eea79e'); BOCHECHA = hx('#f3b9ab')

def ss(e0, e1, x): t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
def mistura(c, cor, k): return c * (1 - k[:, None]) + np.asarray(cor) * k[:, None]

rng = np.random.default_rng(7)
# manchas no corpo: centros na superfície (escolhidos entre vértices do corpo), raios variados
corpo_idx = np.where((V[:, 2] > .25) & (V[:, 1] > -.3) & (~SINO))[0]
MANCHAS = []
for _ in range(9):
    c = V[rng.choice(corpo_idx)]
    MANCHAS.append((c, rng.uniform(.11, .2)))
for c in ([.25, .15, .45], [-.2, .35, .3], [.15, .1, .2], [-.15, -.25, .15]):   # pernas e flanco
    MANCHAS.append((np.array(c), .09))

def ruido(p):
    return (np.sin(p[:, 0] * 23 + p[:, 1] * 7) + np.sin(p[:, 1] * 19 - p[:, 2] * 11) + np.sin(p[:, 2] * 27 + p[:, 0] * 5)) / 3

def cor(p, n, sino, pel):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    ax = np.abs(x)
    if DEBUG:
        c = np.stack([ss(0, 1.2, z), ss(-.8, .8, y), .5 + .5 * np.sign(x)], 1) * .8 + .2
        lin = (np.abs((z * 10) - np.round(z * 10)) < .06) | (np.abs((y * 10) - np.round(y * 10)) < .06)
        c[lin] = 0
        return c
    P1, P2 = hx(PELAGENS[pel][0]), hx(PELAGENS[pel][1])
    c = np.tile(CREME, (len(p), 1))
    # manchas
    m = np.zeros(len(p))
    for cc, r in MANCHAS:
        d = np.linalg.norm(p - cc, axis=1) + ruido(p) * .025
        m = np.maximum(m, 1 - ss(r - .015, r + .015, d))
    m *= (y > -.42)   # não pinta a cabeça com as manchas do corpo
    c = mistura(c, P1, m)
    # cabeça: mancha sobre o olho direito dele (x<0) e as orelhas
    cab = (y < -.38) & (z > .78)
    mc = cab & (x < -.02) & (np.linalg.norm((p - [-.2, -.6, .95]) * [1, .8, 1.1], axis=1) + ruido(p) * .02 < .2)
    c[mc] = P1
    orelha = (ax > .3) & (z > .85) & (y < -.25)
    c[orelha] = P1
    c[orelha & (n[:, 1] < -.25)] = ORELHA_IN
    # topete creme e chifres
    chifre = (z > 1.06) & (ax > .1) & (ax < .34)
    c[chifre] = CHIFRE
    # focinho
    foc = (y < -.58) & (z < .83) & (z > .48)
    c[foc] = ROSA
    for sx in (-1, 1):
        nar = np.linalg.norm((p - [sx * .1, -.75, .7]) * [1, .6, 1.3], axis=1) < .045
        c[nar] = NARINA
    # olhos e brilho
    for sx in (-1, 1):
        d = np.linalg.norm((p - [sx * .19, -.62, .9]) * [1, .5, .8], axis=1)
        c[d < .055] = OLHO
        b = np.linalg.norm((p - [sx * .19 + .015, -.64, .925]) * [1, .5, 1], axis=1) < .016
        c[b] = 1.0
        bo = np.linalg.norm((p - [sx * .3, -.6, .78]) * [1, .6, 1], axis=1)
        k = (1 - ss(.03, .07, bo)) * .7
        c = mistura(c, BOCHECHA, k)
    # coleira: faixa num plano inclinado (do sino, embaixo, até a nuca)
    dcol = (y + .5) * .894 - (z - .45) * .447
    col = (np.abs(dcol) < .035) & (z > .3) & (z < .56) & (y > -.6) & (y < -.1) & ~foc
    c[col] = COLEIRA
    # rabo: ponta escura
    c[(y > .66) & (z < .5)] = P2
    # cascos
    c[(z < .07) & (y > -.6)] = CASCO
    c[sino] = SINO_C
    return c

def pintar(pel):
    img = np.zeros((N, N, 3)); tem = np.zeros((N, N), bool)
    for t in me.loop_triangles:
        uvs = np.array([uv[l].uv[:] for l in t.loops]) * N
        vi = list(t.vertices)
        P = V[vi]; Nn = Nv[vi]; sino = SINO[vi[0]]
        x0, y0 = np.floor(uvs.min(0) - 1).astype(int); x1, y1 = np.ceil(uvs.max(0) + 1).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, N - 1), min(y1, N - 1)
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        q = np.stack([gx.ravel(), gy.ravel()], 1)
        A, B, C = uvs
        den = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
        if abs(den) < 1e-12: continue
        l1 = ((B[1] - C[1]) * (q[:, 0] - C[0]) + (C[0] - B[0]) * (q[:, 1] - C[1])) / den
        l2 = ((C[1] - A[1]) * (q[:, 0] - C[0]) + (A[0] - C[0]) * (q[:, 1] - C[1])) / den
        l3 = 1 - l1 - l2
        L = np.stack([l1, l2, l3], 1)
        dentro = (L > -.04).all(1)
        if not dentro.any(): continue
        L = np.clip(L[dentro], 0, 1); L /= L.sum(1, keepdims=True)
        pp = L @ P; nn = L @ Nn; nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
        cc = cor(pp, nn, np.full(len(pp), sino), pel)
        px = q[dentro].astype(int)
        img[px[:, 1], px[:, 0]] = cc; tem[px[:, 1], px[:, 0]] = True
    # dilata para as costuras
    for _ in range(6):
        falta = ~tem
        if not falta.any(): break
        acc = np.zeros_like(img); cnt = np.zeros((N, N))
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            s = np.roll(np.roll(img, dy, 0), dx, 1); st = np.roll(np.roll(tem, dy, 0), dx, 1)
            acc[st] += s[st]; cnt[st] += 1
        nov = falta & (cnt > 0)
        img[nov] = acc[nov] / cnt[nov][:, None]; tem |= nov
    from PIL import Image
    f = os.path.join(SAIDA, f'vaca_{pel}.png')
    Image.fromarray((np.clip(img[::-1], 0, 1) * 255).astype(np.uint8)).save(f)
    return f

arqs = [pintar('preta')] if DEBUG else [pintar(p) for p in PELAGENS]
# material com a primeira textura (preta)
mat = bpy.data.materials.new('Vaca'); mat.use_nodes = True
bs = mat.node_tree.nodes['Principled BSDF']; bs.inputs['Roughness'].default_value = .9
tx = mat.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arqs[0])
mat.node_tree.links.new(tx.outputs['Color'], bs.inputs['Base Color'])
me.materials.clear(); me.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'pintada.blend'))
print('ok', arqs)
