# Gera assets/texturas/desgaste.png (256, repete sem emenda): sujeira e envelhecimento das paredes,
# madeiras e pedras, usada como "detail" triplanar no mundo por scripts/graficos/ruido.gd.
#   python3 ferramentas/textura_desgaste.py   (de dentro de projeto/)
# RGB = cor que multiplica a do material (terra, fuligem, musgo ou desbotado), A = quanto dela entra.
import numpy as np
from PIL import Image

N = 256

def ruido(periodo, oitavas, semente, estica=1):
    """Ruído de valor com FBM que emenda nas bordas; `estica` > 1 alonga na vertical (escorridos)."""
    rg = np.random.default_rng(semente)
    tot = np.zeros((N, N)); amp = 1.0
    for o in range(oitavas):
        px = periodo * 2 ** o
        py = max(1, px // estica)
        g = rg.random((py, px))
        x = np.arange(N) * px / N; y = np.arange(N) * py / N
        x0 = x.astype(int); y0 = y.astype(int)
        fx = x - x0; fy = (y - y0)[:, None]
        fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
        x1 = (x0 + 1) % px; y1 = (y0 + 1) % py
        a = g[np.ix_(y0, x0)] * (1 - fx) + g[np.ix_(y0, x1)] * fx
        b = g[np.ix_(y1, x0)] * (1 - fx) + g[np.ix_(y1, x1)] * fx
        tot += (a * (1 - fy) + b * fy) * amp
        amp *= .55
    return (tot - tot.min()) / (tot.max() - tot.min())

def torcido(n, dx, dy, forca):
    """Domain warping: lê o ruído fora do lugar, empurrado por outros dois."""
    j, i = np.mgrid[0:N, 0:N]
    return n[(j + ((dy - .5) * forca).astype(int)) % N, (i + ((dx - .5) * forca).astype(int)) % N]

def degrau(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

w1, w2 = ruido(4, 3, 11), ruido(4, 3, 12)
mancha = torcido(ruido(4, 5, 13), w1, w2, 60)
escorre = torcido(ruido(32, 2, 14, 8), w1, w2, 16)
fino = ruido(32, 3, 15)
musgo = torcido(ruido(8, 4, 16), w2, w1, 40)

terra, fuligem, verde, claro = [np.array(c, float) for c in ((.60, .47, .33), (.50, .49, .50), (.50, .58, .34), (1.0, .98, .93))]
pesos = [(terra, degrau(.45, .75, mancha) * (.6 + .4 * fino)),
         (fuligem, degrau(.55, .85, escorre) * degrau(.35, .6, 1 - mancha) * .7),
         (verde, degrau(.66, .82, musgo) * (.5 + .5 * fino) * .8)]
cor = np.ones((N, N, 3)) * claro
alfa = np.zeros((N, N))
for c, p in pesos:
    cor = cor * (1 - p[..., None]) + c * p[..., None]
    alfa = np.maximum(alfa, p)
alfa = np.clip(alfa * .8, 0, 1)
Image.fromarray((np.dstack([cor, alfa]) * 255).round().astype(np.uint8), 'RGBA').save('assets/texturas/desgaste.png')
print('ok, alfa média', alfa.mean().round(3))
