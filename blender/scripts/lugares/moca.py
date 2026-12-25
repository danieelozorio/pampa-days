# As seis moças casáveis, cada uma com corpo feminino próprio (não é o Juca repintado), rosto PINTADO em 2D,
# cabelo e roupa como malhas e o mesmo esqueleto do Juca (modelos/juca.blend), então as animações dos moradores valem.
# uso: python3 moca.py -- <pasta_saida> [nome ...] [--previa pasta]     nomes: helena anita lucia jandira ligia isadora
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
SAIDA = args[0]; SO = args[1:]

def hexa(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)])
def lin(a, b, t): return a + (b - a) * t
def suave(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def rgb(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))
def claro(c, k):
    r = rgb(c); return '#%02x%02x%02x' % tuple(min(255, int(v * k)) for v in r)

# ------------------------------------------------------------------ peças
class Pecas:
    """Malha única: vértices, faces, cor de vértice, pesos por osso, uv e material (0 = rosto pintado, 1 = cor de vértice)."""
    def __init__(s): s.v = []; s.f = []; s.c = []; s.w = []; s.uv = []; s.m = []
    def soma(s, vs, fs, cor, pesos, mat=1, uv=None):
        n = len(s.v); b = hexa(cor) if isinstance(cor, str) else cor
        for i, p in enumerate(vs):
            s.v.append(tuple(p)); s.c.append(tuple(np.clip(cor[i] if isinstance(cor, list) else b, 0, 1)))
            s.w.append(pesos(p) if callable(pesos) else pesos); s.uv.append(uv(p) if uv else (p[0] + .7 * p[1], p[2]))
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

def anel_loft(p, aneis, cor, pesos, lados=36, cores=None, fecha_cima=False, dupla=False, corta=None, ondula=None):
    """aneis [(z, rx, ry, cx, cy)] de cima para baixo."""
    vs = []; cs = []; base = hexa(cor) if isinstance(cor, str) else cor
    for k, (z, rx, ry, cx, cy) in enumerate(aneis):
        for i in range(lados):
            t = i / lados * math.tau; q = (cx + math.cos(t) * rx, cy + math.sin(t) * ry, z); vs.append(q)
            cs.append(cores(q, k, t) if cores else base * (.94 + .06 * math.sin(t) + .04 * (1 - k / len(aneis))))
    if ondula:      # última volta com barra irregular (sem corte reto)
        amp, fr = ondula
        for i in range(lados):
            t = i / lados * math.tau; q = vs[(len(aneis) - 1) * lados + i]
            vs[(len(aneis) - 1) * lados + i] = (q[0], q[1], q[2] + amp * (math.sin(t * fr) + .6 * math.sin(t * fr * 2.3 + 1)))
    fs = []
    for k in range(len(aneis) - 1):
        for i in range(lados):
            j = (i + 1) % lados; fs.append([k * lados + i, k * lados + j, (k + 1) * lados + j, (k + 1) * lados + i])
    if corta: fs = [f for f in fs if not corta(sum((Vector(vs[i]) for i in f), Vector()) / len(f))]
    if fecha_cima:
        ci = len(vs); vs.append((aneis[0][3], aneis[0][4], aneis[0][0])); cs.append(base)
        for i in range(lados): fs.append([ci, (i + 1) % lados, i])
    p.soma(vs, fs, cs, pesos)
    if dupla: p.soma([(x * .98, y * .98, z) for x, y, z in vs], [f[::-1] for f in fs], [c * .7 for c in cs], pesos)

# ------------------------------------------------------------------ as seis moças (o que cada uma tem de próprio)
# rosto: íris (escura, média, clara), tamanho e inclinação dos olhos, sobrancelha, boca, bochecha e sardas.
SPECS = {
    'helena': dict(
        nome='Dra. Helena', pele='#c08a68', cabelo='#3a2318', penteado='coque', chapeu=None, oculos=('#cfa24a', 1.0, 1.0),
        cabeca=(.19, .185, .2), queixo=.24, ombro=1.0, brilho=1.1,
        rosto=dict(iris=((52, 34, 22), (112, 70, 36), (176, 118, 60)), ew=1.0, eh=1.0, tilt=0.0, cilio=1.0, brow=(1.215, 1.0, 0.0, (45, 28, 20)),
                   boca=((214, 78, 84), 1.0, 1.0), blush=70, sardas=9),
        topo=dict(cor='#ece0c2', manga='3/4', punho='#d9cba8'),
        baixo=dict(tipo='saia', cor='#2f5d63', r=.285, z=.13),
        extras=['avental'], costura='#c97b4a', avental_cor='#f2e9d2', botas='#4a2f22'),
    'anita': dict(
        nome='Anita', pele='#e7bfa3', cabelo='#7a3f22', penteado='trancas', chapeu=None, oculos=None,
        cabeca=(.2, .192, .202), queixo=.3, ombro=.94, brilho=1.04,
        rosto=dict(iris=((24, 52, 100), (50, 110, 190), (130, 190, 235)), ew=1.18, eh=1.15, tilt=.0, cilio=1.2, brow=(1.225, 1.0, .05, (110, 60, 34)),
                   boca=((226, 96, 100), .85, 1.25), blush=95, sardas=26),
        topo=dict(cor='#4e8fd4', manga='curta', punho='#4e8fd4'),
        baixo=dict(tipo='vestido', cor='#4e8fd4', r=.33, z=.08, babados=[(.26, '#cddaee'), (.12, '#d9e3f1')]),
        extras=['lenco'], lenco='#f5f0e6', costura='#a86030', botas='#f1ead8'),
    'lucia': dict(
        nome='Dona Lúcia', pele='#d9a784', cabelo='#4d2f1f', penteado='chanel', chapeu=None, oculos=('#4fb2a8', 1.12, .82),
        cabeca=(.205, .19, .198), queixo=.16, ombro=1.04, brilho=1.08,
        rosto=dict(iris=((40, 26, 16), (96, 62, 30), (150, 104, 52)), ew=1.0, eh=.95, tilt=-.35, cilio=.9, brow=(1.2, 1.0, -.03, (60, 36, 24)),
                   boca=((200, 82, 86), 1.1, .8), blush=60, sardas=18),
        topo=dict(cor='#e8eef0', manga='longa', punho='#e8eef0'),
        baixo=dict(tipo='calca', cor='#3b4a5c', larg=.062),
        extras=['jaleco'], costura='#4fb2a8', botas='#3a2a22'),
    'jandira': dict(
        nome='Jandira', pele='#a8714d', cabelo='#1a1210', penteado='trança_longa', chapeu='gaucho', oculos=None,
        cabeca=(.196, .188, .2), queixo=.1, ombro=1.06, brilho=1.12,
        rosto=dict(iris=((18, 10, 6), (58, 34, 18), (104, 66, 34)), ew=1.0, eh=.92, tilt=.25, cilio=1.15, brow=(1.205, 1.4, .0, (20, 12, 10)),
                   boca=((178, 70, 70), 1.2, 1.0), blush=60, sardas=0),
        topo=dict(cor='#e0a247', manga='longa', punho='#c88a37'),
        baixo=dict(tipo='calca', cor='#35552f', larg=.095),
        extras=['lenco'], lenco='#6a3d24', costura='#6a3d24', botas='#5a3b28', chapeu_cor='#3b2b22'),
    'ligia': dict(
        nome='Arqueóloga Lígia', pele='#d9a888', cabelo='#2a1710', penteado='ondas', chapeu='safari', oculos=None,
        cabeca=(.182, .182, .2), queixo=.34, ombro=.96, brilho=1.08,
        rosto=dict(iris=((18, 50, 34), (46, 120, 80), (120, 190, 130)), ew=.96, eh=.9, tilt=.7, cilio=1.3, brow=(1.225, .9, .08, (40, 24, 18)),
                   boca=((190, 76, 84), .9, 1.1), blush=55, sardas=6),
        topo=dict(cor='#f0e6b4', manga='longa', punho='#d8cc98'),
        baixo=dict(tipo='saia', cor='#6e2a44', r=.25, z=.18),
        extras=['lenco', 'bolsa'], lenco='#3fb7c4', costura='#c9a56a', botas='#7a4a42', chapeu_cor='#b79a62'),
    'isadora': dict(
        nome='Cabo Isadora', pele='#c89a7e', cabelo='#a8743a', penteado='rabo_alto', chapeu='quepe', oculos=None,
        cabeca=(.192, .19, .2), queixo=.08, ombro=1.1, brilho=1.1,
        rosto=dict(iris=((34, 44, 58), (92, 112, 134), (160, 180, 198)), ew=.9, eh=.86, tilt=-.45, cilio=.9, brow=(1.205, 1.25, -.02, (96, 64, 34)),
                   boca=((186, 84, 88), 1.0, .55), blush=40, sardas=0),
        topo=dict(cor='#5f87bd', manga='longa', punho='#4a6c9c'),
        baixo=dict(tipo='calca', cor='#2f4268', larg=.07),
        extras=['lenco', 'cinto'], lenco='#1f2c4a', costura='#c9a24a', botas='#20252f', chapeu_cor='#2f4268'),
}
S = None      # moça sendo montada

# ------------------------------------------------------------------ rosto pintado
def rosto_textura(arq, S_=1024):
    """Vista de frente da cabeça: u = (x + .21) / .42, v = (1,33 - z) / .42 (z em metros, o mesmo mapeamento do UV)."""
    R = S['rosto']; pele = S['pele']; b = S['brilho']
    base = tuple(min(255, int(v * b)) for v in rgb(pele))
    img = Image.new('RGB', (S_, S_), base)
    px = lambda x, z: ((x + .21) / .42 * S_, (1.33 - z) / .42 * S_)
    cam = Image.new('RGBA', (S_, S_), (0, 0, 0, 0)); d = ImageDraw.Draw(cam)
    for lado in (-1, 1):
        cx, cy = px(lado * .105, 1.04); r = .045 * S_ / .42
        d.ellipse([cx - r, cy - r * .7, cx + r, cy + r * .7], fill=(232, 112, 104, R['blush']))
    cam = cam.filter(ImageFilter.GaussianBlur(S_ * .026)); img.paste(cam, (0, 0), cam)
    som = Image.new('RGBA', (S_, S_), (0, 0, 0, 0)); d = ImageDraw.Draw(som)
    cx, cy = px(0, .9); d.ellipse([cx - S_ * .5, cy - S_ * .06, cx + S_ * .5, cy + S_ * .2], fill=tuple(int(v * .7) for v in base) + (120,))
    som = som.filter(ImageFilter.GaussianBlur(S_ * .04)); img.paste(som, (0, 0), som)
    d = ImageDraw.Draw(img, 'RGBA'); rng = np.random.default_rng(len(pele) + R['sardas'])
    for lado in (-1, 1):
        for _ in range(R['sardas']):
            x = lado * rng.uniform(.04, .125); z = rng.uniform(1.03, 1.085); cx, cy = px(x, z); r = S_ * .0033
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(130, 76, 50, 120))
    ci, cm, cl = R['iris']
    for lado in (-1, 1):
        cx, cy = px(lado * .078, 1.12); w = .0295 * R['ew'] * S_ / .42; h = .0355 * R['eh'] * S_ / .42
        olho = Image.new('RGBA', (S_, S_), (0, 0, 0, 0)); o = ImageDraw.Draw(olho)
        o.ellipse([cx - w, cy - h, cx + w, cy + h], fill=(250, 246, 240, 255))
        ir = h * .92; icx = cx - lado * w * .05; icy = cy + h * .04
        o.ellipse([icx - ir * .92, icy - ir, icx + ir * .92, icy + ir], fill=ci + (255,))
        o.ellipse([icx - ir * .78, icy - ir * .78, icx + ir * .78, icy + ir * .9], fill=cm + (255,))
        o.ellipse([icx - ir * .55, icy - ir * .1, icx + ir * .55, icy + ir * .85], fill=cl + (255,))
        o.ellipse([icx - ir * .36, icy - ir * .42, icx + ir * .36, icy + ir * .3], fill=(24, 14, 10, 255))
        o.ellipse([icx - ir * .5, icy - ir * .62, icx - ir * .08, icy - ir * .2], fill=(255, 255, 255, 255))
        o.ellipse([icx + ir * .22, icy + ir * .32, icx + ir * .42, icy + ir * .52], fill=(255, 255, 255, 230))
        mask = Image.new('L', (S_, S_), 0); m = ImageDraw.Draw(mask); tl = R['tilt']
        pts = []
        for k in range(41):
            t = k / 40 * math.pi; xx = cx + math.cos(t) * w * 1.04
            pts.append((xx, cy - math.sin(t) * h * 1.02 - (xx - cx) * lado * tl * .35 * -1))
        for k in range(41):
            t = k / 40 * math.pi; xx = cx - math.cos(t) * w * 1.04
            pts.append((xx, cy + math.sin(t) * h * .9 - (xx - cx) * lado * tl * .35 * -1))
        m.polygon(pts, fill=255)
        img.paste(olho, (0, 0), Image.composite(olho.split()[3], Image.new('L', (S_, S_), 0), mask))
        d = ImageDraw.Draw(img, 'RGBA'); lc = (30, 18, 14, 255); lw_ = int(S_ * .0085 * R['cilio'])
        topo = [(cx + math.cos(math.pi * (1 - k / 24)) * w * 1.06, cy - math.sin(math.pi * (1 - k / 24)) * h * 1.04 + (math.cos(math.pi * (1 - k / 24)) * w * lado * -tl * .35)) for k in range(25)]
        d.line(topo, fill=lc, width=lw_, joint='curve')
        fora = (cx + lado * w * 1.06, cy - h * .15 - w * tl * .35)
        d.line([fora, (fora[0] + lado * w * .36, fora[1] - h * .32)], fill=lc, width=int(S_ * .006 * R['cilio']))
        d.line([(fora[0], fora[1] - h * .25), (fora[0] + lado * w * .3, fora[1] - h * .66)], fill=lc, width=int(S_ * .004 * R['cilio']))
        vinco = [(cx + math.cos(math.pi * (1 - k / 20)) * w * .95, cy - h * 1.35 - math.sin(math.pi * (1 - k / 20)) * h * .22) for k in range(21)]
        d.line(vinco, fill=(120, 70, 45, 130), width=int(S_ * .003))
        baixo = [(cx + math.cos(math.pi * k / 20) * w * .9, cy + math.sin(math.pi * k / 20) * h * .88) for k in range(21)]
        d.line(baixo, fill=(150, 95, 70, 150), width=int(S_ * .0035))
        bz, esp, arco, bc = R['brow']
        bx, byy = px(lado * .08, bz)
        ab = [(bx + (k / 16 - .5) * S_ * .1, byy - math.sin(k / 16 * math.pi) * S_ * (.011 + arco * .02) + ((k / 16 - .5) * lado * S_ * (.018 + arco * .02))) for k in range(17)]
        d.line(ab, fill=bc + (235,), width=int(S_ * .0085 * esp), joint='curve')
    d = ImageDraw.Draw(img, 'RGBA'); nx, ny = px(0, 1.075)
    d.ellipse([nx - S_ * .0095, ny - S_ * .006, nx + S_ * .0095, ny + S_ * .008], fill=(140, 82, 58, 110))
    d.arc([nx - S_ * .018, ny - S_ * .016, nx + S_ * .018, ny + S_ * .014], 20, 160, fill=(120, 70, 50, 140), width=int(S_ * .003))
    d.ellipse([nx - S_ * .004, ny - S_ * .026, nx + S_ * .004, ny - S_ * .016], fill=(255, 235, 210, 110))
    cor_b, larg, sorr = R['boca']
    mx, mz = px(0, .995); lw = S_ * .07 * larg
    cima = [(mx + (k / 20 - .5) * 2 * lw, mz - S_ * .006 * math.cos((k / 20 - .5) * math.pi) - ((k / 20 - .5) * 2) ** 2 * S_ * .012 * sorr) for k in range(21)]
    baixo = [(mx + (k / 20 - .5) * 2 * lw * .9, mz + S_ * .016 * math.cos((k / 20 - .5) * math.pi) - ((k / 20 - .5) * 2) ** 2 * S_ * .01 * sorr + S_ * .004) for k in range(21)]
    d.polygon(cima + baixo[::-1], fill=cor_b + (255,))
    d.line(cima, fill=tuple(int(v * .55) for v in cor_b) + (255,), width=int(S_ * .004), joint='curve')
    d.ellipse([mx - lw * .35, mz + S_ * .006, mx + lw * .35, mz + S_ * .013], fill=(255, 170, 160, 215))
    for lado in (-1, 1):
        d.line([(mx + lado * lw, mz - S_ * .008 * sorr), (mx + lado * (lw + S_ * .007), mz - S_ * .016 * sorr)], fill=(120, 60, 50, 170), width=int(S_ * .003))
    img = img.resize((512, 512), Image.LANCZOS); img.save(arq, quality=92)
    return arq

def tecido_textura(arq, n=128):
    """Trama de tecido que se repete (sarja fina + fios irregulares), em tons claros: multiplica a cor do vértice."""
    rng = np.random.default_rng(11); y, x = np.mgrid[0:n, 0:n]
    fio = .5 + .5 * np.sin((x + y) * math.tau / 4) * .55 + .25 * np.sin(x * math.tau / 2)
    irreg = rng.normal(0, .05, (n, n)); fio = fio + irreg
    for k in range(4):   # fios mais claros/escuros isolados, repetem em n
        yy = int(rng.integers(0, n)); fio[yy, :] += rng.uniform(-.18, .18)
    dobra = .06 * np.sin(x * math.tau / n * 2 + np.sin(y * math.tau / n) * 2)
    v = np.clip(.93 + (fio - .5) * .1 + dobra * .5, 0, 1)
    img = Image.fromarray((np.stack([v, v, v], -1) * 255).astype('uint8')); img.save(arq); return arq

def avental_textura(arq, pw=256, ph=384):
    """Avental pintado: linho, costura de cor em volta e bolso com pespontos (u = esquerda-direita, v = cima-baixo)."""
    cor = rgb(S['avental_cor']); cos = rgb(S['costura'])
    img = Image.new('RGB', (pw, ph), cor); d = ImageDraw.Draw(img, 'RGBA'); rng = np.random.default_rng(3)
    for y in range(0, ph, 3): d.line([(0, y), (pw, y)], fill=(0, 0, 0, 10))
    for x in range(0, pw, 3): d.line([(x, 0), (x, ph)], fill=(0, 0, 0, 8))
    d.rectangle([0, 0, pw - 1, ph - 1], outline=cos + (255,), width=9)
    d.rectangle([13, 13, pw - 14, ph - 14], outline=cos + (160,), width=1)
    bx0, by0, bx1, by1 = int(pw * .13), int(ph * .5), int(pw * .5), int(ph * .68)
    d.rounded_rectangle([bx0, by0, bx1, by1], radius=14, fill=tuple(int(v * .93) for v in cor) + (255,), outline=cos + (255,), width=5)
    d.rounded_rectangle([bx0 + 7, by0 + 7, bx1 - 7, by1 - 7], radius=9, outline=cos + (150,), width=1)
    d.line([(bx0 + 4, by0 + 2), (bx1 - 4, by0 + 2)], fill=cos + (255,), width=6)
    img.save(arq, quality=92); return arq

# ------------------------------------------------------------------ medidas do corpo (frente = -Y)
def raio_tronco(z):
    k = S['ombro']
    chaves = [(.56, .122, .095, 0, 0), (.62, .112, .086, 0, 0), (.67, .097, .078, 0, 0), (.74, .116, .092, 0, -.01), (.80, .138, .09, 0, 0), (.86, .09, .07, 0, 0)]
    for a, b in zip(chaves, chaves[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0]); r = tuple(lin(a[i], b[i], t) for i in range(1, 5))
            return (r[0] * k, r[1], r[2], r[3])
    r = chaves[0][1:] if z < .56 else chaves[-1][1:]
    return (r[0] * k, r[1], r[2], r[3])

def raio_saia(z):
    bx = S['baixo']
    if bx['tipo'] == 'calca':
        return .125, .105
    t = min(1, max(0, (.665 - z) / (.665 - bx['z'])))
    r = lin(.12, bx['r'], t ** .8)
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
    return mistura(-z, [(-.6, 'hips'), (-.52, 'upperleg.' + s), (-.36, 'upperleg.' + s), (-.3, 'lowerleg.' + s), (-.2, 'lowerleg.' + s), (-.12, 'foot.' + s)])

# ------------------------------------------------------------------ montagem
def cabeca(p):
    rx, ry, rz = S['cabeca']; qn = S['queixo']
    def deforma(q, u):
        z = q.z + 1.13
        if z < 1.12:
            k = suave(1.12, .93, z); q.x *= 1 - qn * k; q.y *= 1 - .06 * k
        n = math.exp(-(((q.x) / .02) ** 2 + ((z - 1.085) / .022) ** 2)) * (q.y < 0)
        q.y -= .012 * n
        for l in (-1, 1):
            b = math.exp(-(((q.x - l * .1) / .05) ** 2 + ((z - 1.04) / .04) ** 2)) * (q.y < 0); q.y -= .006 * b
        return q
    uv = lambda q: ((q[0] + .21) / .42, (q[2] - .91) / .42)
    esfera(p, (0, .005, 1.13), (rx, ry, rz), S['pele'], {'head': 1.0}, seg=36, an=24, deforma=deforma, mat=0, uv=uv)
    for l in (-1, 1):
        esfera(p, (l * (rx - .008), .015, 1.115), (.02, .016, .03), claro(S['pele'], .9), {'head': 1.0}, seg=8, an=6)
    tubo(p, [((0, 0, .985), .066), ((0, 0, .9), .07), ((0, 0, .84), .076)], S['pele'], {'head': .5, 'chest': .5}, lados=16, fecha=False)

def tronco(p):
    t = S['topo']; cor = t['cor']
    aneis = []
    for z in [.865, .84, .8, .76, .72, .68, .655, .62, .58]:
        rx, ry, cx, cy = raio_tronco(z); aneis.append((z, rx, ry, cx, cy))
    base = hexa(cor); cores = lambda q, k, tt: base * (.95 + .05 * math.sin(tt))
    anel_loft(p, aneis, cor, pesos_corpo, lados=32, cores=cores)
    tubo(p, [((0, -.002, .885), .074), ((0, -.002, .858), .082)], claro(cor, .94), pesos_corpo, lados=24, fecha=False)

def bracos(p):
    t = S['topo']; man = t['manga']; cor = t['cor']
    fim = {'longa': .52, '3/4': .43, 'curta': .3}[man]
    for lado in (-1, 1):
        pw = lambda q, lado=lado: pesos_braco(q, lado)
        esfera(p, (lado * .135, 0, .79), (.07, .066, .066), cor, pw, seg=14, an=10)
        pts = [((lado * .11, 0, .795), .066, .064), ((lado * .17, 0, .795), .062, .06), ((lado * .26, 0, .795), .052), ((lado * .36, 0, .795), .05)]
        pts.append(((lado * fim, 0, .795), .054 if man != 'longa' else .04))
        tubo(p, pts, cor, pw, lados=16, fecha=False)
        tubo(p, [((lado * fim, 0, .795), .058 if man != 'longa' else .043), ((lado * (fim + .025), 0, .795), .058 if man != 'longa' else .043)], t['punho'], pw, lados=16, fecha=False)
        a = fim + .025
        if a < .5:
            tubo(p, [((lado * a, 0, .795), .036), ((lado * .5, 0, .795), .031), ((lado * .54, 0, .795), .029)], S['pele'], pw, lados=12, fecha=False)
        esfera(p, (lado * .575, 0, .795), (.042, .027, .034), S['pele'], lambda q, lado=lado: pesos_braco(q, lado), seg=12, an=8)

def saia(p):
    bx = S['baixo']; cor = bx['cor']
    zb = bx['z']; zs = [.668, .64, .6, .55, .5, .44, .38, .32, .26, .2, .16, zb + .005]
    zs = sorted(set(zs), reverse=True); zs = [z for z in zs if z >= zb]
    aneis = []
    for z in zs:
        r, ry = raio_saia(z); aneis.append((z, r, ry, 0, .0))
    base = hexa(cor); babs = dict(bx.get('babados', []))
    def cores(q, k, t):
        z = aneis[k][0]
        for zz, cc in babs.items():
            if abs(z - zz) < .035: return hexa(cc)
        return base * (.88 + .15 * math.sin(t * 9 + k * .25) + .05 * math.sin(t * 3.0 + k * .6) + .04 * k / len(zs))
    anel_loft(p, aneis, cor, pesos_saia, lados=44, cores=cores, dupla=True)
    for zz, cc in babs.items():     # babados: aneis salientes
        r, ry = raio_saia(zz); anel_loft(p, [(zz + .05, r + .003, ry + .003, 0, 0), (zz + .02, r + .018, ry + .018, 0, 0), (zz - .03, r + .026, ry + .026, 0, 0), (zz - .06, r + .012, ry + .012, 0, 0)], cc, pesos_saia, lados=44)
    anel_loft(p, [(.69, .105, .09, 0, 0), (.648, .121, .102, 0, 0)], S['costura'], pesos_corpo, lados=32)

def calca(p):
    bx = S['baixo']; cor = bx['cor']; lg = bx['larg']
    anel_loft(p, [(.66, .118, .098, 0, 0), (.6, .125, .105, 0, 0), (.52, .125, .105, 0, 0)], cor, pesos_corpo, lados=32)
    for lado in (-1, 1):
        x = lado * .09
        tubo(p, [((x, 0, .56), .07), ((x, 0, .46), lg + .01), ((x, 0, .34), lg + .005), ((x, .02, .22), .046), ((x, .02, .14), .046)], cor, pesos_perna, lados=14, fecha=False)
        tubo(p, [((x, .02, .22), .05), ((x, .025, .1), .054)], S['botas'], pesos_perna, lados=14, fecha=False)
    anel_loft(p, [(.69, .105, .09, 0, 0), (.648, .121, .102, 0, 0)], S['costura'], pesos_corpo, lados=32)

def pernas(p):
    for lado in (-1, 1):
        s = 'l' if lado > 0 else 'r'
        if S['baixo']['tipo'] != 'calca':
            tubo(p, [((lado * .09, 0, .5), .05), ((lado * .09, 0, .3), .04), ((lado * .09, .02, .12), .034)], '#5b4636', pesos_perna, lados=12, fecha=False)
            tubo(p, [((lado * .09, .02, .2), .045), ((lado * .09, .025, .1), .05)], S['botas'], pesos_perna, lados=14, fecha=False)
        esfera(p, (lado * .09, -.045, .052), (.056, .1, .05), S['botas'], lambda q, s=s: {'foot.' + s: 1.0}, seg=16, an=10,
               deforma=lambda q, u: Vector((q.x, q.y, max(q.z, -.045))))

def frente_corpo(x, z):
    if z > .665: rx, ry, cx, cy = raio_tronco(z)
    else: rx, ry = raio_saia(z); cx = cy = 0
    t = min(.97, abs(x - cx) / rx)
    return cy - ry * math.sqrt(1 - t * t)

def avental(p):
    """Avental com barra arredondada: o linho, a costura e o bolso são pintados numa textura (material 2); só a alça e o contorno são malha."""
    topo = .79; barra = .2; raio_canto = .075
    meia = lambda z: lin(.068, .15, suave(.78, .5, z)) if z < .78 else .068
    def z_baixo(x, w):
        u = abs(x) / w
        return barra + raio_canto * (1 - math.sqrt(max(0, 1 - max(0, (u - .62) / .38) ** 2))) * 1.5
    nx, nz = 17, 24; vs = []; cs = []; fs = []; uvs = []
    for j in range(nz):
        for i in range(nx):
            u = i / (nx - 1) * 2 - 1
            w_fim = meia(barra + .1); xb = u * w_fim; zb = z_baixo(xb, w_fim)
            z = lin(topo, zb, j / (nz - 1)); w = meia(z); x = u * w
            y = frente_corpo(x, z) - .02 - (.006 if z < .665 else 0)
            vs.append((x, y, z)); cs.append(hexa('#ffffff')); uvs.append((i / (nx - 1), 1 - j / (nz - 1)))
    for j in range(nz - 1):
        for i in range(nx - 1): fs.append([j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i])
    pes = lambda q: pesos_corpo(q) if q[2] > .64 else pesos_saia(q)
    n0 = len(p.v); p.soma(vs, fs, cs, pes, mat=2)
    for k, uvk in enumerate(uvs): p.uv[n0 + k] = uvk
    p.soma([(a, b + .005, c) for a, b, c in vs], [f[::-1] for f in fs], [c * .0 + hexa(S['avental_cor']) * .7 for c in cs], pes)
    for l in (-1, 1):
        tubo(p, [((l * .064, frente_corpo(l * .064, .79) - .012, .79), .008), ((l * .07, -.07, .865), .008), ((l * .05, -.052, .9), .008)], S['costura'], pesos_corpo, lados=6, fecha=False)

def jaleco(p):
    cor = '#f3f6f6'; base = hexa(cor); tc = S['costura']
    aneis = [(.87, .092, .074, 0, -.002), (.8, .152, .108, 0, -.004), (.7, .14, .112, 0, -.008), (.55, .158, .125, 0, 0), (.42, .17, .135, 0, 0), (.34, .182, .145, 0, 0)]
    anel_loft(p, aneis, cor, lambda q: pesos_corpo(q) if q[2] > .62 else pesos_saia(q), lados=36, dupla=True,
              cores=lambda q, k, t: base * (.94 + .06 * math.sin(t * 5)))
    anel_loft(p, [(.35, .182, .145, 0, 0), (.335, .184, .147, 0, 0)], tc, pesos_saia, lados=36)
    for k, zz in enumerate([.78, .68, .58, .48]):      # botões
        esfera(p, (0, frente_corpo(0, zz) - .012, zz), (.012, .008, .012), tc, pesos_corpo if zz > .62 else pesos_saia, seg=8, an=6)
    # lapela em V: duas faixas inclinadas
    for l in (-1, 1):
        tubo(p, [((l * .07, -.098, .86), .009), ((l * .02, -.112, .78), .009)], '#dfe7e7', pesos_corpo, lados=6, fecha=False)
    # bolso do peito com caneta (pintado na cor): retângulo fino
    esfera(p, (.075, -.118, .74), (.04, .006, .03), '#dfe7e7', pesos_corpo, seg=8, an=6)
    esfera(p, (.085, -.12, .775), (.006, .006, .02), tc, pesos_corpo, seg=6, an=4)

def lenco(p):
    cor = S['lenco']
    anel_loft(p, [(.885, .08, .07, 0, 0), (.85, .1, .082, 0, 0)], cor, pesos_corpo, lados=28)
    esfera(p, (0, -.1, .835), (.032, .02, .028), claro(cor, .9), pesos_corpo, seg=10, an=8)
    for l, g in ((-1, .35), (1, -.2)):
        tubo(p, [((l * .015, -.108, .82), .02, .006), ((l * .03 + g * .02, -.112, .77), .026, .006), ((l * .04 + g * .06, -.11, .72), .014, .005)], cor, pesos_corpo, lados=6, fecha=True)

def cinto(p):
    anel_loft(p, [(.7, .103, .09, 0, 0), (.64, .119, .102, 0, 0)], '#3a2a22', pesos_corpo, lados=32)
    esfera(p, (0, -.103, .665), (.026, .008, .022), S['costura'], pesos_corpo, seg=10, an=6)

def bolsa(p):
    tubo(p, [((-.1, -.093, .86), .011, .005), ((.0, -.115, .74), .011, .005), ((.14, -.12, .56), .011, .005)], '#7a4a2a', pesos_corpo, lados=6, fecha=False)
    esfera(p, (.17, -.02, .5), (.055, .085, .06), '#8a5a32', pesos_corpo, seg=14, an=10, deforma=lambda q, u: q)

# ------------------------------------------------------------------ cabelo e chapéus
def sulcos(q, u):
    a = math.atan2(u.y, u.x); k = 1 + .012 * math.sin(a * 17) * (1 - abs(u.z)); return Vector((q.x * k, q.y * k, q.z))

def cabelo(p):
    c = hexa(S['cabelo']); quente = np.array([1.0, .8, .6]); cor = S['cabelo']; pen = S['penteado']
    rx, ry, rz = S['cabeca']
    brilho = lambda q, u: np.clip(c * (.85 + .35 * max(0, u.z) ** 2 + .5 * max(0, u.z) ** 3 * max(0, -u.y + .3)) + quente * .05 * max(0, u.z) ** 4, 0, 1)
    linha = 1.285 if pen in ('coque', 'trancas', 'chanel') else 1.27
    corta = lambda cn: cn.y < -.075 and cn.z < linha + .022 * math.cos(cn.x * 15) + .014 * math.sin(cn.x * 37 + 1)
    if pen != 'chanel':
        esfera(p, (0, .028, 1.145), (rx + .008, ry + .012, rz + .005), cor, {'head': 1.0}, seg=44, an=26, cores=brilho, deforma=sulcos, corta=lambda cn: corta(cn) or cn.z < 1.07)
    franja = [(-.14, 1.275, .036, .85), (-.09, 1.298, .04, .65), (-.03, 1.312, .042, .4), (.03, 1.318, .043, .2), (.09, 1.312, .042, 0), (.14, 1.292, .04, -.35)]
    if pen == 'chanel': franja = [(x, z - .035, rz_ * 1.15, -g * .2) for x, z, rz_, g in [(-.12, 1.25, .036, 0), (-.06, 1.27, .04, 0), (0, 1.275, .042, 0), (.06, 1.27, .04, 0), (.12, 1.25, .036, 0)]]
    if pen == 'trança_longa': franja = [(x, z - .025, r_, -g) for x, z, r_, g in franja]
    for k, (x, z, rz_, giro) in enumerate([] if S['chapeu'] else franja):
        esfera(p, (x, -.15 + abs(x) * .4, z), (.095, .04, rz_), cor, {'head': 1.0}, seg=14, an=8,
               deforma=lambda q, u, g=giro: Vector((q.x * math.cos(g) - q.z * math.sin(g), q.y, q.x * math.sin(g) + q.z * math.cos(g))),
               cores=lambda q, u: np.clip(c * (1.0 + .45 * max(0, u.z)) + quente * .05, 0, 1))
    def mecha(l, fim):
        for j, (dx, dy, enc) in enumerate(((0, 0, 0), (-.012, -.008, .02), (.012, .006, .05))):
            tubo(p, [((l * (rx - .014 + dx), -.075 + dy, 1.2), .014, .011), ((l * (rx - .006 + dx), -.065 + dy, 1.12), .013, .01), ((l * (rx - .008 + dx), -.055 + dy, 1.04), .01, .008),
                     ((l * (rx - .014 + dx), -.045 + dy, fim + enc), .006, .005), ((l * (rx - .02 + dx), -.04 + dy, fim + enc - .035), .0015, .0015)],
                 cor, {'head': .85, 'chest': .15}, lados=6, fecha=False, cores=lambda q, k, j=j: np.clip(c * (1.15 - .2 * k - .06 * j) + quente * .04, 0, 1))
    def fios(n, th_fim=1.5, seed=1):
        rng = np.random.default_rng(seed)
        for i in range(n):
            phi = rng.uniform(0, math.tau); th0 = rng.uniform(.05, .45); luz = rng.uniform(.9, 1.2); pts = []
            for k in range(9):
                th = th0 + (th_fim - th0 + rng.uniform(-.1, .1)) * k / 8
                q = (math.sin(th) * math.cos(phi) * (rx + .014), .028 + math.sin(th) * math.sin(phi) * (ry + .016), 1.145 + math.cos(th) * (rz + .012))
                if q[1] < -.075 and q[2] < linha + .012: break
                if q[2] < 1.07: break
                if S['chapeu'] and q[2] > 1.25: continue      # sob o chapéu só aparecem os fios de baixo
                pts.append((q, max(.0016, .0085 - k * .0009)))
            if len(pts) >= 3: tubo(p, pts, cor, {'head': 1.0}, lados=5, fecha=False, cores=lambda q, k, luz=luz: np.clip(c * (luz + .3 * max(0, (q.z - 1.2) * 4) * .3) + quente * .04, 0, 1))
    def pontas(z, rx_, ry_, cy, n, comp, seed=2):
        rng = np.random.default_rng(seed)
        for i in range(n):
            t = rng.uniform(0, math.tau)
            if abs(((t - 1.5 * math.pi + math.pi) % math.tau) - math.pi) < .75: continue      # nada na frente do rosto
            x0 = math.cos(t) * rx_; y0 = cy + math.sin(t) * ry_; L = comp * rng.uniform(.6, 1.2); cur = rng.uniform(-.02, .02)
            tubo(p, [((x0, y0, z + .02), .014), ((x0 * 1.02 + cur, y0 * 1.02, z - L * .4), .011), ((x0 * 1.03 + cur * 2, y0 * 1.03, z - L * .8), .006), ((x0 * 1.03 + cur * 3, y0 * 1.03, z - L), .0012)],
                 cor, {'head': .8, 'chest': .2}, lados=5, fecha=False, cores=lambda q, k: np.clip(c * (1.1 - .15 * k) + quente * .04, 0, 1))
    lac = lambda x, y, z, cc: esfera(p, (x, y, z), (.04, .018, .028), cc, {'head': .5, 'chest': .5}, seg=8, an=6)
    if pen == 'coque':
        for l in (-1, 1): mecha(l, .97)
        fios(40, 1.45, 3)
        esfera(p, (0, .1, 1.07), (.15, .09, .19), cor, {'head': .85, 'chest': .15}, seg=26, an=16, cores=lambda q, u: c * (.85 + .2 * u.z))
        esfera(p, (0, .09, 1.37), (.1, .095, .088), cor, {'head': 1.0}, seg=22, an=14, cores=lambda q, u: np.clip(c * (.9 + .5 * max(0, u.z)) + quente * .05 * max(0, u.z), 0, 1), deforma=sulcos)
        esfera(p, (0, .09, 1.45), (.03, .03, .022), cor, {'head': 1.0}, seg=10, an=6)
        anel_loft(p, [(1.318, .082, .078, 0, .09), (1.3, .088, .084, 0, .09)], '#c4503a', {'head': 1.0}, lados=22)
    elif pen == 'trancas':
        esfera(p, (0, .1, 1.06), (.14, .08, .17), cor, {'head': .85, 'chest': .15}, seg=24, an=14, cores=lambda q, u: c * (.85 + .2 * u.z))
        for l in (-1, 1):
            mecha(l, 1.0)
            if l == 1: fios(40, 1.45, 4)
            pts = []
            for k in range(11):      # trança comprida: sobe atrás da orelha e desce pelas costas do ombro
                z = 1.04 - k * .047; x = l * (.195 - k * .002 + .01 * math.sin(k * 1.3)); y = .0 + k * .006
                pts.append((x, y, z))
            for k, (x, y, z) in enumerate(pts):
                r = .043 - k * .0018
                esfera(p, (x, y, z), (r, r, r * 1.2), cor, {'head': max(0, 1 - k * .18), 'chest': min(1, k * .14 + .1), 'spine': max(0, (k - 5) * .1)}, seg=10, an=7,
                       cores=lambda q, u, k=k: np.clip(c * (1.0 + .12 * math.sin(k * 2.2) + .25 * max(0, u.z)), 0, 1))
            lac(l * .19, -.03, 1.11, '#f5f0e6'); lac(l * .185, .02, 1.065, '#f5f0e6')
            esfera(p, (pts[-1][0], pts[-1][1], pts[-1][2] - .045), (.03, .026, .03), '#f5f0e6', {'chest': .6, 'spine': .4}, seg=8, an=6)
    elif pen == 'chanel':
        aneis = [(1.345, .06, .06, 0, .03), (1.32, .13, .13, 0, .03), (1.27, .19, .19, 0, .03), (1.19, .226, .222, 0, .035), (1.1, .235, .228, 0, .035), (1.02, .222, .216, 0, .03), (.96, .196, .19, 0, .03), (.935, .17, .165, 0, .03)]
        anel_loft(p, aneis, cor, {'head': .9, 'chest': .1}, lados=40, dupla=False, fecha_cima=True,
                  cores=lambda q, k, t: np.clip(c * (1.1 - .05 * k + .08 * math.sin(t * 6)) + quente * .03, 0, 1), corta=lambda cn: cn.y < -.04 and abs(cn.x) < .15 and cn.z < 1.255)
    elif pen == 'trança_longa':
        esfera(p, (0, .1, 1.06), (.14, .08, .17), cor, {'head': .85, 'chest': .15}, seg=24, an=14, cores=lambda q, u: c * (.85 + .2 * u.z))
        pts = [(0, .12 + k * .012, 1.03 - k * .052) for k in range(13)]
        for k, (x, y, z) in enumerate(pts):
            r = .05 - k * .0016
            esfera(p, (x, y, z), (r * 1.1, r, r * 1.25), cor, {'head': max(0, 1 - k * .2), 'chest': min(1, .15 + k * .12), 'spine': max(0, (k - 6) * .12)}, seg=10, an=7,
                   cores=lambda q, u, k=k: np.clip(c * (1.0 + .18 * math.sin(k * 2.6) + .25 * max(0, u.z)), 0, 1))
        esfera(p, (0, pts[-1][1] + .0, pts[-1][2] - .05), (.03, .03, .03), '#c4503a', {'chest': .5, 'spine': .5}, seg=8, an=6)
        for l in (-1, 1): mecha(l, 1.02)
        fios(30, 1.4, 5)
    elif pen == 'ondas':
        aneis = [(1.26, .2, .205, 0, .03), (1.17, .225, .225, 0, .04), (1.08, .238, .232, 0, .045), (1.0, .235, .23, 0, .05), (.93, .215, .21, 0, .055), (.88, .19, .185, 0, .055)]
        anel_loft(p, aneis, cor, {'head': .8, 'chest': .2}, lados=44, ondula=(.022, 7),
                  cores=lambda q, k, t: np.clip(c * (1.1 - .04 * k + .12 * math.sin(t * 9 + k)) + quente * .04, 0, 1), corta=lambda cn: cn.y < -.04 and abs(cn.x) < .15 and cn.z < 1.255)
        for l in (-1, 1): mecha(l, .98)
        pontas(.88, .19, .185, .055, 26, .09, 6)
    elif pen == 'rabo_alto':
        for l in (-1, 1): mecha(l, 1.0)
        fios(34, 1.4, 7)
        esfera(p, (0, .1, 1.07), (.13, .07, .16), cor, {'head': .9, 'chest': .1}, seg=20, an=12, cores=lambda q, u: c * (.85 + .2 * u.z))
        pts = [(0, .2 + .03 * k, 1.21 - .055 * k) for k in range(9)]
        for k, (x, y, z) in enumerate(pts):
            r = max(.02, .05 - k * .0035)
            esfera(p, (x, y, z), (r, r * 1.1, r * 1.3), cor, {'head': max(0, 1 - k * .15), 'chest': min(1, k * .12)}, seg=10, an=7,
                   cores=lambda q, u, k=k: np.clip(c * (1.05 + .1 * math.sin(k * 2.0) + .3 * max(0, u.z)) + quente * .05, 0, 1))
        anel_loft(p, [(1.2, .05, .05, 0, .2), (1.18, .056, .056, 0, .205)], S['costura'], {'head': 1.0}, lados=16)

def chapeu(p):
    ch = S['chapeu']; cc = S.get('chapeu_cor', '#b79a62'); base = hexa(cc)
    if ch == 'safari':
        anel_loft(p, [(1.36, .13, .13, 0, 0), (1.33, .15, .15, 0, 0), (1.27, .165, .165, 0, 0)], cc, {'head': 1.0}, lados=32, fecha_cima=True)
        anel_loft(p, [(1.285, .165, .165, 0, 0), (1.272, .29, .29, 0, 0), (1.262, .3, .3, 0, 0)], claro(cc, 1.05), {'head': 1.0}, lados=40, dupla=True)
        anel_loft(p, [(1.31, .156, .156, 0, 0), (1.285, .166, .166, 0, 0)], '#4a2c1c', {'head': 1.0}, lados=32)
    elif ch == 'gaucho':     # feltro escuro, copa baixa amassada no topo, aba curta virada para cima
        feltro = lambda q, k, t: np.clip(base * (.92 + .1 * math.sin(t * 5 + k) + .06 * k / 4), 0, 1)
        anel_loft(p, [(1.352, .1, .108, 0, 0), (1.346, .135, .142, 0, 0), (1.31, .165, .17, 0, 0), (1.278, .176, .181, 0, 0)], cc, {'head': 1.0}, lados=32, fecha_cima=True, cores=feltro)
        anel_loft(p, [(1.285, .176, .181, 0, 0), (1.268, .21, .216, 0, 0), (1.271, .232, .238, 0, 0), (1.284, .246, .252, 0, 0)], claro(cc, 1.05), {'head': 1.0}, lados=40, dupla=True, cores=feltro)
        anel_loft(p, [(1.32, .164, .169, 0, 0), (1.292, .178, .183, 0, 0)], '#a37a4a', {'head': 1.0}, lados=32,
                  cores=lambda q, k, t: np.clip(hexa('#a37a4a') * (.85 + .25 * (math.sin(t * 24) > 0)), 0, 1))                  # fita trançada de couro
        for l in (-1, 1): tubo(p, [((l * .17, -.03, 1.26), .006), ((l * .18, -.03, 1.1), .006), ((l * .06, -.18, .96), .006)], '#5a3b28', {'head': 1.0}, lados=5, fecha=False)   # barbicacho
    elif ch == 'quepe':
        anel_loft(p, [(1.36, .17, .175, 0, .0), (1.33, .19, .195, 0, 0), (1.28, .19, .195, 0, 0)], cc, {'head': 1.0}, lados=32, fecha_cima=True)
        anel_loft(p, [(1.285, .195, .2, 0, 0), (1.262, .2, .205, 0, 0)], '#161b27', {'head': 1.0}, lados=32)
        vs = []; fs = []; n = 14
        for i in range(n + 1):
            a = -math.pi * (.2 + .6 * i / n)
            for r, dz in ((.19, 1.268), (.275, 1.245)): vs.append((math.cos(a) * r, math.sin(a) * r * 1.0 - .0, dz))
        for i in range(n): q = [i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]; fs += [q, q[::-1]]
        p.soma(vs, fs, '#10141c', {'head': 1.0})
        esfera(p, (0, -.19, 1.31), (.024, .006, .024), S['costura'], {'head': 1.0}, seg=8, an=6)

def oculos(p):
    cor, ex, ey = S['oculos']
    for l in (-1, 1):
        n = 28; centro = Vector((l * .078, -.178, 1.14)); pts = []
        for i in range(n + 1):
            t = i / n * math.tau; x = centro.x + math.cos(t) * .054 * ex; z = centro.z + math.sin(t) * .054 * ey
            y = -.19 * math.sqrt(max(0, 1 - (x / .205) ** 2 - ((z - 1.13) / .215) ** 2)) - .005
            pts.append(((x, y, z), .0055))
        tubo(p, pts, cor, {'head': 1.0}, lados=6, fecha=False)
        tubo(p, [((l * .131 * ex, -.172, 1.15), .0045), ((l * .178, -.1, 1.15), .0045), ((l * .19, .0, 1.13), .0045)], cor, {'head': 1.0}, lados=6, fecha=False)
    tubo(p, [((-.024, -.19, 1.15), .0045), ((0, -.196, 1.155), .0045), ((.024, -.19, 1.15), .0045)], cor, {'head': 1.0}, lados=6, fecha=False)

def montar(nome):
    global S
    S = SPECS[nome]
    bpy.ops.wm.open_mainfile(filepath=ARQ)
    arm = bpy.data.objects['Esqueleto']; arm.animation_data_clear(); arm.data.pose_position = 'REST'
    bpy.data.objects.remove(bpy.data.objects['Juca'], do_unlink=True)
    p = Pecas()
    cabeca(p); tronco(p); bracos(p)
    tipo = S['baixo']['tipo']
    if tipo == 'calca': calca(p)
    else: saia(p)
    pernas(p)
    for e in S['extras']:
        {'avental': avental, 'jaleco': jaleco, 'lenco': lenco, 'cinto': cinto, 'bolsa': bolsa}[e](p)
    cabelo(p)
    if S['chapeu']: chapeu(p)
    if S['oculos']: oculos(p)
    p.v = [(v[0], v[1], v[2] - .04 * suave(.86, .97, v[2])) for v in p.v]      # pescoço mais curto: a cabeça assenta nos ombros
    me = bpy.data.meshes.new(nome); me.from_pydata(p.v, [], p.f); me.update()
    for f, m in zip(me.polygons, p.m): f.use_smooth = True; f.material_index = m
    uvl = me.uv_layers.new(name='UVMap'); cl = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    for l in me.loops:
        uvl.data[l.index].uv = p.uv[l.vertex_index]; cl.data[l.index].color = (*p.c[l.vertex_index], 1)
    os.makedirs('/tmp/moca', exist_ok=True)
    arq = rosto_textura(f'/tmp/moca/{nome}_rosto.jpg')
    def mat_tex(nm, arq_):
        m0 = bpy.data.materials.new(nm); m0.use_nodes = True
        tx = m0.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arq_); tx.extension = 'EXTEND'
        bs = m0.node_tree.nodes['Principled BSDF']; m0.node_tree.links.new(tx.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .85
        return m0
    m0 = mat_tex('pele_' + nome, arq)
    m1 = bpy.data.materials.new('peca'); m1.use_nodes = True
    vc = m1.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'Col'
    ga = m1.node_tree.nodes.new('ShaderNodeGamma'); ga.inputs[1].default_value = 2.2
    b1 = m1.node_tree.nodes['Principled BSDF']; b1.inputs['Roughness'].default_value = .85
    tx1 = m1.node_tree.nodes.new('ShaderNodeTexImage'); tx1.image = bpy.data.images.load(tecido_textura('/tmp/moca/tecido_moca.png')); tx1.extension = 'REPEAT'
    uvn = m1.node_tree.nodes.new('ShaderNodeMapping'); uvn.inputs['Scale'].default_value = (22, 22, 22)
    m1.node_tree.links.new(m1.node_tree.nodes.new('ShaderNodeUVMap').outputs[0], uvn.inputs[0]); m1.node_tree.links.new(uvn.outputs[0], tx1.inputs[0])
    mx1 = m1.node_tree.nodes.new('ShaderNodeMix'); mx1.data_type = 'RGBA'; mx1.blend_type = 'MULTIPLY'; mx1.inputs[0].default_value = 1
    m1.node_tree.links.new(vc.outputs[0], ga.inputs[0]); m1.node_tree.links.new(ga.outputs[0], mx1.inputs[6]); m1.node_tree.links.new(tx1.outputs[0], mx1.inputs[7]); m1.node_tree.links.new(mx1.outputs[2], b1.inputs['Base Color'])
    me.materials.append(m0); me.materials.append(m1)
    if 'avental' in S['extras']:
        me.materials.append(mat_tex('avental_' + nome, avental_textura(f'/tmp/moca/{nome}_avental.jpg')))
    ob = bpy.data.objects.new('Pessoa', me); bpy.context.collection.objects.link(ob)
    for b in arm.data.bones: ob.vertex_groups.new(name=b.name)
    for i, w in enumerate(p.w):
        tot = sum(w.values())
        for o_, k in w.items(): ob.vertex_groups[o_].add([i], k / tot, 'REPLACE')
    md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = arm; ob.parent = arm
    me.validate()
    return ob, arm

def exportar(nome):
    ob, arm = montar(nome)
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=f'{SAIDA}/moca_{nome}.glb', export_format='GLB', use_selection=True, export_animations=False,
                              export_vertex_color='ACTIVE', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True)
    print('MOCA', nome, len(ob.data.vertices), os.path.getsize(f'{SAIDA}/moca_{nome}.glb') // 1024, 'KB', flush=True)
    if PREVIA: previa(nome, ob, arm)

def previa(nome, ob, arm):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.75, .85, .95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sc.collection.objects.link(s); s.data.energy = 3.5; s.rotation_euler = (.9, -.2, -.5)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'
    sc.view_settings.view_transform = 'Standard'
    arm.data.pose_position = 'POSE'
    for nm, ang in (('upperarm.l', -80), ('upperarm.r', 80)):
        pb = arm.pose.bones[nm]; pb.rotation_mode = 'XYZ'; pb.rotation_euler = (0, math.radians(ang), 0)
    os.makedirs(PREVIA, exist_ok=True)
    for nm, ortho, loc, ry in (('corpo', 1.9, (0, -8, .74), 1100), ('rosto', .7, (0, -8, 1.15), 900), ('lado', 1.9, (8, 0, .74), 1100)):
        c.data.ortho_scale = ortho; c.location = loc; c.rotation_euler = (math.radians(90), 0, 0 if nm != 'lado' else math.radians(90))
        sc.render.resolution_x = 900; sc.render.resolution_y = ry; sc.render.filepath = f'{PREVIA}/{nome}_{nm}.png'; bpy.ops.render.render(write_still=True)

def main():
    os.makedirs(SAIDA, exist_ok=True)
    exportar(SO[0] if SO else 'helena')      # uma moça por processo (a cena do Blender é recarregada)

main()
