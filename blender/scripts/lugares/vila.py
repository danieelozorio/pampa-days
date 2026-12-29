# Prédios e enfeites da vila. uso: python3 vila.py -- <pasta_saida> [nome ...] [--previa arquivo.png]
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_lugares as K
from kit_lugares import M, rgb

RS = lambda u, v: '#2f7d46' if v < .5 - (u - .5) * .55 - .17 else ('#d3322b' if v < .5 - (u - .5) * .55 + .17 else '#f0c02f')
def BR(u, v):
    x, y = (u - .5) * 1.47, v - .5
    if math.hypot(x, y) < .2: return '#25408f'
    return '#f2c62f' if abs(x) / .6 + abs(y) / .4 < 1 else '#2b8a45'

def platibanda(m, w, d, h, cor, mold, topo=.9, curva=True, y=0):
    """Fachada antiga de platibanda: a parede da frente sobe e esconde o telhado."""
    f = y - d / 2
    pf = [(-w / 2 - .05, 0), (w / 2 + .05, 0), (w / 2 + .05, topo * .62)]
    if curva:
        n = 12; r = min(1.05, w * .24)
        pf += [(r + .25, topo * .62), (r + .25, topo * .72)] + [(math.cos(math.pi * k / n) * r, topo * .72 + math.sin(math.pi * k / n) * r) for k in range(n + 1)] + [(-r - .25, topo * .72), (-r - .25, topo * .62)]
    pf += [(-w / 2 - .05, topo * .62)]
    m.prisma(cor, pf, .24, (0, f + .08, h - .02), 'reboco')
    m.cornija(w + .1, h, mold, f - .02)
    a, b = (w / 2 + .05), topo * .62
    if curva:
        r = min(1.05, w * .24); seg = (a - r - .25)
        for sx in (-1, 1): m.caixa(mold, (seg + .08, .34, .09), (sx * (r + .25 + seg / 2), f + .08, h + b + .02), mat='reboco', var=0)
        m.arco(mold, r - .02, r + .09, .34, (0, f + .08, h + topo * .72), a0=0, a1=180, n=14, var=0)
    else: m.caixa(mold, (w + .3, .34, .1), (0, f + .08, h + b + .03), mat='reboco', var=0)
    for sx in (-1, 1):
        m.caixa(mold, (.26, .34, h + b + .12), (sx * (w / 2 - .02), f + .06, (h + b + .12) / 2), mat='reboco', var=0, sub=.8)
        m.torno('terracota', [(.06, 0), (.13, .06), (.15, .18), (.07, .3), (.03, .4), (0, .42)], (sx * (w / 2 - .02), f + .08, h + b + .1), 'telha', 10)

def telhado_atras(m, w, d, h, y=0, zc=None):   # baixo: a fachada é que aparece
    m.telhado2(-w / 2, w / 2, y - d / 2 + .5, y + d / 2, h - .05, zc or h + d * .2, 'x', .28, oitao='cal', testeira='branco')

def farmacia():
    m = M('farmacia', 11); w, d, h = 7.2, 5.6, 3.3; f = -d / 2
    m.corpo(w, d, h, '#9cc7ae', quinas=None, barrado='#5e9379'); telhado_atras(m, w, d, h); platibanda(m, w, d, h, '#9cc7ae', 'branco', 1.15)
    m.porta(0, .12, 1.3, 2.05, f, 'verde_e', dupla=True, vidro=True, arco=False)
    for x in (-2.3, 2.3): m.janela(x, 1.55, 1.5, 1.45, f, 'verde_e', folhas=False, vidros=3); m.toldo(x, 2.95, 2.0, .85, '#f5f1e6', '#4f8f6d', f)
    m.placa('FARMÁCIA', 0, 2.78, 2.35, .42, 'verde_e', 'branco', f)
    # cruz verde num medalhão no alto
    m.cil('branco', .52, .1, (0, f + .0, h + 1.12), (90, 0, 0), 'reboco', 24); 
    for t in ((.62, .1, .2), (.2, .13, .62)): m.caixa('#2f9e60', t, (0, f - .16, h + 1.12), mat='pintado', var=0)
    for x in (-1.05, 1.05): m.lampiao(x, 2.35, f)
    for x in (-3.2, 3.2): m.vaso(x, f - .4, 0, .24, '#e58fb0')
    m.vaso(-1.15, f - .35, 0, .19, '#f6eee0'); m.vaso(1.15, f - .35, 0, .19, '#f6eee0')
    with m.em((w / 2, 0, 0), 90): m.janela(.3, 1.7, .9, 1.2, 0, 'verde_e')
    with m.em((-w / 2, 0, 0), -90): m.janela(-.3, 1.7, .9, 1.2, 0, 'verde_e')
    return m

def armazem():
    m = M('armazem', 12); w, d, h = 8.6, 6.0, 3.4; f = -d / 2
    m.corpo(w, d, h, '#e0a94f', barrado='#9d4f2c'); telhado_atras(m, w, d, h); platibanda(m, w, d, h, '#e0a94f', '#f3e3c0', 1.0, curva=False)
    m.prisma('#e0a94f', [(-1.6, 0), (1.6, 0), (1.1, .55), (-1.1, .55)], .24, (0, f + .08, h + .6), 'reboco'); m.caixa('#f3e3c0', (2.35, .34, .1), (0, f + .08, h + 1.18), mat='reboco')
    for x in (-2.6, 0, 2.6): m.porta(x, .12, 1.25, 2.15, f, 'verm_e', '#f3e3c0', dupla=True, vidro=x != 0, arco=True)
    m.placa('BOLICHO DO ATALIBA', 0, h + .28, 5.2, .5, 'verm_e', 'creme', f - .03)
    # alpendre de zinco com postes de madeira
    m.agua((-w / 2, f - 1.7, 2.65), (w / 2, f - 1.7, 2.65), (-w / 2, f - .02, 3.1), (w / 2, f - .02, 3.1), cores=('#a65a3c', '#b8663f', '#96502f', '#b06040'))
    for x in (-4.1, -1.4, 1.4, 4.1): m.caixa('madeira', (.15, .15, 2.6), (x, f - 1.55, 1.3)); m.caixa('madeira', (.09, .6, .09), (x, f - 1.3, 2.42), (40, 0, 0))
    m.caixa('madeira', (w, .16, .16), (0, f - 1.55, 2.62)); m.caixa('pedra_c', (w + .2, 1.9, .14), (0, f - .95, .07), mat='pedra', sub=.7)
    with m.em((0, 0, .14)):
        m.barril(-3.5, f - .5); m.barril(-3.85, f - 1.05); m.saco(-1.45, f - .5); m.saco(-1.2, f - .8, rz=30, e=.85); m.caixote(1.35, f - .55, cheio='#c9482f'); m.caixote(1.35, f - 1.05, cheio='#e0a13a', rz=8); m.caixote(3.75, f - .6, .0); m.caixote(3.75, f - .6, .42, cheio='#7da043', rz=12); m.banco(2.7, f - 1.3, 180, 0.01) if 0 else None
    # salame e réstia de alho pendurados
    for k, x in enumerate((-2.0, -1.7, 1.75, 2.0)):
        m.cil(['#8a3a2c', '#8a3a2c', '#e9e0cc', '#e9e0cc'][k], .06, .42, (x, f - 1.5, 2.05), mat='pintado', lados=8)
    with m.em((w / 2, 0, 0), 90): m.janela(0, 1.7, .9, 1.2, 0, 'verm_e')
    with m.em((-w / 2, 0, 0), -90): m.janela(0, 1.7, .9, 1.2, 0, 'verm_e')
    return m

def padaria():
    m = M('padaria', 13); w, d, h = 6.4, 5.0, 3.6; f = -d / 2
    m.corpo(w, d, h, '#f0cfa8', barrado='#c98a5c', quinas='#f7ecd8')
    m.telhado2(-w / 2, w / 2, -d / 2, d / 2, h - .02, h + 1.45, 'x', .22, oitao='#f0cfa8', testeira='#f7ecd8', calha='#b98a5a')
    m.mansarda(-1.5, -1.55, h + .52, 1.47 / 2.5, .95, .8, '#f0cfa8', '#a8653a', '#f7ecd8')
    m.porta(-1.7, .12, 1.05, 2.05, f, '#a8653a', vidro=True, arco=False); m.janela(1.1, 1.55, 2.5, 1.35, f, folhas=False, vidros=4)
    m.toldo(1.1, 2.85, 2.95, .95, '#d2573f', '#f5f1e6', f); m.toldo(-1.7, 2.85, 1.6, .8, '#d2573f', '#f5f1e6', f)
    # vitrine com pães
    for k in range(7): m.esf(['#c98a45', '#d9a05a', '#b87838'][k % 3], .13, (.15 + k * .32, f - .16, 1.02), (1.25, .8, .8), 'pintado', 8, 6)
    m.caixa('branco', (2.6, .3, .06), (1.1, f - .12, .9), mat='reboco')
    # chaminé do forno, com o forno de barro ao lado
    m.chamine(1.9, 1.1, h, h + 2.25, .75)
    # placa redonda de pão
    m.placa('PADARIA DA NENA', 0, h + .12, 4.2, .6, '#8a4a2a', 'creme', f - .22)
    with m.em((w / 2 + .75, .3, 0)):
        m.torno('#d8b692', [(.85, 0), (.85, .5), (.8, .52)], mat='reboco', lados=18); m.esf('#cfa27c', .78, (0, 0, .5), (1, 1, .95), 'reboco', 18, 12); m.caixa('#241a16', (.42, .3, .42), (0, -.66, .74), mat='pintado', bevel=0); m.arco('tijolo', .22, .36, .3, (0, -.68, .82), 'pedra', n=7, blocos=True); m.cil('#cfa27c', .13, .5, (0, .25, 1.1), mat='reboco')
    m.vaso(-2.75, f - .4, 0, .22, '#f2c14e'); m.saco(2.9, f - .4, cor='#e5d9bd'); m.saco(2.55, f - .55, cor='#e5d9bd', e=.8)
    with m.em((-w / 2, 0, 0), -90): m.janela(0, 1.7, .85, 1.15, 0, '#a8653a', floreira=True)
    return m

def ferraria():
    m = M('ferraria', 14); w, d, h = 5.2, 5.2, 2.9; f = -d / 2
    r = m.r
    m.caixa('pedra', (w, d, h), (-1.2, 0, h / 2), mat='pedra', sub=.6)
    # pedras aparentes nas paredes
    def muro(w_, n):
        for k in range(n): 
            z = .15 + (k % 9) * .31; x = r.uniform(-w_ / 2 + .2, w_ / 2 - .2); m.pedra(r.choice(['pedra', 'pedra_c', 'pedra_e', '#a88f78']), (r.uniform(.35, .6), .16, r.uniform(.22, .3)), (x, -.02, z), seg=1, ruga=.1)
    with m.em((-1.2, f, 0)): muro(w, 60)
    with m.em((-1.2 - w / 2, 0, 0), -90): muro(d, 50)
    m.telhado2(-1.2 - w / 2, -1.2 + w / 2 + .1, -d / 2, d / 2, h, h + 1.8, 'x', .4, oitao='pedra_e'); m.lanternim(-1.9, 0, h + 1.62, 1.2, .9, .5, 'madeira_e', 'madeira')
    # puxado aberto da forja
    X0, X1 = 1.45, 5.0
    m.agua((X0, f - .5, 2.35), (X1 + .3, f - .5, 2.35), (X0, .4, 3.35), (X1 + .3, .4, 3.35)); m.agua((X1 + .3, d / 2 + .3, 2.5), (X0, d / 2 + .3, 2.5), (X1 + .3, .4, 3.35), (X0, .4, 3.35)); m.cumeeira((X0, .4, 3.37), (X1 + .3, .4, 3.37))
    for x in (X0 + .1, X1): 
        for y in (f - .3, d / 2): m.caixa('madeira_e', (.2, .2, 2.4), (x, y, 1.2)); m.caixa('madeira_e', (.1, .7, .1), (x, y + (.35 if y < 0 else -.35), 2.25), (42 if y < 0 else -42, 0, 0))
    for y in (f - .3, d / 2): m.caixa('madeira_e', (X1 - X0 + .4, .18, .18), ((X0 + X1) / 2, y, 2.42))
    m.caixa('#8a7a66', (X1 - X0 + .3, d + .4, .06), ((X0 + X1) / 2, -.1, .03), mat='pedra', bevel=0, sub=.8)
    # forja: fornalha de tijolo, brasa e coifa
    with m.em((4.0, 1.5, 0)):
        m.caixa('tijolo', (1.6, 1.3, .85), (0, 0, .42), mat='pedra', sub=.5); m.caixa('#2a2624', (1.2, .9, .08), (0, -.05, .87), mat='pedra', bevel=0)
        for k in range(16): m.pedra(r.choice(['#ff8a2a', '#ffb03a', '#e2511d', '#3a2a24']), (.17, .17, .12), (r.uniform(-.42, .42), r.uniform(-.35, .3), .94), mat='janela' if k % 3 else 'pedra', var=.1)
        m.prisma('ferro', [(-.8, 0), (.8, 0), (.3, .95), (-.3, .95)], 1.1, (0, .1, 1.75), 'metal'); m.cil('ferro', .24, 2.4, (0, .1, 2.6), mat='metal'); m.cil('ferro', .32, .12, (0, .1, 4.95), mat='metal')
    # bigorna no cepo, tina, ferraduras e ferramentas
    m.cil('madeira', .3, .52, (2.7, -.9, .05), lados=12)
    m.prisma('#55575c', [(-.2, 0), (.2, 0), (.12, .12), (.12, .2), (.32, .24), (.32, .36), (-.5, .36), (-.24, .22), (-.12, .2), (-.12, .12)], .2, (2.7, -.9, .57), 'metal')
    m.barril(4.6, -1.5, .05, .32, .62); m.cil('#3d6072', .26, .02, (4.6, -1.5, .62), mat='pintado')
    m.caixa('madeira', (1.7, .55, .08), (2.45, 2.2, .9)); 
    for x in (1.75, 3.15): m.caixa('madeira', (.1, .5, .85), (x, 2.2, .45))
    for k in range(4): m.cil('ferro', .025, .6, (1.85 + k * .35, 2.3, .95), (0, 0, 0), 'metal', 6); m.caixa('ferro', (.16, .07, .1), (1.85 + k * .35, 2.3, 1.55), mat='metal')
    m.porta(-1.9, .1, 1.15, 2.0, f, 'madeira_e', 'madeira', arco=False); m.janela(.2, 1.6, .85, .95, f, 'madeira_e', 'madeira')
    m.placa('FERRARIA', -1.2, h + .3, 3.0, .6, '#2e2a28', '#e2b23c', f - .42, mold='ferro')
    m.arco('#6b6e74', .16, .25, .06, (-1.2, f - .5, h + .85), 'metal', a0=-60, a1=240, n=14)
    for k in range(3): m.arco('#4b4d52', .1, .16, .04, (.95 + k * .0, f - .06, 1.1 + k * .45), 'metal', a0=-60, a1=240, n=10)
    # roda de carroça encostada
    with m.em((-4.05, -1.2, .55), -90, 0): roda(m, .55)
    for k in range(7): m.cil('madeira', .09, .8, (-3.3 + (k % 4) * .2, f - .35 - (k // 4) * .02, .1 + (k // 4) * .17), (0, 90, 0), lados=8)
    return m

def roda(m, r, cor='madeira'):
    m.arco(cor, r * .84, r, .09, (0, 0, 0), 'madeira', 0, 360, 18); m.arco('ferro', r, r + .025, .1, (0, 0, 0), 'metal', 0, 360, 18); m.cil(cor, r * .17, .2, (0, .1, 0), (90, 0, 0), lados=10)
    for k in range(8): a = k * 45; m.caixa(cor, (r * .8, .05, .06), (math.cos(math.radians(a)) * r * .46, 0, math.sin(math.radians(a)) * r * .46), (0, -a, 0))

def pecuaria():
    m = M('pecuaria', 15); w, d, h = 9.0, 6.4, 3.3; f = -d / 2
    m.caixa('#8c3f2d', (w, d, h), (0, 0, h / 2), bevel=0, sub=.6)
    n = int(w / .3)
    for k in range(n): m.caixa(['#9a4632', '#8f3f2c', '#a04b35'][k % 3], (w / n * .93, .06, h), (-w / 2 + w * (k + .5) / n, f - .02, h / 2), var=.07)
    nd = int(d / .3)
    for sx in (-1, 1):
        for k in range(nd): m.caixa(['#9a4632', '#8f3f2c'][k % 2], (.06, d / nd * .93, h), (sx * (w / 2 + .02), f + d * (k + .5) / nd, h / 2), var=.07)
    m.caixa('pedra_e', (w + .2, d + .2, .35), (0, 0, .17), mat='pedra', sub=.6)
    # fachada de celeiro alta
    m.prisma('#8c3f2d', [(-w / 2 - .1, 0), (w / 2 + .1, 0), (w / 2 + .1, .35), (2.9, 1.0), (2.9, 1.75), (-2.9, 1.75), (-2.9, 1.0), (-w / 2 - .1, .35)], .16, (0, f, h), 'madeira')
    for a, b in (((-w / 2 - .15, .38), (-2.9, 1.03)), ((2.9, 1.03), (w / 2 + .15, .38))):
        L = math.hypot(b[0] - a[0], b[1] - a[1]); m.caixa('branco', (L, .28, .1), ((a[0] + b[0]) / 2, f, h + (a[1] + b[1]) / 2), (0, -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), 0))
    m.caixa('branco', (6.0, .28, .12), (0, f, h + 1.8))
    m.telhado2(-w / 2, w / 2, f + .1, d / 2, h - .02, h + 1.6, 'x', .25, cores=('zinco', '#98a0a3', '#8f9698', 'zinco', '#9c8f84'), passo=.2, alto=.035, mat='metal', testeira='branco')
    m.lanternim(0, .05, h + 1.45, 1.5, 1.2, .8, '#9a4632', 'branco', cores=('zinco', '#98a0a3', '#8f9698', 'zinco'), alto=.03, mat='metal')
    m.placa('PECUÁRIA CAMPO BOM', 0, h + 1.05, 5.3, .8, '#f1e4c4', '#7d2620', f - .06, .52)
    # portão largo aberto com X branco
    m.caixa('#241c18', (2.6, .1, 2.5), (0, f - .02, 1.25), mat='pintado', bevel=0)
    for sx in (-1, 1):
        x = sx * 2.1; m.caixa('#a8523a', (1.4, .1, 2.6), (x, f - .12, 1.35), var=.03)
        for zz in (.12, 2.58): m.caixa('branco', (1.4, .06, .14), (x, f - .19, zz))
        for q in (-.64, .64): m.caixa('branco', (.13, .06, 2.5), (x + q, f - .19, 1.35))
        for s2 in (-1, 1): m.caixa('branco', (.11, .05, 2.75), (x, f - .185, 1.35), (0, s2 * 26, 0))
    m.caixa('ferro', (5.8, .06, .08), (0, f - .16, 2.78), mat='metal')
    for x in (-3.65, 3.65): m.janela(x, 1.75, .8, 1.0, f - .05, 'branco', 'branco', folhas=False)
    # ração, sal, feno, bebedouro e arame
    for k in range(6): m.saco(3.2 + (k % 3) * .5, f - .55 - (k // 3) * .35, (k // 3) * 0, '#e4d6b0' if k % 2 else '#c9d2b0', rz=k * 20)
    for k in range(3): m.saco(3.45 + k * .3, f - .6, .42, '#e4d6b0', .9)
    for (x, z) in ((-4.0, 0), (-3.0, 0), (-3.5, .5)): 
        m.caixa('palha', (.95, .55, .5), (x, f - .6, z + .25), mat='palha', var=.05, sub=.3)
        for q in (-.25, .25): m.caixa('#8a6a3c', (.03, .57, .52), (x + q, f - .6, z + .25), mat='pintado', bevel=0)
    m.torno('#4f86a8', [(.55, 0), (.6, .45), (.62, .48), (.55, .48), (.5, .1), (0, .1)], (-2.05, f - 1.2, 0), 'metal', 18)
    with m.em((1.75, f - 1.0, .0)):
        for k in range(3): m.torno('#8b8e90', [(.16, 0), (.24, .03), (.24, .13), (.16, .16)], (0, 0, k * .17), 'metal', 14)
    # vaca de lata em cima da placa
    with m.em((0, f, h + 1.86)):
        m.prisma('branco', [(-.55, .45), (.45, .5), (.62, .72), (.85, .68), (.82, .5), (.62, .4), (.5, .15), (.5, -.0), (.4, -.0), (.36, .2), (-.32, .2), (-.36, 0), (-.46, 0), (-.5, .2), (-.6, .3)], .08, mat='pintado'); m.esf('#2a2624', .13, (-.15, -.04, .36), (1.4, .3, 1)); m.esf('#2a2624', .09, (.25, -.04, .42), (1.2, .3, .8))
    return m

def hospital():
    m = M('hospital', 16); w, d, h = 10.5, 6.6, 3.5; f = -d / 2
    m.corpo(w, d, h, '#f3efe4', barrado='#8fb9c4', quinas='#dfe8e6'); m.telhado4(-w / 2, w / 2, -d / 2, d / 2, h, h + 1.9, .5, calha='zinco')
    for x in (-3.0, 3.0): m.mansarda(x, -2.1, h + .72, 1.9 / 3.3, .95, .75, '#f3efe4', '#5d97a8', '#dfe8e6')
    # corpo do meio avançado, com frontão
    with m.em((0, f - .7, 0)):
        m.corpo(4.0, 1.8, h + .35, '#f8f5ec', barrado='#8fb9c4', quinas='#dfe8e6'); m.telhado2(-2.0, 2.0, -.9, 2.6, h + .35, h + 1.65, 'y', .35, oitao='#f8f5ec', testeira='branco')
        g = -.9; m.prisma('#f8f5ec', [(-2, 0), (2, 0), (0, 1.22)], .12, (0, g + .08, h + .33), 'reboco'); m.porta(0, .3, 1.5, 2.1, g, '#5d97a8', dupla=True, vidro=True, arco=True)
        m.cil('branco', .42, .1, (0, g + .0, h + .72), (90, 0, 0), 'reboco', 22)
        for t in ((.54, .06, .17), (.17, .06, .54)): m.caixa('#cf2f2a', t, (0, g - .12, h + .72), mat='pintado', var=0)
        for sx in (-1, 1): m.lampiao(sx * 1.25, 2.3, g); m.vaso(sx * 1.35, g - .35, 0, .22, '#f6eee0')
        m.placa('HOSPITAL SANTA CLARA', 0, h - .12, 3.7, .36, '#3f7f90', 'branco', g)
        # rampa e degraus
        for k in range(3): m.caixa('pedra_c', (2.2, .35, .1 * (3 - k)), (0, g - .2 - k * .32, .05 * (3 - k)), mat='pedra')
    for x in (-4.2, -2.75, 2.75, 4.2): m.janela(x, 1.85, .85, 1.35, f, '#5d97a8', floreira=abs(x) > 4)
    with m.em((w / 2, 0, 0), 90): m.janela(-1.4, 1.85, .85, 1.35, 0, '#5d97a8'); m.janela(1.4, 1.85, .85, 1.35, 0, '#5d97a8')
    with m.em((-w / 2, 0, 0), -90): m.janela(-1.4, 1.85, .85, 1.35, 0, '#5d97a8'); m.janela(1.4, 1.85, .85, 1.35, 0, '#5d97a8')
    m.banco(-3.4, f - .75, 0, 1.4, 'branco')
    return m

def delegacia():
    m = M('delegacia', 17); w, d, h = 7.6, 5.8, 3.3; f = -d / 2
    m.corpo(w, d, h, '#c9d3da', barrado='#4a6684', quinas='#f1efe8'); telhado_atras(m, w, d, h); platibanda(m, w, d, h, '#c9d3da', '#f1efe8', .95, curva=False)
    m.porta(0, .25, 1.3, 2.05, f, 'azul_e', dupla=True); m.placa('POLÍCIA', 0, h + .27, 2.7, .5, '#24395a', 'ouro', f - .03)
    for sx in (-1, 1):
        m.janela(sx * 2.4, 1.75, 1.0, 1.2, f, folhas=False, vidros=2)
        for k in range(5): m.cil('ferro', .02, 1.25, (sx * 2.4 - .4 + k * .2, f - .14, 1.13), mat='metal', lados=6)
        m.caixa('ferro', (1.0, .03, .04), (sx * 2.4, f - .14, 1.75), mat='metal', bevel=0)
        # globo azul de delegacia antiga
        m.cil('ferro', .03, .3, (sx * .98, f - .02, 2.25), (90, 0, 0), 'metal', 6); m.esf('#5f9be0', .16, (sx * .98, f - .34, 2.28), mat='janela')
    # estrela dourada
    ps = [(math.sin(math.pi * k / 5) * (.34 if k % 2 == 0 else .14), math.cos(math.pi * k / 5) * (.34 if k % 2 == 0 else .14)) for k in range(10)]
    m.cil('#24395a', .46, .1, (0, f - .02, h + 1.05), (90, 0, 0), 'reboco', 20); m.prisma('ouro', ps, .08, (0, f - .15, h + 1.05), 'metal')
    m.caixa('pedra_c', (2.6, 1.1, .22), (0, f - .5, .11), mat='pedra', sub=.5)
    m.mastro(3.1, f - 1.2, 4.4, BR, 1.15); m.banco(-2.4, f - .5, 0, 1.4)
    with m.em((w / 2, 0, 0), 90): m.janela(.2, 1.75, .8, 1.1, 0, 'azul_e')
    with m.em((-w / 2, 0, 0), -90): m.janela(-.2, 1.75, .8, 1.1, 0, 'azul_e')
    return m

def igreja():
    m = M('igreja', 18); w, d, h = 6.2, 10.0, 4.6; f = -d / 2; A = '#4f86b3'
    m.corpo(w, d, h, '#f7f3e8', barrado=A, quinas='#e8e2d0', hb=.4); m.telhado2(-w / 2, w / 2, f, d / 2, h, h + 2.7, 'y', .4, oitao='#f7f3e8', testeira='branco')
    # torre
    with m.em((0, f - .5, 0)):
        m.corpo(2.9, 2.6, 7.2, '#f7f3e8', barrado=A, quinas='#e8e2d0', hb=.4); g = -1.3
        for z in (4.6, 7.2):
            m.caixa(A, (3.15, 2.85, .14), (0, 0, z), mat='reboco', var=0); m.caixa('#e8e2d0', (3.3, 3.0, .1), (0, 0, z + .12), mat='reboco', var=0)
        m.corpo(2.4, 2.2, 1.9, '#f7f3e8', None, z0=7.25)
        for rz in (0, 90, 180, 270):
            with m.em((0, 0, 0), rz):
                q = -(1.1 if rz % 180 == 0 else 1.2); m.caixa('#3a332e', (.85, .05, 1.0), (0, q - .01, 7.95), mat='pintado', bevel=0); m.prisma('#3a332e', [(math.cos(math.pi * k / 10) * .425, math.sin(math.pi * k / 10) * .425) for k in range(11)], .05, (0, q - .01, 8.45), 'pintado'); m.arco(A, .42, .54, .1, (0, q - .03, 8.45)); 
                for sx in (-1, 1): m.caixa(A, (.12, .1, 1.05), (sx * .48, q - .03, 7.93), mat='reboco', var=0)
        m.torno('#c79a3c', [(0, .62), (.1, .6), (.18, .45), (.22, .2), (.32, .02), (.3, 0), (0, .05)], (0, -.98, 7.72), 'metal', 14)
        m.caixa('#e8e2d0', (2.75, 2.55, .16), (0, 0, 9.2), mat='reboco', var=0); m.telhado4(-1.2, 1.2, -1.1, 1.1, 9.28, 11.3, .2, cores=(A, '#5a90bb', '#44789f', A), passo=.22, fila=.3)
        m.caixa('ouro', (.07, .07, 1.05), (0, 0, 11.75), mat='metal'); m.caixa('ouro', (.55, .07, .07), (0, 0, 11.95), mat='metal')
        m.porta(0, .3, 1.35, 2.3, g, '#8a5a36', A, dupla=True, arco=True)
        # rosácea
        m.cil('vidro', .5, .06, (0, g + .0, 4.02 - .1), (90, 0, 0), 'janela', 24); m.arco(A, .5, .64, .12, (0, g - .03, 3.92), 'reboco', 0, 360, 24, var=0)
        for k in range(4): m.caixa('branco', (1.0, .05, .045), (0, g - .06, 3.92), (0, k * 45, 0), 'pintado', 0)
        for k in range(4): m.caixa('pedra_c', (2.6 + k * .4, .5 + 0, .08), (0, g - .25 - k * .35, .32 - k * .08), mat='pedra'); 
        m.caixa('pedra_c', (3.0, .5, .3), (0, g - .2, .15), mat='pedra')
    for sx in (-1, 1):
        m.prisma('#f7f3e8', [(sx * 1.4, 0), (sx * 3.1, 0), (sx * 3.1, .35), (sx * 2.4, .8), (sx * 1.4, 2.0)], .2, (0, f + .05, h), 'reboco'); m.janela(sx * 2.25, 2.3, .6, 1.4, f, A, A, True, False)
        m.torno('#e8e2d0', [(.18, 0), (.18, .2), (.1, .3), (.16, .45), (.05, .7), (0, .85)], (sx * 2.95, f + .05, h + .35), 'reboco', 10)
        with m.em((sx * w / 2, 0, 0), sx * 90):
            for x in (-3, -.9, 1.2, 3.3): m.janela(x * 1.0, 2.4, .7, 1.6, 0, A, A, True, False)
            for x in (-1.95, .15, 2.25, 4.4): m.caixa('#e8e2d0', (.35, .45, 3.6), (x, -.15, 1.8), mat='reboco', var=0, sub=.7)
    return m

def escola():
    m = M('escola', 19); w, d, h = 9.6, 5.8, 3.2; f = -d / 2
    m.corpo(w, d, h, '#f1d98a', barrado='#4f7fa6', quinas='branco'); m.telhado2(-w / 2, w / 2, -d / 2, d / 2, h, h + 1.9, 'x', .5, oitao='#f1d98a', testeira='branco', calha='zinco')
    for x in (-2.9, 2.9): m.mansarda(x, -1.75, h + .78, 1.9 / 2.9, 1.0, .8, '#f1d98a', '#4f7fa6')
    for x in (-3.7, -2.1, 2.1, 3.7): m.janela(x, 1.75, .95, 1.3, f, '#4f7fa6', vidros=2, floreira=abs(x) < 3)
    with m.em((0, f - .6, 0)):
        for sx in (-1, 1): m.cil('branco', .11, 2.6, (sx * 1.15, -.4, .15), mat='reboco', lados=12); m.caixa('branco', (.32, .32, .12), (sx * 1.15, -.4, 2.72), mat='reboco'); m.caixa('branco', (.32, .32, .14), (sx * 1.15, -.4, .2), mat='reboco')
        m.telhado2(-1.35, 1.35, -.6, 1.2, 2.8, 3.75, 'y', .25, testeira='branco', renda='branco'); m.prisma('#f1d98a', [(-1.35, 0), (1.35, 0), (0, .92)], .1, (0, -.5, 2.8), 'reboco'); m.caixa('pedra_c', (3.0, 1.4, .18), (0, 0, .09), mat='pedra', sub=.5)
    m.porta(0, .18, 1.3, 2.0, f, '#4f7fa6', dupla=True, vidro=True); m.placa('ESCOLA', 0, 2.5, 1.9, .4, '#36618a', 'branco', f)
    m.torno('#c79a3c', [(0, .3), (.08, .28), (.12, .1), (.18, 0), (0, .02)], (0, f - 1.0, 2.35), 'metal', 12)
    m.mastro(-4.2, f - 1.4, 4.6, RS, 1.2)
    with m.em((w / 2, 0, 0), 90): m.janela(0, 1.75, .95, 1.3, 0, '#4f7fa6')
    with m.em((-w / 2, 0, 0), -90): m.janela(0, 1.75, .95, 1.3, 0, '#4f7fa6')
    return m

def casa(nome, sem, cor, barr, jan, w=5.6, d=5.0, tel=2, enx=False):
    m = M(nome, sem); h = 2.9; f = -d / 2
    if enx:   # enxaimel da serra: madeirame aparente e telhado alto
        m.corpo(w, d, h, '#f3ead6', hb=.4); Z = 'madeira_e'; zc = h + 2.7
        m.telhado2(-w / 2, w / 2, f, d / 2, h, zc, 'x', .5, oitao='#f3ead6')
        for x in (-1.45, 1.25): m.mansarda(x, -1.55, h + 1.0, 2.7 / 2.5, .95, .9, '#f3ead6', jan, 'madeira_e')
        for (W, y, rz) in ((w, d / 2, 0), (d, w / 2, 90), (d, w / 2, -90)):
            with m.em((0, 0, 0), rz):
                for z in (.46, 1.6, h - .06): m.caixa(Z, (W + .06, .1, .15), (0, -y - .02, z))
                n = max(4, round(W / 1.15))
                for k in range(n + 1): m.caixa(Z, (.15, .1, h - .4), (-W / 2 + W * k / n, -y - .02, h / 2 + .2))
                for sx in (-1, 1): m.caixa(Z, (.12, .09, 1.45), (sx * (W / 2 - W / n / 2), -y - .015, 1.05), (0, sx * 38, 0))
                if rz:
                    for z, k in ((h + .75, .66), (h + 1.6, .36)): m.caixa(Z, (d * k, .1, .13), (0, -y - .02, z))
                    m.caixa(Z, (.14, .1, 2.4), (0, -y - .02, h + 1.2)); m.janela(0, h + .75, .6, .7, -y - .02, jan, folhas=False) if 0 else None
    else:
        m.corpo(w, d, h, cor, barrado=barr, quinas='branco')
        if tel == 4: m.telhado4(-w / 2, w / 2, f, d / 2, h, h + 1.7, .45, calha='zinco')
        else:
            m.telhado2(-w / 2, w / 2, f, d / 2, h, h + 1.65, 'x', .45, oitao=cor, testeira='branco', renda='branco' if nome == 'casa_amarela' else None, calha=None if nome == 'casa_amarela' else 'zinco')
            if nome == 'casa_rosa': m.mansarda(-.5, -1.55, h + .58, 1.65 / 2.5, 1.05, .85, cor, jan)
        if nome != 'casa_amarela': m.trepadeira(-w / 2 + .32, .3, 1.0, 2.5, f - .1, '#d0487e' if nome == 'casa_azul' else '#e08a3c')
    m.porta(-.55, .15, .95, 1.95, f - (.04 if enx else 0), jan); m.janela(1.5, 1.65, .8, 1.05, f - (.04 if enx else 0), jan, floreira=True); m.janela(-2.05, 1.65, .62, 1.05, f - (.04 if enx else 0), jan) if w > 5.2 else None
    for rz in (90, -90):
        with m.em((w / 2 * (1 if rz > 0 else -1), 0, 0), rz): m.janela(0, 1.65, .8, 1.05, -(.04 if enx else 0), jan)
    m.chamine(w * .28, d * .2, h + .7, h + (3.0 if enx else 2.35), .6)
    m.vaso(.35, f - .35, 0, .2, m.r.choice(['#d9453a', '#e58fb0', '#f2c14e'])); m.lampiao(.25, 2.15, f)
    return m

def coreto():
    m = M('coreto', 30); n = 8; R = 2.3
    m.torno('pedra_c', [(R + .15, 0), (R + .15, .5), (R + .25, .52), (R + .25, .62), (0, .62)], mat='pedra', lados=8, suave=False); m.torno('madeira_c', [(R + .1, .625), (0, .63)], mat='madeira', lados=8, suave=False)
    for k in range(n):
        a = math.tau * k / n; x, y = math.cos(a) * R, math.sin(a) * R; m.cil('branco', .07, 2.5, (x, y, .62), mat='pintado', lados=8); m.esf('branco', .11, (x, y, 2.75), seg=8, an=6)
        b = a + math.tau / n; x2, y2 = math.cos(b) * R, math.sin(b) * R; L = math.hypot(x2 - x, y2 - y); g = math.degrees(math.atan2(y2 - y, x2 - x))
        with m.em(((x + x2) / 2, (y + y2) / 2, 0), g):
            m.caixa('branco', (L, .08, .14), (0, 0, 3.05), mat='pintado')
            for q in range(5): m.arco('branco', .1, .15, .04, (-L / 2 + L * (q + .5) / 5, 0, 2.94), 'pintado', 180, 360, 5)
            if k != 5:
                m.caixa('verde_e', (L, .07, .07), (0, 0, 1.42), mat='pintado'); m.caixa('verde_e', (L, .05, .05), (0, 0, .8), mat='pintado')
                for q in range(7): m.caixa('branco', (.035, .035, .6), (-L / 2 + L * (q + .5) / 7, 0, 1.1), mat='pintado', bevel=0)
    for k in range(n):
        a, b = math.tau * k / n, math.tau * (k + 1) / n; r = R + .45; m.agua((math.cos(a) * r, math.sin(a) * r, 3.05), (math.cos(b) * r, math.sin(b) * r, 3.05), (0, 0, 4.7), (0, 0, 4.7), cores=('#4f8068', '#5a8f74', '#47745e', '#4f8068'), passo=.24, fila=.34); m.cumeeira((math.cos(a) * r, math.sin(a) * r, 3.1), (0, 0, 4.72), .07, '#3f6b56')
    m.esf('ouro', .16, (0, 0, 4.85), mat='metal'); m.cil('ouro', .04, .5, (0, 0, 4.9), mat='metal', r2=.005)
    for k in range(3): 
        with m.em((0, 0, 0), 247.5 + 0): m.caixa('pedra_c', (.4, 1.5, .5 - k * .17), (R + .2 + k * .32, 0, (.5 - k * .17) / 2), mat='pedra')
    return m

def chafariz():
    """Tanque de pedra com duas bacias. A água (com nome de material 'agua') quem anima é graficos/chafariz.gd."""
    m = M('chafariz', 31); n = 32
    m.torno('pedra', [(2.12, 0), (2.12, .1), (2.05, .14), (1.8, .16)], mat='pedra', lados=n)
    m.torno('pedra_c', [(1.8, .14), (1.74, .2), (1.68, .28), (1.66, .5), (1.72, .55), (1.82, .58), (1.85, .64), (1.82, .7), (1.74, .72), (1.54, .72), (1.48, .69), (1.46, .6), (1.45, .2), (0, .2)], mat='pedra', lados=n)
    for k in range(16):   # almofadas de pedra em volta do tanque
        a = (k + .5) * math.tau / 16
        with m.em((math.cos(a) * 1.68, math.sin(a) * 1.68, .4), math.degrees(a) + 90): m.caixa('pedra_c' if k % 2 else '#c9c1ae', (.5, .07, .2), (0, 0, 0), mat='pedra', bevel=.02, var=.05)
    m.torno('pedra_c', [(.52, .2), (.5, .34), (.36, .42), (.24, .56), (.17, .8), (.15, 1.1), (.2, 1.22), (.26, 1.28), (.22, 1.34), (.42, 1.4), (.72, 1.48), (.92, 1.6), (.98, 1.7), (.96, 1.75), (.89, 1.75), (.84, 1.68), (.6, 1.58), (.2, 1.53)], mat='pedra', lados=n)
    m.torno('pedra_c', [(.24, 1.5), (.2, 1.62), (.12, 1.76), (.1, 2.05), (.15, 2.14), (.12, 2.2), (.3, 2.26), (.47, 2.36), (.51, 2.44), (.49, 2.48), (.44, 2.48), (.4, 2.42), (.12, 2.36), (.1, 2.5), (.15, 2.58), (.11, 2.68), (.04, 2.74), (0, 2.76)], mat='pedra', lados=24)
    for k in range(8):   # gomos na bacia de baixo e o bico por onde a água cai
        a = k * math.tau / 8; c, q = math.cos(a), math.sin(a); m.esf('pedra', .1, (c * .8, q * .8, 1.5), (1.2, 1.2, .8), 'pedra', 8, 6); m.esf('pedra_c', .085, (c * .95, q * .95, 1.73), (1, 1, .55), 'pedra', 8, 5)
    return m

def poste():
    m = M('poste', 32); m.torno('#2f4a3c', [(.2, 0), (.2, .12), (.12, .2), (.1, .5), (.055, .62), (.045, 2.5), (.09, 2.56), (.05, 2.62), (0, 2.62)], mat='metal', lados=10)
    m.torno('#ffe3a0', [(.1, 2.62), (.17, 2.95), (0, 2.96)], mat='janela', lados=6, suave=False); m.torno('#2f4a3c', [(.23, 2.95), (.12, 3.08), (.03, 3.14), (.03, 3.24), (0, 3.26)], mat='metal', lados=6, suave=False)
    return m
def banco():
    m = M('banco', 33); m.banco(0, 0, 0, 1.7); return m
def mural():
    m = M('mural', 34)
    for sx in (-1, 1): m.caixa('madeira_e', (.13, .13, 2.1), (sx * .95, 0, 1.05))
    m.caixa('madeira', (1.9, .08, 1.15), (0, 0, 1.35), var=.03); m.agua((-1.25, -.4, 2.0), (1.25, -.4, 2.0), (-1.25, 0, 2.3), (1.25, 0, 2.3)); m.agua((1.25, .4, 2.0), (-1.25, .4, 2.0), (1.25, 0, 2.3), (-1.25, 0, 2.3)); m.cumeeira((-1.25, 0, 2.32), (1.25, 0, 2.32), .07)
    for k in range(8): x, z = -.7 + (k % 4) * .46, 1.12 + (k // 4) * .46; m.caixa(['#f5efdc', '#efe0b8', '#f7f4ea', '#e8d2a0'][k % 4], (.33, .02, .38), (x + m.r.uniform(-.03, .03), -.055, z), (0, m.r.uniform(-7, 7), 0), 'pintado', 0); m.esf(['#c8322a', '#3a6fa0'][k % 2], .025, (x, -.08, z + .16), seg=6, an=4); 
    m.placa('ENCOMENDAS', 0, 2.08, 1.75, .3, 'verm_e', 'creme', -.42); return m
def carroca():
    m = M('carroca', 36)
    for k in range(5): m.caixa('madeira_c', (2.2, .2, .06), (0, -.44 + k * .22, .82), var=.1)
    for sy in (-1, 1):
        for z in (1.0, 1.22): m.caixa('madeira', (2.25, .05, .16), (0, sy * .55, z))
        for x in (-1.0, 0, 1.0): m.caixa('madeira_e', (.08, .08, .6), (x, sy * .59, 1.02))
        with m.em((-.1, sy * .74, .62)): roda(m, .6)
        m.caixa('madeira_e', (1.7, .08, .08), (1.85, sy * .4, .72), (0, 4, 0))
    m.cil('madeira_e', .06, 1.5, (-.1, .75, .62), (90, 0, 0)); m.saco(-.6, -.15, .85); m.saco(-.2, .2, .85, rz=40); m.caixote(.55, 0, .86, cheio='#d9803a'); return m
def cerca():
    m = M('cerca', 37)
    for x in (-1.0, 1.0): m.caixa('branco', (.1, .1, .95), (x, 0, .47), mat='pintado')
    for z in (.3, .68): m.caixa('branco', (2.0, .04, .08), (0, .03, z), mat='pintado')
    for k in range(8): m.prisma('branco', [(-.055, 0), (.055, 0), (.055, .72), (0, .82), (-.055, .72)], .03, (-.87 + k * .25, 0, .08), 'pintado', .04)
    return m
def canteiro():
    m = M('canteiro', 38)
    m.torno('pedra_c', [(1.25, 0), (1.25, .22), (1.05, .24), (1.05, .15), (0, .2)], mat='pedra', lados=14); m.torno('terra', [(1.05, .16), (0, .24)], mat='palha', lados=14)
    for k in range(46):
        a = k * 2.4; q = 1.0 * math.sqrt(k / 46); x, y = math.cos(a) * q, math.sin(a) * q; m.esf(m.r.choice(['folha', 'folha_c']), .16, (x, y, .27), (1, 1, .8), seg=6, an=5, var=.12)
        m.esf(['#d9453a', '#f2c14e', '#e58fb0', '#f6eee0'][int(q * 3.9) % 4], .07, (x + .03, y - .03, .43), seg=6, an=4)
    return m
def hortensia():
    m = M('hortensia', 39)
    for k in range(26):
        a = k * 2.4; q = .55 * math.sqrt(k / 26); z = .3 + .32 * (1 - (q / .55) ** 2); x, y = math.cos(a) * q, math.sin(a) * q; m.esf(m.r.choice(['folha', '#557a35']), .2, (x, y, z * .8), (1, 1, .8), seg=6, an=5, var=.12)
        if k % 2: m.esf(m.r.choice(['#7f8fd0', '#9aa6dd', '#b08fd0', '#8f9fd8']), .14, (x * 1.18, y * 1.18, z + .12), (1, 1, .8), seg=8, an=6, ruga=.12, suave=False, var=.08)
    return m

TODOS = dict(farmacia=farmacia, armazem=armazem, padaria=padaria, ferraria=ferraria, pecuaria=pecuaria, hospital=hospital, delegacia=delegacia, igreja=igreja, escola=escola,
    casa_rosa=lambda: casa('casa_rosa', 21, '#e2a08c', '#b5654f', 'verde_e'), casa_azul=lambda: casa('casa_azul', 22, '#a9c4d6', '#5f87a5', 'branco', tel=4), casa_amarela=lambda: casa('casa_amarela', 23, '#ecd08a', '#c08a45', 'azul_e'),
    casa_enxaimel=lambda: casa('casa_enxaimel', 24, 'cal', None, 'verm_e', enx=True), coreto=coreto, chafariz=chafariz, poste=poste, banco=banco, mural=mural, carroca=carroca, cerca=cerca, canteiro=canteiro, hortensia=hortensia)

def rodar(todos, cols=4, passo=11.5):
    a = sys.argv[sys.argv.index('--') + 1:]; prev = None
    if '--previa' in a: i = a.index('--previa'); prev = a[i + 1]; del a[i:i + 2]
    K.PREVIA = bool(prev); K.limpar(); obs = []
    for nome, fn in todos.items():
        if a[1:] and nome not in a[1:]: continue
        o = fn().malha(); obs.append(o); K.exportar(o, f'{a[0]}/{nome}.glb'); print('PECA', nome, len(o.data.polygons), os.path.getsize(f'{a[0]}/{nome}.glb') // 1024, 'KB', [round(x, 1) for x in o.dimensions], flush=True)
    if prev:
        cols = min(cols, len(obs)); lin = (len(obs) - 1) // cols + 1; K.previa(obs, prev, passo, cols, orto=max(cols * passo * 1.05, 14), prop=min(1.4, (lin * passo * 1.25 * .75 + 7) / max(cols * passo * 1.05, 14)))
if __name__ == '__main__': rodar(TODOS)
