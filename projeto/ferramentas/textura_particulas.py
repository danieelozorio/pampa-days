# Folha de figuras das partículas: python3 projeto/ferramentas/textura_particulas.py
# Gera assets/texturas/particulas.png (512 x 512, 4 x 4 quadros de 128 px): RGB = claro-escuro, A = recorte.
# Todos os efeitos de scripts/graficos/particulas.gd usam só esta textura.
#   0 ponto macio   1 fumaça      2 lasca     3 torrão
#   4 capim         5 gota        6 coroa     7 anel
#   8 a 11 folhas (leaf_atlas.png)
#  12 chama        13 paina      14 risco    15 brilho
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(AQUI, '..', 'assets', 'texturas')
N, S = 128, 4
rng = np.random.default_rng(13)
yy, xx = np.mgrid[0:N, 0:N]
x = (xx + .5) / N * 2 - 1
y = (yy + .5) / N * 2 - 1
r = np.hypot(x, y)
folha = np.zeros((N * 4, N * 4, 4), np.float32)
folha[..., :3] = 1


def suave(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def por(i, a, rgb=None):
    cy, cx = divmod(i, 4)
    # 5 px de folga na beirada: os mipmaps não misturam um quadro com o vizinho
    a = a * suave(1.0, .92, np.maximum(abs(x), abs(y)))
    folha[cy * N:cy * N + N, cx * N:cx * N + N, 3] = np.clip(a, 0, 1)
    if rgb is not None:
        rgb = np.clip(rgb, 0, 1)
        folha[cy * N:cy * N + N, cx * N:cx * N + N, :3] = rgb[..., None] if rgb.ndim == 2 else rgb


def ruido(cel):
    g = Image.fromarray((rng.random((cel, cel)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)
    return np.asarray(g, np.float32) / 255


def desenho(f):
    im = Image.new('L', (N * S, N * S), 0)
    f(ImageDraw.Draw(im), N * S)
    return np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255


def poligono(pts):
    return desenho(lambda d, n: d.polygon([((a + 1) / 2 * n, (b + 1) / 2 * n) for a, b in pts], fill=255))


por(0, np.exp(-r * r * 5.5) * suave(1, .8, r))
# fumaça: bolinhas somadas, com a luz de cima
f = np.zeros((N, N), np.float32)
luz = np.zeros((N, N), np.float32)
for k in range(15):
    a, d, q = rng.random() * 6.28, rng.random() ** .6 * .52, .34 + rng.random() * .24
    cx, cy = np.cos(a) * d, np.sin(a) * d
    b = np.clip(1 - np.hypot(x - cx, y - cy) / q, 0, 1) ** .8
    luz = np.maximum(luz, b * (.62 - cy * .5 - (y - cy) * .6))
    f = 1 - (1 - f) * (1 - b * .34)
por(1, f * (.7 + .5 * ruido(7)) * suave(.98, .45, r), .74 + .26 * suave(.1, .75, luz))
# lasca e torrão: chapadas de luz em cada face
por(2, poligono([(-.75, .1), (-.2, -.38), (.8, -.2), (.6, .22), (-.1, .42)]), np.where(y < x * .16 - .02, 1.0, .68))
t = np.arctan2(y, x)
borda = .62 + .07 * np.sin(3 * t + 1) + .05 * np.sin(5 * t)
por(3, suave(borda + .03, borda - .03, r), .66 + .34 * suave(.35, -.4, y + x * .4))
por(4, poligono([(-.10, .9), (.10, .9), (.13, .2), (.06, -.4), (-.12, -.92), (-.10, -.3), (-.05, .2)]), np.where(x < .02, 1.0, .72))
# gota de pé: ponta em cima
w = .24 * suave(-.9, .35, y) * suave(.82, .55, y) ** .5
por(5, suave(.05, -.03, abs(x) - w) * suave(-.92, -.6, y) * suave(.84, .74, y), .8 + .2 * suave(.1, -.1, x))


def coroa(d, n):
    for a in (-.95, -.5, 0, .5, .95):
        px, py = np.sin(a), -np.cos(a)
        c = (n * .5 + px * n * .10, n * .84 + py * n * .05)
        e = (n * .5 + px * n * .36, n * .84 + py * n * (.62 if a == 0 else .46))
        d.line([c, e], fill=220, width=n // 34)
        d.ellipse([e[0] - n * .026, e[1] - n * .026, e[0] + n * .026, e[1] + n * .026], fill=255)
    d.arc([n * .32, n * .76, n * .68, n * .92], 0, 360, fill=170, width=n // 50)


por(6, desenho(coroa))
por(7, suave(.10, .02, abs(r - .78)) * .9 + suave(.07, .0, abs(r - .45)) * .35)
at = Image.open(os.path.join(TEX, 'leaf_atlas.png')).convert('RGBA')
q = at.width // 4
for k in range(4):
    p = np.asarray(at.crop((k * q, 0, k * q + q, at.height)).resize((N, N), Image.LANCZOS), np.float32) / 255
    por(8 + k, p[..., 3], p[..., :3].mean(-1) * .45 + .55)
# chama: língua com a ponta para cima
w = .50 * np.clip((y + .95) / 1.25, 0, 1) ** 1.15 * np.clip((.92 - y) / .55, 0, 1) ** .5
w = np.maximum(w, 1e-3)
u = abs(x + .07 * np.sin(y * 4.2)) / w
por(12, suave(1.0, .35, u) * suave(-.95, -.55, y), .55 + .45 * suave(.9, .1, u))


def paina(d, n):
    for k in range(26):
        a = k / 26 * 6.283 + rng.random() * .15
        q = n * (.34 + rng.random() * .10)
        d.line([(n / 2, n / 2), (n / 2 + np.cos(a) * q, n / 2 + np.sin(a) * q)], fill=135, width=n // 110)


por(13, np.maximum(desenho(paina), np.exp(-r * r * 9) * .8))
por(14, np.exp(-(x / .30) ** 2) * suave(-1, .55, y) * suave(.96, .75, y))
por(15, np.exp(-r * r * 30) + .42 * np.exp(-r * r * 6) * suave(1, .7, r))
im = Image.fromarray((folha * 255 + .5).astype(np.uint8), 'RGBA')
im.save(os.path.join(TEX, 'particulas.png'), optimize=True)
