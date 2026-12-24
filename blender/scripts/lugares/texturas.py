# Texturas cinza e repetíveis dos lugares (a cor vem da malha): reboco, madeira, telha, pedra, metal, palha.
# uso: python3 texturas.py <projeto/assets/texturas/lugares>
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage
N = 512; R = np.random.default_rng(5)
def ruido(e, ex=None):
    a = R.standard_normal((N, N)); a = ndimage.gaussian_filter(a, (e, ex or e), mode='wrap'); return (a - a.mean()) / a.std()
def grava(nome, l, forca):
    l = np.clip(l, 0, 1); g = (l * 255).astype(np.uint8); Image.fromarray(g).save(f'{D}/{nome}.png')
    h = ndimage.gaussian_filter(l, .7, mode='wrap') * forca
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))
    n = np.dstack([-gx, gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(f'{D}/{nome}_n.png')
D = sys.argv[1]; os.makedirs(D, exist_ok=True)
# reboco caiado: pinceladas largas, manchas e uns descascados
m = .965 + .011 * ruido(18) + .009 * ruido(3, 9) + .005 * ruido(1.2)
d = ndimage.gaussian_filter((ruido(13) > 2.35).astype(float), 1.5, mode='wrap'); grava('reboco', m - .05 * d, 6)
# madeira: veio ao longo de U, com nós
u = np.linspace(0, 1, N, endpoint=False); X, Y = np.meshgrid(u, u)
q = ruido(2, 60) * .5 + ruido(5, 90) * .6; v = .5 + .5 * np.sin((Y * 14 + q * .35) * 2 * np.pi)
m = .9 - .10 * v ** 3 + .03 * ruido(.9, 26) + .03 * ruido(20, 60)
for _ in range(5):
    cx, cy = R.random(2); dx = (X - cx + .5) % 1 - .5; dy = (Y - cy + .5) % 1 - .5; r = np.hypot(dx * 1.0, dy * 2.6); m -= .16 * np.exp(-(r / .022) ** 2) + .05 * np.exp(-(r / .06) ** 2) * np.sin(r * 260)
grava('madeira', m, 5)
# telha de barro: manchas, limo e porosidade
grava('telha', .9 + .035 * ruido(14) + .03 * ruido(4) + .02 * ruido(.9) - .14 * np.clip(ruido(9) - 1.5, 0, 1), 4)
# pedra: facetas e grão
grava('pedra', .91 + .03 * ruido(20) + .025 * ruido(6) + .03 * ruido(1.0) - .1 * (np.abs(ruido(9)) < .035), 6)
grava('metal', .93 + .02 * ruido(20) + .012 * ruido(1, 14), 1.5)
grava('palha', .84 + .085 * ruido(28, .8) + .05 * ruido(9, 1.6) + .03 * ruido(20), 7)
