"""Ondinhas da água (assets/texturas/agua_ondas.png), que repetem sem emenda.

R, G = inclinação da onda em x e em y (0,5 = plano)   B = altura   A = cáusticas (luz juntada pelas ondas no fundo)

As cáusticas saem das próprias ondas: um feixe de luz por ponto, desviado pela inclinação, somado onde bate no fundo.
Uso: python3 projeto/ferramentas/ondas_agua.py   (depois: godot --headless --path projeto --import)
"""
import os
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(41)
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/texturas/agua_ondas.png')


def ondas(k_min, k_max, queda, n=N):
    """Ruído gaussiano com o espectro de onda pequena de água: anel de frequências, sem direção preferida."""
    kx = np.fft.fftfreq(n) * n
    ky = np.fft.rfftfreq(n) * n
    k = np.hypot(kx[:, None], ky[None, :])
    amp = np.where((k >= k_min) & (k <= k_max), np.maximum(k, 1) ** -queda, 0.0)
    fase = rng.uniform(0, 2 * np.pi, k.shape)
    h = np.fft.irfft2(amp * np.exp(1j * fase), s=(n, n))
    return h / h.std()


def inclina(h):
    return (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2


def borra(a, s):
    kx = np.fft.fftfreq(N)
    f = np.exp(-2 * (np.pi * s) ** 2 * (kx[:, None] ** 2 + np.fft.rfftfreq(N)[None, :] ** 2))
    return np.fft.irfft2(np.fft.rfft2(a) * f, s=(N, N))


h = ondas(3, 30, 2.15)
h = h + 0.22 * h * np.abs(h) / 2      # cristas um pouco mais finas que os vales
gx, gy = inclina(h)
q = max(np.percentile(np.abs(gx), 99.7), np.percentile(np.abs(gy), 99.7))

# cáusticas
hc = ondas(2, 9, 1.4)
cx, cy = inclina(hc)
luz = np.zeros((N, N))
yy, xx = np.mgrid[0:N, 0:N].astype(float)
desvio = 15.0 / cx.std()
for sx in np.arange(0, 1, .25):
    for sy in np.arange(0, 1, .25):
        # a inclinação entre os pontos é lida no ponto mais perto e alisada depois
        ix = np.floor(xx + sx + cx * desvio).astype(int) % N
        iy = np.floor(yy + sy + cy * desvio).astype(int) % N
        np.add.at(luz, (iy, ix), 1.0 / 16)
luz = borra(luz, 1.5)
luz = np.clip((luz - .7) / (np.percentile(luz, 99.0) - .7), 0, 1) ** .9

canal = lambda v: np.clip(v * 255 + .5, 0, 255).astype(np.uint8)
im = np.stack([canal(.5 + .5 * gx / q), canal(.5 + .5 * gy / q), canal(.5 + h / 7), canal(luz)], -1)
Image.fromarray(im, 'RGBA').save(SAIDA, optimize=True)
print(SAIDA, os.path.getsize(SAIDA) // 1024, 'KB; caustica media %.2f' % luz.mean())
