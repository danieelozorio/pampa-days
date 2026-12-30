"""Peças da erveira (Ilex paraguariensis): folha, ponteira, galho, fruto, torrão e a planta inteira.

Estudo da planta de verdade: folha obovada (mais larga perto da ponta), de margem serrilhada, grossa e lustrosa,
nervura clara, em espiral na ponta do ramo; broto novo verde-claro; frutinha vermelha agarrada ao ramo, abaixo das
folhas; casca marrom-acinzentada. No erval o pé é podado baixo: tronco curto que abre em 4 ou 5 galhos e copa
cheia; na poda ficam uns 20 a 30% das folhas e a ponta cortada dos galhos (Embrapa Florestas, sistemas de poda).

Convenção da malha (a mesma das outras culturas, lida por planta_vento.gdshader): uma superfície só; cor de vértice em
sRGB; alfa = quanto o vento mexe (0 = firme); UV.x = brilho; UV.y = flexibilidade (0 folha madura, 1 broto novo).
Z para cima, base em z = 0, metros."""
import math, random
import bpy
from mathutils import Vector, Matrix, noise

# paleta pedida (#214E32, #357A42, #599447, #A4CC59, #79553C, #C83D32) com a saturação puxada: a luz quente e o
# acabamento do jogo lavam o verde e o vermelho, e com estes valores a tela mostra os tons pedidos
PROFUNDO, MADURO, MEDIO, BROTO = '#2B6A25', '#439C33', '#68B038', '#ABDB4A'
MADEIRA, MADEIRA_SOMBRA, CORTE = '#876147', '#5F4835', '#D9B27C'
FRUTO, FRUTO_LUZ = '#DE2A1C', '#F2503E'
TERRA, TERRA_LUZ = '#4A2C1C', '#6E4830'
UP = Vector((0, 0, 1))

def rgb(h):
    h = h.lstrip('#')
    return Vector([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])

def mistura(a, b, t):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a.lerp(b, max(0., min(1., t)))

def suave(a, b, x):
    t = max(0., min(1., (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

class Malha:
    """Junta tudo numa malha só: posição, normal, cor + vento e brilho + flexibilidade por vértice."""
    def __init__(self):
        self.v, self.n, self.c, self.uv, self.f = [], [], [], [], []

    def vert(self, p, n, cor, vento=0., brilho=0., flex=0.):
        self.v.append(tuple(p)); self.n.append(tuple(Vector(n).normalized()))
        self.c.append((*[max(0., min(1., x)) for x in cor], max(0., min(1., vento))))
        self.uv.append((brilho, flex))
        return len(self.v) - 1

    def face(self, *i):
        self.f.append(i)

    def objeto(self, nome, mat):
        me = bpy.data.meshes.new(nome)
        me.from_pydata(self.v, [], self.f)
        me.materials.append(mat)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        at.data.foreach_set('color', [x for c in self.c for x in c])
        uv = me.uv_layers.new(name='UVMap')
        for l in me.loops:
            uv.data[l.index].uv = (self.uv[l.vertex_index][0], 1 - self.uv[l.vertex_index][1])  # o glTF vira o V
        me.color_attributes.active_color = at
        me.validate()
        me.normals_split_custom_set_from_vertices(self.n)
        o = bpy.data.objects.new(nome, me)
        bpy.context.collection.objects.link(o)
        return o

# ---------------------------------------------------------------- folha
def _largura(t):
    """Obovada: abre devagar a partir do pecíolo, mais larga a 60% e ponta curta arredondada."""
    return (t ** 1.05) * ((1.0 - t) ** .52) / .369 if 0 < t < 1 else 0.

# degraus da folha: mais juntos na ponta, para ela fechar redonda
DEGRAUS = {2: (0., .28, .74, 1.), 3: (0., .16, .52, .85, 1.), 4: (0., .12, .36, .64, .88, 1.), 5: (0., .10, .28, .48, .68, .88, 1.),
           6: (0., .09, .25, .43, .61, .78, .91, 1.),
           10: (0., .07, .16, .26, .36, .46, .56, .66, .76, .85, .93, 1.)}   # 10: só nos ícones

def folha(m, p, d, cima, comp, larg, cor, ponta=None, curva=.25, dobra=.30, vento=(.2, .7), brilho=.7, flex=0.,
          fora=None, luz=1., passos=5, nervura=True):
    """p base, d direção, cima lado de cima. curva: quanto a ponta cai; dobra: abas erguidas em volta da nervura.
    Cada degrau da borda termina mais largo do que o próximo começa: é a margem serrilhada, sem triângulo a mais."""
    d = d.normalized()
    lado = d.cross(cima)
    if lado.length < 1e-3:
        lado = d.cross(Vector((1, 0, 0)))
    lado.normalize()
    cima = lado.cross(d).normalized()
    cor = rgb(cor) if isinstance(cor, str) else cor
    ponta = cor if ponta is None else (rgb(ponta) if isinstance(ponta, str) else ponta)
    ts = DEGRAUS[passos]
    def eixo(t):
        return p + d * (comp * (t - .10 * curva * t * t)) + cima * (comp * curva * (.55 * t - 1.05 * t * t))
    def normal(t, s):
        tang = d + cima * (curva * (.55 - 2.1 * t))
        n = lado.cross(tang).normalized() - lado * (s * dobra * .9)
        n.normalize()
        return n if fora is None else (n * .5 + fora * .5)
    v0, v1 = vento
    def c(t, meio):
        k = cor.lerp(ponta, suave(.25, 1., t)) * (.80 + .26 * t)
        return (k.lerp(rgb('#B9D48A'), .13) if meio else k) * luz
    meio = [m.vert(eixo(t), normal(t, 0), c(t, True), v0 + (v1 - v0) * t * t, brilho, flex) for t in ts]
    for s in (-1, 1):
        for i in range(len(ts) - 1):
            a, b = ts[i], ts[i + 1]
            wa, wb = _largura(a) * .93, _largura(b) * 1.04
            def borda(t, w):
                x = larg * .5 * w
                return m.vert(eixo(t) + lado * (s * x) + cima * (x * dobra), normal(t, s), c(t, False) * .97,
                              v0 + (v1 - v0) * t * t, brilho, flex)
            tri = []
            if wa > 0: tri.append(borda(a, wa))
            if wb > 0: tri.append(borda(b, wb))
            q = [meio[i], *tri, meio[i + 1]]
            if len(q) >= 3:
                m.face(*(q if s > 0 else q[::-1]))
    if nervura:   # risco claro e fino por cima da folha
        nv = (cor.lerp(rgb('#CFE09A'), .55)) * luz
        w = larg * .045 + .0012
        r = [m.vert(eixo(t) + cima * .0035 + lado * (s * w * (1 - t)), normal(t, 0), nv, v0 + (v1 - v0) * t * t, brilho * .6, flex)
             for t in (.06, .86) for s in (-1, 1)]
        m.face(r[0], r[1], r[3], r[2])
        for i in (range(2, 9) if passos == 10 else ()):   # nervuras laterais, só na folha de ícone
            for s in (-1, 1):
                a, b = ts[i], ts[i + 1] + .02
                x = larg * .5 * _largura(b) * .86
                q = [eixo(a) + cima * .004, eixo(a + .022) + cima * .004, eixo(b) + lado * (s * x) + cima * (x * dobra + .004)]
                j = [m.vert(y, normal(a, s), nv.lerp(cor * luz, .45), v0, brilho * .6, flex) for y in q]
                m.face(*(j if s < 0 else j[::-1]))

# ---------------------------------------------------------------- madeira
def tubo(m, pts, r0, r1, lados=6, cor=MADEIRA, sombra=MADEIRA_SOMBRA, vento=(0., 0.), corte=False, luz=1., rnd=None):
    """Galho que segue os pontos e afina. corte: tampa clara na ponta (poda)."""
    n = len(pts)
    ant = None
    for i, p in enumerate(pts):
        t = i / (n - 1)
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.cross(Vector((.31, .95, .05))).normalized(); b = d.cross(a)
        r = r0 + (r1 - r0) * t
        anel = []
        for k in range(lados):
            g = math.tau * k / lados
            nrm = a * math.cos(g) + b * math.sin(g)
            x = p + nrm * r * (1 + .14 * noise.noise(p * 9 + nrm * 2.3))
            q = .5 + .5 * noise.noise(Vector((x.x * 24, x.y * 24, x.z * 7)))
            anel.append(m.vert(x, nrm, mistura(cor, sombra, q * .8) * luz * (.72 + .28 * t if i == 0 else 1.),
                               vento[0] + (vento[1] - vento[0]) * t, .08, 0.))
        if ant:
            for k in range(lados):
                j = (k + 1) % lados
                m.face(ant[k], ant[j], anel[j], anel[k])
        ant = anel
    if corte:
        d = (pts[-1] - pts[-2]).normalized()
        fim = [m.vert(m.v[k], d, rgb(CORTE) * .86, vento[1], .05, 0.) for k in ant]
        c = m.vert(pts[-1] + d * r1 * .12, d, rgb('#EBCB98'), vento[1], .05, 0.)
        for k in range(lados):
            m.face(fim[k], fim[(k + 1) % lados], c)

def caminho(rnd, a, b, passos=4, arco=.10, torto=.03):
    """De a até b subindo primeiro e abrindo depois, com pequenas tortuosidades."""
    r = []
    for i in range(passos + 1):
        t = i / passos
        p = a.lerp(b, t)
        p += UP * arco * math.sin(math.pi * t)
        if 0 < i < passos:
            p += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-.4, .4))) * torto
        r.append(p)
    return r

def frutos(m, rnd, p, fora, qt=4, r=.021, vento=.2, luz=1.):
    """Cachinho de frutinhas vermelhas agarrado ao ramo."""
    lado = fora.cross(UP).normalized() if abs(fora.z) < .95 else Vector((1, 0, 0))
    for k in range(qt):
        a = k * 2.4 + rnd.uniform(-.3, .3)
        c = p + (lado * math.cos(a) + UP * math.sin(a)) * r * (0 if k == 0 else 1.35) + fora * r * rnd.uniform(.4, 1.5)
        rr = r * rnd.uniform(.85, 1.12)
        topo = m.vert(c + UP * rr, UP, rgb(FRUTO_LUZ) * luz, vento, 1., 0.)
        base = m.vert(c - UP * rr, -UP, rgb(FRUTO) * .55 * luz, vento, 1., 0.)
        aneis = []
        for z in (.42, -.42):
            q = math.sqrt(1 - z * z)
            aneis.append([])
            for j in range(5):
                n = Vector((q * math.cos(j * math.tau / 5 + z), q * math.sin(j * math.tau / 5 + z), z))
                aneis[-1].append(m.vert(c + n * rr, n, mistura(FRUTO, FRUTO_LUZ, .5 + z) * (.86 + .3 * z) * luz, vento, 1., 0.))
        for j in range(5):
            i = (j + 1) % 5
            m.face(topo, aneis[0][j], aneis[0][i])
            m.face(aneis[0][j], aneis[1][j], aneis[1][i], aneis[0][i])
            m.face(aneis[1][j], base, aneis[1][i])

def torrao(m, rnd, raio=.17, alto=.055, lados=14):
    """Montinho de terra na base, com torrões."""
    s = rnd.uniform(0, 50)
    aneis = []
    for a, h in ((1., -.02), (.72, .55), (.36, .92)):
        anel = []
        for k in range(lados):
            g = math.tau * k / lados
            q = noise.noise(Vector((math.cos(g) * 1.7, math.sin(g) * 1.7, s + a * 3)))
            r = raio * a * (1 + .22 * q)
            n = Vector((math.cos(g) * a, math.sin(g) * a, .9))
            anel.append(m.vert((r * math.cos(g), r * math.sin(g), alto * h * (1 + .35 * q)), n, mistura(TERRA, TERRA_LUZ, .35 * h + .45 * (q + .3))))
        aneis.append(anel)
    c = m.vert((0, 0, alto), UP, mistura(TERRA, TERRA_LUZ, .5))
    for x, y in zip(aneis, aneis[1:]):
        for k in range(lados):
            j = (k + 1) % lados
            m.face(x[k], x[j], y[j], y[k])
    for k in range(lados):
        m.face(aneis[-1][k], aneis[-1][(k + 1) % lados], c)

# ---------------------------------------------------------------- ponteira: folhas em espiral na ponta do ramo
def ponteira(m, rnd, p, eixo, qt=7, comp=.225, novas=2, luz=1., alt=1., vento=1., tom=0., passos=6, abre=(84, 26), curva=1., nervura=True):
    """novas: quantas das folhas do meio são broto verde-claro. alt 0..1: altura na planta (vento e cor).
    tom: + mais claro, - mais escuro."""
    eixo = eixo.normalized()
    a0 = rnd.uniform(0, 6.28)
    a = eixo.cross(Vector((.2, .97, .1))).normalized(); b = eixo.cross(a)
    for k in range(qt):
        t = k / max(1, qt - 1)
        g = a0 + k * 2.39996 + rnd.uniform(-.16, .16)
        tilt = math.radians(abre[0] + (abre[1] - abre[0]) * t + rnd.uniform(-7, 7))
        rad = a * math.cos(g) + b * math.sin(g)
        d = rad * math.sin(tilt) + eixo * math.cos(tilt)
        cima = eixo * math.sin(tilt) - rad * math.cos(tilt)
        nova = k >= qt - novas
        c = comp * (1. - .42 * t) * rnd.uniform(.90, 1.10)
        base = p + eixo * (.055 * t * comp / .185)
        if nova:
            cor, pt = mistura(MEDIO, BROTO, .72 + rnd.uniform(-.1, .15)), mistura(BROTO, '#C3E077', .35)
            br, fx = .35, 1.
        else:
            q = min(1., max(0., t * .85 + tom + rnd.uniform(-.18, .18)))
            cor = mistura(PROFUNDO, MADURO, q * 1.7) if q < .6 else mistura(MADURO, MEDIO, (q - .6) * 1.6)
            pt = mistura(cor, MEDIO, .28)
            br, fx = .5, .12
        lf = luz * (.80 + .20 * t)
        folha(m, base, d, cima, c, c * rnd.uniform(.46, .53), cor, pt, curva=rnd.uniform(.22, .42) * curva, dobra=rnd.uniform(.2, .36),
              vento=(.30 * alt * vento, (.42 + .30 * alt) * vento * (1.25 if nova else 1.)), brilho=br, flex=fx, fora=eixo, luz=lf,
              passos=passos if k >= 3 else min(4, passos), nervura=nervura and k >= 3)

# ---------------------------------------------------------------- copa
class Copa:
    """Copa feita de lóbulos (elipsoides) que se encostam: irregular, mas cheia."""
    def __init__(self, lobos):
        self.l = [(Vector(c), Vector(r)) for c, r in lobos]
        self.topo = max(c.z + r.z for c, r in self.l)
        self.base = min(c.z - r.z for c, r in self.l)
        s = sum((r.x * r.y * r.z for _, r in self.l))
        self.centro = sum((c * (r.x * r.y * r.z) for c, r in self.l), Vector()) / s

    def fundo(self, p):
        """0 no miolo, 1 na casca (o menor dos lóbulos)."""
        return min(math.sqrt(sum(((p[i] - c[i]) / r[i]) ** 2 for i in range(3))) for c, r in self.l)

    def casca(self, rnd, qt, chao=-.45, minimo=.12, recuo=0.):
        """qt pontos bem espalhados na casca, com a direção para fora."""
        cand = []
        for c, r in self.l:
            for _ in range(int(260 * r.x * r.y / .16) + 120):
                z = rnd.uniform(chao, 1); g = rnd.uniform(0, 6.28318); q = math.sqrt(1 - z * z)
                d = Vector((q * math.cos(g), q * math.sin(g), z))
                p = c + Vector((d.x * r.x, d.y * r.y, d.z * r.z)) * (1 - recuo) * (1 + .10 * noise.noise(d * 2.1 + c * 5))
                if p.z < minimo or any(math.sqrt(sum(((p[i] - e[i]) / s[i]) ** 2 for i in range(3))) < .97 - recuo for e, s in self.l if e != c):
                    continue
                cand.append((p, Vector((d.x / r.x, d.y / r.y, d.z / r.z)).normalized()))
        # amostra pelo mais distante: cobre a copa sem falha nem monte
        esc = [cand.pop(max(range(len(cand)), key=lambda i: cand[i][0].z))]
        dist = [(c[0] - esc[0][0]).length for c in cand]
        while len(esc) < qt and cand:
            i = max(range(len(cand)), key=lambda j: dist[j])
            x = cand.pop(i); dist.pop(i); esc.append(x)
            dist = [min(d, (c[0] - x[0]).length) for d, c in zip(dist, cand)]
        return esc

