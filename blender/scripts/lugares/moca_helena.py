# Dra. Helena: moça casável com corpo feminino próprio (não é o Juca repintado).
# Cabeça lisa e arredondada com o rosto PINTADO em 2D (olhos grandes com brilho, cílios, sobrancelha fina, boca, bochecha),
# cabelo como malha própria, óculos como peça separada, blusa, saia longa e avental de barra redonda modelados.
# Usa o esqueleto do Juca (modelos/juca.blend), então as animações dos moradores funcionam.
# uso: python3 moca_helena.py -- <pasta_saida> [--previa pasta]
import bpy, bmesh, sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))
ARQ = os.path.join(RAIZ, 'blender', 'modelos', 'juca.blend')
args = sys.argv[sys.argv.index('--') + 1:]
PREVIA = None
if '--previa' in args:
    i = args.index('--previa'); PREVIA = args[i + 1]; del args[i:i + 2]
SAIDA = args[0]

def hexa(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)])
def lin(a, b, t): return a + (b - a) * t
def suave(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

PELE = '#b98462'      # pele morena clara
PELE_SOMBRA = '#a2704f'
CAMISA = '#ece0c2'
SAIA = '#2f5d63'
COSTURA = '#c97b4a'
AVENTAL = '#f2e9d2'
CABELO = '#3a2318'
OURO = '#cfa24a'

# ------------------------------------------------------------------ rosto pintado
def rosto_textura(arq, S=1024):
    """Vista de frente da cabeça: u = (x + .21) / .42, v = (1,33 - z) / .42 (z em metros, o mesmo mapeamento do UV)."""
    img = Image.new('RGB', (S, S), PELE)
    px = lambda x, z: ((x + .21) / .42 * S, (1.33 - z) / .42 * S)
    # sombras suaves (queixo, laterais) e bochechas coradas
    cam = Image.new('RGBA', (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(cam)
    for lado in (-1, 1):
        cx, cy = px(lado * .105, 1.045); r = .052 * S / .42
        d.ellipse([cx - r * 1.15, cy - r * .8, cx + r * 1.15, cy + r * .8], fill=(226, 108, 98, 120))
    cam = cam.filter(ImageFilter.GaussianBlur(S * .02)); img.paste(cam, (0, 0), cam)
    som = Image.new('RGBA', (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(som)
    cx, cy = px(0, .9); d.ellipse([cx - S * .5, cy - S * .06, cx + S * .5, cy + S * .2], fill=(120, 70, 45, 140))
    som = som.filter(ImageFilter.GaussianBlur(S * .04)); img.paste(som, (0, 0), som)
    # sardas muito leves
    d = ImageDraw.Draw(img, 'RGBA'); rng = np.random.default_rng(4)
    for lado in (-1, 1):
        for _ in range(9):
            x = lado * rng.uniform(.06, .125); z = rng.uniform(1.03, 1.075); cx, cy = px(x, z); r = S * .0035
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(120, 70, 45, 110))
    # olhos
    for lado in (-1, 1):
        ex, ez = lado * .078, 1.12
        cx, cy = px(ex, ez); w = .036 * S / .42; h = .043 * S / .42
        olho = Image.new('RGBA', (S, S), (0, 0, 0, 0)); o = ImageDraw.Draw(olho)
        o.ellipse([cx - w, cy - h, cx + w, cy + h], fill=(250, 246, 240, 255))                   # branco
        ir = h * .92; icx = cx - lado * w * .05; icy = cy + h * .04
        o.ellipse([icx - ir * .92, icy - ir, icx + ir * .92, icy + ir], fill=(52, 34, 22, 255))   # íris (borda escura)
        o.ellipse([icx - ir * .78, icy - ir * .78, icx + ir * .78, icy + ir * .9], fill=(112, 70, 36, 255))
        o.ellipse([icx - ir * .55, icy - ir * .1, icx + ir * .55, icy + ir * .85], fill=(176, 118, 60, 255))   # brilho quente embaixo
        o.ellipse([icx - ir * .36, icy - ir * .42, icx + ir * .36, icy + ir * .3], fill=(24, 14, 10, 255))   # pupila
        o.ellipse([icx - ir * .5, icy - ir * .62, icx - ir * .08, icy - ir * .2], fill=(255, 255, 255, 255))   # brilho grande
        o.ellipse([icx + ir * .22, icy + ir * .32, icx + ir * .42, icy + ir * .52], fill=(255, 255, 255, 230))  # brilho pequeno
        # recorta o olho na forma amendoada (pálpebra de cima mais alta, canto de fora levantado)
        mask = Image.new('L', (S, S), 0); m = ImageDraw.Draw(mask)
        pts = []
        for k in range(41):
            t = k / 40 * math.pi; xx = cx + math.cos(t) * w * 1.04 * (-lado if False else 1)
            alto = math.sin(t) * h * 1.02
            pts.append((xx, cy - alto - (xx - cx) * lado * .0))
        for k in range(41):
            t = k / 40 * math.pi; xx = cx - math.cos(t) * w * 1.04; baixo = math.sin(t) * h * .9
            pts.append((xx, cy + baixo))
        m.polygon(pts, fill=255)
        img.paste(olho, (0, 0), Image.composite(olho.split()[3], Image.new('L', (S, S), 0), mask))
        d = ImageDraw.Draw(img, 'RGBA')
        # cílios: linha grossa em cima, com um rabinho no canto de fora; vinco da pálpebra
        topo = [(cx + math.cos(math.pi * (1 - k / 24)) * w * 1.06, cy - math.sin(math.pi * (1 - k / 24)) * h * 1.04) for k in range(25)]
        d.line(topo, fill=(30, 18, 14, 255), width=int(S * .0085), joint='curve')
        fora = (cx + lado * w * 1.06, cy - h * .15)
        d.line([fora, (fora[0] + lado * w * .36, fora[1] - h * .32)], fill=(30, 18, 14, 255), width=int(S * .006))
        d.line([(fora[0], fora[1] - h * .25), (fora[0] + lado * w * .3, fora[1] - h * .66)], fill=(30, 18, 14, 255), width=int(S * .004))
        vinco = [(cx + math.cos(math.pi * (1 - k / 20)) * w * .95, cy - h * 1.35 - math.sin(math.pi * (1 - k / 20)) * h * .22) for k in range(21)]
        d.line(vinco, fill=(120, 70, 45, 130), width=int(S * .003))
        baixo = [(cx + math.cos(math.pi * k / 20) * w * .9, cy + math.sin(math.pi * k / 20) * h * .88) for k in range(21)]
        d.line(baixo, fill=(150, 95, 70, 150), width=int(S * .0035))
        # sobrancelha fina em arco
        bx, bz = px(lado * .08, 1.215)
        arco = [(bx + (k / 16 - .5) * S * .1 * 1.0, bz - math.sin(k / 16 * math.pi) * S * .011 + ((k / 16 - .5) * lado * S * .018)) for k in range(17)]
        d.line(arco, fill=(45, 28, 20, 235), width=int(S * .0085), joint='curve')
    # nariz pequeno: sombra de lado e brilho
    d = ImageDraw.Draw(img, 'RGBA'); nx, ny = px(0, 1.075)
    d.ellipse([nx - S * .0095, ny - S * .006, nx + S * .0095, ny + S * .008], fill=(140, 82, 58, 120))
    d.arc([nx - S * .018, ny - S * .016, nx + S * .018, ny + S * .014], 20, 160, fill=(120, 70, 50, 150), width=int(S * .003))
    d.ellipse([nx - S * .004, ny - S * .026, nx + S * .004, ny - S * .016], fill=(255, 235, 210, 120))
    # boca pequena: sorriso suave, lábio de baixo com brilho
    mx, mz = px(0, .995); lw = S * .07
    cima = [(mx + (k / 20 - .5) * 2 * lw, mz - S * .006 * math.cos((k / 20 - .5) * math.pi) - ((k / 20 - .5) * 2) ** 2 * S * .012) for k in range(21)]
    baixo = [(mx + (k / 20 - .5) * 2 * lw * .9, mz + S * .016 * math.cos((k / 20 - .5) * math.pi) - ((k / 20 - .5) * 2) ** 2 * S * .01 + S * .004) for k in range(21)]
    d.polygon(cima + baixo[::-1], fill=(214, 78, 84, 255))
    d.line(cima, fill=(120, 44, 46, 255), width=int(S * .004), joint='curve')
    d.ellipse([mx - lw * .35, mz + S * .006, mx + lw * .35, mz + S * .013], fill=(255, 170, 160, 215))
    for lado in (-1, 1):
        d.line([(mx + lado * lw, mz - S * .008), (mx + lado * (lw + S * .007), mz - S * .016)], fill=(120, 60, 50, 170), width=int(S * .003))
    img = img.resize((512, 512), Image.LANCZOS); img.save(arq, quality=92)
    return arq

# ------------------------------------------------------------------ peças
class Pecas:
    """Malha única: vértices, faces, cor de vértice, pesos por osso, uv e material (0 = rosto pintado, 1 = cor de vértice)."""
    def __init__(s): s.v = []; s.f = []; s.c = []; s.w = []; s.uv = []; s.m = []
    def soma(s, vs, fs, cor, pesos, mat=1, uv=None):
        n = len(s.v); b = hexa(cor) if isinstance(cor, str) else cor
        for i, p in enumerate(vs):
            s.v.append(tuple(p)); s.c.append(tuple(np.clip(cor[i] if isinstance(cor, list) else b, 0, 1)))
            s.w.append(pesos(p) if callable(pesos) else pesos); s.uv.append(uv(p) if uv else ((p[0] * .37) % 1.0, (p[2] * .53) % 1.0))
        for f in fs: s.f.append([i + n for i in f]); s.m.append(mat)

def mistura(val, chaves):
    """chaves [(valor, osso)] em ordem; interpola o peso entre os dois ossos vizinhos."""
    if val <= chaves[0][0]: return {chaves[0][1]: 1.0}
    if val >= chaves[-1][0]: return {chaves[-1][1]: 1.0}
    for (a, oa), (b, ob) in zip(chaves, chaves[1:]):
        if a <= val <= b:
            t = suave(a, b, val); r = {}
            r[oa] = r.get(oa, 0) + 1 - t; r[ob] = r.get(ob, 0) + t; return r

def esfera(p, c, r, cor, pesos, seg=20, an=12, deforma=None, mat=1, uv=None, corta=None, cores=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=an, radius=1)
    vs = []; cs = []; base = hexa(cor) if isinstance(cor, str) else cor
    for v in bm.verts:
        q = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
        if deforma: q = deforma(q, v.co)
        q = q + Vector(c); vs.append(q)
        cs.append(cores(q, v.co) if cores else base * (.9 + .1 * v.co.z))
    fs = [[v.index for v in f.verts] for f in bm.faces]
    if corta: fs = [f for f in fs if not corta(sum((vs[i] for i in f), Vector()) / len(f))]
    bm.free(); p.soma(vs, fs, cs, pesos, mat, uv)

def tubo(p, pontos, cor, pesos, lados=14, fecha=True, cores=None):
    """pontos [(centro, raio)] ou [(centro, rx, rz)]; anéis perpendiculares à poligonal."""
    vs = []; cs = []; base = hexa(cor) if isinstance(cor, str) else cor
    n = len(pontos)
    for k, pt in enumerate(pontos):
        c = Vector(pt[0]); rx = pt[1]; rz = pt[2] if len(pt) > 2 else pt[1]
        a = Vector(pontos[min(k + 1, n - 1)][0]) - Vector(pontos[max(k - 1, 0)][0]); a.normalize()
        ref = Vector((0, 1, 0)) if abs(a.y) < .9 else Vector((1, 0, 0))
        u = a.cross(ref).normalized(); w = a.cross(u).normalized()
        for i in range(lados):
            t = i / lados * math.tau; q = c + u * math.cos(t) * rx + w * math.sin(t) * rz
            vs.append(q); cs.append(cores(q, k / (n - 1)) if cores else base * (.92 + .08 * math.sin(t)))
    fs = []
    for k in range(n - 1):
        for i in range(lados):
            j = (i + 1) % lados; fs.append([k * lados + i, k * lados + j, (k + 1) * lados + j, (k + 1) * lados + i])
    if fecha:
        for k, sinal in ((0, 1), (n - 1, -1)):
            ci = len(vs); c = Vector(pontos[k][0]); a = Vector(pontos[1][0]) - Vector(pontos[0][0]) if k == 0 else Vector(pontos[-1][0]) - Vector(pontos[-2][0])
            vs.append(c - a.normalized() * (pontos[k][1] * .35) * (1 if k == 0 else -1)); cs.append(base)
            for i in range(lados):
                j = (i + 1) % lados; fs.append([ci, k * lados + j, k * lados + i] if k == 0 else [ci, k * lados + i, k * lados + j])
    p.soma(vs, fs, cs, pesos)

def anel_loft(p, aneis, cor, pesos, lados=36, cores=None, fecha_cima=False, dupla=False):
    """aneis [(z, rx, ry, cx, cy)] de cima para baixo."""
    vs = []; cs = []; base = hexa(cor) if isinstance(cor, str) else cor
    for k, (z, rx, ry, cx, cy) in enumerate(aneis):
        for i in range(lados):
            t = i / lados * math.tau; q = (cx + math.cos(t) * rx, cy + math.sin(t) * ry, z); vs.append(q)
            cs.append(cores(q, k, t) if cores else base * (.94 + .06 * math.sin(t) + .04 * (1 - k / len(aneis))))
    fs = []
    for k in range(len(aneis) - 1):
        for i in range(lados):
            j = (i + 1) % lados; fs.append([k * lados + i, k * lados + j, (k + 1) * lados + j, (k + 1) * lados + i])
    if fecha_cima:
        ci = len(vs); vs.append((aneis[0][3], aneis[0][4], aneis[0][0])); cs.append(base)
        for i in range(lados): fs.append([ci, (i + 1) % lados, i])
    p.soma(vs, fs, cs, pesos)
    if dupla: p.soma([(x * .98, y * .98, z) for x, y, z in vs], [f[::-1] for f in fs], [c * .7 for c in cs], pesos)

# ------------------------------------------------------------------ medidas do corpo (frente = -Y)
def raio_tronco(z):
    """(rx, ry, cx, cy) do tronco vestido em cada altura."""
    chaves = [(.56, .122, .095, 0, 0), (.62, .112, .086, 0, 0), (.67, .097, .078, 0, 0), (.74, .116, .092, 0, -.01), (.80, .138, .09, 0, 0), (.86, .09, .07, 0, 0)]
    for a, b in zip(chaves, chaves[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0]); return tuple(lin(a[i], b[i], t) for i in range(1, 5))
    return chaves[0][1:] if z < .56 else chaves[-1][1:]

def raio_saia(z):
    """Saia longa evasê do cós (z .665) à barra (z .13)."""
    t = min(1, max(0, (.665 - z) / (.665 - .13)))
    r = lin(.12, .285, t ** .8)
    return r, r * .93

def pesos_corpo(q):
    z = q[2]
    return mistura(z, [(.5, 'hips'), (.62, 'hips'), (.7, 'spine'), (.78, 'chest')]) if z < .85 else {'chest': 1.0}

def pesos_saia(q):
    z = q[2]; t = suave(.62, .3, z); lado = suave(-.1, .1, q[0])
    return {'hips': 1 - .5 * t, 'upperleg.l': .5 * t * lado, 'upperleg.r': .5 * t * (1 - lado)}

def pesos_braco(q, lado):
    s = 'l' if lado > 0 else 'r'; x = abs(q[0])
    return mistura(x, [(.14, 'chest'), (.2, 'upperarm.' + s), (.34, 'upperarm.' + s), (.4, 'lowerarm.' + s), (.5, 'lowerarm.' + s), (.54, 'hand.' + s)])

def pesos_perna(q):
    s = 'l' if q[0] > 0 else 'r'; z = q[2]
    return mistura(z, [(.12, 'foot.' + s), (.2, 'lowerleg.' + s), (.3, 'lowerleg.' + s), (.36, 'upperleg.' + s), (.52, 'upperleg.' + s), (.6, 'hips')][::1]) if False else mistura(-z, [(-.6, 'hips'), (-.52, 'upperleg.' + s), (-.36, 'upperleg.' + s), (-.3, 'lowerleg.' + s), (-.2, 'lowerleg.' + s), (-.12, 'foot.' + s)])

# ------------------------------------------------------------------ montagem
def cabeca(p):
    """Cabeça lisa e arredondada, queixo suave, nariz pequeno; UV de frente para o rosto pintado."""
    def deforma(q, u):
        z = q.z + 1.13
        if z < 1.12:   # queixo mais estreito e redondo
            k = suave(1.12, .93, z); q.x *= 1 - .24 * k; q.y *= 1 - .06 * k
        n = math.exp(-(((q.x) / .02) ** 2 + ((z - 1.085) / .022) ** 2)) * (q.y < 0)
        q.y -= .012 * n                                              # nariz pequeno
        for l in (-1, 1):
            b = math.exp(-(((q.x - l * .1) / .05) ** 2 + ((z - 1.04) / .04) ** 2)) * (q.y < 0); q.y -= .006 * b   # bochecha cheia
        return q
    uv = lambda q: ((q[0] + .21) / .42, 1 - (1.33 - q[2]) / .42 * -1 if False else (q[2] - .91) / .42)
    esfera(p, (0, .005, 1.13), (.19, .185, .2), PELE, {'head': 1.0}, seg=36, an=24, deforma=deforma, mat=0, uv=uv)
    for l in (-1, 1):   # orelhas
        esfera(p, (l * .182, .015, 1.115), (.02, .016, .03), PELE_SOMBRA, {'head': 1.0}, seg=8, an=6)
    # pescoço fino
    tubo(p, [((0, 0, .985), .052), ((0, 0, .9), .054), ((0, 0, .84), .062)], PELE, {'head': .5, 'chest': .5}, lados=16, fecha=False)

def tronco(p):
    aneis = []
    for z in [.865, .84, .8, .76, .72, .68, .655, .62, .58]:
        rx, ry, cx, cy = raio_tronco(z); aneis.append((z, rx, ry, cx, cy))
    cor = lambda q, k, t: hexa(CAMISA) * (.95 + .05 * math.sin(t))
    anel_loft(p, aneis, CAMISA, pesos_corpo, lados=32, cores=cor, fecha_cima=False)
    # gola
    tubo(p, [((0, -.002, .885), .074), ((0, -.002, .858), .082)], '#e3d5b4', pesos_corpo, lados=24, fecha=False)

def bracos(p):
    for lado in (-1, 1):
        pw = lambda q, lado=lado: pesos_braco(q, lado)
        # manga solta até o cotovelo, com punho dobrado
        esfera(p, (lado * .135, 0, .79), (.07, .066, .066), CAMISA, lambda q, lado=lado: pesos_braco(q, lado), seg=14, an=10)
        tubo(p, [((lado * .11, 0, .795), .066, .064), ((lado * .17, 0, .795), .062, .06), ((lado * .26, 0, .795), .052), ((lado * .36, 0, .795), .05), ((lado * .43, 0, .795), .054)], CAMISA, pw, lados=16, fecha=False)
        tubo(p, [((lado * .43, 0, .795), .058), ((lado * .455, 0, .795), .058)], '#d9cba8', pw, lados=16, fecha=False)
        # antebraço e mão
        tubo(p, [((lado * .45, 0, .795), .036), ((lado * .5, 0, .795), .031), ((lado * .54, 0, .795), .029)], PELE, pw, lados=12, fecha=False)
        esfera(p, (lado * .575, 0, .795), (.042, .027, .034), PELE, lambda q, lado=lado: pesos_braco(q, lado), seg=12, an=8)

def saia(p):
    aneis = []
    zs = [.668, .64, .6, .55, .5, .44, .38, .32, .26, .2, .16, .135]
    for z in zs:
        r, ry = raio_saia(z); aneis.append((z, r, ry, 0, .0))
    onda = lambda q, k, t: hexa(SAIA) * (.92 + .1 * math.sin(t * 7 + k * .3) + .04 * k / len(zs))
    anel_loft(p, aneis, SAIA, pesos_saia, lados=44, cores=onda, dupla=True)
    # cinto no cós e laço atrás
    anel_loft(p, [(.69, .105, .09, 0, 0), (.648, .121, .102, 0, 0)], COSTURA, pesos_corpo, lados=32)
    for l in (-1, 1):
        esfera(p, (l * .03, .1, .67), (.04, .014, .026), COSTURA, pesos_corpo, seg=8, an=6, deforma=lambda q, u, l=l: Vector((q.x, q.y, q.z + q.x * l * .4)))
    esfera(p, (0, .099, .668), (.016, .016, .016), '#a86030', pesos_corpo, seg=8, an=6)

def frente_corpo(x, z):
    """y da superfície da frente do corpo vestido (negativo) em x, z."""
    if z > .665:
        rx, ry, cx, cy = raio_tronco(z)
    else:
        rx, ry = raio_saia(z); cx = cy = 0
    t = min(.97, abs(x - cx) / rx)
    return cy - ry * math.sqrt(1 - t * t)

def avental(p):
    """Avental de peito com barra arredondada, costura em volta e bolso, por cima da blusa e da saia."""
    topo = .79; barra = .2; raio_canto = .075
    def meia(z):
        return lin(.068, .15, suave(.78, .5, z)) if z < .78 else .068
    def z_baixo(x, w):   # barra arredondada: cantos em arco
        u = abs(x) / w
        return barra + raio_canto * (1 - math.sqrt(max(0, 1 - max(0, (u - .62) / .38) ** 2))) * 1.5
    nx, nz = 17, 24; vs = []; cs = []; fs = []
    for j in range(nz):
        for i in range(nx):
            u = i / (nx - 1) * 2 - 1
            zz = lin(topo, .0, j / (nz - 1))
            # cada coluna vai do topo à sua barra
            w_fim = meia(barra + .1); xb = u * w_fim
            zb = z_baixo(xb, w_fim)
            z = lin(topo, zb, j / (nz - 1)); w = meia(z); x = u * w
            y = frente_corpo(x, z) - .02 - (.006 if z < .665 else 0)
            vs.append((x, y, z)); cs.append(hexa(AVENTAL) * (.96 + .04 * math.sin(j * .7 + i * .5)))
    for j in range(nz - 1):
        for i in range(nx - 1): fs.append([j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i])
    pes = lambda q: pesos_corpo(q) if q[2] > .64 else pesos_saia(q)
    p.soma(vs, fs, cs, pes); p.soma([(a, b + .005, c) for a, b, c in vs], [f[::-1] for f in fs], [c * .7 for c in cs], pes)
    # costura: faixa fina em volta (sai do topo, desce pelos lados e contorna a barra)
    borda = []
    for j in range(nz): borda.append(vs[j * nx])
    for i in range(nx): borda.append(vs[(nz - 1) * nx + i])
    for j in range(nz - 1, -1, -1): borda.append(vs[j * nx + nx - 1])
    bv = []; bf = []; lar = .011
    for k, (x, y, z) in enumerate(borda):
        a = Vector(borda[min(k + 1, len(borda) - 1)]) - Vector(borda[max(k - 1, 0)]); a.normalize()
        n = Vector((0, 1, 0)).cross(a).normalized() if False else Vector((-a.z, 0, a.x))
        bv += [(x + n.x * lar, y - .006, z + n.z * lar), (x - n.x * lar, y - .006, z - n.z * lar)]
    for k in range(len(borda) - 1): bf.append([k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]); bf.append([k * 2 + 2, k * 2 + 3, k * 2 + 1, k * 2])
    p.soma(bv, bf, COSTURA, pes)
    # bolso com borda arredondada, do lado direito do avental
    cx, cz, lw, lh = -.055, .42, .042, .036
    pv = []; pf = []; pc = []; N = 12
    for j in range(N):
        for i in range(N):
            u = i / (N - 1) * 2 - 1; v = j / (N - 1) * 2 - 1
            r = max(0, v - .25) ; fx = u * lw; fz = cz + v * lh - (abs(u) ** 3) * 0 - (r * r) * lh * .5 * (abs(u) ** 2)
            x = cx + fx; z = fz; y = frente_corpo(x, z) - .036
            pv.append((x, y, z)); pc.append(hexa(AVENTAL) * .93)
    for j in range(N - 1):
        for i in range(N - 1): pf.append([j * N + i, j * N + i + 1, (j + 1) * N + i + 1, (j + 1) * N + i])
    p.soma(pv, pf, pc, pesos_saia)
    ring = []
    for k in range(N): ring.append(pv[k])                           # base
    for j in range(N): ring.append(pv[j * N + N - 1])
    for k in range(N - 1, -1, -1): ring.append(pv[(N - 1) * N + k])
    for j in range(N - 1, -1, -1): ring.append(pv[j * N])
    bv = []; bf = []
    for k, (x, y, z) in enumerate(ring): bv += [(x, y - .005, z + .005), (x, y - .005, z - .005)]
    for k in range(len(ring) - 1): bf.append([k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]); bf.append([k * 2 + 2, k * 2 + 3, k * 2 + 1, k * 2])
    p.soma(bv, bf, COSTURA, pesos_saia)
    # alça de pescoço
    for l in (-1, 1):
        tubo(p, [((l * .064, frente_corpo(l * .064, .79) - .012, .79), .008), ((l * .07, -.07, .865), .008), ((l * .05, -.052, .9), .008)], COSTURA, pesos_corpo, lados=6, fecha=False)

def pernas(p):
    for lado in (-1, 1):
        s = 'l' if lado > 0 else 'r'
        tubo(p, [((lado * .09, 0, .5), .05), ((lado * .09, 0, .3), .04), ((lado * .09, .02, .12), .034)], '#5b4636', pesos_perna, lados=12, fecha=False)
        # bota: cano e pé arredondado
        tubo(p, [((lado * .09, .02, .2), .045), ((lado * .09, .025, .1), .05)], '#4a2f22', pesos_perna, lados=14, fecha=False)
        esfera(p, (lado * .09, -.045, .052), (.056, .1, .05), '#4a2f22', lambda q, s=s: {'foot.' + s: 1.0}, seg=16, an=10,
               deforma=lambda q, u: Vector((q.x, q.y, max(q.z, -.045))))

def cabelo(p):
    c = hexa(CABELO); quente = np.array([1.0, .8, .6])
    brilho = lambda q, u: np.clip(c * (.85 + .35 * max(0, u.z) ** 2 + .5 * max(0, u.z) ** 3 * max(0, -u.y + .3)) + quente * .05 * max(0, u.z) ** 4, 0, 1)
    def sulcos(q, u):      # fios: sulcos finos de raiz à ponta
        a = math.atan2(u.y, u.x); k = 1 + .012 * math.sin(a * 17) * (1 - abs(u.z))
        return Vector((q.x * k, q.y * k, q.z))
    def corta(cn):
        return cn.y < -.075 and cn.z < 1.285 + .02 * math.cos(cn.x * 15)
    # calota lisa (pouco maior que a cabeça), descobre a testa
    esfera(p, (0, .028, 1.145), (.198, .198, .205), CABELO, {'head': 1.0}, seg=44, an=26, cores=brilho, deforma=sulcos,
           corta=lambda cn: corta(cn) or cn.z < 1.07)
    # franja leve varrida para o lado
    for k, (x, z, rz, giro) in enumerate([(-.14, 1.275, .036, .85), (-.09, 1.298, .04, .65), (-.03, 1.312, .042, .4), (.03, 1.318, .043, .2), (.09, 1.312, .042, 0), (.14, 1.292, .04, -.35)]):
        esfera(p, (x, -.15 + abs(x) * .4, z), (.095, .04, rz), CABELO, {'head': 1.0}, seg=14, an=8,
               deforma=lambda q, u, g=giro: Vector((q.x * math.cos(g) - q.z * math.sin(g), q.y, q.x * math.sin(g) + q.z * math.cos(g))),
               cores=lambda q, u: np.clip(c * (1.0 + .45 * max(0, u.z)) + quente * .05, 0, 1))
    # mechas finas junto do rosto (na frente das orelhas), até o queixo
    for l in (-1, 1):
        tubo(p, [((l * .176, -.075, 1.2), .022, .016), ((l * .184, -.065, 1.12), .02, .015), ((l * .182, -.055, 1.04), .017, .013), ((l * .176, -.045, .97), .011, .009), ((l * .172, -.042, .935), .004, .004)],
             CABELO, {'head': .85, 'chest': .15}, lados=8, fecha=True, cores=lambda q, k: np.clip(c * (1.15 - .2 * k) + quente * .04, 0, 1))
    # volume atrás, mais baixo e justo
    esfera(p, (0, .1, 1.07), (.15, .09, .19), CABELO, {'head': .85, 'chest': .15}, seg=26, an=16, cores=lambda q, u: c * (.85 + .2 * u.z))
    # coque alto, bem visível, com fita
    esfera(p, (0, .09, 1.37), (.1, .095, .088), CABELO, {'head': 1.0}, seg=22, an=14, cores=lambda q, u: np.clip(c * (.9 + .5 * max(0, u.z)) + quente * .05 * max(0, u.z), 0, 1), deforma=sulcos)
    esfera(p, (0, .09, 1.45), (.03, .03, .022), CABELO, {'head': 1.0}, seg=10, an=6)
    anel_loft(p, [(1.318, .082, .078, 0, .09), (1.3, .088, .084, 0, .09)], '#c4503a', {'head': 1.0}, lados=22)

def oculos(p):
    ouro = hexa(OURO)
    for l in (-1, 1):
        n = 28; centro = Vector((l * .078, -.178, 1.14)); pts = []
        for i in range(n + 1):
            t = i / n * math.tau; x = centro.x + math.cos(t) * .054; z = centro.z + math.sin(t) * .054
            y = -.186 * math.sqrt(max(0, 1 - (x / .205) ** 2 - ((z - 1.13) / .215) ** 2)) - .005
            pts.append(((x, y, z), .0055))
        tubo(p, pts, OURO, {'head': 1.0}, lados=6, fecha=False)
        # haste até a orelha
        tubo(p, [((l * .131, -.172, 1.15), .0045), ((l * .178, -.1, 1.15), .0045), ((l * .19, .0, 1.13), .0045)], OURO, {'head': 1.0}, lados=6, fecha=False)
    tubo(p, [((-.024, -.19, 1.15), .0045), ((0, -.196, 1.155), .0045), ((.024, -.19, 1.15), .0045)], OURO, {'head': 1.0}, lados=6, fecha=False)

def montar():
    bpy.ops.wm.open_mainfile(filepath=ARQ)
    arm = bpy.data.objects['Esqueleto']; arm.animation_data_clear(); arm.data.pose_position = 'REST'
    bpy.data.objects.remove(bpy.data.objects['Juca'], do_unlink=True)
    p = Pecas()
    cabeca(p); tronco(p); bracos(p); saia(p); avental(p); pernas(p); cabelo(p); oculos(p)
    me = bpy.data.meshes.new('Helena'); me.from_pydata(p.v, [], p.f); me.update()
    for f, m in zip(me.polygons, p.m): f.use_smooth = True; f.material_index = m
    uvl = me.uv_layers.new(name='UVMap'); cl = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    for l in me.loops:
        uvl.data[l.index].uv = p.uv[l.vertex_index]; cl.data[l.index].color = (*p.c[l.vertex_index], 1)
    # materiais: 0 rosto pintado (textura), 1 cor de vértice (mesmo arranjo do Juca e dos moradores)
    os.makedirs('/tmp/helena', exist_ok=True); arq = rosto_textura('/tmp/helena/helena_rosto.jpg')
    m0 = bpy.data.materials.new('pele_helena'); m0.use_nodes = True
    tx = m0.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arq); tx.extension = 'EXTEND'
    bs = m0.node_tree.nodes['Principled BSDF']; m0.node_tree.links.new(tx.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .85
    m1 = bpy.data.materials.new('peca'); m1.use_nodes = True
    vc = m1.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'Col'
    ga = m1.node_tree.nodes.new('ShaderNodeGamma'); ga.inputs[1].default_value = 2.2
    b1 = m1.node_tree.nodes['Principled BSDF']; b1.inputs['Roughness'].default_value = .85
    m1.node_tree.links.new(vc.outputs[0], ga.inputs[0]); m1.node_tree.links.new(ga.outputs[0], b1.inputs['Base Color'])
    me.materials.append(m0); me.materials.append(m1)
    ob = bpy.data.objects.new('Pessoa', me); bpy.context.collection.objects.link(ob)
    for b in arm.data.bones: ob.vertex_groups.new(name=b.name)
    for i, w in enumerate(p.w):
        tot = sum(w.values())
        for o_, k in w.items(): ob.vertex_groups[o_].add([i], k / tot, 'REPLACE')
    md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = arm; ob.parent = arm
    me.validate()
    return ob, arm

def main():
    os.makedirs(SAIDA, exist_ok=True)
    ob, arm = montar()
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=f'{SAIDA}/moca_helena.glb', export_format='GLB', use_selection=True, export_animations=False,
                              export_vertex_color='ACTIVE', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True)
    print('HELENA', len(ob.data.vertices), os.path.getsize(f'{SAIDA}/moca_helena.glb') // 1024, 'KB', flush=True)
    if PREVIA: previa(ob, arm)

def previa(ob, arm):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.75, .85, .95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sc.collection.objects.link(s); s.data.energy = 3.5; s.rotation_euler = (.9, -.2, -.5)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'
    sc.view_settings.view_transform = 'Standard'
    # braços para baixo só na prévia
    arm.data.pose_position = 'POSE'
    for nome, ang in (('upperarm.l', -80), ('upperarm.r', 80)):
        pb = arm.pose.bones[nome]; pb.rotation_mode = 'XYZ'; pb.rotation_euler = (0, math.radians(ang), 0)
    os.makedirs(PREVIA, exist_ok=True)
    for nome, ortho, loc, rot, ry in (('corpo', 1.9, (0, -8, .72), (math.radians(90), 0, 0), 1100), ('rosto', .62, (0, -8, 1.13), (math.radians(90), 0, 0), 900), ('tres', 1.9, (5.6, -5.6, .72), (math.radians(90), 0, math.radians(45)), 1100)):
        c.data.ortho_scale = ortho; c.location = loc; c.rotation_euler = rot
        sc.render.resolution_x = 900; sc.render.resolution_y = ry; sc.render.filepath = f'{PREVIA}/helena_{nome}.png'; bpy.ops.render.render(write_still=True)

main()
