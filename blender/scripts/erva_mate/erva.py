"""Erva-mate do Pampa Days: a cultivada (erval podado), em 8 fases e 3 silhuetas, e a nativa da mata.
uso: python3 erva.py -- <pasta_saida> [--previa]
sai erva_mate.glb (projeto/assets/modelos/culturas/), malhas erva_mate_<fase>_<a|b|c>:
  0 recém-plantada, 1 muda, 2 jovem, 3 em formação, 4 pronta, 5 podada, 6 primeiros brotos, 7 copa se refazendo
e erva_nativa.glb (projeto/assets/modelos/lugares/), malhas erva_nativa_<cheia|colhida>_<a|b|c>.
A mesma variante usa o mesmo esqueleto da fase 4 à 7: o pé podado é o mesmo pé."""
import sys, os, math, random
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, '..')]
import bpy, lib
from mathutils import Vector
from planta import *

# lóbulos da copa adulta: a redonda, b larga e baixa (poda em mesa), c mais alta e torta
SILHUETA = {
    'a': [((0, 0, .60), (.40, .40, .34)), ((.12, -.08, .70), (.27, .27, .27)), ((-.14, .10, .50), (.29, .29, .25))],
    'b': [((-.15, .03, .55), (.32, .33, .27)), ((.17, -.04, .56), (.31, .32, .29)), ((.0, .10, .62), (.33, .27, .27))],
    'c': [((.05, .02, .56), (.36, .37, .31)), ((-.07, -.03, .81), (.26, .25, .23)), ((.20, .08, .46), (.25, .25, .21))],
}
TRONCO = {'a': (.18, .02, -.01), 'b': (.14, -.02, .02), 'c': (.20, .035, .01)}

def esqueleto(rnd, copa, forq, raio, galhos, corte=None):
    """Tronco curto e galhos que abrem até perto da casca. Devolve [(pontos, r0, r1)] e o tronco."""
    tronco = [Vector((0, 0, -.03)), Vector((forq.x * .2 + .008, forq.y * .3 - .01, forq.z * .45)), forq]
    r = []
    a0 = rnd.uniform(0, 6.28)
    for k in range(galhos):
        g = a0 + k * math.tau / galhos + rnd.uniform(-.25, .25)
        el = rnd.uniform(.45, .95) if k else 1.35
        d = Vector((math.cos(g) * math.cos(el), math.sin(g) * math.cos(el), math.sin(el)))
        fim = copa.centro.copy()
        while copa.fundo(fim + d * .02) < .80:
            fim += d * .02
        pts = caminho(rnd, forq, fim, 4, arco=-.03, torto=.022)
        r.append((pts, raio * rnd.uniform(.52, .64), raio * .26))
        # um ramo lateral por galho
        i = rnd.choice([2, 2, 3])
        g2 = g + rnd.choice([-1, 1]) * rnd.uniform(.6, 1.0)
        d2 = Vector((math.cos(g2), math.sin(g2), rnd.uniform(.35, .9))).normalized()
        f2 = pts[i].copy()
        while copa.fundo(f2 + d2 * .02) < .80 and (f2 - pts[i]).length < .4:
            f2 += d2 * .02
        r.append((caminho(rnd, pts[i], f2, 2, arco=-.012, torto=.012), raio * .34, raio * .2))
    return tronco, r

def adulta(nome, var, qt=27, fruta=6, copa=None, forq=None, raio=.047, galhos=5, comp=.235, alto=1., miolo=22, novas=2, passos=6, tom=0.):
    rnd = random.Random('erva' + var)
    copa = copa or Copa(SILHUETA[var])
    forq = forq or Vector((TRONCO[var][1], TRONCO[var][2], TRONCO[var][0]))
    m = Malha()
    tronco, ramos = esqueleto(rnd, copa, forq, raio, galhos)
    tubo(m, tronco, raio * 1.25, raio * .95, lados=7)
    pts = []
    for p, r0, r1 in ramos:
        v = [(.12 * max(0, x.z - forq.z)) for x in (p[0], p[-1])]
        tubo(m, p, r0, r1, lados=5, vento=v, luz=.86)
        pts += [p[i].lerp(p[i + 1], t) for i in range(len(p) - 1) for t in (.3, .65, 1.)]
    rnd = random.Random('folhas' + var)
    H = copa.topo
    def luz_em(p, n):
        return (.70 + .30 * suave(.55, .95, copa.fundo(p))) * (.80 + .26 * suave(copa.base, copa.topo * .9, p.z)) * (.90 + .10 * n.z)
    casca = copa.casca(rnd, qt, minimo=forq.z + .05)
    for i, (p, n) in enumerate(casca):
        ax = (n * .85 + UP * .42 + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * .16).normalized()
        b = p - ax * comp * .42
        o = _perto_(pts, b)
        tubo(m, [o, o.lerp(b, .55) + UP * .012, b + ax * comp * .25], .009 * raio / .047, .005 * raio / .047, lados=3, cor='#6E6A3E', sombra=MADEIRA_SOMBRA, vento=(.1, .28 * p.z / H), luz=.8)
        claro = novas if n.z > -.05 or i % 3 == 0 else 0
        ponteira(m, rnd, b, ax, qt=7, comp=comp * rnd.uniform(.92, 1.1), novas=claro, luz=luz_em(p, n), alt=p.z / H, tom=tom + rnd.uniform(-.1, .06), passos=passos)
    # folhas do miolo: escuras e simples, fecham a copa sem tapar todos os vãos
    for p, n in copa.casca(rnd, miolo, minimo=forq.z + .04, recuo=.40):
        g = rnd.uniform(0, 6.28)
        d = (n + Vector((math.cos(g), math.sin(g), .1)) * .9).normalized()
        folha(m, p, d, (UP + n * .6).normalized(), comp * 1.15, comp * .66, mistura(PROFUNDO, '#16351F', .45), curva=.3, vento=(.1, .22), brilho=.2,
              fora=n, luz=.62, passos=3, nervura=False)
    # frutos na casca, logo abaixo das ponteiras viradas para fora
    bons = [x for x in casca if -.25 < x[1].z < .75]
    rnd.shuffle(bons)
    for p, n in bons[:fruta]:
        t = n.cross(UP).normalized() * rnd.choice([-1, 1])
        frutos(m, rnd, p + t * comp * .36 + n * comp * .16 - UP * .01, n, qt=rnd.choice([3, 4, 5]), r=.0225 * comp / .235, vento=.30 * p.z / H)
    return m

def _perto_(pts, p):
    return min(pts, key=lambda q: (q - p).length + .8 * max(0., q.z - p.z + .03))

def muda(var, fase):
    """0: quatro folhinhas; 1: seis, já com caule."""
    rnd = random.Random('muda%s%d' % (var, fase))
    m = Malha()
    torrao(m, rnd, .15 if fase == 0 else .165, .045 if fase == 0 else .05)
    alto = (.12 if fase == 0 else .22) * rnd.uniform(.92, 1.1)
    topo = Vector((rnd.uniform(-.025, .025), rnd.uniform(-.025, .025), alto + .04))
    tubo(m, [Vector((0, 0, .02)), topo * .55 + Vector((.008, 0, .01)), topo], .013, .008, lados=5, cor='#8A8A48', sombra='#79553C', vento=(0, .25))
    n = 4 if fase == 0 else 6
    a0 = rnd.uniform(0, 6.28)
    for k in range(n):
        t = k / (n - 1)
        g = a0 + k * 2.4
        tilt = math.radians((74 - 42 * t) + rnd.uniform(-6, 6))
        rad = Vector((math.cos(g), math.sin(g), 0))
        d = rad * math.sin(tilt) + UP * math.cos(tilt)
        z = .05 + (alto - .02) * (.35 + .65 * t) if fase else alto * (.7 + .3 * t) + .03
        c = (.125 if fase == 0 else .165) * (1 - .25 * t) * rnd.uniform(.92, 1.08)
        cor = mistura(MEDIO, BROTO, .55 + .4 * t) if fase == 0 else mistura(MEDIO, BROTO, .25 + .7 * t)
        folha(m, topo * (z / topo.z), d, UP * math.sin(tilt) - rad * math.cos(tilt), c, c * .58, cor, mistura(cor, '#C3E077', .4), curva=.35,
              vento=(.15, .6), brilho=.5, flex=.9, fora=(rad * .5 + UP), luz=.94 + .1 * t)
    return m

def jovem(var):
    """2: caule que abre em três ou quatro raminhos, folhas novas e maduras misturadas."""
    rnd = random.Random('jovem' + var)
    m = Malha()
    torrao(m, rnd, .165, .045)
    forq = Vector((rnd.uniform(-.02, .02), rnd.uniform(-.02, .02), .15))
    tubo(m, [Vector((0, 0, 0)), forq * .5 + Vector((.012, 0, 0)), forq], .022, .017, lados=6)
    n = {'a': 4, 'b': 5, 'c': 4}[var]
    a0 = rnd.uniform(0, 6.28)
    for k in range(n):
        g = a0 + k * math.tau / (n - 1) + rnd.uniform(-.2, .2)
        r = 0.02 if k == n - 1 else rnd.uniform(.14, .19)
        fim = Vector((math.cos(g) * r, math.sin(g) * r, rnd.uniform(.28, .36) if k < n - 1 else {'a': .44, 'b': .40, 'c': .50}[var]))
        pts = caminho(rnd, forq, fim, 3, arco=-.02, torto=.01)
        tubo(m, pts, .012, .007, lados=4, vento=(0, .22))
        ax = (fim - forq + UP * .12).normalized()
        ponteira(m, rnd, fim - ax * .03, ax, qt=6, comp=.18, novas=3, luz=.95, alt=.5, tom=.15)
        q = pts[2]   # folha solta no meio do raminho
        d = Vector((math.cos(g + 1.3), math.sin(g + 1.3), .25))
        folha(m, q, d, UP, .14, .078, mistura(PROFUNDO, MADURO, .7), MEDIO, vento=(.1, .45), flex=.1, fora=(d + UP), luz=.8)
    return m

def formacao(var):
    """3: arbusto se formando, com a silhueta da adulta em 70% e menos ponteiras."""
    l = [((c[0] * .68, c[1] * .68, c[2] * .70), (r[0] * .70, r[1] * .70, r[2] * .74)) for c, r in SILHUETA[var]]
    t = TRONCO[var]
    return adulta('', var, qt=14, fruta=0, copa=Copa(l), forq=Vector((t[1] * .7, t[2] * .7, t[0] * .8)), raio=.034, galhos=4, comp=.195, miolo=9, novas=2, tom=.10)

def podada(var, fase):
    """5: galhos cortados e um quarto da folhagem, sadia; 6: brotinhos nas pontas cortadas; 7: ponteiras novas."""
    rnd = random.Random('erva' + var)
    copa = Copa(SILHUETA[var])
    forq = Vector((TRONCO[var][1], TRONCO[var][2], TRONCO[var][0]))
    m = Malha()
    tronco, ramos = esqueleto(rnd, copa, forq, .047, 5)
    tubo(m, tronco, .059, .046, lados=7)
    rnd = random.Random('poda' + var)
    pontas = []
    for i, (p, r0, r1) in enumerate(ramos):
        if i % 2 == 0:      # galho principal: cortado a três quartos, em bisel
            q = p[:4]
            q[-1] = p[2].lerp(p[3], rnd.uniform(.55, .95))
        else:
            q = [p[0], p[0].lerp(p[1], rnd.uniform(.8, 1.))]
        tubo(m, q, r0, max(r1 * 1.7, .013), lados=6, vento=(0, .06), corte=True)
        pontas.append((q[-1], (q[-1] - q[-2]).normalized(), q))
    # folhagem que fica: ponteiras maduras na saia e nos galhos, viradas para fora
    baixo = Copa([((c[0] * .9, c[1] * .9, c[2] * .76), (r[0] * .70, r[1] * .70, r[2] * .74)) for c, r in SILHUETA[var]])
    pts = [q[i].lerp(q[i + 1], t) for _, _, q in pontas for i in range(len(q) - 1) for t in (.35, .7, 1.)]
    casca = [x for x in baixo.casca(rnd, 26, minimo=forq.z + .03) if x[1].z < .55]
    qt = {5: 12, 6: 12, 7: 13}[fase]
    for p, n in casca[:qt]:
        ax = (n + UP * .35).normalized()
        b = p - ax * .07
        o = _perto_(pts, b)
        tubo(m, [o, o.lerp(b, .5) + UP * .01, b + ax * .04], .008, .005, lados=3, cor='#6E6A3E', vento=(.05, .15), luz=.85)
        ponteira(m, rnd, b, ax, qt=5, comp=.20, novas=0 if fase < 7 else 1, luz=.86 + .1 * n.z, alt=.55, tom=.05)
    for k, (p, d, q) in enumerate(pontas):
        g = rnd.uniform(0, 6.28)
        # folha solta que sobrou ao longo do galho
        lado = Vector((math.cos(g), math.sin(g), .3))
        folha(m, q[-2].lerp(q[-1], .45), lado, UP, .13, .072, mistura(PROFUNDO, MADURO, .8), MEDIO, vento=(.05, .4), fora=(lado + UP), luz=.9)
        if fase == 5:
            continue
        for j in range(2 if fase == 6 else 3):   # brotos saindo logo abaixo do corte
            g += 2.4
            fora = Vector((math.cos(g), math.sin(g), 0))
            ax = (d * .7 + fora * (.55 if fase == 6 else .75) + UP * .45).normalized()
            b = q[-2].lerp(q[-1], .92 - .16 * j)
            if fase == 6:
                ponteira(m, rnd, b + ax * .008, ax, qt=4, comp=.115, novas=4, alt=.6, vento=.8, abre=(62, 16), passos=3, luz=1.02)
            else:
                f = b + ax * rnd.uniform(.07, .13)
                tubo(m, [b, b.lerp(f, .5), f], .008, .005, lados=3, cor='#8E9A4A', sombra='#79803E', vento=(.05, .25))
                ponteira(m, rnd, f, ax, qt=6, comp=.19, novas=3, alt=.75, abre=(80, 20), tom=.30, luz=.98)
    return m

# ---------------------------------------------------------------- nativa
NATIVA = {
    'a': dict(alto=.86, inc=(.13, -.05), lobos=[((.12, 0, 1.45), (.56, .54, .42)), ((-.36, .16, 1.22), (.40, .38, .30)), ((.40, -.22, 1.80), (.40, .38, .34))]),
    'b': dict(alto=.72, inc=(-.12, .08), lobos=[((-.16, .05, 1.34), (.60, .52, .40)), ((.38, -.10, 1.55), (.42, .42, .36)), ((-.05, .28, 1.86), (.36, .36, .32))]),
    'c': dict(alto=.95, inc=(.05, .12), lobos=[((0, .10, 1.62), (.50, .50, .46)), ((.42, .18, 1.32), (.36, .36, .28)), ((-.38, -.12, 1.42), (.42, .40, .30)), ((-.02, .05, 2.02), (.32, .32, .28))]),
}
def nativa(var, colhida=False):
    """Porte de arvoreta: tronco torto que se divide, galhos desiguais e uma copa por galho."""
    e = NATIVA[var]
    rnd = random.Random('nativa' + var)
    copa = Copa(e['lobos'])
    m = Malha()
    forq = Vector((e['inc'][0], e['inc'][1], e['alto']))
    t = [Vector((0, 0, -.05)), Vector((-.03, .02, .16)), Vector((forq.x * .1, forq.y * .9, .48 * forq.z)), Vector((forq.x * .8, forq.y * .7, .80 * forq.z)), forq]
    tubo(m, t, .098, .060, lados=9)
    for k in range(5):      # raízes aparentes
        g = k * 1.26 + rnd.uniform(-.3, .3)
        f = Vector((math.cos(g), math.sin(g), 0))
        tubo(m, [f * .05 + UP * .10, f * .13 + UP * .035, f * rnd.uniform(.2, .28) - UP * .02], .038, .012, lados=5)
    pts = []
    for i, (c, r) in enumerate(copa.l):
        ini = forq if i != 1 else t[3]
        p = caminho(rnd, ini, c + UP * r.z * .15, 4, arco=-.05, torto=.045)
        tubo(m, p, .050 if i == 0 else .040, .018, lados=7, vento=(0, .06))
        pts += [p[j].lerp(p[j + 1], q) for j in range(1, 4) for q in (.5, 1.)]
        for k in range(5):
            g = k * 1.257 + rnd.uniform(-.35, .35)
            d = Vector((math.cos(g), math.sin(g), rnd.uniform(-.05, .8))).normalized()
            f = c + Vector((d.x * r.x, d.y * r.y, d.z * r.z)) * rnd.uniform(.66, .82)
            a = p[rnd.choice([2, 3, 4])]
            s = caminho(rnd, a, f, 3, arco=-.03, torto=.03)
            tubo(m, s, .017, .007, lados=4, vento=(.04, .14), luz=.88)
            pts += [s[j].lerp(s[j + 1], q) for j in range(3) for q in (.5, 1.)]
        if colhida and i == 0:
            continue
    rnd = random.Random('nfolhas' + var)
    H = copa.topo
    cs = copa.casca(rnd, 52, chao=-.6, minimo=e['alto'] + .05)
    if colhida:              # quem colhe na mata tira os ramos de baixo, ao alcance da mão, e deixa o resto
        cs = [x for k, x in enumerate(cs) if x[0].z > 1.45 or k % 3 == 0]
    for i, (p, n) in enumerate(cs):
        ax = (n * .8 + UP * .35 + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-.4, .4))) * .34).normalized()
        b = p - ax * .09 + n * rnd.uniform(-.05, .07)
        o = _perto_(pts, b)
        tubo(m, [o, o.lerp(b, .55) + UP * .02, b + ax * .05], .010, .005, lados=3, cor='#6E6A3E', vento=(.08, .28 * p.z / H), luz=.8)
        luz = (.60 + .40 * suave(.55, .95, copa.fundo(p))) * (.68 + .32 * suave(copa.base, H * .9, p.z))
        ponteira(m, rnd, b, ax, qt=7, comp=.26 * rnd.uniform(.88, 1.12), novas=1 if i % 3 else 2, luz=luz, alt=p.z / H, tom=-.12 + rnd.uniform(-.1, .1))
    for p, n in copa.casca(rnd, 44, chao=-.6, minimo=e['alto'], recuo=.40):
        g = rnd.uniform(0, 6.28)
        d = (n + Vector((math.cos(g), math.sin(g), .1)) * .9).normalized()
        folha(m, p, d, (UP + n * .6).normalized(), .25, .15, mistura(PROFUNDO, '#16351F', .5), curva=.3, vento=(.1, .22), brilho=.2, fora=n, luz=.6, passos=3, nervura=False)
    bons = [x for x in cs if -.4 < x[1].z < .6]
    rnd.shuffle(bons)
    for p, n in bons[:4 if colhida else 11]:
        t2 = n.cross(UP).normalized() * rnd.choice([-1, 1])
        frutos(m, rnd, p + t2 * .07 + n * .035, n, qt=rnd.choice([3, 4, 5]), r=.024, vento=.3 * p.z / H)
    return m

def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    saida = args[0]
    os.makedirs(saida, exist_ok=True)
    lib.limpar()
    mat = lib.material('folhagem', .7)
    cult, nat = [], []
    for v in 'abc':
        for f in range(8):
            m = muda(v, f) if f < 2 else jovem(v) if f == 2 else formacao(v) if f == 3 else adulta('', v) if f == 4 else podada(v, f)
            cult.append(m.objeto('erva_mate_%d_%s' % (f, v), mat))
        for c in (False, True):
            nat.append(nativa(v, c).objeto('erva_nativa_%s_%s' % ('colhida' if c else 'cheia', v), mat))
    for o in cult + nat:
        o.data.calc_loop_triangles()
        d = o.dimensions
        print('%-24s tri %5d  %.2f x %.2f x %.2f' % (o.name, len(o.data.loop_triangles), d.x, d.y, d.z))
    lib.exportar(os.path.join(saida, 'erva_mate.glb'), None, cult)
    lib.exportar(os.path.join(saida, 'erva_nativa.glb'), None, nat)
    if '--previa' in args:
        for i, o in enumerate(cult):
            o.location = ((i % 8) * 1.15, -(i // 8) * 1.25, 0)
        for i, o in enumerate(nat):
            o.location = (i * 1.7, 2.4, 0)
        lib.render_previa(os.path.join(saida, 'previa.png'), alvo=(4.1, 0, .3), dist=17, yaw=0, pitch=38, tam=(1900, 1100))

if __name__ == '__main__':
    main()
