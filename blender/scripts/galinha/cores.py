"""Pelagens da galinha: recolore as penas da textura do Tripo mantendo a sombra.
Crista, barbela, bico, olhos e pés ficam como vieram (escolhidos pela posição 3D
de cada texel e pela cor). uso: cores.py -- base.blend g_cor.png pasta_saida"""
import bpy, sys, os, numpy as np
from PIL import Image
a = sys.argv[sys.argv.index('--') + 1:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hsv import rgb2hsv
bpy.ops.wm.open_mainfile(filepath=a[0])
me = [o for o in bpy.data.objects if o.type == 'MESH'][0].data
me.calc_loop_triangles()
im = np.asarray(Image.open(a[1]).convert('RGB'))[::-1] / 255.   # linha 0 = v 0
N = im.shape[0]
uv = me.uv_layers.active.data
V = np.array([v.co[:] for v in me.vertices])
pos = np.full((N, N, 3), np.nan)
for t in me.loop_triangles:
    uvs = np.array([uv[l].uv[:] for l in t.loops]) * N
    P = V[list(t.vertices)]
    x0, y0 = np.maximum(np.floor(uvs.min(0) - 1).astype(int), 0); x1, y1 = np.minimum(np.ceil(uvs.max(0) + 1).astype(int), N - 1)
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
    q = np.stack([gx.ravel(), gy.ravel()], 1)
    A, B, C = uvs
    den = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
    if abs(den) < 1e-12: continue
    l1 = ((B[1] - C[1]) * (q[:, 0] - C[0]) + (C[0] - B[0]) * (q[:, 1] - C[1])) / den
    l2 = ((C[1] - A[1]) * (q[:, 0] - C[0]) + (A[0] - C[0]) * (q[:, 1] - C[1])) / den
    L = np.stack([l1, l2, 1 - l1 - l2], 1)
    d = (L > -.06).all(1)
    if not d.any(): continue
    L = np.clip(L[d], 0, 1); L /= L.sum(1, keepdims=True)
    px = q[d].astype(int)
    pos[px[:, 1], px[:, 0]] = L @ P
tem = ~np.isnan(pos[..., 0])
x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
hsv = rgb2hsv(im); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
with np.errstate(invalid='ignore'):
    pe = z < .095
    bico = np.linalg.norm(pos - [-.03, -.265, .43], axis=-1) < .055
    vermelho = ((h < 16) | (h > 340)) & (s > .42) & (z > .3) & (y < 0)
    pupila = (v < .32) & (z > .35)
    # olho: tudo perto de uma pupila (branco do olho junto)
    P_pup = pos[pupila & tem]
    olho = np.zeros_like(pe)
    if len(P_pup):
        for c in (P_pup[P_pup[:, 0] < -.03].mean(0), P_pup[P_pup[:, 0] >= -.03].mean(0)):
            if not np.isnan(c).any(): olho |= np.linalg.norm(pos - c, axis=-1) < .03
    pena = tem & ~pe & ~bico & ~vermelho & ~olho
pena = np.nan_to_num(pena).astype(bool)
k = pena.astype(float)
for _ in range(2):
    k = (k + np.roll(k, 1, 0) + np.roll(k, -1, 0) + np.roll(k, 1, 1) + np.roll(k, -1, 1)) / 5
k = np.where(tem, np.maximum(k, pena), pena)[..., None]
# sombra das penas: luminância relativa (cara salmão vira a mesma cor da pena)
lum = (im @ [.3, .59, .11])
luz = np.clip(lum / np.percentile(lum[pena], 75), 0, 1.15)[..., None]
def hx(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)])
CORES = {'amarela': '#ecc89a', 'branca': '#f6f1e7', 'preta': '#38322f', 'ruiva': '#b45a32', 'carijo': '#958e88', 'pintada': '#c9a27a'}
os.makedirs(a[2], exist_ok=True)
for nome, c in CORES.items():
    alvo = hx(c)
    cor = np.clip(alvo * luz, 0, 1)
    if nome == 'carijo':   # listras claras e escuras (carijó)
        lis = (np.sin(np.nan_to_num(z) * 230 + np.nan_to_num(x) * 40) > .1)[..., None]
        cor = np.where(lis, cor * .62, np.clip(cor * 1.12, 0, 1))
    if nome == 'pintada':  # pintinhas claras
        pin = (np.sin(np.nan_to_num(x) * 160) * np.sin(np.nan_to_num(y) * 150) * np.sin(np.nan_to_num(z) * 140) > .45)[..., None]
        cor = np.where(pin, np.clip(cor * 1.35, 0, 1), cor * .9)
    novo = im * (1 - k) + cor * k
    Image.fromarray((np.clip(novo[::-1], 0, 1) * 255).astype(np.uint8)).save(os.path.join(a[2], f'galinha_{nome}.png'))
print('penas', round(pena.mean() * 100, 1), '%')
