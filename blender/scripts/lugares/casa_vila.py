# Casa do sítio no kit da Vila: tábua deitada creme, varanda de madeira, telha colonial, chaminé de pedra.
# Uso: python3 -I casa_vila.py -- <pasta_saida> [casa casa_n2 casa_n3] [--previa arquivo.png]
#   casa    = nível 1 (já inteira, mas gasta: tinta desbotada, telhas faltando, varanda torta)
#   casa_n2 = reformada, com puxado a leste
#   casa_n3 = sobrado com sacada
# Medidas do modelo antigo: origem no x 26,5 e z 7 do mundo (frente = -Y, mundo z = 7 - y); porta no x 0, parede da frente
# no y -3,2 (mundo z 10,2); puxado no x 3,4 a 4,1 e y -1,9 a 1,0; fundos no y 1,0 (mundo z 6).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M
from vila import rodar
from fazenda_vila import buraco, mato

TEL = ('telha', 'telha2', 'telha3', 'telha', 'telha')
TEL_VELHA = ('#c07a55', '#b06e4c', '#a4623f', '#c88660', '#b06e4c')


def deitada(m, w, d, h, cy, cores, z0=0, passo=.3):
    """Parede de tábua deitada nos quatro lados."""
    m.caixa(cores[0], (w, d, h), (0, cy, z0 + h / 2), var=.03, sub=1.0)
    n = int(h / passo)
    for k in range(n):
        z = z0 + passo * (k + .5); c = cores[k % len(cores)]
        for yy in (cy - d / 2 - .02, cy + d / 2 + .02): m.caixa(c, (w + .04, .04, passo * .9), (0, yy, z), var=.06, bevel=0)
        for xx in (-w / 2 - .02, w / 2 + .02): m.caixa(c, (.04, d + .04, passo * .9), (xx, cy, z), var=.06, bevel=0)


def janela_casa(m, x, y, z, cor, br, velha, side=0):
    m.janela(x, z, .85, 1.1, y, cor, br, folhas=True, floreira=not velha, vidros=2)


def casa(nivel):
    velho = nivel == 1
    m = M('casa_n%d' % nivel if nivel > 1 else 'casa', 41); rd = random.Random(8)
    cor = ['#d8cdb2', '#cfc4a8', '#d2c7ac'] if velho else ['#efe3c4', '#e9dcba', '#f1e7cb']
    ver = '#6f8a74' if velho else 'verde_e'; br = '#cfc6b0' if velho else 'branco'
    w, d, h, cy = 7.0, 4.2, 2.7, -1.1
    y0 = cy - d / 2          # -3.2
    m.caixa('pedra_e', (w + .15, d + .15, .4), (0, cy, .2), mat='pedra', sub=.6)
    deitada(m, w, d, h - .4, cy, cor, .4)
    for sx in (-1, 1):
        for sy in (-1, 1): m.caixa(br, (.18, .18, h - .4), (sx * (w / 2 + .02), cy + sy * (d / 2 + .02), .4 + (h - .4) / 2))
    zt = h
    sobrado = nivel == 3
    if sobrado:
        w2, d2, y2 = 6.2, 3.4, -.3
        deitada(m, w2, d2, 2.4, y2, cor, zt)
        m.caixa(br, (w + .3, d + .3, .12), (0, cy, zt), var=.02)
        zt2 = zt + 2.4
        for yy in (y2 - d2 / 2 - .03, y2 + d2 / 2 + .03): m.prisma(cor[0], [(-w2 / 2, 0), (w2 / 2, 0), (0, 0)], .01, (0, yy, zt2), 'madeira') if False else None
        m.telhado2(-w2 / 2, w2 / 2, y2 - d2 / 2, y2 + d2 / 2, zt2 - .05, zt2 + 1.55, 'x', .4, cor[0], cores=TEL, testeira='branco', renda='branco')
        m.mansarda(0, y2 - 1.15, zt2 + .52, 1.6 / 1.7, .95, .75, cor[0], ver, br)
        for x in (-1.8, 1.8): janela_casa(m, x, y2 - d2 / 2 - .02, zt + 1.4, ver, br, velho)
        # sacada sobre a varanda
        m.caixa('madeira_c', (3.0, 1.2, .1), (0, y2 - d2 / 2 - .6, zt + .05))
        for k in range(7): m.caixa(br, (.06, .06, .85), (-1.4 + k * .467, y2 - d2 / 2 - 1.15, zt + .52))
        m.caixa(br, (3.0, .08, .08), (0, y2 - d2 / 2 - 1.15, zt + .95))
        m.porta(0, zt, .95, 1.9, y2 - d2 / 2, ver, br, degrau=False)
        topo, cume = zt, zt + 2.6
        m.telhado2(-w / 2, w / 2, y0, cy + d / 2, h - .05, h + 1.0, 'x', .4, None, cores=TEL) if False else None
        # telhado baixo em volta do sobrado (só de um lado e do outro, saindo da laje)
        m.agua((-w / 2 - .4, y0 - .4, h - .1), (w / 2 + .4, y0 - .4, h - .1), (-w / 2 - .4, y2 - d2 / 2, h + .35), (w / 2 + .4, y2 - d2 / 2, h + .35), cores=TEL)
        m.agua((w / 2 + .4, cy + d / 2 + .4, h - .1), (-w / 2 - .4, cy + d / 2 + .4, h - .1), (w / 2 + .4, y2 + d2 / 2, h + .35), (-w / 2 - .4, y2 + d2 / 2, h + .35), cores=TEL)
        pico = zt2 + 1.55
    else:
        for yy in (y0 - .03, cy + d / 2 + .03): m.prisma(cor[0], [(-w / 2 - .02, 0), (w / 2 + .02, 0), (0, 0)], .01, (0, yy, h), 'madeira') if False else None
        # oitões triangulares nas pontas (para os lados leste e oeste)
        for sx in (-1, 1): m.prisma(cor[0], [(y0, 0), (cy + d / 2, 0), (cy, 1.55)], .06, (sx * (w / 2 + .03), 0, h - .05), 'madeira', var=.04, rz=90) if False else None
        m.telhado2(-w / 2, w / 2, y0, cy + d / 2, h - .05, h + 1.6, 'x', .45, cor[0], cores=TEL_VELHA if velho else TEL, galbo=0 if velho else None, testeira='madeira_e' if velho else 'branco', renda=None if velho else 'branco')
        if not velho: m.mansarda(1.1, cy - .95, h + .82, 1.65 / 2.1, .95, .75, cor[0], ver, br)
        pico = h + 1.6
    # varanda: piso, postes, telhadinho de uma água, degraus, porta e janelas
    m.caixa('madeira_c' if not velho else '#8a7a62', (4.6, 1.3, .22), (0, y0 - .6, .11), var=.05, sub=.5)
    for k in range(3): m.caixa('pedra_c', (1.4, .3, .12 + .1 * (2 - k)), (0, y0 - 1.4 - k * .3, (.12 + .1 * (2 - k)) / 2), mat='pedra') if False else None
    for k, x in enumerate((-2.1, -.7, .7, 2.1)):
        inc = (6 if (velho and k == 3) else 0)
        m.caixa('madeira_e', (.15, .15, 2.4), (x, y0 - 1.15, 1.4), (inc, 0, 0))
    m.caixa('madeira_e', (4.8, .16, .16), (0, y0 - 1.15, 2.62))
    za = 2.75
    if not sobrado:
        m.agua((-2.5, y0 - 1.35, 2.6), (2.5, y0 - 1.35, 2.6), (-2.5, y0 + .05, h + .4), (2.5, y0 + .05, h + .4), cores=TEL_VELHA if velho else TEL) if False else None
        m.agua((2.7, y0 - 1.45, 2.55), (-2.7, y0 - 1.45, 2.55), (2.7, y0 + .05, h + .45), (-2.7, y0 + .05, h + .45), cores=TEL_VELHA if velho else TEL) if False else None
    ya, yb = y0 - 1.45, y0 + .05
    m.agua((-2.7, ya, 2.55), (2.7, ya, 2.55), (-2.7, yb, h + .55), (2.7, yb, h + .55), cores=TEL_VELHA if velho else TEL) if False else None
    m.agua((2.7, ya, 2.55), (-2.7, ya, 2.55), (2.7, yb, h + .55), (-2.7, yb, h + .55), cores=TEL_VELHA if velho else TEL) if False else None
    m.agua((-2.7, ya, 2.55), (2.7, ya, 2.55), (-2.7, yb, h + .55), (2.7, yb, h + .55), cores=TEL_VELHA if velho else TEL)
    m.caixa('madeira_c', (1.3, .5, .12), (0, y0 - 1.5, .06), mat='madeira', var=.04)   # degrau
    m.porta(0, .22, 1.0, 2.1, y0, ver, br, degrau=False)
    for x in (-2.2, 2.2): janela_casa(m, x, y0 - .01, 1.35, ver, br, velho)
    for sx in (-1, 1):
        with m.em((sx * w / 2, 0, 0), 90 * sx):
            for yy in (cy - 1.0, cy + 1.0): m.janela(yy * sx, 1.35, .8, 1.0, 0, ver, br, folhas=True, vidros=2)
    # janelas dos fundos
    with m.em((0, cy + d / 2, 0), 180):
        for x in (-1.8, 1.8): m.janela(x, 1.35, .8, 1.0, 0, ver, br, folhas=True)
    # chaminé de pedra no oeste, fumaça fica por conta do jogo
    m.caixa('pedra_e', (.8, .8, pico + .5), (-3.0, cy, (pico + .5) / 2 + 1.0), mat='pedra', sub=.5) if False else None
    if velho:   # sem o chapéu, que o tempo levou
        m.caixa('pedra_e', (.8, .8, 3.4), (-2.6, cy + .5, h + 1.0), mat='pedra', sub=.5); m.caixa('pedra_c', (1.0, 1.0, .14), (-2.6, cy + .5, h + 2.75), mat='pedra')
    else: m.chamine(-2.6, cy + .5, h - .7, h + 2.35, .8, 'pedra_e', TEL)
    # caixote das ferramentas do pai na varanda e vasos
    m.caixote(-1.7, y0 - .8, .22, .8, .5)
    for x in (1.7, 2.1): m.vaso(x, y0 - .9, .22, .2, None if velho else '#d9453a')
    if nivel >= 2:
        # puxado de uma água a leste (cozinha nova)
        px0, px1, py0, py1 = 3.4, 4.1, -1.9, 1.0
        m.caixa('pedra_e', (px1 - px0 + .1, py1 - py0 + .1, .35), ((px0 + px1) / 2, (py0 + py1) / 2, .17), mat='pedra')
        deitada(m, px1 - px0, py1 - py0, 2.0, 0, cor, .35) if False else None
        with m.em(((px0 + px1) / 2, (py0 + py1) / 2, 0)):
            deitada(m, px1 - px0, py1 - py0, 1.9, 0, cor, .35)
        m.agua((px1 + .5, py1 + .3, 2.15), (px1 + .5, py0 - .3, 2.15), (px0 - .1, py1 + .3, h - .15), (px0 - .1, py0 - .3, h - .15), cores=TEL)
        m.janela(px1 + .03, 1.2, .6, .8, 0, ver, br) if False else None
    if velho:
        # o rombo fica NO plano do telhado (inclinação e altura da água, mais as telhas): antes ficava enterrado e as telhas furavam a mancha
        inc = 1.6 / (d / 2); ang = math.degrees(math.atan(inc)); zs = lambda y: h + 1.6 - inc * abs(y - cy) + .27
        buraco(m, -1.0, cy + .8, zs(cy + .8), 1.0, .8, (-ang, 0, 0)); buraco(m, 2.0, cy - .9, zs(cy - .9), .8, .8, (ang, 0, 0))
        mato(m, rd, -3.4, y0 - .3, 8, .5); mato(m, rd, 3.3, cy + d / 2, 8, .4)
        m.caixa(ver, (.4, .05, 1.0), (-2.2 - .75, y0 - .3, 1.3), (0, 0, 0)) if False else None
    return m


if __name__ == '__main__':
    rodar(dict(casa=lambda: casa(1), casa_n2=lambda: casa(2), casa_n3=lambda: casa(3)), cols=3, passo=13)
