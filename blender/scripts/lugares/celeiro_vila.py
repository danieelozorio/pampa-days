# Celeiro da fazenda no mesmo estilo dos prédios da Vila (kit_lugares): madeira com tábua e mata-junta,
# arremate branco, telhado de telha colonial como o das casas, pedra na base.
# Uso: python3 -I celeiro_vila.py -- <pasta_saida> [celeiro celeiro_ok celeiro_n2] [--previa arquivo.png]
#   celeiro    = largado (tinta velha, telhas faltando, portão caído)
#   celeiro_ok = consertado (nível 1)
#   celeiro_n2 = ampliado: dois celeiros ligados por uma passagem coberta
# Medidas iguais às dos modelos antigos (origem no x do portão e no y 0 do nó Celeiro; frente = -Y):
#   nível 1: frente no y -3,04 (mundo z 9,64), fundos no y 2,8; estrado dos latões a oeste até o x -4,2.
#   nível 2: x de -4,9 a 6,2, frente no y -2,9, fundos no y 1,5; portão do celeiro da esquerda no x -2,2.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M, rgb
from vila import rodar

TEL_OK = ('telha', 'telha2', 'telha3', 'telha', 'telha')
TEL_VELHO = ('#8a5a40', '#7a4c36', '#6a4330', '#8a5a40', '#7d5039')


def perfil(hw, he, zk, zp):
    """Meia-água de celeiro (gambrel): x do quebra-água e alturas."""
    xk = hw * .5
    return xk, [(-hw, 0), (hw, 0), (hw, he), (xk, zk), (0, zp), (-xk, zk), (-hw, he)]


def altura(x, hw, he, zk, zp):
    xk = hw * .5; x = abs(x)
    if x <= xk: return zk + (zp - zk) * (xk - x) / xk
    return he + (zk - he) * (hw - x) / (hw - xk)


def celeiro(m, cx, w, y0, y1, he, zk, zp, velho, portao_w=2.8, portao_h=2.6, janelas=True, enfeite=True):
    """Um celeiro de frente para -Y: corpo cx±w/2, de y0 (frente) a y1 (fundos)."""
    hw = w / 2; d = y1 - y0; cy = (y0 + y1) / 2
    xk, pf = perfil(hw, he, zk, zp)
    tab = ['#6f5c4b', '#7b6653', '#625142', '#76604c'] if velho else ['#8c3f2d', '#9a4632', '#a04b35', '#8f3f2c']
    with m.em((cx, 0, 0)):
        # corpo: um prisma só (frente, fundos e paredes laterais), tábua em pé por cima
        m.prisma(tab[0], pf, d, (0, cy, -.1), 'madeira', var=.05)
        m.caixa('pedra_e', (w + .16, d + .16, .42), (0, cy, .21), mat='pedra', var=.03, sub=.6)
        # mata-juntas na frente, nos fundos e nas laterais
        n = int(w / .46)
        for k in range(n):
            x = -hw + w * (k + .5) / n; hh = altura(x, hw, he, zk, zp) - .05
            for yy, s in ((y0 - .03, 0), (y1 + .03, 0)):
                m.caixa(tab[k % 4], (.07, .05, hh - .1), (x, yy, .35 + (hh - .1) / 2), var=.07, bevel=0)
        nl = int(d / .46)
        for sx in (-1, 1):
            for k in range(nl):
                m.caixa(tab[(k + 1) % 4], (.05, .07, he - .08), (sx * (hw + .03), y0 + d * (k + .5) / nl, .35 + (he - .08) / 2), var=.07, bevel=0)
        # cunhais brancos nas quinas e faixa de pedra
        for sx in (-1, 1):
            for yy in (y0 - .02, y1 + .02):
                m.caixa('#c9bfa8' if velho else 'branco', (.16, .16, he - .35), (sx * (hw + .02), yy, .38 + (he - .35) / 2), var=.02, bevel=0)
        # empena: tábuas brancas seguindo o telhado
        seg = [(hw, he), (xk, zk), (0, zp), (-xk, zk), (-hw, he)]
        for (xa, za), (xb, zb) in zip(seg, seg[1:]):
            L = math.hypot(xb - xa, zb - za)
            for yy in (y0 - .07, y1 + .07):
                m.caixa('#c9bfa8' if velho else 'branco', (L + .08, .1, .2), ((xa + xb) / 2, yy, (za + zb) / 2 + .02), (0, -math.degrees(math.atan2(zb - za, xb - xa)), 0), var=.02)
        # telhado: quatro águas de telha colonial (duas de cada lado, com quebra)
        ov = .4; cores = TEL_VELHO if velho else TEL_OK
        pe = (zk - he) / (hw - xk) if hw != xk else 0
        xe = hw + .3; ze = he + (hw - xe) * (zk - he) / (hw - xk)
        for sx in (-1, 1):
            ya, yb = (y0 - ov, y1 + ov) if sx == 1 else (y1 + ov, y0 - ov)   # sentido que deixa a telha para fora
            m.agua((sx * xe, ya, ze), (sx * xe, yb, ze), (sx * xk, ya, zk), (sx * xk, yb, zk), cores=cores, passo=.27, fila=.4)
            m.agua((sx * xk, ya, zk), (sx * xk, yb, zk), (0, ya, zp), (0, yb, zp), cores=cores, passo=.27, fila=.4)
            m.cumeeira((sx * xk, y0 - ov, zk + .02), (sx * xk, y1 + ov, zk + .02), .1, '#6a4330' if velho else 'telha3')
        m.cumeeira((0, y0 - ov, zp + .03), (0, y1 + ov, zp + .03), .13, '#6a4330' if velho else 'telha3')
        if velho:
            # buracos no telhado: caibros à mostra
            ang = math.degrees(math.atan2(zk - he, hw - xk))
            for xx, yy, ww, ll in ((3.05, cy - .5, 1.1, 1.0), (-3.0, cy + 1.1, .9, .8)):
                sx = 1 if xx > 0 else -1; zz = he + (zk - he) * (hw - abs(xx)) / (hw - xk) + .17
                m.caixa('#1d1712', (ww, ll, .05), (xx, yy, zz), (0, sx * ang, 0), mat='pintado', bevel=0)
                for k in range(3): m.caixa('madeira_e', (.07, ll + .3, .08), (xx + (k - 1) * ww / 3, yy, zz + .05), (0, sx * ang, 0), var=.05)
        # portão largo de duas folhas com X branco (como o da pecuária da Vila)
        pz = portao_h
        m.caixa('#241c18', (portao_w + .2, .1, pz + .1), (0, y0 - .02, (pz + .1) / 2), mat='pintado', bevel=0)
        for sx in (-1, 1):
            xx = sx * (portao_w / 4 + .02); fw = portao_w / 2 - .06
            cor = '#5d4637' if velho else '#a8523a'; cb = '#cfc6b0' if velho else 'branco'
            if velho and sx == 1:
                # folha solta: pendurada só na dobradiça de baixo, caída para a frente
                with m.em((portao_w / 2 - .03, y0 - .1, 0), 0, 0, 0):
                    m.caixa(cor, (fw, .1, pz * .93), (-fw / 2 * .6, -.55, pz * .45), (0, 28, 0), var=.04)
                continue
            m.caixa(cor, (fw, .1, pz), (xx, y0 - .1, pz / 2), var=.04)
            with m.em((xx, y0 - .17, 0)):
                for zz in (.12, pz - .12): m.caixa(cb, (fw, .06, .14), (0, 0, zz))
                for q in (-fw / 2 + .07, fw / 2 - .07): m.caixa(cb, (.13, .06, pz - .1), (q, 0, pz / 2))
                for s2 in (-1, 1): m.caixa(cb, (.11, .05, math.hypot(fw, pz) * .93), (0, -.01, pz / 2), (0, s2 * math.degrees(math.atan2(fw, pz)), 0))
        m.caixa('ferro', (portao_w + .3, .06, .08), (0, y0 - .2, pz + .12), mat='metal')
        # porta do palheiro e viga com roldana
        zl = he + .95
        m.caixa('#241c18', (1.1, .08, 1.25), (0, y0 - .03, zl), mat='pintado', bevel=0)
        for sx in (-1, 1):
            m.caixa('#5d4637' if velho else '#a8523a', (.5, .06, 1.2), (sx * .27, y0 - .09, zl), var=.04)
            m.caixa('#cfc6b0' if velho else 'branco', (.08, .05, 1.2), (sx * .5, y0 - .13, zl), bevel=0)
        m.caixa('#cfc6b0' if velho else 'branco', (1.3, .1, .1), (0, y0 - .1, zl + .65))
        if enfeite:
            m.caixa('madeira_e', (.12, 1.0, .12), (0, y0 - .5, zp - .15))
            m.cil('ferro', .09, .05, (0, y0 - .95, zp - .22), (0, 90, 0), mat='metal', lados=10)
        # janelas nas laterais
        if janelas:
            for sx in (-1, 1):
                with m.em((sx * hw, 0, 0), 90 * sx):
                    for yy in (cy - d * .22, cy + d * .22):
                        m.janela(-yy * sx * 0 + (yy if sx == 1 else -yy), 1.7, .8, 1.0, 0, '#6f5c4b' if velho else 'verm_e', '#cfc6b0' if velho else 'branco', folhas=not velho)


def mato_e_palha(m, velho, x0, y0, rd):
    if velho:
        # tábuas caídas, palha jogada e trepadeira subindo a parede
        for k in range(6):
            m.caixa('#6f5c4b', (1.3 + rd.random(), .16, .05), (x0 + rd.uniform(-1.6, 1.6), y0 - 1.0 - rd.random() * 1.4, .04), (0, 0, rd.uniform(-35, 35)), var=.1)
        for k in range(4): m.caixa('palha', (.8, .5, .3), (x0 + rd.uniform(-2.5, 2.5), y0 - .9 - rd.random(), .18), (0, 0, 0), mat='palha', var=.06)
        for k in range(26):
            m.esf(m.r.choice(['folha', 'folha_c', 'verde_e']), rd.uniform(.12, .24), (x0 - 3.2 + rd.uniform(-.1, .3), y0 + rd.uniform(.2, 3.5), rd.uniform(.3, 2.4)), (1, 1, .8), seg=6, an=5, var=.1)
    else:
        for k in range(3): m.caixa('palha', (.95, .55, .5), (x0 + 2.8 + (k % 2) * .5, y0 - .9 - (k // 2) * .6, .25), mat='palha', var=.05)
        m.barril(x0 + 3.6, y0 - .7)


def estrado_latoes(m, x, y, velho):
    m.caixa('madeira_e' if velho else 'madeira', (1.3, 1.0, .22), (x, y, .11), var=.05)
    for k in range(2):
        m.cil('#8b8e90' if velho else '#b9bdbf', .17, .5, (x - .3 + k * .6, y, .47), mat='metal', lados=12)
        m.cil('#8b8e90', .12, .07, (x - .3 + k * .6, y, .75), mat='metal', lados=10)


def n1(velho):
    m = M('celeiro_largado' if velho else 'celeiro_ok', 21)
    celeiro(m, 0, 7.6, -3.04, 2.8, 3.0, 4.6, 5.5, velho)
    estrado_latoes(m, -3.6, -3.7, velho)
    import random; mato_e_palha(m, velho, 0, -3.04, random.Random(5))
    return m


def n2():
    m = M('celeiro_n2', 22)
    celeiro(m, -2.2, 5.4, -2.9, 1.5, 2.9, 4.4, 5.3, False, portao_w=2.2, portao_h=2.4)
    celeiro(m, 3.95, 4.5, -2.9, 1.5, 2.8, 4.2, 5.1, False, portao_w=1.8, portao_h=2.3, enfeite=False)
    # passagem coberta entre os dois (o jogador entra pelo portão da esquerda; aqui passa gado e carroça)
    y0, y1 = -2.7, 1.3; cy = (y0 + y1) / 2; d = y1 - y0
    m.caixa('#8c3f2d', (1.3, d, 2.9), (1.1, cy, 1.5), var=.05, sub=.6)
    m.caixa('#241c18', (.9, .1, 2.2), (1.1, y0 - .02, 1.1), mat='pintado', bevel=0)
    m.caixa('branco', (1.2, .1, .14), (1.1, y0 - .06, 2.3))
    m.telhado2(.45, 1.75, y0 - .1, y1 + .2, 2.85, 3.5, 'y', .3, cores=TEL_OK)
    for k in range(3): m.caixa('palha', (.9, .5, .4), (4.1 + (k % 2) * .5, -3.6 - (k // 2) * .5, .22), mat='palha', var=.05)
    m.barril(.3, -3.5); m.barril(.85, -3.7)
    estrado_latoes(m, -4.5, -3.5, False)
    return m


if __name__ == '__main__':
    rodar(dict(celeiro=lambda: n1(True), celeiro_ok=lambda: n1(False), celeiro_n2=n2))
