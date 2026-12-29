# Rosto pintado dos moradores: a frente da cabeça do Juca ganha uma textura só dela (vista de frente, 512 px), com pele limpa e
# olhos, sobrancelhas, nariz, boca, bochechas e rugas de cada pessoa. A barba e o bigode saem da própria face (a pele
# empurrada para fora), então acompanham o queixo. Usado por pessoas.py.
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

X0, Z1, LARG = -.21, 1.33, .42      # quadro: u = (x - X0) / LARG, v = (Z1 - z) / LARG (metros, frente = -Y)
OLHO_X, OLHO_Z = .087, 1.143

# olho: tamanho; iris; cilio (0 = homem, 1 = mulher); palpebra (0 aberta, 1 caída); sobr: (grossura, altura, inclinação, arco);
# boca: (largura, sorriso, lábio ou None, altura); corar: 0-1; rugas: 0-1; sardas; sombra: barba por fazer 0-1; batom
def R(olho=1.0, alto=1.0, iris='#6a3a1c', cilio=0, palpebra=.1, sobr=(1.0, 1.214, 0, 1.0), boca=(1.0, 1.0, None, 1.047), corar=.45, rugas=0, sardas=0, sombra=0, canto=0, espaco=1.0, nariz=(1.0, 1.0), pinta=None, covinha=0, sombra_olho=None, cheio=1.0, iris_k=1.0, cicatriz=None, queixo=0):
    return dict(canto=canto, espaco=espaco, nariz=nariz, pinta=pinta, covinha=covinha, sombra_olho=sombra_olho, cheio=cheio, iris_k=iris_k, cicatriz=cicatriz, queixo=queixo, olho=olho, alto=alto, iris=iris, cilio=cilio, palpebra=palpebra, sobr=sobr, boca=boca, corar=corar, rugas=rugas, sardas=sardas, sombra=sombra)

ROSTOS = {
    'peao': R(.95, .92, '#5a3015', sobr=(1.1, 1.212, .1, .9), boca=(1.1, 1.0, None, 1.047), sombra=.45),
    'patrao': R(.88, .84, '#5b6f7c', palpebra=.35, sobr=(1.25, 1.208, .12, .8), boca=(.8, .8, None, 1.038), rugas=.8),
    'pecuarista': R(.9, .86, '#4f7f9a', palpebra=.3, sobr=(1.15, 1.21, -.05, .9), boca=(.85, .8, None, 1.034), rugas=.6, corar=.55),
    'pescador': R(.86, .82, '#3f7f95', palpebra=.35, sobr=(1.35, 1.206, -.12, .9), boca=(.8, 1.1, None, 1.038), rugas=1, corar=.7),
    'gaiteiro': R(1.0, .95, '#5d7a35', sobr=(1.1, 1.222, -.06, 1.3), boca=(.95, 1.3, None, 1.038), corar=.65),
    'guarda': R(.96, .92, '#4a2612', sobr=(1.0, 1.21, .05, .8), boca=(1.0, .7, None, 1.047)),
    'aparicio': R(.86, .8, '#4a3a2c', palpebra=.4, sobr=(1.2, 1.206, -.1, .9), boca=(.85, .7, None, 1.034), rugas=.9),
    'delegado': R(.9, .82, '#4a3020', palpebra=.3, sobr=(1.3, 1.203, .22, .6), boca=(.85, .4, None, 1.034), sombra=.3),
    'padre': R(.9, .86, '#6b8296', palpebra=.35, sobr=(.95, 1.216, -.16, 1.1), boca=(1.0, 1.1, None, 1.047), rugas=.9, corar=.6),
    'ferreiro': R(.9, .86, '#3f2212', palpebra=.2, sobr=(1.45, 1.205, .16, .7), boca=(.85, .8, None, 1.038)),
    'bolicheiro': R(.95, .92, '#6a4420', palpebra=.15, sobr=(1.1, 1.218, -.08, 1.1), boca=(.9, 1.2, None, 1.034), corar=.75),
    'assador': R(.92, .86, '#4a2a14', palpebra=.2, sobr=(1.3, 1.21, .04, .9), boca=(.9, 1.3, None, 1.034), corar=.7, sombra=.35),
    'vovo': R(.82, .76, '#6c8ca0', palpebra=.5, sobr=(1.3, 1.21, -.2, 1.0), boca=(.75, 1.2, None, 1.038), rugas=1, corar=.7),
    'guri': R(1.16, 1.12, '#4f86b0', palpebra=0, sobr=(.8, 1.226, -.05, 1.1), boca=(.95, 1.5, None, 1.045), corar=.8, sardas=16),
    'guria': R(1.16, 1.12, '#5a2f14', cilio=.6, palpebra=0, sobr=(.65, 1.226, -.05, 1.1), boca=(.85, 1.5, '#a84e48', 1.045), corar=.7),
    'padeira': R(1.0, .98, '#6f8a3e', cilio=.8, sobr=(.6, 1.218, -.05, 1.3), boca=(.95, 1.4, '#c9605a', 1.047), corar=.95, sardas=10),
    'enfermeira': R(1.05, 1.02, '#4f8fc0', cilio=.9, sobr=(.55, 1.22, 0, 1.2), boca=(.85, 1.1, '#cf6468', 1.047), corar=.7),
    'medica': R(1.0, .94, '#4a2612', cilio=1, sobr=(.6, 1.215, .06, 1.3), boca=(.9, .9, '#8e3f42', 1.047), corar=.5),
    'farmaceutica': R(.92, .88, '#5f8f80', cilio=.6, palpebra=.3, sobr=(.6, 1.218, -.1, 1.2), boca=(.85, 1.0, '#bb5c58', 1.047), rugas=.7, corar=.7),
    'professora': R(1.0, .95, '#6a4420', cilio=.9, sobr=(.6, 1.22, .04, 1.4), boca=(.95, 1.1, '#b8404a', 1.047), corar=.6),
    'erveira': R(.92, .88, '#5f7034', cilio=.5, palpebra=.35, sobr=(.75, 1.214, -.1, 1.1), boca=(.95, 1.1, '#9a4c40', 1.047), rugas=1, corar=.55),
    'dona_cida': R(.97, .93, '#6a3a1c', cilio=.7, palpebra=.2, sobr=(.65, 1.217, -.12, 1.2), boca=(1.0, 1.3, '#b4524a', 1.047), rugas=.45, corar=.75),
    'guia': R(1.0, .9, '#5a3216', cilio=.8, sobr=(.8, 1.214, .06, 1.1), boca=(1.05, 1.2, '#8c4038', 1.047), corar=.5),
    'prenda_azul': R(1.08, 1.04, '#7a4a22', cilio=1, sobr=(.6, 1.221, -.04, 1.2), boca=(.85, 1.2, '#cc5560', 1.047), corar=.9),
    'prenda_rosa': R(1.06, 1.0, '#4a2612', cilio=1, sobr=(.65, 1.219, .03, 1.3), boca=(.92, 1.2, '#a83c4c', 1.047), corar=.6),
    # as seis moças: cada uma com rosto próprio (olho, inclinação, distância, nariz, boca, marcas)
    'moca_helena': R(1.08, .96, '#7a4a22', cilio=1, palpebra=.28, canto=.8, espaco=1.08, sobr=(.85, 1.219, .05, 1.0), nariz=(1.15, 1.05), boca=(1.0, .55, '#9a3e40', 1.047), cheio=1.35, corar=.4, pinta=(.052, 1.045)),
    'moca_anita': R(1.16, 1.2, '#3f86c8', cilio=1, palpebra=0, canto=-.7, espaco=.94, iris_k=1.12, sobr=(.45, 1.226, -.12, 1.5), nariz=(.7, .75), boca=(.72, 1.7, '#d25f64', 1.043), corar=.95, sardas=22, covinha=1),
    'moca_lucia': R(.88, .8, '#6e4822', cilio=.5, palpebra=.4, canto=-.5, espaco=.97, sobr=(.5, 1.226, -.18, 1.7), nariz=(.9, 1.25), boca=(.8, .6, '#a8484a', 1.045), cheio=.65, rugas=.55, corar=.35, sombra_olho='#7ab5ad'),
    'moca_jandira': R(.9, .78, '#46260f', cilio=.4, palpebra=.15, canto=1.0, espaco=.96, sobr=(1.25, 1.212, .22, .55), nariz=(1.3, 1.1), boca=(1.15, .9, '#7a3a36', 1.045), cheio=.9, corar=.3, cicatriz=(.1, 1.085), queixo=.5),
    'moca_ligia': R(1.02, 1.12, '#3f8a56', cilio=1, palpebra=.1, canto=.35, espaco=1.14, sobr=(.5, 1.226, .12, 1.9), nariz=(.8, 1.15), boca=(.8, 1.0, '#a84650', 1.05), cheio=1.15, corar=.6, sardas=12, pinta=(-.075, 1.072)),
    'moca_isadora': R(.96, .84, '#6d8aa6', cilio=.8, palpebra=.35, canto=.6, espaco=.92, sobr=(.45, 1.209, .24, .7), nariz=(.8, 1.3), boca=(.95, .12, '#b05452', 1.045), cheio=.75, corar=.2, queixo=1.0),
}

def rgb(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))
def mult(c, k): return tuple(int(min(255, max(0, v * k))) for v in c)
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

class Frente:
    """O que se vê da cabeça olhando de frente, sem o chapéu: luz da pele e máscara do cabelo (igual para todos)."""
    def __init__(s, me, T, C, plano_chapeu, CABELO, PELE, CHAPEU, n=512):
        me.calc_loop_triangles(); v = [p.co.copy() for p in me.vertices]; uv = me.uv_layers.active.data
        tris = []; laco = []
        for t in me.loop_triangles:
            c = sum((v[i] for i in t.vertices), Vector()) / 3
            if c.z < .85 or (c.z > plano_chapeu(c.y) + .012 and c.z > 1.05): continue
            tris.append(t.vertices[:]); laco.append(t.loops[:])
        s.bvh = BVHTree.FromPolygons(v, tris)
        lum = T @ np.array([.3, .59, .11]); N = T.shape[0]
        L = np.zeros((n, n)); K = np.zeros((n, n), int); s.y = np.full((n, n), 9.0)
        for j in range(n):
            for i in range(n):
                h = s.bvh.ray_cast(Vector((X0 + (i + .5) / n * LARG, -1, Z1 - (j + .5) / n * LARG)), Vector((0, 1, 0)))
                if h[0] is None: continue
                a, b, c = [v[q] for q in tris[h[2]]]; U = [Vector((*uv[q].uv, 0)) for q in laco[h[2]]]
                p = barycentric_transform(h[0], a, b, c, *U)
                px = min(N - 1, max(0, int(p.x * N))); py = min(N - 1, max(0, int((1 - p.y) * N)))
                L[j, i] = lum[py, px]; K[j, i] = C[py, px]; s.y[j, i] = h[0].y
        z = Z1 - (np.arange(n)[:, None] + .5) / n * LARG; x = X0 + (np.arange(n)[None] + .5) / n * LARG
        pele = (K == PELE) & (ndimage.uniform_filter((K == PELE).astype(float), 9) > .97)
        ref = np.median(L[pele & (z > 1.0)])
        f = np.where(pele, L / ref, 0); w = pele.astype(float)
        s.luz = np.clip(ndimage.gaussian_filter(f, 7) / np.maximum(ndimage.gaussian_filter(w, 7), 1e-3), .86, 1.08)
        s.luz = np.where(ndimage.gaussian_filter(w, 7) < .02, 1, s.luz)
        cab = (K == CABELO) & (z > 1.02)
        ax = np.abs(x); cab &= ~((ax > .03) & (ax < .134) & (z > 1.17) & (z < 1.2345))       # sobrancelhas e cílios do Juca não são cabelo
        cab |= (K == CHAPEU) | (z > 1.26)
        m2 = ndimage.binary_opening(cab, iterations=1)
        s.cab = np.clip((ndimage.gaussian_filter(m2.astype(float), 1.8) - .12) / .3, 0, 1)
        lc = np.where(cab, L, 0); rc = np.median(L[K == CABELO])
        s.luz_cab = np.clip(ndimage.gaussian_filter(lc, 2.5) / np.maximum(ndimage.gaussian_filter(cab.astype(float), 2.5), 1e-3) / rc, .7, 1.25)
        s.luz_cab[~ndimage.binary_dilation(cab, iterations=6)] = 1
        s.n = n

def pintar(fr, pele, cab, r, arq, tam=512):
    """Desenha o rosto em 2048 e reduz: bordas limpas."""
    S = 2048; k = S / LARG
    px = lambda x, z: ((x - X0) * k, (Z1 - z) * k)
    P = np.array(rgb(pele), float); escura = P.mean() < 150
    img = Image.fromarray(np.clip(P[None, None] * fr.luz[..., None], 0, 255).astype(np.uint8)).resize((S, S), Image.BICUBIC)
    linha = mult(P, .42 if not escura else .36)
    def camada(desenha, borra=0.0):
        nonlocal img
        q = 4 if borra else 1                         # manchas largas em um quarto do tamanho
        c = Image.new('RGBA', (S, S), tuple(int(v) for v in P) + (0,)); desenha(ImageDraw.Draw(c))
        if borra:
            c = c.resize((S // q, S // q), Image.BOX); a = np.asarray(c).astype(float); al = a[..., 3:] / 255
            pr = np.concatenate([a[..., :3] * al, al], 2); pr = np.stack([ndimage.gaussian_filter(pr[..., i], borra * k / q) for i in range(4)], 2)
            a = np.concatenate([pr[..., :3] / np.maximum(pr[..., 3:], 1e-4), pr[..., 3:] * 255], 2)
            c = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((S, S), Image.BICUBIC)
        img.paste(c.convert('RGB'), (0, 0), c.split()[3])
    def elipse(d, x, z, rx, rz, cor):
        cx, cy = px(x, z); d.ellipse([cx - rx * k, cy - rz * k, cx + rx * k, cy + rz * k], fill=cor)
    def risco(d, pts, larg, cor):
        """Traço que afina nas pontas: pts [(x, z)], larg = largura máxima ou função de t."""
        n = 48; xs = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(pts)), [p[0] for p in pts]); zs = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(pts)), [p[1] for p in pts])
        gx, gz = np.gradient(xs), np.gradient(zs); m = np.hypot(gx, gz) + 1e-9; nx, nz = -gz / m, gx / m
        t = np.linspace(0, 1, n); w = np.array([larg(a) for a in t]) if callable(larg) else larg * np.sin(np.pi * np.clip(t, .04, .96)) ** .6
        w = w / 2
        d.polygon([px(a + b * e, c + g * e) for a, b, c, g, e in zip(xs, nx, zs, nz, w)] + [px(a - b * e, c - g * e) for a, b, c, g, e in list(zip(xs, nx, zs, nz, w))[::-1]], fill=cor)
    quente = (222, 84, 66) if not escura else (168, 62, 44)
    # sombra das órbitas, do queixo e barba por fazer
    OX = OLHO_X * r['espaco']
    camada(lambda d: [elipse(d, l * OX, OLHO_Z + .007, .05, .045, mult(P, .8) + (70,)) for l in (-1, 1)], .012)
    if r['sombra']:
        camada(lambda d: (elipse(d, 0, .985, .125, .06, mult(P, .55) + (int(150 * r['sombra']),)), elipse(d, 0, 1.066, .05, .01, mult(P, .55) + (int(130 * r['sombra']),))), .012)
    camada(lambda d: [elipse(d, l * .118, 1.078, .034, .022, quente + (int(150 * r['corar']),)) for l in (-1, 1)], .014)
    # nariz: brilho em cima, sombra e narinas embaixo
    nl, nc = r['nariz']
    camada(lambda d: elipse(d, 0, 1.103 + (nc - 1) * .006, .009 * nl, .008 * nc, mult(P, 1.25) + (120,)), .004)
    camada(lambda d: elipse(d, 0, 1.077 + (nc - 1) * .004, .018 * nl, .005 * nc, mult(P, .68) + (100,)), .004)
    camada(lambda d: risco(d, [(x * nl, z + (nc - 1) * .004) for x, z in ((-.012, 1.08), (-.006, 1.0758), (0, 1.075), (.006, 1.0758), (.012, 1.08))], .0028, linha + (150,)))
    if r['sardas']:
        rng = np.random.default_rng(r['sardas']); cor = mult(P, .68) + (150,)
        pts = [(l * rng.uniform(.03, .13), rng.uniform(1.068, 1.1), rng.uniform(.0014, .0024)) for l in (-1, 1) for _ in range(r['sardas'])]
        camada(lambda d: [elipse(d, x, z, q, q, cor) for x, z, q in pts])
    if r['rugas']:
        g = r['rugas']; cor = mult(P, .66) + (int(170 * g),)
        def rug(d):
            for l in (-1, 1):
                risco(d, [(l * .036, 1.09), (l * .05, 1.075), (l * .06, 1.055)], .004, cor)          # ao lado do nariz
                risco(d, [(l * .058, 1.098), (l * .085, 1.09), (l * .112, 1.098)], .003, cor)        # bolsa do olho
                for a in (0, 1): risco(d, [(l * .134, 1.142 - a * .014), (l * .143, 1.146 - a * .022), (l * .152, 1.151 - a * .028)], .003, cor)
            if g > .7: risco(d, [(-.05, 1.243), (0, 1.247), (.05, 1.243)], .003, cor)
        camada(rug, .0009)
    if r['sombra_olho']:
        se = rgb(r['sombra_olho'])
        camada(lambda d: [elipse(d, l * OX, OLHO_Z + .02, .045, .016, se + (95,)) for l in (-1, 1)], .008)
    # olhos
    w, h = .034 * r['olho'], .037 * r['alto']
    ir = rgb(r['iris']); cil = r['cilio']; preto = (34, 20, 15)
    for l in (-1, 1):
        cx = l * OX; cz = OLHO_Z
        olho = Image.new('RGB', (S, S), (250, 247, 241)); o = ImageDraw.Draw(olho)
        o.rectangle([0, 0, S, px(0, cz + h * .62)[1]], fill=(216, 206, 200))                          # sombra da pálpebra no branco
        ri = .0275 * (r['olho'] + r['alto']) / 2 * r['iris_k']; ix = cx - l * .0035; iz = cz - .001
        elipse(o, ix, iz, ri, ri * 1.1, mult(ir, .42)); elipse(o, ix, iz, ri * .88, ri * .98, mult(ir, .8))
        elipse(o, ix, iz - ri * .3, ri * .66, ri * .62, mult(ir, 1.25)); elipse(o, ix, iz - ri * .52, ri * .42, ri * .34, mult(ir, 1.6))
        elipse(o, ix, iz + ri * .05, ri * .48, ri * .56, (22, 13, 10))
        elipse(o, ix - ri * .36, iz + ri * .46, ri * .27, ri * .27, (255, 255, 255)); elipse(o, ix + ri * .4, iz - ri * .42, ri * .12, ri * .12, (255, 250, 240))
        # contorno do olho: meia-lua de cima (com a pálpebra) e de baixo
        topo = h * (1 - .42 * r['palpebra'])
        tl = lambda a: r['canto'] * .0085 * l * math.cos(a)            # canto de fora sobe (canto > 0) ou desce
        cima = [(cx + math.cos(a) * w, cz + math.sin(a) ** .8 * topo + tl(a)) for a in np.linspace(math.pi, 0, 40)]
        baixo = [(cx + math.cos(a) * w, cz - math.sin(a) ** .9 * h * .92 + tl(a)) for a in np.linspace(0, math.pi, 40)]
        m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).polygon([px(*p) for p in cima + baixo], fill=255)
        img.paste(olho, (0, 0), m)
        fora = cima if l > 0 else cima[::-1]          # de dentro para fora
        def tracos(d, fora=fora, l=l, cx=cx, cz=cz, baixo=baixo):
            risco(d, baixo[6:-6], .0032, mult(P, .55) + (200,))
            risco(d, fora, lambda t: (.0045 + .0055 * t + .003 * cil) * min(1, (t + .02) * 9) * min(1, (1.06 - t) * 9), preto + (255,))
            if cil:
                for a, c in ((38, 1.0), (33, .85), (28, .6))[: 3 if cil >= .8 else 2]:
                    x, z = fora[a]; risco(d, [(x - l * .003, z), (x + l * .008 * c, z + .004 * c), (x + l * .013 * cil * c, z + .0115 * cil * c)], lambda t: .0048 * (1 - t) + .0008, preto + (255,))
            risco(d, [(x, z + .011 + .003 * r['palpebra']) for x, z in fora[7:-5]], .0028, mult(P, .58) + (190,))      # dobra da pálpebra
        camada(tracos)
    # sobrancelhas
    gr, bz, inc, arco = r['sobr']; cc = np.array(rgb(cab), float); cc = mult(cc, .8) if cc.mean() > 60 else tuple(int(v) for v in cc)
    if cc[0] > 165 and not r['cilio']: cc = mult(cc, 1.1)
    def sobr(d):
        for l in (-1, 1):
            pts = [(l * (OX + (t - .5) * .078), bz + arco * .013 * math.sin(math.pi * min(1, t * .85 + .12)) - .006 + inc * .06 * (t - .5)) for t in np.linspace(0, 1, 12)]
            risco(d, pts, lambda t: .0155 * gr * (min(1, (t + .12) * 5) * (1 - t) ** .55 * .95 + .1), cc + (255,))
    camada(sobr)
    # boca
    lb, sr, labio, bzz = r['boca']; L = .046 * lb
    curva = lambda t: bzz - .009 * sr * (1 - (2 * t - 1) ** 2) + .003
    ts = np.linspace(0, 1, 24); meio = [((2 * t - 1) * L, curva(t)) for t in ts]
    def boca(d):
        if labio:
            c = rgb(labio); f = .62 + (r['cheio'] - 1) * .1
            cima = [((2 * t - 1) * L * f, curva(.5 + (t - .5) * f) + .0062 * r['cheio'] * math.sin(math.pi * t) ** .8 - .0022 * math.exp(-((t - .5) / .09) ** 2)) for t in ts]
            bx = [((2 * t - 1) * L * f, curva(.5 + (t - .5) * f) - .0098 * r['cheio'] * math.sin(math.pi * t) ** .8) for t in ts]
            d.polygon([px(*p) for p in cima + bx[::-1]], fill=c + (255,))
            elipse(d, 0, curva(.5) - .0052, .009, .0018, mult(c, 1.3) + (170,))
        risco(d, meio, .0046, mult(linha, .85) + (255,))
        for l in (0, 1): risco(d, [(meio[-l][0] - (1 - 2 * (1 - l)) * -.001, meio[-l][1] - .003), (meio[-l][0] + (2 * l - 1) * .0028, meio[-l][1] + .0005), (meio[-l][0] + (2 * l - 1) * .002, meio[-l][1] + .0045)], .003, linha + (190,))
    camada(boca)
    if r['covinha']: camada(lambda d: [elipse(d, l * (L + .008), meio[-1][1] - .001, .004, .006, mult(P, .6) + (int(120 * r['covinha']),)) for l in (-1, 1)], .003)
    if r['pinta']: camada(lambda d: elipse(d, r['pinta'][0], r['pinta'][1], .0027, .0027, mult(P, .3) + (235,)), .0008)
    if r['cicatriz']: camada(lambda d: risco(d, [(r['cicatriz'][0] + a * .012, r['cicatriz'][1] + a * .02) for a in (-1, 0, 1)], .0022, mult(P, 1.12) + (230,)), .0006)
    if r['queixo']: camada(lambda d: elipse(d, 0, .995, .004, .012, mult(P, .62) + (int(130 * r['queixo']),)), .003)
    if not labio: camada(lambda d: elipse(d, 0, bzz - .021, .02, .004, mult(P, .7) + (130,)), .004)
    # cabelo que cai na testa
    m = Image.fromarray((fr.cab * 255).astype(np.uint8)).resize((S, S), Image.BICUBIC)
    lz = np.clip(np.array(rgb(cab), float)[None, None] * fr.luz_cab[..., None], 0, 255).astype(np.uint8)
    som = Image.fromarray((ndimage.gaussian_filter(np.roll(fr.cab, 9, 0), 5) * 95).astype(np.uint8)).resize((S, S), Image.BICUBIC)
    img.paste(Image.new('RGB', (S, S), mult(P, .6)), (0, 0), som)
    img.paste(Image.fromarray(lz).resize((S, S), Image.BICUBIC), (0, 0), m)
    img.resize((tam, tam), Image.LANCZOS).save(arq, quality=92)

def _na_cabeca(ob):
    """Vértices presos quase só ao osso da cabeça (o lenço e os ombros ficam de fora)."""
    g = ob.vertex_groups['head'].index
    return [sum(k.weight for k in v.groups if k.group == g) / max(1e-6, sum(k.weight for k in v.groups)) > .9 for v in ob.data.vertices]

def separar_rosto(ob, fr, indice, roupa):
    """Passa para o material `indice` as faces da frente da cabeça e refaz o UV delas na vista de frente.
    `roupa(u, v)` diz se aquele ponto da textura é pano."""
    me = ob.data; uv = me.uv_layers.active.data; cab = _na_cabeca(ob); n = 0
    for f in me.polygons:
        c = f.center
        if c.z < .952 or c.z > 1.31 or abs(c.x) > .2 or c.y > .0 or f.normal.y > -.12 or not all(cab[i] for i in f.vertices): continue
        m = sum((uv[li].uv for li in f.loop_indices), Vector((0, 0))) / len(f.loop_indices)
        if roupa(m.x, m.y): continue
        h = fr.bvh.ray_cast(Vector((c.x, -1, c.z)), Vector((0, 1, 0)))
        if h[0] is None or abs(h[0].y - c.y) > .012: continue
        f.material_index = indice; n += 1
        for li in f.loop_indices:
            q = me.vertices[me.loops[li].vertex_index].co
            uv[li].uv = ((q.x - X0) / LARG, 1 - (Z1 - q.z) / LARG)
    return n

# ------------------------------------------------------------------ barba e bigode moldados na face
def forma_bigode(x, z, g=1.0):
    u = abs(x) / (.068 * g); eixo = 1.0665 - .021 * u ** 2.2; meia = .0125 * (1 - u ** 3) * (.55 + .45 * min(1, u * 5)) + .001
    return 0 if u >= 1 else max(0, 1 - abs(z - eixo) / meia)

def forma_barba(x, z, y=0):
    a = abs(x); borda = 1.028 + .5 * max(0, a - .055) + 1.5 * max(0, a - .15)      # sobe até a costeleta
    v = min(1, max(0, borda - z) / .016)
    b = math.hypot(x / .05, (z - 1.036) / .0125)                                     # a boca fica livre
    return max(0, min(v, (b - 1) / .5)) * float(suave(.03, -.04, y))

def pelo(p, ob, forma, cor, esp, pele, partes=1, desce=0.0, semente=0):
    """Empurra a pele para fora onde `forma` > 0; na borda ela entra na face, então some sem degrau."""
    me = ob.data; cab = _na_cabeca(ob); me.calc_loop_triangles(); vs = []; ns = []; tris = []; mapa = {}
    def ponto(co, no):
        ch = (round(co.x, 5), round(co.y, 5), round(co.z, 5))
        if ch not in mapa: mapa[ch] = len(vs); vs.append(co.copy()); ns.append(no.normalized())
        return mapa[ch]
    for t in me.loop_triangles:
        q = [me.vertices[i] for i in t.vertices]; c = (q[0].co + q[1].co + q[2].co) / 3
        if c.z < .925 or c.z > 1.17 or c.y > .08 or abs(c.x) > .185 or not all(cab[i] for i in t.vertices): continue
        if me.polygons[t.polygon_index].material_index != 2:      # fora do rosto pintado só cresce pelo na pele (não no lenço nem no cabelo)
            m = sum((me.uv_layers.active.data[i].uv for i in t.loops), Vector((0, 0))) / 3
            if not pele(m.x, m.y, c.z) or c.z < .95 and abs(c.x) > .09: continue
        if max(forma(v.co) for v in q) <= 0 and forma(c) <= 0 and (partes < 2 or not (abs(c.x) < .09 and 1.03 < c.z < 1.09)): continue
        lista = [[(v.co, v.normal) for v in q]]
        for _ in range(partes):
            nova = []
            for a, b, d in lista:
                m = lambda u, w: ((u[0] + w[0]) / 2, u[1] + w[1])
                ab, bd, da = m(a, b), m(b, d), m(d, a); nova += [[a, ab, da], [ab, b, bd], [da, bd, d], [ab, bd, da]]
            lista = nova
        for tr in lista: tris.append([ponto(*v) for v in tr])
    f = [forma(v) for v in vs]; base = np.array(rgb(cor)) / 255; ps = []; cs = []
    for v, n, k in zip(vs, ns, f):
        e = k ** .55; fio = math.sin(v.x * 210 + math.sin(v.z * 60 + semente) * 1.5) * .5 + math.sin(v.x * 97 + v.z * 40) * .5
        baixo = desce * float(suave(1.02, .95, v.z)) * e
        ps.append(v + n * (-.004 + (esp + .0022 * fio) * e) + Vector((0, -.25 * baixo, -baixo))); cs.append(base * (.9 + .1 * e + .11 * fio))
    fs = [t for t in tris if max(f[i] for i in t) > 0]
    usados = sorted({i for t in fs for i in t}); novo = {a: b for b, a in enumerate(usados)}
    p.soma([ps[i] for i in usados], [[novo[i] for i in t] for t in fs], [cs[i] for i in usados], {'head': 1.0})
