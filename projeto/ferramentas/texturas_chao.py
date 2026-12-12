# Gera as texturas de detalhe do chão (repetem sem emenda), usadas pelo terreno.gdshader.
#   python3 ferramentas/texturas_chao.py   (de dentro de projeto/)
# grama_detalhe.png (cobre 1,5 m): R = brilho (0,5 a 1,5), G = tom (0 amarelado, 1 azulado),
#   B = altura (folhas em pé), A = 255.
# terra_detalhe.png (cobre 1,2 m): R = brilho, G = pedra (1 em cima de pedrinha), B = altura.
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import math, random

N = 512
random.seed(7)
rng = np.random.default_rng(7)

def em_volta(draw_fn):
    # desenha 9 vezes deslocado, para a textura emendar nas bordas
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            draw_fn(ox, oy)

def grama():
    brilho = Image.new('L', (N, N), 92)      # fundo: sombra entre as folhas (0,86)
    tom = Image.new('L', (N, N), 128)
    altura = Image.new('L', (N, N), 0)
    db, dt, da = ImageDraw.Draw(brilho), ImageDraw.Draw(tom), ImageDraw.Draw(altura)
    folhas = []
    # touceiras: folhas saem de pontos próximos, em leque
    for _ in range(1500):
        cx, cy = random.uniform(0, N), random.uniform(0, N)
        base_ang = random.uniform(0, math.tau)
        luz = random.uniform(0.9, 1.25)
        t = random.uniform(0.25, 0.85)
        for _ in range(random.randint(4, 9)):
            ang = base_ang + random.uniform(-1.1, 1.1)
            comp = random.uniform(9, 26)
            folhas.append((cx + random.uniform(-4, 4), cy + random.uniform(-4, 4), ang, comp,
                           luz * random.uniform(0.85, 1.12), min(1, max(0, t + random.uniform(-0.15, 0.15)))))
    random.shuffle(folhas)
    for (x, y, ang, comp, luz, t) in folhas:
        passos = 6
        for k in range(passos):
            a0, a1 = k / passos, (k + 1) / passos
            curva = 0.25 * a0 * a0
            x0 = x + math.cos(ang + curva) * comp * a0; y0 = y + math.sin(ang + curva) * comp * a0
            x1 = x + math.cos(ang + curva) * comp * a1; y1 = y + math.sin(ang + curva) * comp * a1
            larg = max(1, int(round(3.2 * (1 - a0 * 0.8))))
            b = int(np.clip(128 * luz * (0.78 + 0.35 * a1), 0, 255))
            h = int(np.clip(70 + 185 * a1, 0, 255))
            tv = int(255 * t)
            def f(ox, oy):
                db.line([(x0 + ox, y0 + oy), (x1 + ox, y1 + oy)], fill=b, width=larg)
                dt.line([(x0 + ox, y0 + oy), (x1 + ox, y1 + oy)], fill=tv, width=larg)
                da.line([(x0 + ox, y0 + oy), (x1 + ox, y1 + oy)], fill=h, width=larg)
            em_volta(f)
    altura = altura.filter(ImageFilter.GaussianBlur(0.8))
    brilho = brilho.filter(ImageFilter.GaussianBlur(0.5))
    img = Image.merge('RGBA', (brilho, tom, altura, Image.new('L', (N, N), 255)))
    img.save('assets/texturas/grama_detalhe.png')

def terra():
    # grão fino de base
    g = rng.normal(0, 1, (N, N))
    g = np.array(Image.fromarray(((g * 18) + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)), float)
    brilho = Image.fromarray(g.astype(np.uint8))
    pedra = Image.new('L', (N, N), 0)
    altura = Image.fromarray(((g - 128) * 0.6 + 60).clip(0, 255).astype(np.uint8))
    db, dp, da = ImageDraw.Draw(brilho), ImageDraw.Draw(pedra), ImageDraw.Draw(altura)
    # torrões e pedrinhas: elipses com luz de cima-esquerda (sombra embaixo)
    for _ in range(420):
        cx, cy = random.uniform(0, N), random.uniform(0, N)
        r = random.choice([random.uniform(2, 5)] * 4 + [random.uniform(5, 11)])
        e = random.uniform(0.6, 1.0)
        eh_pedra = random.random() < 0.55
        luz = random.uniform(0.95, 1.35) if eh_pedra else random.uniform(0.75, 1.0)
        def f(ox, oy):
            # sombra
            db.ellipse([cx + ox - r + 1.5, cy + oy - r * e + 2, cx + ox + r + 1.5, cy + oy + r * e + 2], fill=70)
            db.ellipse([cx + ox - r, cy + oy - r * e, cx + ox + r, cy + oy + r * e], fill=int(128 * luz))
            db.ellipse([cx + ox - r * 0.55 - r * 0.2, cy + oy - r * e * 0.55 - r * 0.25, cx + ox + r * 0.55 - r * 0.2, cy + oy + r * e * 0.55 - r * 0.25], fill=int(min(255, 128 * luz * 1.12)))
            if eh_pedra:
                dp.ellipse([cx + ox - r, cy + oy - r * e, cx + ox + r, cy + oy + r * e], fill=255)
            for k in range(4, 0, -1):
                q = k / 4
                da.ellipse([cx + ox - r * q, cy + oy - r * e * q, cx + ox + r * q, cy + oy + r * e * q], fill=int(60 + 190 * (1 - q * q) ** 0.5))
        em_volta(f)
    # rachaduras finas na terra seca
    for _ in range(26):
        x, y = random.uniform(0, N), random.uniform(0, N)
        ang = random.uniform(0, math.tau)
        for _ in range(random.randint(6, 14)):
            ang += random.uniform(-0.6, 0.6)
            nx, ny = x + math.cos(ang) * 7, y + math.sin(ang) * 7
            def f(ox, oy, x=x, y=y, nx=nx, ny=ny):
                db.line([(x + ox, y + oy), (nx + ox, ny + oy)], fill=78, width=1)
                da.line([(x + ox, y + oy), (nx + ox, ny + oy)], fill=20, width=1)
            em_volta(f)
            x, y = nx, ny
    altura = altura.filter(ImageFilter.GaussianBlur(0.9))
    img = Image.merge('RGBA', (brilho, pedra.filter(ImageFilter.GaussianBlur(0.6)), altura, Image.new('L', (N, N), 255)))
    img.save('assets/texturas/terra_detalhe.png')

grama()
terra()
print('ok')
