#!/usr/bin/env python3
"""Mapas de normais do jogo (scripts/graficos/relevo.gd liga cada um ao seu material).

    python3 projeto/ferramentas/normais.py          # escreve em projeto/assets/texturas/normais/
    godot --headless --path projeto --import

Cada mapa sai de uma altura: a da própria textura de cor (assim o relevo cai em cima do desenho) mais
formas médias, de 3 a 15 cm, que são as que a câmera do jogo consegue mostrar (40 a 90 pixels por metro);
grão mais fino que isso some nos mipmaps. A força é a inclinação média (rms) pedida, igual em toda
textura; o acerto fino é o normal_scale em relevo.gd. Verde para cima (OpenGL), como o Godot usa.
Madeira, pedra, reboco, telha, metal e palha repetem nos UVs em metros do kit da Vila e dos prédios do sítio.
"""
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = Path(__file__).resolve().parent.parent
TEX = PROJ / "assets/texturas"
SAIDA = TEX / "normais"
R = np.random.default_rng(11)
IMPORT = (("compress/normal_map=0", "compress/normal_map=1"), ("mipmaps/generate=false", "mipmaps/generate=true"),
          ("detect_3d/compress_to=1", "detect_3d/compress_to=0"))
## Atlas grandes: comprimidos na placa de vídeo, como as texturas de cor e de sombra das mesmas peças.
COMPRIMIDAS = ("natureza_misto", "natureza_umbu", "ponte", "casinha", "remessa", "poco")


def cinza(arq, lado=512):
    im = Image.open(arq).convert("RGB")
    if im.size != (lado, lado):
        im = im.resize((lado, lado), Image.LANCZOS)
    return np.asarray(im, float) / 255 @ [.3, .59, .11]


def unir(a):
    return (a - a.mean()) / (a.std() + 1e-9)


def ruido(n, sy, sx=None):
    """Ruído suave que repete, com o tamanho da mancha em pixels (vertical, horizontal)."""
    return unir(ndimage.gaussian_filter(R.standard_normal((n, n)), (sy, sx or sy), mode="wrap"))


def faixa(l, fino, largo):
    """Só os detalhes entre os dois tamanhos (tira o grão e o sombreado largo da pintura)."""
    return ndimage.gaussian_filter(l, fino, mode="wrap") - ndimage.gaussian_filter(l, largo, mode="wrap")


def celulas(n, qtd):
    """Distância à borda das células (Voronoi que repete) e altura de cada célula: pedra lascada."""
    p = R.random((qtd, 2)) * n
    alt = R.random(qtd)
    y, x = np.mgrid[0:n, 0:n]
    d = np.stack([np.hypot((x - a + n / 2) % n - n / 2, (y - b + n / 2) % n - n / 2) for a, b in p])
    o = np.argsort(d, 0)[:2]
    d1, d2 = np.take_along_axis(d, o, 0)
    return d2 - d1, alt[o[0]]


def normal(h, rms, mascara=None, volta=True):
    """Altura -> mapa de normal com inclinação média rms. mascara: só ali há relevo."""
    m = "wrap" if volta else "nearest"
    gx = ndimage.correlate1d(h, [-.5, 0, .5], 1, mode=m)
    gy = ndimage.correlate1d(h, [-.5, 0, .5], 0, mode=m)
    if mascara is not None:
        gx, gy = gx * mascara, gy * mascara
    vale = mascara > .5 if mascara is not None else np.ones(h.shape, bool)
    k = rms / (np.sqrt((gx ** 2 + gy ** 2)[vale].mean()) + 1e-9)
    gx, gy = gx * k, gy * k
    # rachadura e borda não passam de uns 45 graus
    s = np.sqrt(gx ** 2 + gy ** 2)
    lim = np.where(s > .5, (.5 + .5 * np.tanh((s - .5) / .5)) / np.maximum(s, 1e-9), 1)
    n = np.dstack([-gx * lim, gy * lim, np.ones_like(h)])
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def grava(nome, n, lado):
    f = n.shape[0] // lado
    if f > 1:
        n = n.reshape(lado, f, lado, f, 3).mean((1, 3))
        n /= np.linalg.norm(n, axis=2, keepdims=True)
    arq = SAIDA / f"{nome}.png"
    Image.fromarray(np.clip(np.round((n * .5 + .5) * 255), 0, 255).astype(np.uint8)).save(arq, optimize=True)
    print(f"{nome:12} {lado}  {arq.stat().st_size // 1024} KB")


# ---------------------------------------------------------------- texturas que repetem
def alturas_kit():
    k = lambda nome: cinza(TEX / f"lugares/{nome}.png")
    h = {}
    # madeira: veio do desenho, ondas largas do veio e algumas rachaduras ao comprido
    rach = np.clip(ruido(512, 1.6, 45) - 1.9, 0, 1)
    h["madeira"] = unir(faixa(k("madeira"), 1.4, 16)) + .9 * ruido(512, 7, 90) - 2.2 * rach
    # pedra: lascas de uns 20 cm com quinas gastas, mais as manchas do desenho
    d, alt = celulas(512, 60)
    h["pedra"] = 1.5 * np.tanh(d / 14) + 2.0 * alt + .45 * unir(faixa(k("pedra"), 1.5, 14)) + .5 * ruido(512, 9)
    h["pedra"] = ndimage.gaussian_filter(h["pedra"], 1.6, mode="wrap")
    # reboco: ondas da desempenadeira e grão de areia
    h["reboco"] = 1.6 * ruido(512, 12, 26) + .8 * ruido(512, 26, 14) + .16 * ruido(512, 2.2) + .4 * unir(faixa(k("reboco"), 2, 20))
    # telha: barro ondulado, bem de leve (a telha em si já é modelada, e o UV dela aperta a largura quase 2x)
    h["telha"] = ruido(512, 12, 22) + .3 * unir(faixa(k("telha"), 5, 20))
    # metal: chapa amassada e riscada
    h["metal"] = 1.6 * ruido(512, 24) + .10 * ruido(512, 1.6, 40)
    h["palha"] = unir(faixa(k("palha"), 1.2, 14)) + .5 * ruido(512, 40, 3)
    return h


def tecido():
    """Trama aberta com fio irregular e rugas de pano (um quadro = 0,8 m no triplanar)."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n * 2 * np.pi
    f = 32
    u = np.sin(x * f + .5 * ruido(n, 40)), np.sin(y * f + .5 * ruido(n, 40))
    trama = np.where(np.sin(x * f / 2) * np.sin(y * f / 2) > 0, np.abs(u[0]), np.abs(u[1]))
    return ndimage.gaussian_filter(trama, 1.5, mode="wrap") * .8 + .9 * ruido(n, 20, 34)


def casca():
    l = cinza(TEX / "Bark_NormalTree.png")
    return faixa(l, 1.2, 30) * 9 + .12 * ruido(512, 22, 4)


def do_atlas(arq, lado, claro=None):
    """Atlas pintado (natureza): o claro/escuro fino vira relevo; `claro` diz onde a peça não é folha."""
    im = np.asarray(Image.open(arq).convert("RGB"), float) / 255
    l = im @ [.3, .59, .11]
    m = claro(im) if claro else np.ones(l.shape)
    m = ndimage.gaussian_filter(ndimage.median_filter(m.astype(float), 5), 1.5)
    n = normal(faixa(l, 1.6, 9), .36, m)
    return n


# ---------------------------------------------------------------- atlas de peça pintada (cor no vértice)
def ler_glb(arq):
    b = arq.read_bytes()
    t = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + t])
    dados = b[20 + t + 8:]

    def acesso(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        tipo = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
        col = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(dados, tipo, a["count"] * col, ini).reshape(-1, col)
    for m in j["meshes"]:
        for p in m["primitives"]:
            q = p["attributes"]
            yield acesso(q["POSITION"]), acesso(q["TEXCOORD_0"]), acesso(p["indices"]).reshape(-1, 3), acesso(q["COLOR_0"])


def sentidos(tr):
    """Comprimento, largura e espessura da tábua, pelas arestas (a mais longa de cada triângulo é a
    diagonal do quadrado e não conta)."""
    a = np.concatenate([tr[:, 1] - tr[:, 0], tr[:, 2] - tr[:, 1], tr[:, 0] - tr[:, 2]]).reshape(3, -1, 3)
    c = np.linalg.norm(a, axis=2)
    a = np.take_along_axis(a, np.argsort(c, 0)[:2, :, None], 0).reshape(-1, 3)
    c = np.linalg.norm(a, axis=1)
    a, c = a[c > 1e-5], c[c > 1e-5]
    d = a / c[:, None]
    voto = (np.abs(d @ d.T) ** 40 * c).sum(1) if len(d) < 3000 else c
    comp = d[np.argmax(voto)]
    lado = np.abs(d @ comp) < .15
    larg = d[lado][np.argmax(voto[lado])] if lado.any() else np.cross(comp, [.3, .5, .8])
    larg = larg - comp * (larg @ comp)
    larg /= np.linalg.norm(larg)
    return np.stack([comp, larg, np.cross(comp, larg)], 1)


def veio_na_peca(arq, lado, alt_madeira, menor=0.0):
    """Assa o veio da madeira no UV próprio da peça (o mesmo do mapa de sombra dela). O veio corre no
    sentido mais comprido de cada tábua, e cada tábua cai num pedaço diferente do desenho. Peças com menos
    de `menor` metros e, com `menor`, as que não são marrons ficam lisas (as pedras e a água do poço)."""
    h = np.zeros((lado, lado))
    cheio = np.zeros((lado, lado), bool)
    n = alt_madeira.shape[0]
    pecas = list(ler_glb(arq))
    # tira do desenho o que é menor que um texel do atlas
    t3 = t2 = 0.0
    for pos, uv, tri, cor in pecas:
        p, q = pos[tri], uv[tri]
        t3 += np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).sum()
        t2 += np.abs(np.cross(np.c_[q[:, 1] - q[:, 0], np.zeros(len(q))], np.c_[q[:, 2] - q[:, 0], np.zeros(len(q))])[:, 2]).sum()
    texel = np.sqrt(t3 / t2) / lado / (1.6 / n)   # em pixels do desenho
    alt_madeira = ndimage.gaussian_filter(alt_madeira, max(.7 * texel, .5), mode="wrap")
    for pos, uv, tri, cor in pecas:
        # tábuas = vértices ligados (juntando os que estão no mesmo lugar)
        _, igual = np.unique(np.round(pos, 4), axis=0, return_inverse=True)
        igual = igual.ravel()
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        t = igual[tri]
        q = igual.max() + 1
        g = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (q, q))
        peca = connected_components(g, False)[1][t[:, 0]]
        for c in np.unique(peca):
            tr = tri[peca == c]
            if menor:
                r, _, b = cor[tr].reshape(-1, cor.shape[1]).astype(float).mean(0)[:3]
            if menor and (r < b * 1.6 or np.ptp(pos[tr].reshape(-1, 3), axis=0).max() < menor):
                continue
            meio = pos[tr].reshape(-1, 3).mean(0)
            eixos = sentidos(pos[tr])
            sorte = R.random(2)
            for a in tr:
                k = (pos[a] - meio) @ eixos
                p = uv[a] * lado - .5
                x0, y0 = np.floor(p.min(0)).astype(int) - 1
                x1, y1 = np.ceil(p.max(0)).astype(int) + 1
                x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, lado - 1), min(y1, lado - 1)
                yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
                e1, e2 = p[1] - p[0], p[2] - p[0]
                det = e1[0] * e2[1] - e1[1] * e2[0]
                if abs(det) < 1e-6:
                    continue
                dx, dy = xx - p[0, 0], yy - p[0, 1]
                b1 = (dx * e2[1] - dy * e2[0]) / det
                b2 = (dy * e1[0] - dx * e1[1]) / det
                dentro = (b1 >= -.02) & (b2 >= -.02) & (b1 + b2 <= 1.02)
                s = k[0] + b1[..., None] * (k[1] - k[0]) + b2[..., None] * (k[2] - k[0])
                u = (s[..., 0] / 1.6 + sorte[0]) * n
                v = ((s[..., 1] + s[..., 2]) / 1.6 + sorte[1]) * n
                am = ndimage.map_coordinates(alt_madeira, [v, u], order=1, mode="grid-wrap")
                h[yy[dentro], xx[dentro]] = am[dentro]
                cheio[yy[dentro], xx[dentro]] = True
    # fora das ilhas repete a borda, para a emenda não virar degrau
    i = ndimage.distance_transform_edt(~cheio, return_distances=False, return_indices=True)
    return normal(h[tuple(i)], .34, cheio.astype(float), volta=False)


def main():
    SAIDA.mkdir(parents=True, exist_ok=True)
    h = alturas_kit()
    for nome, rms in {"madeira": .36, "pedra": .34, "reboco": .10, "telha": .07, "metal": .08, "palha": .34}.items():
        grava(nome, normal(h[nome], rms), 256)
    grava("tecido", normal(tecido(), .20), 256)
    grava("casca", normal(casca(), .42), 256)
    # assoalho e palha das salas: seguem o desenho das texturas de lá (vãos das tábuas)
    l = cinza(TEX / "interior/madeira.png")
    grava("assoalho", normal(faixa(l, 1.0, 14) + .012 * ruido(512, 80, 5), .26), 256)
    l = cinza(TEX / "interior/palha.png")
    grava("palha_sala", normal(faixa(l, 1.0, 14), .34), 256)
    grava("natureza_misto", do_atlas(TEX / "natureza_misto.png", 512, lambda im: im[..., 1] < im[..., 0] * 1.06 + .01), 512)
    grava("natureza_umbu", do_atlas(TEX / "natureza_umbu.png", 512, lambda im: im[..., 1] < im[..., 0] * 1.06 + .01), 512)
    for peca, lado, menor in (("ponte", 1024, 0), ("casinha", 512, 0), ("remessa", 512, 0), ("poco", 512, 1.0)):
        grava(peca, veio_na_peca(PROJ / f"assets/modelos/sitio/{peca}.glb", lado, h["madeira"], menor), lado)
    # o Godot importa como mapa de normal e com mipmaps (sem eles o relevo cintila de longe)
    for i in SAIDA.glob("*.png.import"):
        t = i.read_text()
        for a, b in IMPORT:
            t = t.replace(a, b)
        if i.name.split(".")[0] in COMPRIMIDAS:
            t = t.replace("compress/mode=0", "compress/mode=2")
        i.write_text(t)


if __name__ == "__main__":
    main()
