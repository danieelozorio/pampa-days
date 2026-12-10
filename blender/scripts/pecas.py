# Peças de arquitetura reaproveitadas pela casa e pelo galpão.
import math, random
from lib import caixa, cilindro, esfera, prisma, malha, PAL

def telhado_duas_aguas(x0, x1, y_beiral, z_beiral, z_cume, cores, fileiras=7, telha=0.55,
                       esp=0.09, rnd=None, so_frente=False, y_cume=0.0):
    """Telhado de duas águas com o cume ao longo de X, feito de fileiras de
    telhas sobrepostas (cada telha com seu tom)."""
    rnd = rnd or random.Random(3)
    lados = [-1] if so_frente else [-1, 1]
    for s in lados:
        yb = y_cume + s * abs(y_beiral - y_cume)
        dy, dz = y_cume - yb, z_cume - z_beiral
        comp = math.hypot(dy, dz)
        ang = math.degrees(math.atan2(dz, abs(dy)))
        passo = comp / fileiras
        for r in range(fileiras):
            t = (r + 0.5) / fileiras
            yc = yb + dy * t
            zc = z_beiral + dz * t + esp * 0.6
            x = x0
            while x < x1 - 1e-3:
                w = min(telha * rnd.uniform(0.85, 1.15), x1 - x)
                cor = rnd.choice(cores)
                caixa(cor, (w * 0.98, passo * 1.25, esp), (x + w / 2, yc, zc),
                      rot=(-s * (ang + 3), 0, 0), bevel=0.012, var=0.07)
                x += w

def janela(cx, y, cz, w=0.8, h=1.0, frente=-1, eixo='x', venezianas=True, floreira=True,
           cor_moldura='branco', cor_veneziana='madeira_casa', rnd=None):
    """Janela com moldura branca, vidro, cruz e venezianas. frente=-1 olha para -Y."""
    rnd = rnd or random.Random(5)
    P = PAL
    def b(cor, tam, d, z, dx=0.0, var=0.05, mat='pintado', bevel=0.015):
        # d = deslocamento para fora da parede; dx = ao longo da parede
        if eixo == 'x':
            return caixa(cor, tam, (cx + dx, y + frente * d, z), bevel=bevel, var=var, mat=mat)
        return caixa(cor, (tam[1], tam[0], tam[2]), (y + frente * d, cx + dx, z), bevel=bevel, var=var, mat=mat)
    vid = P['vidro']
    b(vid, (w, 0.04, h), 0.0, cz, mat='janela', var=0.02)
    m = P[cor_moldura]
    e = 0.09
    b(m, (w + 2 * e, 0.1, e), 0.04, cz + h / 2 + e / 2)
    b(m, (w + 2 * e + 0.12, 0.14, e * 1.2), 0.05, cz - h / 2 - e / 2)
    b(m, (e, 0.1, h), 0.04, cz, dx=-w / 2 - e / 2)
    b(m, (e, 0.1, h), 0.04, cz, dx=w / 2 + e / 2)
    b(m, (0.05, 0.06, h), 0.03, cz)
    b(m, (w, 0.06, 0.05), 0.03, cz + h * 0.1)
    if venezianas:
        cv = P[cor_veneziana]
        for sgn in (-1, 1):
            b(cv, (w * 0.5, 0.06, h + 0.05), 0.05, cz, dx=sgn * (w / 2 + e + w * 0.27), var=0.04)
            for k in range(4):
                b(P['madeira_casa_sombra'], (w * 0.42, 0.03, 0.035), 0.08,
                  cz - h * 0.36 + k * h * 0.24, dx=sgn * (w / 2 + e + w * 0.27), var=0.03, bevel=0)
    if floreira:
        b(P['madeira'], (w + 0.2, 0.26, 0.2), 0.16, cz - h / 2 - 0.2)
        cores = [P['flor_vermelha'], P['flor_amarela'], P['flor_rosa'], P['branco_luz']]
        n = 4
        for k in range(n):
            dx = -w / 2 + (k + 0.5) * w / n
            pos = (cx + dx, y + frente * 0.17, cz - h / 2 - 0.06) if eixo == 'x' else \
                  (y + frente * 0.17, cx + dx, cz - h / 2 - 0.06)
            esfera(P['copa'], 0.13, pos, esc=(1.2, 1, 0.8), seg=8, anel=6, var=0.12)
            pos2 = (pos[0], pos[1], pos[2] + 0.1) if eixo == 'x' else (pos[0], pos[1], pos[2] + 0.1)
            esfera(rnd.choice(cores), 0.07, pos2, seg=6, anel=4, var=0.08)

def tabuado(x0, x1, z0, z1, y, frente=-1, eixo='x', cor='creme', tab=0.26, var=0.05, rnd=None, sombra=None):
    """Revestimento de tábuas horizontais sobrepostas numa parede."""
    rnd = rnd or random.Random(9)
    z = z0
    i = 0
    while z < z1 - 1e-3:
        h = min(tab, z1 - z)
        c = PAL[cor] if (sombra is None or i % 5) else PAL[sombra]
        if eixo == 'x':
            caixa(c, (x1 - x0, 0.05, h * 1.08), ((x0 + x1) / 2, y + frente * 0.03, z + h / 2),
                  rot=(frente * -6, 0, 0), bevel=0.01, var=var)
        else:
            caixa(c, (0.05, x1 - x0, h * 1.08), (y + frente * 0.03, (x0 + x1) / 2, z + h / 2),
                  rot=(0, frente * 6, 0), bevel=0.01, var=var)
        z += h
        i += 1

def tabuas_verticais(x0, x1, z0, z1, y, frente=-1, eixo='x', cor='galpao', tab=0.32, var=0.07, perfil=None):
    """Tábuas verticais (galpão). perfil(x) devolve a altura do topo em cada x."""
    x = x0
    while x < x1 - 1e-3:
        w = min(tab, x1 - x)
        xm = x + w / 2
        top = perfil(xm) if perfil else z1
        h = top - z0
        if h > 0.02:
            if eixo == 'x':
                caixa(PAL[cor], (w * 0.94, 0.07, h), (xm, y + frente * 0.035, z0 + h / 2), bevel=0.012, var=var)
            else:
                caixa(PAL[cor], (0.07, w * 0.94, h), (y + frente * 0.035, xm, z0 + h / 2), bevel=0.012, var=var)
        x += w

def pedras_muro(x0, x1, z0, z1, y, frente=-1, eixo='x', rnd=None, tam=0.32, prof=0.12):
    """Blocos de pedra arredondados de tamanhos diferentes."""
    rnd = rnd or random.Random(11)
    cores = [PAL['pedra_luz'], PAL['pedra'], PAL['pedra'], PAL['pedra_sombra']]
    z = z0
    lin = 0
    while z < z1 - 1e-3:
        h = min(tam * rnd.uniform(0.7, 1.0), z1 - z)
        x = x0 - (tam * 0.5 if lin % 2 else 0)
        while x < x1 - 1e-3:
            w = tam * rnd.uniform(0.9, 1.6)
            xa, xb = max(x, x0), min(x + w, x1)
            if xb - xa > 0.04:
                p = prof * rnd.uniform(0.8, 1.2)
                c = rnd.choice(cores)
                if eixo == 'x':
                    caixa(c, (xb - xa - 0.03, p, h - 0.03), ((xa + xb) / 2, y + frente * p / 2, z + h / 2),
                          bevel=0.035, seg=2, var=0.05)
                else:
                    caixa(c, (p, xb - xa - 0.03, h - 0.03), (y + frente * p / 2, (xa + xb) / 2, z + h / 2),
                          bevel=0.035, seg=2, var=0.05)
            x += w
        z += h
        lin += 1
