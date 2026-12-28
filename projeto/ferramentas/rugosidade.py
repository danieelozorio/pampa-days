# Mapas de rugosidade das texturas que se repetem (madeira, pedra, metal, telha e o assoalho das salas).
#   python3 ferramentas/rugosidade.py      (de dentro de projeto/)
#
# Lê a textura de cor (cinza) e grava assets/texturas/rugosidade/<nome>.png: 256 px, um canal, emenda nas
# bordas. Claro = áspero, escuro = liso. A média é sempre MEDIA, para scripts/graficos/rugosidade.gd
# saber quanto pôr em `roughness` (rugosidade final = roughness x mapa).
import os
import numpy as np
from PIL import Image, ImageFilter

PROJETO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(PROJETO, 'assets/texturas')
LADO = 256
MEDIA = 0.8


def ler(arq):
    im = Image.open(os.path.join(T, arq)).convert('L').resize((LADO, LADO), Image.BOX)
    a = np.asarray(im, float) / 255.0
    return (a - a.mean()) / (a.std() + 1e-6)


def macio(a, sx, sy=None):
    """Desfoque gaussiano que dá a volta nas bordas (a textura se repete)."""
    sy = sx if sy is None else sy
    fx = np.fft.fftfreq(LADO)[None, :]
    fy = np.fft.fftfreq(LADO)[:, None]
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * np.pi ** 2 * ((fx * sx) ** 2 + (fy * sy) ** 2))))


def ruido(semente, sx, sy=None):
    r = macio(np.random.default_rng(semente).normal(size=(LADO, LADO)), sx, sy)
    return (r - r.mean()) / r.std()


def gravar(nome, a, amp):
    a = np.tanh(a / 1.8) * 1.8
    a = MEDIA + (a - a.mean()) / a.std() * amp
    a = np.clip(a, 0.4, 1.0)
    a = np.clip(a + MEDIA - a.mean(), 0.0, 1.0)
    p = os.path.join(T, 'rugosidade', nome + '.png')
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), 'L').save(p, optimize=True)
    print('%s  media %.3f  de %.2f a %.2f' % (nome, a.mean(), a.min(), a.max()))


# madeira: o veio escuro é poro aberto (áspero); a parte clara, gasta de mão e de sol, é mais lisa
m = ler('lugares/madeira.png')
gravar('madeira', -m * 0.9 + ruido(1, 34, 9) * 0.8, 0.09)
# assoalho das salas: mais gasto no meio das tábuas, onde se pisa
m = ler('interior/madeira.png')
gravar('assoalho', -m * 0.8 + ruido(2, 30, 18) * 1.0, 0.11)
# pedra: o alto do relevo fica polido, o fundo guarda pó
m = ler('lugares/pedra.png')
gravar('pedra', -macio(m, 1.2) * 1.0 + ruido(3, 22) * 0.6, 0.09)
# metal: riscos lisos de uso e manchas foscas de encardido
m = ler('lugares/metal.png')
gravar('metal', -m * 0.5 + ruido(4, 16) * 0.9 + ruido(5, 26, 0.7) * 0.6, 0.12)
# telha de barro: manchas de limo e fuligem (escuras na cor) são ásperas; o barro limpo é mais liso
m = ler('lugares/telha.png')
gravar('telha', -macio(m, 1.0) * 1.0 + ruido(6, 12) * 0.5, 0.08)
