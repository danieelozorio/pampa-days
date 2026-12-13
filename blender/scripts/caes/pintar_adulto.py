"""Pinta o pastor alemão adulto (preto e castanho) numa textura 1K: UV automático e
cor por texel a partir da posição 3D: sela preta, máscara do focinho, orelhas,
rabo, coleira vermelha com placa, olhos, língua e unhas. Adaptado de vaca/pintar.py.
uso: pintar_adulto.py -- adulto.blend saida_dir [debug]"""
import bpy, sys, os, math, numpy as np
a = sys.argv[sys.argv.index('--') + 1:]
BASE, SAIDA = a[0], a[1]
DEBUG = 'debug' in a
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BASE)
ob = bpy.data.objects['Cao']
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



def hx(h): h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def ss(e0, e1, x): t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
def mistura(c, cor, k): return c * (1 - k[:, None]) + np.asarray(cor) * k[:, None]
PRETO = hx('#2a2421'); CAST = hx('#b8773d'); CLARO = hx('#d9a464'); MARROM = hx('#6b4226')
COLEIRA = hx('#a5302a'); PLACA = hx('#dcb54c'); OLHO = hx('#1d1411'); LINGUA = hx('#d8737a'); UNHA = hx('#3a322e')
# perfil do lombo (topo do corpo por y), medido na malha
principal_v = V[ilha == principal]
YS = np.arange(-.3, .3, .02)
TOPO = np.array([principal_v[np.abs(principal_v[:, 1] - y) < .015][:, 2].max() for y in YS])
cen = {k: V[ilha == k].mean(0) for k in range(len(tam))}
def tipo_ilha(k):
    if k == principal: return 'corpo'
    c = cen[k]
    if tam[k] > 70: return 'coleira'
    if tam[k] > 50 and c[1] < -.45: return 'lingua'
    if c[2] < .12: return 'unha'
    if min(np.linalg.norm(c - [-.108, -.33, .49]), np.linalg.norm(c - [.112, -.33, .487])) < .03: return 'olho'
    if -.45 < c[1] < -.38 and .3 < c[2] < .45 and c[0] > -.03: return 'placa'
    if -.3 < c[1] < -.24 and c[2] > .5: return 'placa'
    return 'escuro'
TIPOS = [tipo_ilha(k) for k in range(len(tam))]
print({t: TIPOS.count(t) for t in set(TIPOS)})
def ruido(p):
    return (np.sin(p[:, 0] * 31 + p[:, 1] * 9) + np.sin(p[:, 1] * 23 - p[:, 2] * 13) + np.sin(p[:, 2] * 29 + p[:, 0] * 7)) / 3
def cor(p, n, il):
    t = TIPOS[il]
    if t != 'corpo':
        return np.tile({'coleira': COLEIRA, 'lingua': LINGUA, 'unha': UNHA, 'olho': OLHO, 'placa': PLACA, 'escuro': PRETO}[t], (len(p), 1))
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    rz = ruido(p) * .018
    # base castanha, mais clara embaixo (peito, barriga, parte de dentro das pernas)
    c = mistura(np.tile(CAST, (len(p), 1)), CLARO, ss(-.1, -.6, n[:, 2]) * .8)
    # sela preta no lombo: desce dos ombros à anca
    topo = np.interp(y, YS, TOPO)
    sela = ss(-.30, -.20, y) * (1 - ss(.24, .30, y)) * ss(topo - .17, topo - .11, z + rz)
    # pescoço por cima
    pesc = ss(-.36, -.30, y) * (1 - ss(-.22, -.18, y)) * ss(.52, .58, z + rz)
    # rabo: preto em cima, castanho embaixo, ponta preta
    rabo = ss(.27, .31, y) * np.maximum(ss(-.2, .3, n[:, 2]), ss(.5, .56, y))
    preto = np.maximum.reduce([sela, pesc, rabo])
    # cabeça: focinho preto, nariz, faixa escura na testa, orelhas pretas
    cab = 1 - ss(-.27, -.22, y)
    foc = ss(-.47, -.52, y + rz) * cab
    testa = cab * ss(.60, .66, z + rz) * (1 - ss(.035, .06, np.abs(x) + rz)) * ss(-.30, -.36, y) * (1 - ss(-.48, -.44, y))
    orelha = cab * ss(.665, .69, z) * (y > -.45)
    preto = np.maximum.reduce([preto, foc, testa * .85, orelha])
    c = mistura(c, MARROM, ss(.5, .62, z) * cab * .35)   # cara um pouco mais escura em cima
    c = mistura(c, PRETO, np.clip(preto, 0, 1))
    # pinta castanha acima dos olhos (sobrancelha)
    for sx in (-1, 1):
        d = np.linalg.norm((p - [sx * .095, -.345, .535]) * [1, 1.2, 1.4], axis=1)
        c = mistura(c, CAST, 1 - ss(.012, .022, d))
    # unhas
    c = mistura(c, UNHA, 1 - ss(.012, .022, z) * 1.0 * (y > -.45))
    return c

def pintar(pel):
    img = np.zeros((N, N, 3)); tem = np.zeros((N, N), bool)
    for t in me.loop_triangles:
        uvs = np.array([uv[l].uv[:] for l in t.loops]) * N
        vi = list(t.vertices)
        P = V[vi]; Nn = Nv[vi]; il = ilha[vi[0]]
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
        cc = cor(pp, nn, il)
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
    Image.fromarray((np.clip(img[::-1], 0, 1) * 255).astype(np.uint8)).save(os.path.join(SAIDA, 'pastor_adulto.png'))
    return os.path.join(SAIDA, 'pastor_adulto.png')
arq = pintar('x')
mat = bpy.data.materials.new('Cao'); mat.use_nodes = True
bs = mat.node_tree.nodes['Principled BSDF']; bs.inputs['Roughness'].default_value = .9
tx = mat.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arq)
mat.node_tree.links.new(tx.outputs['Color'], bs.inputs['Base Color'])
me.materials.clear(); me.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAIDA, 'pintado.blend'))
print('ok', arq)
