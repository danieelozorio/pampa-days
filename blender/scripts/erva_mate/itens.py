"""Itens da erva-mate: muda com torrão, maço de erva nativa, saquinho de erva cancheada e os ícones da barra.
uso: python3 itens.py -- <pasta_saida> [--so-modelos]
sai erva_itens.glb (malhas Muda, Maco, Saco; projeto/assets/modelos/erva_itens.glb) e os ícones de 128 px
sem_erva_mate.png, erva.png e erva_cancheada.png (projeto/assets/icones/)."""
import sys, os, math, random
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, '..')]
import bpy, lib
from mathutils import Vector, noise
from planta import *

PASSOS = 5                # degraus da folha; no ícone são 10, com as nervuras laterais
CORDA, CORDA_LUZ = '#A9793F', '#D3A866'
JUTA, JUTA_LUZ, JUTA_SOMBRA = '#B98F57', '#D8B47C', '#86612F'

def corda(m, pts, r=.011, lados=6, voltas=14):
    """Cordão torcido: tubo com listras em diagonal."""
    n = len(pts); ant = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.cross(Vector((.3, .2, .93))).normalized(); b = d.cross(a)
        anel = []
        for k in range(lados):
            g = math.tau * k / lados
            q = .5 + .5 * math.sin(g * 2 + i * voltas * .32)
            nrm = a * math.cos(g) + b * math.sin(g)
            anel.append(m.vert(p + nrm * r * (.86 + .22 * q), nrm, mistura(CORDA, CORDA_LUZ, q), 0, .1))
        if ant:
            for k in range(lados):
                j = (k + 1) % lados
                m.face(ant[k], ant[j], anel[j], anel[k])
        ant = anel

def volta(c, r, n=26, fim=1.04, inc=0., desce=0.):
    return [c + Vector((r * math.cos(t), r * math.sin(t), inc * math.cos(t) + desce * i / n)) for i in range(n + 1) for t in [math.tau * fim * i / n]]

def laco(m, c, fora, tam=.10):
    """Nó com duas alças e duas pontas, na frente do amarrilho."""
    lado = fora.cross(UP).normalized()
    for s in (-1, 1):
        alca = [c + lado * (s * tam * .85 * math.sin(math.pi * t) * (1 if t < 2 else 0)) * 1.0 + UP * (tam * .75 * math.sin(math.tau * t) * .55 - .0 * t)
                + fora * (.02 + .03 * math.sin(math.pi * t)) for t in [i / 12 for i in range(13)]]
        corda(m, alca, .0085)
        corda(m, [c + fora * .02 + lado * (s * tam * .5 * t) - UP * (tam * 1.15 * t * (.6 + .4 * t)) + fora * .02 * math.sin(3 * t) for t in [i / 7 for i in range(8)]], .0085)
    corda(m, [c + fora * .015 - lado * .02, c + fora * .032, c + fora * .015 + lado * .02], .014)

def bola_terra(m, rnd, c, r):
    """Torrão com raizinhas, meio quadrado como o que sai do saquinho de muda."""
    AN, SEG = 14, 32
    g = []
    for i in range(AN + 1):
        v = math.pi * i / AN
        linha = []
        for k in range(SEG):
            h = math.tau * k / SEG
            d = Vector((math.sin(v) * math.cos(h), math.sin(v) * math.sin(h), math.cos(v)))
            q = noise.noise(d * 2.6 + Vector((5, 1, 2))); f = noise.noise(d * 8)
            e = Vector((d.x * 1.04, d.y * 1.04, max(-.80, min(.62, d.z * 1.15)) * .95))
            linha.append(m.vert(c + e * r * (1 + .10 * q + .05 * f), d, mistura('#3E2415', '#7C5230', .42 + .55 * f + .3 * q + .15 * d.z), 0, .05))
        g.append(linha)
    for a, b in zip(g, g[1:]):
        for k in range(SEG):
            j = (k + 1) % SEG
            m.face(a[k], b[k], b[j], a[j])
    for k in range(9):       # raizinhas claras
        h = k * .7 + rnd.uniform(-.2, .2); z = rnd.uniform(-.5, .3)
        d = Vector((math.cos(h), math.sin(h), 0))
        p = c + d * r * math.sqrt(1 - z * z * .6) * 1.0 + UP * z * r
        l = d.cross(UP) * rnd.choice([-1, 1])
        tubo(m, [p, p + l * .05 + d * .012 - UP * .02, p + l * .09 - UP * .06 + d * .004], .0065, .003, lados=4, cor='#C9A675', sombra='#A37F50')

def muda():
    rnd = random.Random(4)
    m = Malha()
    bola_terra(m, rnd, Vector((0, 0, .13)), .165)
    topo = Vector((.015, 0, .66))
    pts = [Vector((0, 0, .2)), Vector((.018, .0, .36)), Vector((-.004, 0, .52)), topo]
    tubo(m, pts, .019, .011, lados=8, cor='#8C7A48', sombra='#79553C')
    for k in range(8):
        t = k / 7
        g = -.6 + k * 2.39996
        tilt = math.radians(80 - 52 * t)
        rad = Vector((math.cos(g), math.sin(g), 0))
        d = rad * math.sin(tilt) + UP * math.cos(tilt)
        c = (.38 - .15 * t)
        cor = mistura(MADURO, BROTO, .10 + .70 * max(0, t - .15))
        folha(m, Vector((0, 0, .34 + .32 * t)), d, UP * math.sin(tilt) - rad * math.cos(tilt), c, c * .50, cor, mistura(cor, BROTO, .2), curva=.35, brilho=.6, passos=PASSOS, fora=(rad * .3 + UP))
    return m

def maco():
    """Galhos em feixe, folhas em leque e o cordão."""
    rnd = random.Random(11)
    m = Malha()
    nó = Vector((0, 0, .30))
    # três camadas em leque, de trás (escura) para a frente (clara), com a face da folha virada para fora do feixe
    for cam, (qt, alto, y) in enumerate(((5, .40, .09), (4, .30, .0), (3, .19, -.09))):
        for k in range(qt):
            t = (k - (qt - 1) / 2) / max(1, (qt - 1) / 2)
            a = t * (.78 - .06 * cam) + rnd.uniform(-.05, .05)
            d = Vector((math.sin(a), -.10 * cam, math.cos(a))).normalized()
            p0 = Vector((-t * .10 + rnd.uniform(-.01, .01), y * .9, rnd.uniform(-.02, .05)))
            p1 = nó + Vector((t * .055, y * .6, 0))
            p2 = p1 + d * alto + Vector((0, y * .4, 0))
            tubo(m, [p0, p0.lerp(p1, .55), p1, p1.lerp(p2, .5), p2], .017, .009, lados=8, cor='#8A7743', sombra=MADEIRA)
            lado = d.cross(Vector((0, 1, 0))).normalized()
            frente = Vector((0, -1, .25))
            for j in range(5):      # dois pares e a folha da ponta
                s = -1 if j % 2 else 1
                q = p1.lerp(p2, (.42, .52, .78, .88, 1.)[j])
                f = d if j == 4 else (d * .72 + lado * s * .75 + Vector((0, rnd.uniform(-.25, .1), 0))).normalized()
                c = (.33, .33, .31, .30, .34)[j] * rnd.uniform(.92, 1.08)
                novo = j == 4 and (k + cam) % 2 == 0
                cor = mistura(MEDIO, BROTO, .55) if novo else mistura(PROFUNDO, MEDIO, .0 + .24 * cam + .05 * j + rnd.uniform(-.06, .08))
                folha(m, q + Vector((0, -.012 * j, 0)), f, (frente + lado * s * .25).normalized(), c, c * .37, cor, mistura(cor, BROTO, .18), curva=.20, dobra=.30,
                      passos=PASSOS, brilho=.55, flex=1. if novo else 0., luz=1.04)
    for g in (-1.9, -.9, -1.4):
        p = nó + Vector((math.cos(g) * .2, math.sin(g) * .2, .16 + .06 * math.sin(g * 7)))
        frutos(m, rnd, p, Vector((math.cos(g), math.sin(g), .2)).normalized(), qt=4, r=.026)
    for i in range(3):
        corda(m, volta(nó + UP * (i * .021 - .02), .098, inc=.006 * (i - 1)), .0125)
    laco(m, nó + Vector((0, -.10, 0)), Vector((0, -1, 0)), .13)
    return m

def saco():
    """Saquinho de juta aberto, boca dobrada, erva triturada em monte, folhas secas e farelo no chão."""
    rnd = random.Random(21)
    m = Malha()
    SEG = 36
    perfil = [(0, .0), (.16, .0), (.235, .035), (.268, .13), (.262, .25), (.232, .35), (.222, .40), (.250, .425), (.268, .40), (.262, .355), (.246, .345)]
    g = []
    for i, (r, z) in enumerate(perfil):
        linha = []
        for k in range(SEG):
            h = math.tau * k / SEG
            dobra = .5 + .5 * math.sin(h * 7 + 1.2 * math.sin(h * 2))
            q = noise.noise(Vector((math.cos(h) * 1.6, math.sin(h) * 1.6, z * 6)))
            rr = r * (1 + .05 * q + (.045 * (dobra - .5) if 2 < i else 0))
            a, b = perfil[max(i - 1, 0)], perfil[min(i + 1, len(perfil) - 1)]
            n = Vector((math.cos(h) * (b[1] - a[1]), math.sin(h) * (b[1] - a[1]), -(b[0] - a[0])))
            if n.length < 1e-6: n = -UP
            trama = .5 + .5 * (-1) ** k * (-1) ** i
            c = mistura(JUTA_SOMBRA, JUTA_LUZ, .35 + .35 * dobra + .4 * q + .22 * (trama - .5) + (.22 if i in (7, 8) else 0) - (.3 if i < 3 else 0))
            linha.append(m.vert((rr * math.cos(h), rr * math.sin(h), z + (.012 * q if i > 5 else 0)), n, c, 0, .02))
        g.append(linha)
    for a, b in zip(g, g[1:]):
        for k in range(SEG):
            j = (k + 1) % SEG
            m.face(a[k], a[j], b[j], b[k])
    # monte de erva: grão fino por ruído e muito farelo por cima
    def alt(x, y):
        r = math.hypot(x, y) / .232
        return .385 + .125 * (1 - r ** 1.7) + .010 * noise.noise(Vector((x * 45, y * 45, 3)))
    AN = 14; mt = []
    for i in range(AN + 1):
        r = .232 * i / AN; linha = []
        for k in range(SEG if i else 1):
            h = math.tau * k / SEG
            x, y = r * math.cos(h), r * math.sin(h)
            q = .5 + .5 * noise.noise(Vector((x * 90, y * 90, 1)))
            linha.append(m.vert((x, y, alt(x, y)), (x * 1.8, y * 1.8, .5), mistura('#5E7327', '#A9B84E', q), 0, .02))
        mt.append(linha)
    for i in range(AN):
        a, b = mt[i], mt[i + 1]
        for k in range(SEG):
            j = (k + 1) % SEG
            m.face(*((a[0], b[k], b[j]) if i == 0 else (a[k], b[k], b[j], a[j])))
    cores = ['#6E8430', '#8FA23F', '#B4BF5E', '#55692A', '#A89A54']
    def lasca(p, tam, cor, n=UP):
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-.3, .5))).normalized()
        l = d.cross((n + Vector((rnd.uniform(-.5, .5), rnd.uniform(-.5, .5), 0))).normalized()).normalized()
        w = tam * rnd.uniform(.35, .7)
        nn = l.cross(d).normalized()
        if nn.z < 0: nn = -nn
        i = [m.vert(p + v + nn * .004, nn, rgb(cor) * rnd.uniform(.85, 1.15), 0, .1) for v in (d * tam, l * w, -d * tam, -l * w)]
        a, b, c = (Vector(m.v[j]) for j in i[:3])
        m.face(*(i if (b - a).cross(c - a).dot(nn) > 0 else i[::-1]))
    for k in range(230):
        h, r = rnd.uniform(0, 6.283), .225 * math.sqrt(rnd.random())
        x, y = r * math.cos(h), r * math.sin(h)
        lasca(Vector((x, y, alt(x, y))), rnd.uniform(.010, .024), rnd.choice(cores), Vector((x, y, .3)).normalized())
    for k in range(34):      # farelo caído na frente
        h = rnd.gauss(-1.5, .45); r = rnd.uniform(.28, .36)
        lasca(Vector((r * math.cos(h), r * math.sin(h), .006)), rnd.uniform(.010, .022), rnd.choice(cores))
    for k, (x, y, z, h, c) in enumerate([(-.07, -.10, .49, -2.2, .20), (.09, -.07, .50, -.5, .19), (.0, .06, .52, 1.4, .18), (.17, -.27, .02, -.5, .17), (-.16, -.27, .02, 3.7, .15)]):
        d = Vector((math.cos(h), math.sin(h), .28 if k < 3 else .04))
        folha(m, Vector((x, y, z)), d, UP, c, c * .48, ['#8C9440', '#7C8A38', '#A39C4C', '#98A046', '#7F8A3A'][k], '#B7A95A', curva=-.35, dobra=.5, passos=PASSOS, brilho=.2)
    # pauzinhos
    for k in range(7):
        h = k * 2.4; r = .12
        p = Vector((r * math.cos(h), r * math.sin(h), alt(r * math.cos(h), r * math.sin(h)) + .006))
        d = Vector((math.cos(h * 3), math.sin(h * 3), .15)) * .035
        tubo(m, [p - d, p, p + d], .005, .004, lados=4, cor='#B59A5E', sombra='#8E7340')
    for i in range(2):
        corda(m, volta(Vector((0, 0, .338 + i * .02)), .243, 40, 1.02), .0105)
    laco(m, Vector((0, -.243, .345)), Vector((0, -1, 0)), .12)
    return m

# ---------------------------------------------------------------- ícones
def material_icone(o):
    """No ícone a cor de vértice é sRGB pintado; brilho macio nas folhas."""
    m = bpy.data.materials.new('icone'); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']
    ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'Col'
    ga = nt.nodes.new('ShaderNodeGamma'); ga.inputs['Gamma'].default_value = 2.2
    uv = nt.nodes.new('ShaderNodeUVMap'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    mr = nt.nodes.new('ShaderNodeMapRange'); mr.inputs['To Min'].default_value = .95; mr.inputs['To Max'].default_value = .38
    nt.links.new(ca.outputs['Color'], ga.inputs['Color']); nt.links.new(ga.outputs['Color'], b.inputs['Base Color'])
    nt.links.new(uv.outputs['UV'], sep.inputs['Vector']); nt.links.new(sep.outputs['X'], mr.inputs['Value']); nt.links.new(mr.outputs['Result'], b.inputs['Roughness'])
    return m

def fotografar(o, arq, yaw=-20, pitch=22, giro=0., folga=1.10):
    """128 px com fundo transparente e o contorno escuro fino dos outros ícones."""
    cena = bpy.context.scene
    for x in bpy.data.objects: x.hide_render = x != o
    cena.render.engine = 'CYCLES'; cena.cycles.device = 'CPU'; cena.cycles.samples = 40; cena.cycles.use_denoising = True
    cena.render.resolution_x = cena.render.resolution_y = 512
    cena.render.film_transparent = True
    cena.view_settings.view_transform = 'Standard'
    if cena.world is None:
        w = bpy.data.worlds.new('m'); cena.world = w; w.use_nodes = True
        w.node_tree.nodes['Background'].inputs['Color'].default_value = (.86, .92, 1, 1); w.node_tree.nodes['Background'].inputs['Strength'].default_value = .85
    luzes = []
    for rot, e, c in (((42, -30, -25), 3.6, (1, .95, .84)), ((60, 40, 150), 1.6, (1, .82, .55))):
        d = bpy.data.lights.new('s', 'SUN'); d.energy = e; d.color = c; d.angle = .15
        l = bpy.data.objects.new('s', d); l.rotation_euler = [math.radians(a) for a in rot]; bpy.context.collection.objects.link(l); luzes.append(l)
    o.rotation_euler = (0, math.radians(giro), 0)
    bpy.context.view_layer.update()
    p, y = math.radians(pitch), math.radians(yaw)
    d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    q = (-d).to_track_quat('-Z', 'Y'); inv = q.inverted()
    vs = [inv @ (o.matrix_world @ v.co) for v in o.data.vertices]
    lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]
    c = q @ Vector([(a + b) / 2 for a, b in zip(lo, hi)])
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) * folga
    cam.location = c + d * 6; cam.rotation_euler = q.to_euler(); cena.camera = cam
    cena.render.filepath = arq
    bpy.ops.render.render(write_still=True)
    for x in luzes + [cam]: bpy.data.objects.remove(x, do_unlink=True)
    from PIL import Image, ImageFilter, ImageEnhance
    im = Image.open(arq).convert('RGBA')
    im = ImageEnhance.Color(im).enhance(1.12)
    a = im.getchannel('A')
    cont = a.point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.6))
    f = Image.new('RGBA', im.size, (46, 34, 20, 0)); f.putalpha(cont)
    f.alpha_composite(im)
    f.resize((128, 128), Image.LANCZOS).save(arq)

def main():
    global PASSOS
    args = sys.argv[sys.argv.index('--') + 1:]
    saida = os.path.abspath(args[0]); os.makedirs(saida, exist_ok=True)
    lib.limpar()
    mat = lib.material('folhagem', .7)
    os_ = [f().objeto(n, mat) for n, f in (('Muda', muda), ('Maco', maco), ('Saco', saco))]
    for o in os_:
        o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles), 'triângulos', [round(x, 2) for x in o.dimensions])
    lib.exportar(os.path.join(saida, 'erva_itens.glb'), None, os_)
    if '--so-modelos' in args:
        return
    PASSOS = 10
    os_ = [f().objeto('i' + n, mat) for n, f in (('Muda', muda), ('Maco', maco), ('Saco', saco))]
    mi = material_icone(None)
    for o in os_:
        o.data.materials[0] = mi
    fotografar(os_[0], os.path.join(saida, 'sem_erva_mate.png'), -20, 20)
    fotografar(os_[1], os.path.join(saida, 'erva.png'), -8, 16, giro=20)
    fotografar(os_[2], os.path.join(saida, 'erva_cancheada.png'), -16, 34)

if __name__ == '__main__':
    main()
