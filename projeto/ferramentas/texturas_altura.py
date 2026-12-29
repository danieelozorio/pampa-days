# Gera o mapa de altura da terra seca batida (repete sem emenda), lido por ruido.gdshaderinc:
#   python3 ferramentas/texturas_altura.py   (de dentro de projeto/)
# assets/texturas/altura/terra_seca.png (cobre 3,2 m): placas rachadas com torrões soltos.
#   R, G = inclinação em x e z (0,5 = plano; 0 e 1 = -1 e +1)   B = fresta (1 no fundo da rachadura)
# A inclinação já vem pronta: uma leitura no shader em vez das três que a altura crua pediria.
import os
import numpy as np
from PIL import Image

N = 512
METROS = 3.2
CELULAS = 11          # placas de uns 29 cm por lado
rng = np.random.default_rng(35)

def ruido(cels):
    """Ruído de valor que repete, de 0 a 1."""
    g = rng.random((cels, cels))
    x = np.arange(N) / N * cels
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    a, b = i % cels, (i + 1) % cels
    lin = g[:, a] * (1 - f) + g[:, b] * f
    return lin[a] * (1 - f)[:, None] + lin[b] * f[:, None]

def borrar(a, s):
    """Gaussiana que dá a volta na borda (pela FFT)."""
    k = np.fft.fftfreq(N)
    g = np.exp(-2 * (np.pi * s) ** 2 * (k[:, None] ** 2 + k[None, :] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g))

y, x = np.mgrid[0:N, 0:N] / N * CELULAS
# as rachaduras não são retas: entorta o plano antes de achar a placa
x = x + (ruido(16) - .5) * .55 + (ruido(48) - .5) * .20
y = y + (ruido(16) - .5) * .55 + (ruido(48) - .5) * .20
sem = np.stack(np.mgrid[0:CELULAS, 0:CELULAS][::-1], -1) + rng.uniform(.08, .92, (CELULAS, CELULAS, 2))
tom = rng.random((CELULAS, CELULAS))
dist, quem = [], []
cx, cy = np.floor(x).astype(int), np.floor(y).astype(int)
for oy in range(-2, 3):
    for ox in range(-2, 3):
        i, j = cx + ox, cy + oy
        s = sem[j % CELULAS, i % CELULAS]
        dist.append(np.hypot(x - s[..., 0] - (i - i % CELULAS), y - s[..., 1] - (j - j % CELULAS)))
        quem.append(tom[j % CELULAS, i % CELULAS])
dist, quem = np.array(dist), np.array(quem)
o = np.argsort(dist, 0)
d1, d2 = (np.take_along_axis(dist, o[k:k + 1], 0)[0] for k in (0, 1))
placa = np.take_along_axis(quem, o[:1], 0)[0]
junta = (d2 - d1) * METROS / CELULAS / 2        # metros até a rachadura, mais ou menos

# largura: umas bem abertas, outras só um risco, outras fecham no meio do caminho
larg = .016 * np.clip((ruido(9) * .7 + ruido(23) * .3 - .30) / .35, 0, 1)
fresta = np.clip(1 - junta / np.maximum(larg, 1e-4), 0, 1) * np.clip(larg / .006, 0, 1)
fresta = borrar(fresta, .9)

# altura em metros: placa meio abaulada de beira arredondada, umas mais altas, chão ondulado e torrões
h = .010 * (1 - np.exp(-junta / .022)) * np.clip(larg / .008, .15, 1)
h += .005 * borrar(placa, 1.6) + .010 * ruido(13) + .004 * ruido(40)
h -= .016 * fresta
torrao = np.zeros((N, N))
yy, xx = np.mgrid[0:N, 0:N] * METROS / N
for _ in range(150):
    r = rng.uniform(.012, .034)
    dx = (xx - rng.uniform(0, METROS) + METROS / 2) % METROS - METROS / 2
    dy = (yy - rng.uniform(0, METROS) + METROS / 2) % METROS - METROS / 2
    a = rng.uniform(0, np.pi)
    d = np.hypot(dx * np.cos(a) + dy * np.sin(a), (dy * np.cos(a) - dx * np.sin(a)) * rng.uniform(1.1, 1.6)) / r
    torrao = np.maximum(torrao, r * .55 * np.sqrt(np.clip(1 - d * d, 0, 1)))
h = borrar(h + torrao, 1.0)
fresta = fresta * (torrao < .003)

passo = 2 * METROS / N
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / passo
gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / passo
img = np.stack([gx * .5 + .5, gy * .5 + .5, borrar(fresta, .5)], -1)
os.makedirs('assets/texturas/altura', exist_ok=True)
Image.fromarray((img.clip(0, 1) * 255 + .5).astype(np.uint8)).save('assets/texturas/altura/terra_seca.png', optimize=True)
print('inclinação: desvio %.3f, máx %.2f; fresta: %.1f%% do chão' % (gx.std(), abs(gx).max(), 100 * (fresta > .3).mean()))
