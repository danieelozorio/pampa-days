"""Pinta a ovelha numa textura 1K: UV automático e cor calculada por texel a partir
da posição 3D (regiões: focinho, olhos, chifres, orelhas, coleira, sino, cascos,
manchas). uso: pintar.py -- base.blend saida_dir [debug]"""
import bpy, sys, os, math, numpy as np
a = sys.argv[sys.argv.index('--') + 1:]
BASE, SAIDA = a[0], a[1]
DEBUG = 'debug' in a
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BASE)
ob = bpy.data.objects['Ovelha']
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
def ss(e0, e1, x): t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
def mistura(c, cor, k): return c * (1 - k[:, None]) + np.asarray(cor) * k[:, None]
# lã, pele (cara, orelhas, pernas)
PELAGENS = {'branca': ('#f3eee2', '#ecd3bd'), 'marrom': ('#8e6446', '#5a3d2c'), 'preta': ('#3b3634', '#2b2523')}
OLHO = hx('#1d1715'); CASCO = hx('#4a403a'); ORELHA_IN = hx('#e9a59c'); NARIZ = hx('#3a2a26')
# cabeça: centro, frente e lado (medidos na malha)
# (depois do endireitar.py a cabeça olha para a frente)
HC = np.array([-.06, -.38, .74]); F = np.array([0, -1., 0]); LD = np.array([1., 0, 0]); U = np.array([0, 0, 1.])
ORELHAS = [np.array([-.325, -.353, .776]), np.array([.205, -.353, .776])]
sys.path.insert(0, '/home/claude/ovelha'); from classe import classificar
_, _, RUG, _ = classificar(me)
RUG = (RUG - np.percentile(RUG, 5)) / (np.percentile(RUG, 95) - np.percentile(RUG, 5))

def cor(p, n, rug, pel):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    L, PELE = hx(PELAGENS[pel][0]), hx(PELAGENS[pel][1])
    q = p - HC; fa, lb, uc = q @ F, q @ LD, q @ U
    # lã com sombra nas dobras (não há normal map)
    k = np.clip(rug, 0, 1)
    c = L[None, :] * (1.0 - .22 * k[:, None])
    cara = (fa > -.02) & (np.abs(lb) < .2) & (uc > -.15) & (uc < .14) & ((fa > .06) | (uc > -.08))
    c[cara] = PELE
    for o in ORELHAS:
        d = np.linalg.norm(p - o, axis=1)
        orl = d < .11
        c[orl] = PELE
        c[orl & (d < .06) & ((n @ F) > .2)] = ORELHA_IN
    perna = z < .23
    c[perna] = PELE
    c[z < .05] = CASCO
    # olhos com brilho e focinho
    for sx in (-1, 1):
        d = np.sqrt((lb - sx * .1) ** 2 + ((uc - .05) * 1.1) ** 2)
        if pel != 'branca':
            c[cara & (fa > .08) & (d < .046)] = hx('#efe6d8')
        olho = cara & (fa > .08) & (d < .035)
        c[olho] = OLHO
        bri = cara & (fa > .08) & (np.sqrt((lb - sx * .1 - .012) ** 2 + (uc - .065) ** 2) < .011)
        c[bri] = 1.0
    nar = cara & (fa > .2) & (np.abs(lb) < .035) & (np.abs(uc + .05) < .018)
    c[nar] = NARIZ
    return c

def pintar(pel):
    img = np.zeros((N, N, 3)); tem = np.zeros((N, N), bool)
    for t in me.loop_triangles:
        uvs = np.array([uv[l].uv[:] for l in t.loops]) * N
        vi = list(t.vertices)
        P = V[vi]; Nn = Nv[vi]; Rr = RUG[vi]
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
        cc = cor(pp, nn, L @ Rr, pel)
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
    f = os.path.join(SAIDA, f'ovelha_{pel}.png')
    Image.fromarray((np.clip(img[::-1], 0, 1) * 255).astype(np.uint8)).save(f)
    return f

arqs = [pintar(p) for p in PELAGENS]
# material com a primeira textura (preta)
mat = bpy.data.materials.new('Ovelha'); mat.use_nodes = True
bs = mat.node_tree.nodes['Principled BSDF']; bs.inputs['Roughness'].default_value = .9
tx = mat.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arqs[0])
mat.node_tree.links.new(tx.outputs['Color'], bs.inputs['Base Color'])
me.materials.clear(); me.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'pintada.blend'))
print('ok', arqs)
