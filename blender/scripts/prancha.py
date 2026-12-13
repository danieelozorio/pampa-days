"""Recolore a textura de um modelo (Hunyuan3D, Tripo) com a prancha de cores do jogo.

A prancha é a de prototipo-web/arte/paleta-conceito.json, a mesma do PAL em lib.py.
Cada regra liga um tom do modelo (L, C, h em CIELAB) a um tom da prancha; cada pixel anda para a
prancha conforme a distância aos tons do modelo (pesos suaves), guardando o próprio detalhe
(a variação de luz e de cor em volta do tom). Pixel longe de todos os tons fica como está.
Só usa numpy, para rodar no bpy ou com uma imagem solta:
    python3 prancha.py <tipo> <entrada.png|jpg> <saida.png>   (tipo: casa ou celeiro)
"""
import numpy as np

# ---------------------------------------------------------------- cor
_M = np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]])
_BRANCO = np.array([.95047, 1., 1.08883])

def srgb_lab(rgb):
    c = np.where(rgb <= .04045, rgb / 12.92, ((rgb + .055) / 1.055) ** 2.4)
    xyz = c @ _M.T / _BRANCO
    f = np.where(xyz > .008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)

def lab_srgb(lab):
    fy = (lab[..., 0] + 16) / 116
    f = np.stack([fy + lab[..., 1] / 500, fy, fy - lab[..., 2] / 200], -1)
    xyz = np.where(f ** 3 > .008856, f ** 3, (f - 16 / 116) / 7.787) * _BRANCO
    c = np.clip(xyz @ np.linalg.inv(_M).T, 0, 1)
    return np.clip(np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055), 0, 1)

def hex_lab(h):
    h = h.lstrip('#')
    return srgb_lab(np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]))

def lch(L, C, h):
    return np.array([L, C * np.cos(np.radians(h)), C * np.sin(np.radians(h))])

# ---------------------------------------------------------------- regras
# (tom do modelo em L, C, h; tom da prancha, ou None para não mexer; quanto da luz do modelo fica:
#  0 = toda da prancha, 1 = toda do modelo)
REGRAS = {
    'casa': [
        (lch(53, 34, 47), '#8D6547', .35),    # telha clara -> telhado (luz)
        (lch(41, 31, 47), '#7A563B', .35),    # telha -> telhado
        (lch(31, 25, 50), '#6A4930', .5),     # telha na sombra e tijolo da chaminé -> telhado (sombra)
        (lch(26, 17, 64), '#5B391A', .6),     # madeira escura (venezianas, esteios) -> madeira (sombra)
        (lch(42, 20, 72), '#96663D', .5),     # madeira -> madeira
        (lch(73, 11, 77), '#E9DCC0', .55),    # reboco branco -> creme da casa
        (lch(56, 15, 72), '#888773', .5),     # pedra do rodapé -> pedra
        (lch(40, 30, 100), None, 1),          # folhas e capim: ficam como estão
        (lch(55, 32, 95), None, 1),
    ],
    'celeiro': [
        (lch(30, 27, 28), '#542512', .5),     # parede vermelha -> galpão
        (lch(19, 20, 30), '#4A281C', .6),     # parede na sombra -> galpão (sombra)
        (lch(46, 25, 30), '#7A563B', .4),     # telha vermelha -> telhado (o mesmo das casas)
        (lch(79, 3, 63), '#B9B6AB', .6),      # arremate branco -> arremate (luz)
        (lch(63, 5, 56), '#B3A28F', .5),      # arremate na sombra -> arremate
        (lch(49, 6, 52), '#888773', .5),      # pedra e metal -> pedra
        (lch(34, 8, 51), '#6E6E5D', .55),     # pedra na sombra
        (lch(40, 17, 72), '#96663D', .5),     # madeira -> madeira
        (lch(40, 30, 100), None, 1),          # folhas: ficam como estão
    ],
}
SIGMA = 6.0         # quanto cada pixel se divide entre os tons vizinhos (distância CIELAB)
ALCANCE = 18.0      # até essa distância do tom mais perto o pixel muda por inteiro
QUEDA = 8.0         # depois do alcance a mudança some aos poucos

def recolorir(rgb, tipo):
    """rgb: array (..., 3) sRGB 0..1. Devolve outro array do mesmo formato."""
    forma = rgb.shape
    lab = srgb_lab(rgb.reshape(-1, 3).astype(np.float64))
    d2s, mudancas = [], []
    for fonte, alvo, guarda_luz in REGRAS[tipo]:
        dif = lab - fonte
        d2s.append((dif ** 2).sum(1))
        m = hex_lab(alvo) - fonte if alvo else np.zeros(3)
        m[0] *= (1 - guarda_luz)
        mudancas.append(m)
    D2 = np.stack(d2s, 1)
    dmin = np.sqrt(D2.min(1))
    W = np.exp(-(D2 - D2.min(1, keepdims=True)) / (2 * SIGMA ** 2))
    W /= W.sum(1, keepdims=True)
    forca = np.exp(-np.maximum(0, dmin - ALCANCE) ** 2 / (2 * QUEDA ** 2))
    novo = lab + (W @ np.stack(mudancas)) * forca[:, None]
    return lab_srgb(novo).reshape(forma)

def desbotar(rgb):
    """O mesmo modelo largado: menos cor, mais escuro, puxado para a poeira."""
    cinza = rgb[..., :3] @ np.array([.299, .587, .114])
    out = rgb.copy()
    out[..., :3] = np.clip((rgb[..., :3] * .55 + cinza[..., None] * .45) * .78 + np.array([.05, .035, .02]), 0, 1)
    return out

def recolorir_imagem_bpy(img, tipo, largado=False):
    """Recolore uma imagem do bpy no lugar (pixels lineares? não: o bpy guarda a textura de cor em sRGB)."""
    px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
    rgb = recolorir(px[:, :3], tipo)
    if largado:
        rgb = desbotar(rgb)
    px[:, :3] = rgb
    img.pixels[:] = px.ravel()
    img.update()

if __name__ == '__main__':
    import sys
    from PIL import Image
    tipo, ent, sai = sys.argv[1:4]
    im = np.asarray(Image.open(ent).convert('RGB'), dtype=np.float64) / 255
    Image.fromarray((recolorir(im, tipo) * 255 + .5).astype(np.uint8)).save(sai)
