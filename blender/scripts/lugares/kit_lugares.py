# Kit de construção dos lugares novos (vila, CTG, lagoa, cascata, missões).
# Cada peça já nasce com UV em metros (o veio da madeira segue o comprimento), cor de vértice (sRGB)
# e o nome do material que o jogo troca pelo de verdade (scripts/lugares_mat.gd): reboco, madeira,
# telha, pedra, metal, palha, janela (acende de noite) e pintado (liso).
# No fim, a sombra de canto (oclusão) é calculada e guardada na cor de vértice.
# Convenção: origem no meio da base, frente para -Y (vira +Z no Godot). 1 unidade = 1 m; o Juca tem 1,5 m.
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
FONTE = RAIZ + '/projeto/assets/fontes/Baloo2.ttf'
TEXT = RAIZ + '/projeto/assets/texturas/lugares/'
ESC = {'reboco': 2.6, 'madeira': 1.6, 'telha': 1.6, 'pedra': 1.8, 'metal': 1.5, 'palha': 1.2}
C = dict(cal='#efe6d2', creme='#ead9b5', ocre='#d9a54e', rosa='#d98f78', verde='#8fb59a', azul='#7ea3bd', tijolo='#a5553a',
         terracota='#c4764f', telha='#b8633f', telha2='#c97a50', telha3='#9d5236', madeira='#8a5a36', madeira_c='#b98a58', madeira_e='#5b3922',
         velha='#8f7d68', pedra='#a09a8a', pedra_e='#7b766a', pedra_c='#bdb6a4', ferro='#3a3b3f', metal='#9a9ea2', zinco='#a4aaad',
         vidro='#6f9db8', branco='#f5f1e6', verde_e='#3f6b4c', azul_e='#36618a', verm='#a8332a', verm_e='#7d2620', folha='#5f8236', folha_c='#86a645',
         palha='#d3b266', missoes='#b0694a', missoes_c='#c68360', missoes_e='#8a4c37', ouro='#e2b23c', terra='#8a6242')

def rgb(h):
    if not isinstance(h, str): return np.array(h[:3], float)
    h = C.get(h, h).lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])

TEL_CAPA = ('telha', 'telha2', 'telha3', 'telha', 'telha')
L_MIN = 2.2   # telhadinho menor que isso não leva argamassa no cume

class M:
    """Modelo em construção."""
    def __init__(s, nome, semente=7):
        s.nome = nome; s.r = random.Random(semente); s.p = []; s.pilha = [Matrix.Identity(4)]
    # ---- referencial local: with m.em((x, y, z), rotz):
    def em(s, pos=(0, 0, 0), rz=0, rx=0, ry=0, esc=1):
        m = s
        class _E:
            def __enter__(e): m.pilha.append(m.pilha[-1] @ Matrix.Translation(Vector(pos)) @ Euler([math.radians(a) for a in (rx, ry, rz)]).to_matrix().to_4x4() @ Matrix.Scale(esc, 4))
            def __exit__(e, *a): m.pilha.pop()
        return _E()
    def bruto(s, vs, fs, uvs, cor, mat, var=.05, suave=False, cores=None):
        """uvs: por canto de face [[(u, v)...]...]. cores: por vértice (opcional)."""
        t = 1 + s.r.uniform(-var, var); c = rgb(cor) * t
        X = s.pilha[-1]; inv = X.determinant() < 0
        s.p.append(([X @ Vector(v) for v in vs], [f[::-1] for f in fs] if inv else fs, [u[::-1] for u in uvs] if inv else uvs,
                    cores if cores is not None else [c] * len(vs), mat, suave))
    def _bm(s, bm, cor, mat, var, dims=None, suave=False):
        """UV em caixa: a maior dimensão da peça fica no U (veio da madeira)."""
        e = ESC.get(mat, 1.5); ou, ov = s.r.random(), s.r.random(); bm.normal_update()
        d = dims or (1, 1, 1); longo = max(range(3), key=lambda i: d[i])
        vs = [v.co.copy() for v in bm.verts]; bm.verts.index_update(); fs = []; uvs = []
        for f in bm.faces:
            n = f.normal; k = max(range(3), key=lambda i: abs(n[i])); ax = [i for i in range(3) if i != k]
            if longo == ax[1] and mat in ('madeira', 'palha', 'metal'): ax = ax[::-1]
            fs.append([v.index for v in f.verts]); uvs.append([(v.co[ax[0]] / e + ou, v.co[ax[1]] / e + ov) for v in f.verts])
        bm.free(); s.bruto(vs, fs, uvs, cor, mat, var, suave)
    # ---- peças
    def caixa(s, cor, tam, pos, rot=(0, 0, 0), mat='madeira', bevel=.015, var=.06, sub=0):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=Vector(tam), verts=bm.verts)
        if sub:
            for ax in range(3):
                n = int(tam[ax] / sub)
                for k in range(1, n):
                    co = Vector((0, 0, 0)); co[ax] = -tam[ax] / 2 + tam[ax] * k / n; no = Vector((0, 0, 0)); no[ax] = 1
                    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
        elif bevel: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(tam) * .4), segments=1, profile=.5, affect='EDGES', clamp_overlap=True)
        with s.em(pos, rot[2], rot[0], rot[1]): s._bm(bm, cor, mat, var, tam)
    def cil(s, cor, r, h, pos, rot=(0, 0, 0), mat='madeira', lados=12, r2=None, var=.05, suave=True, tampa=True):
        """Cilindro com a base em pos."""
        r2 = r if r2 is None else r2; e = ESC.get(mat, 1.5); ou = s.r.random()
        vs = []; fs = []; uv = []; n = lados
        for z, q in ((0, r), (h, r2)):
            for i in range(n): a = i / n * math.tau; vs.append((math.cos(a) * q, math.sin(a) * q, z))
        for i in range(n):
            j = (i + 1) % n; fs.append([i, j, n + j, n + i]); L = math.tau * r / e
            q = [(i / n * L, 0), ((i + 1) / n * L, 0), ((i + 1) / n * L, h / e), (i / n * L, h / e)]
            uv.append([(b + ou, a + ou) for a, b in q] if mat in ('madeira', 'palha') else [(a + ou, b + ou) for a, b in q])
        with s.em(pos, rot[2], rot[0], rot[1]):
            s.bruto(vs, fs, uv, cor, mat, var, suave)
            if tampa:
                s.bruto(vs, [list(range(n))[::-1], list(range(n, 2 * n))], [[(vs[i][0] / e + ou, vs[i][1] / e) for i in list(range(n))[::-1]], [(vs[i][0] / e + ou, vs[i][1] / e) for i in range(n, 2 * n)]], cor, mat, var * .5)
    def torno(s, cor, perfil, pos=(0, 0, 0), mat='pedra', lados=20, var=.03, suave=True):
        """Perfil [(raio, z)] girado em volta do eixo."""
        e = ESC.get(mat, 1.5); vs = []; fs = []; uv = []; n = lados; d = 0; ds = [0]
        for a, b in zip(perfil, perfil[1:]): d += math.hypot(b[0] - a[0], b[1] - a[1]); ds.append(d)
        for r, z in perfil:
            for i in range(n): a = i / n * math.tau; vs.append((math.cos(a) * r, math.sin(a) * r, z))
        R = max(p[0] for p in perfil)
        for k in range(len(perfil) - 1):
            for i in range(n):
                j = (i + 1) % n; fs.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i])
                u0, u1 = i / n * math.tau * R / e, (i + 1) / n * math.tau * R / e; uv.append([(u0, ds[k] / e), (u1, ds[k] / e), (u1, ds[k + 1] / e), (u0, ds[k + 1] / e)])
        with s.em(pos): s.bruto(vs, fs, uv, cor, mat, var, suave)
    def esf(s, cor, r, pos, esc=(1, 1, 1), mat='pintado', seg=12, an=8, var=.05, rot=(0, 0, 0), ruga=0, suave=True):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=an, radius=r)
        for v in bm.verts:
            k = 1 + (s.r.uniform(-ruga, ruga) if ruga else 0); v.co = Vector((v.co.x * esc[0] * k, v.co.y * esc[1] * k, v.co.z * esc[2] * k))
        with s.em(pos, rot[2], rot[0], rot[1]): s._bm(bm, cor, mat, var, suave=suave)
    def pedra(s, cor, tam, pos, rz=0, ruga=.16, var=.09, mat='pedra', seg=1):
        """Pedra irregular (cubo amassado)."""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=seg, use_grid_fill=True)
        for v in bm.verts:
            v.co = v.co.lerp(v.co.normalized() * .62, .42)
            v.co = Vector(((v.co.x + s.r.uniform(-ruga, ruga) * .5) * tam[0], (v.co.y + s.r.uniform(-ruga, ruga) * .5) * tam[1], (v.co.z + s.r.uniform(-ruga, ruga) * .4) * tam[2]))
        with s.em(pos, rz): s._bm(bm, cor, mat, var)
    def prisma(s, cor, perfil, prof, pos=(0, 0, 0), mat='reboco', var=.02, rz=0):
        """Perfil (x, z) extrudado em Y, centrado em pos."""
        e = ESC.get(mat, 1.5); n = len(perfil); area = sum(perfil[i][0] * perfil[(i + 1) % n][1] - perfil[(i + 1) % n][0] * perfil[i][1] for i in range(n))
        if area < 0: perfil = perfil[::-1]
        vs = [(x, -prof / 2, z) for x, z in perfil] + [(x, prof / 2, z) for x, z in perfil]
        fs = [list(range(n)), list(range(n, 2 * n))[::-1]]; uv = [[(x / e, z / e) for x, z in perfil], [(x / e, z / e) for x, z in perfil][::-1]]
        for i in range(n):
            j = (i + 1) % n; L = math.hypot(perfil[j][0] - perfil[i][0], perfil[j][1] - perfil[i][1]) / e
            fs.append([j, i, n + i, n + j]); uv.append([(L, 0), (0, 0), (0, prof / e), (L, prof / e)])
        with s.em(pos, rz): s.bruto(vs, fs, uv, cor, mat, var)
    def arco(s, cor, r0, r1, prof, pos, mat='reboco', a0=0, a1=180, n=12, rz=0, var=.03, blocos=False):
        for k in range(n):
            a, b = math.radians(a0 + (a1 - a0) * k / n), math.radians(a0 + (a1 - a0) * (k + 1) / n)
            if blocos: g = .012; a += g / r1; b -= g / r1
            s.prisma(cor, [(math.cos(a) * r0, math.sin(a) * r0), (math.cos(a) * r1, math.sin(a) * r1), (math.cos(b) * r1, math.sin(b) * r1), (math.cos(b) * r0, math.sin(b) * r0)], prof, pos, mat, var if blocos else 0, rz)
    def texto(s, t, tam, cor, pos, rot=(90, 0, 0), prof=.02, larg=None):
        cu = bpy.data.curves.new('t', 'FONT'); cu.body = t; cu.size = tam; cu.extrude = prof; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 2
        cu.font = bpy.data.fonts.load(FONTE, check_existing=True); o = bpy.data.objects.new('t', cu); bpy.context.collection.objects.link(o)
        bpy.context.view_layer.update(); me = o.to_mesh(); vs = [v.co.copy() for v in me.vertices]; fs = [f.vertices[:] for f in me.polygons]
        w = max(v.x for v in vs) - min(v.x for v in vs); k = min(1, larg / w) if larg else 1; vs = [Vector((v.x * k, v.y, v.z)) for v in vs]
        with s.em(pos, rot[2], rot[0], rot[1]): s.bruto(vs, [list(f) for f in fs], [[(0, 0)] * len(f) for f in fs], cor, 'pintado', 0)
        o.to_mesh_clear(); bpy.data.objects.remove(o)
    # ---- telhado
    def agua(s, a, b, c, d, cores=('telha', 'telha2', 'telha3', 'telha', 'telha'), passo=.27, fila=.42, alto=.055, mat='telha', forro='madeira_e', galbo=0):
        """Uma água de telha colonial. a, b: beiral (esq, dir olhando de fora); c, d: cume (esq, dir).
        galbo: quanto (m) o meio da água desce, como no telhado antigo, mais em pé no cume e mais deitado no beiral."""
        a, b, c, d = map(Vector, (a, b, c, d)); L = (b - a).length; ux = (b - a).normalized(); meio0 = (a + b) / 2; meio1 = (c + d) / 2
        up = (meio1 - ux * (meio1 - meio0).dot(ux)) - meio0; H = up.length; uy = up.normalized(); n = ux.cross(uy); n = n if n.z > 0 else -n
        nf = max(1, round(H / fila)); nt = max(1, round(L / passo)); w = L / nt; SEG = 6; e = ESC['telha']
        ca, da = (c - a).dot(ux), (d - a).dot(ux); cai = lambda t: Vector((0, 0, -4 * galbo * t * (1 - t)))
        for f in range(nf):
            t0, t1 = f / nf, min(1, (f + 1.18) / nf); vs = []; fs = []; uv = []; cs = []
            l0, r0 = ca * t0, L + (da - L) * t0; l1, r1 = ca * t1, L + (da - L) * t1
            for i in range(nt):
                x0 = i * w
                if x0 + w < l0 + .02 or x0 > r0 - .02: continue
                cor = rgb(s.r.choice(cores)) * (1 + s.r.uniform(-.09, .09)); sob = s.r.uniform(0, .008); k0 = len(vs); ou = s.r.random()
                for q in range(SEG + 1):
                    u = q / SEG; h = alto * abs(math.sin(math.pi * u)) ** .7 if u < 1 else 0
                    for (t, l_, r_, dz) in ((t0, l0, r0, .045), (t1, l1, r1, .0)):
                        x = min(max(x0 + u * w, l_), r_); vs.append(a + ux * x + uy * (t * H) + n * (h + dz + sob) + cai(t)); cs.append(cor * (.8 if u in (0, 1) else 1.03))
                    # beirada da telha (espessura)
                    x = min(max(x0 + u * w, l0), r0); vs.append(a + ux * x + uy * (t0 * H) + n * (h + .008) + cai(t0)); cs.append(cor * .62)
                for q in range(SEG):
                    i0, i1 = k0 + q * 3, k0 + (q + 1) * 3
                    fs += [[i0, i1, i1 + 1, i0 + 1], [i0 + 2, i1 + 2, i1, i0]]
                    uv += [[(q * .05 + ou, 0), (q * .05 + .05 + ou, 0), (q * .05 + .05 + ou, fila / e), (q * .05 + ou, fila / e)], [(ou, 0)] * 4]
            if vs: s.bruto(vs, fs, uv, cor, mat, 0, True, cs)
        # forro e testeira
        z = n * -.03
        N = nf if galbo else 1; z = n * (-.06 if galbo else -.03)
        for k in range(N):
            t0, t1 = k / N, (k + 1) / N; q = [a.lerp(c, t0) + cai(t0), b.lerp(d, t0) + cai(t0), b.lerp(d, t1) + cai(t1), a.lerp(c, t1) + cai(t1)]
            s.bruto([v + z for v in q], [[3, 2, 1, 0], [0, 1, 2, 3]], [[(0, 0), (L / 2, 0), (L / 2, H / 2 / N), (0, H / 2 / N)]] * 2, forro, 'madeira', 0)
    def cumeeira(s, a, b, r=.14, cor='telha3', massa=None, galbo=0):
        """Capas de telha no cume. massa: cor da argamassa que aparece dos dois lados. galbo: acompanha a água curva."""
        a, b = Vector(a), Vector(b)
        if galbo:
            P = [a.lerp(b, k / 4) - Vector((0, 0, galbo * k * (4 - k) / 4)) for k in range(5)]
            for p, q in zip(P, P[1:]): s.cumeeira(p, q, r, cor, massa)
            return
        L = (b - a).length; n = max(1, round(L / .42)); d = (b - a) / n; q = d.to_track_quat('X', 'Z').to_euler()
        if massa:
            with s.em((a + b) / 2, math.degrees(q.z), math.degrees(q.x), math.degrees(q.y)): s.prisma(massa, [(-r * 1.55, -.05), (r * 1.55, -.05), (r * .9, r * .42), (-r * .9, r * .42)], L, (0, 0, 0), 'reboco', .02, 90)
        for k in range(n):
            with s.em(a + d * (k + .5), math.degrees(q.z), math.degrees(q.x), math.degrees(q.y)):
                pf = [(math.cos(t) * r, math.sin(t) * r * .8) for t in [math.pi * i / 6 for i in range(7)]]
                s.prisma(cor, pf, L / n * 1.1, (0, 0, 0), 'telha', .1, 90)
    def telhado2(s, x0, x1, y0, y1, zb, zc, eixo='x', beiral=.4, oitao=None, esp=.12, galbo=None, testeira='madeira_e', renda=None, calha=None, **k):
        """Duas águas. eixo: direção do cume. oitao: cor da parede triangular. testeira: tábua das pontas.
        renda: cor do lambrequim nos beirais. calha: cor da calha da frente, com o cano na quina."""
        if eixo == 'y':
            with s.em(rz=90): s.telhado2(y0, y1, -x1, -x0, zb, zc, 'x', beiral, oitao, esp, galbo, testeira, renda, calha, **k)
            return
        ym = (y0 + y1) / 2; i = (zc - zb) / (ym - y0); a, b = x0 - beiral, x1 + beiral; yb = y0 - beiral; zq = zb - beiral * i; g = min(.13, (zc - zq) * .04) if galbo is None else galbo
        zq += 4 * g * beiral / (ym - yb)   # levanta o beiral para a curva não descer abaixo do topo da parede
        s.agua((a, yb, zq), (b, yb, zq), (a, ym, zc), (b, ym, zc), galbo=g, **k); s.agua((b, y1 + beiral, zq), (a, y1 + beiral, zq), (b, ym, zc), (a, ym, zc), galbo=g, **k)
        barro = k.get('mat', 'telha') == 'telha' and L_MIN < x1 - x0
        s.cumeeira((a, ym, zc + .02), (b, ym, zc + .02), .15 if barro else .12, cor=(k.get('cores') or ['', '', 'telha3'])[2], massa='#cbbba0' if barro else None)
        cai = lambda t: -4 * g * t * (1 - t)
        if oitao:
            for x in (x0 + esp / 2, x1 - esp / 2):
                meio = [(y0 + (ym - y0) * t, zb - .02 + (zc - .04 - zb) * t + cai(t)) for t in (.33, .66)]
                s.prisma(oitao, [(y0, zb - .02), (y1, zb - .02)] + [(2 * ym - y, z) for y, z in meio] + [(ym, zc - .04)] + meio[::-1], esp, (x, 0, 0), 'reboco', 0, 90)
        for x in (a + .03, b - .03):
            for sg in (-1, 1):
                P = [(ym + sg * (ym - yb) * (1 - t), zq + (zc - zq) * t + cai(t) - .04) for t in (0, .34, .67, 1)]
                for (ya, za), (yc, zd) in zip(P, P[1:]): s.caixa(testeira, (.07, math.hypot(yc - ya, zd - za) + .02, .17), (x, (ya + yc) / 2, (za + zd) / 2), (math.degrees(math.atan2(zd - za, yc - ya)), 0, 0), bevel=0, var=.03)
        if renda:
            for y, e in ((yb, 1), (y1 + beiral, -1)): s.renda((a, y + .02 * e, zq - .02), (b, y + .02 * e, zq - .02), renda, fora=(0, -e, 0))
            for x in (a, b):
                for sg in (-1, 1): s.renda((x, ym + sg * (ym - yb), zq - .1), (x, ym, zc - .12), renda, g, fora=(-1 if x == a else 1, 0, 0))
        if calha: s.calha((a, yb, zq), (b, yb, zq), calha, y0)
    def telhado4(s, x0, x1, y0, y1, zb, zc, beiral=.4, galbo=None, calha=None, **k):
        """Quatro águas (cume no eixo mais comprido)."""
        if (y1 - y0) > (x1 - x0):
            with s.em(rz=90): s.telhado4(y0, y1, -x1, -x0, zb, zc, beiral, galbo, calha, **k)
            return
        ym = (y0 + y1) / 2; m = (y1 - y0) / 2; i = (zc - zb) / m; X0, X1, Y0, Y1 = x0 - beiral, x1 + beiral, y0 - beiral, y1 + beiral; z = zb - beiral * i; g = min(.13, (zc - z) * .04) if galbo is None else galbo; k['galbo'] = g
        z += 4 * g * beiral / (m + beiral)
        c0, c1 = min(x0 + m, (x0 + x1) / 2 - .001), max(x1 - m, (x0 + x1) / 2 + .001)
        s.agua((X0, Y0, z), (X1, Y0, z), (c0, ym, zc), (c1, ym, zc), **k); s.agua((X1, Y1, z), (X0, Y1, z), (c1, ym, zc), (c0, ym, zc), **k)
        s.agua((X1, Y0, z), (X1, Y1, z), (c1, ym, zc), (c1, ym, zc), **k); s.agua((X0, Y1, z), (X0, Y0, z), (c0, ym, zc), (c0, ym, zc), **k)
        cc = (k.get('cores') or ['', '', 'telha3'])[2]; barro = k.get('mat', 'telha') == 'telha' and L_MIN < x1 - x0; ms = '#cbbba0' if barro else None
        if c1 - c0 > .1: s.cumeeira((c0, ym, zc + .03), (c1, ym, zc + .03), .15 if barro else .12, cc, ms)
        for p, q in (((X0, Y0), c0), ((X0, Y1), c0), ((X1, Y0), c1), ((X1, Y1), c1)): s.cumeeira((p[0], p[1], z + .04), (q, ym, zc + .03), .13 if barro else .1, cc, ms, g)
        if calha: s.calha((X0, Y0, z), (X1, Y0, z), calha, y0)
    def renda(s, a, b, cor='branco', galbo=0, passo=.19, alto=.17, fora=(0, -1, 0)):
        """Lambrequim: tábua recortada em pontas, pendurada no beiral. fora: lado que aparece (com as duas faces, o LOD do
        Godot junta uma na outra e a renda some)."""
        a, b = Vector(a), Vector(b); n = max(3, round((b - a).length / passo)); vs = []; fs = []
        P = lambda u: a.lerp(b, u) - Vector((0, 0, 4 * galbo * u * (1 - u)))
        dentro = (b - a).cross(Vector((0, 0, -1))).dot(Vector(fora)) < 0
        for k in range(n):
            p, q, r = P(k / n), P((k + 1) / n), P((k + .5) / n); i = len(vs)
            vs += [p, q, q - Vector((0, 0, alto * .45)), r - Vector((0, 0, alto)), p - Vector((0, 0, alto * .45))]; f = [i, i + 1, i + 2, i + 3, i + 4]; fs.append(f[::-1] if dentro else f)
        s.bruto(vs, fs, [[(0, 0)] * 5] * len(fs), cor, 'pintado', 0)
    def calha(s, a, b, cor='zinco', parede=None):
        """Calha de meia-cana no beiral da frente e o cano que desce pela quina até o chão."""
        a, b = Vector(a), Vector(b); r = .075; pf = [(math.cos(t) * r, math.sin(t) * r) for t in [math.pi + math.pi * i / 5 for i in range(6)]]
        vs = [Vector((x, a.y - r * .6 + u, a.z - .02 + v)) for x in (a.x, b.x) for u, v in pf]; fs = []
        for k in range(5): f = [k, k + 1, k + 7, k + 6]; fs += [f, f[::-1]]
        s.bruto(vs, fs, [[(0, 0), (.1, 0), (.1, 2), (0, 2)]] * len(fs), cor, 'metal', 0, True)
        if parede is not None:
            x = b.x - .42; y = parede - .06; d = Vector((x, y, a.z - .42)) - Vector((x, a.y - r * .6, a.z - .08))
            s.caixa(cor, (.08, d.length, .08), Vector((x, a.y - r * .6, a.z - .08)) + d / 2, (math.degrees(math.atan2(d.z, d.y)), 0, 0), 'metal', 0); s.cil(cor, .045, a.z - .4, (x, y, 0), mat='metal', lados=6, tampa=False)
            for z in (.6, a.z - .7): s.caixa('ferro', (.13, .1, .04), (x, y, z), mat='metal', bevel=0)
    def chamine(s, x, y, z0, z1, w=.6, cor='tijolo', capa=TEL_CAPA):
        """Chaminé de tijolo: corpo, cinta, boca em degraus e o chapéu de telha apoiado em quatro pezinhos."""
        s.caixa(cor, (w, w, z1 - z0), (x, y, (z0 + z1) / 2), mat='pedra', sub=.45, var=.04)
        for q in (.02, .1): s.caixa('pedra_c', (w + .2 - q, w + .2 - q, .07), (x, y, z1 - .02 + q * .7), mat='pedra', bevel=0)
        s.caixa(cor, (w + .1, w + .1, .1), (x, y, z1 - .32), mat='pedra', bevel=0); s.caixa('#1d1712', (w * .62, w * .62, .02), (x, y, z1 + .1), mat='pintado', bevel=0)
        q = w / 2 - .02; h = z1 + .09
        for sx in (-1, 1):
            for sy in (-1, 1): s.caixa(cor, (.1, .1, .22), (x + sx * q, y + sy * q, h + .1), mat='pedra', bevel=0)
        e = q + .16; zb, zc = h + .19, h + .19 + w * .42; k = dict(cores=capa, passo=.2, fila=.26, alto=.04)
        s.agua((x - e, y - e, zb), (x + e, y - e, zb), (x - e, y, zc), (x + e, y, zc), **k); s.agua((x + e, y + e, zb), (x - e, y + e, zb), (x + e, y, zc), (x - e, y, zc), **k); s.cumeeira((x - e, y, zc + .01), (x + e, y, zc + .01), .08, capa[2])
        for sx in (-1, 1): s.prisma(cor, [(-e + .1, 0), (e - .1, 0), (0, zc - zb - .03)], .05, (x + sx * (e - .1), y, zb + .02), 'pedra', 0, 90)
    def mansarda(s, x, y, z, i, w=1.0, h=.95, cor='cal', jan='verde_e', mold='branco', **k):
        """Água-furtada: janelinha com telhado próprio saindo da água da frente. (y, z): pé da janela no telhado; i: inclinação dele."""
        zt = z + h; alto = w * .42; fundo = (h + alto) / i + .5
        with s.em((x, y, 0)):
            s.prisma(cor, [(0, z - .12), (h / i, zt), (0, zt)], w, (0, 0, 0), 'reboco', 0, 90); s.prisma(cor, [(-w / 2, 0), (w / 2, 0), (0, alto * .94)], .1, (0, .06, zt - .01), 'reboco', 0)
            s.janela(0, z + h * .52, w * .56, h * .62, 0, jan, mold, folhas=False)
            for sx in (-1, 1): s.caixa(mold, (.1, .1, h + .05), (sx * (w / 2 - .02), -.02, z + h / 2), mat='reboco', var=.02, bevel=0)
            s.telhado2(-w / 2, w / 2, -.02, fundo, zt, zt + alto, 'y', .16, testeira=mold, galbo=0, **{**dict(passo=.24, fila=.34), **k})
    def lanternim(s, x, y, z, w=1.1, d=1.1, h=.7, cor='madeira', mold='branco', galo=True, **k):
        """Torrezinha de ventilação no cume, com venezianas, telhado de quatro águas e galo dos ventos."""
        with s.em((x, y, 0)):
            s.caixa(cor, (w, d, h + .5), (0, 0, z + h / 2 - .2), bevel=0, var=.03)
            for sx in (-1, 1):
                for sy in (-1, 1): s.caixa(mold, (.12, .12, h + .4), (sx * w / 2, sy * d / 2, z + h / 2 - .15), var=.02, bevel=0)
            for rz, L, q in ((0, w, d), (90, d, w), (180, w, d), (-90, d, w)):
                with s.em(rz=rz):
                    s.caixa('#2a211b', (L * .74, .03, h * .66), (0, -q / 2 - .01, z + h * .52), mat='pintado', bevel=0)
                    for j in range(4): s.caixa(mold, (L * .74, .03, .09), (0, -q / 2 - .04, z + h * (.27 + .165 * j)), (32, 0, 0), bevel=0, var=.03)
            s.telhado4(-w / 2, w / 2, -d / 2 + .001, d / 2 - .001, z + h, z + h + w * .55, .2, galbo=0, **{**dict(passo=.22, fila=.3), **k}); zt = z + h + w * .55
            if galo:
                s.cil('ferro', .022, .85, (0, 0, zt), mat='metal', lados=6); s.esf('ouro', .07, (0, 0, zt + .16), mat='metal', seg=8, an=5)
                s.caixa('ferro', (.62, .025, .03), (0, 0, zt + .4), mat='metal', bevel=0); s.prisma('ferro', [(.3, -.07), (.44, 0), (.3, .07)], .025, (0, 0, zt + .4), 'metal')
                s.prisma('ferro', [(-.3, .1), (-.18, 0), (.08, 0), (.2, .14), (.22, .3), (.3, .27), (.22, .36), (.15, .38), (.08, .2), (-.12, .17), (-.24, .36), (-.34, .26)], .03, (0, 0, zt + .5), 'metal')
    def trepadeira(s, x, z, w, h, y=0, flor='#d0487e', n=130):
        """Primavera subindo a parede: ramos finos e folhas soltas, com as flores em cachos no alto."""
        r = s.r; vs = []; fs = []; cs = []
        for k in range(4): s.caixa('madeira_e', (.035, .03, h * r.uniform(.7, .95)), (x + (k - 1.5) * w * .16, y - .03, z + h * .42), (0, r.uniform(-14, 14), 0), bevel=0)
        for k in range(n):
            u = r.random() ** .7; larg = w * (.22 + .78 * u) / 2; px = x + r.uniform(-larg, larg); pz = z + h * u * r.uniform(.88, 1.06); py = y - r.uniform(.04, .1 + .14 * u); fl = flor and u > .45 and r.random() < .42
            c = rgb(flor if fl else r.choice(['folha', 'folha_c', '#547a33'])) * r.uniform(.78, 1.12); t = r.uniform(.09, .15); a = r.random() * 6.28; e1 = Vector((math.cos(a), -.35, math.sin(a))) * t; e2 = Vector((-math.sin(a), -.35, math.cos(a))) * t * .62; p = Vector((px, py, pz)); i = len(vs)
            vs += [p - e1, p + e2, p + e1, p - e2]; cs += [c * .8, c, c * 1.12, c]; fs.append([i, i + 1, i + 2, i + 3])
        s.bruto(vs, fs, [[(0, 0)] * 4] * len(fs), 'folha', 'folha_a', 0, False, cs)   # folha_a: sem verso, balança com o vento
    # ---- arquitetura (parede em y = 0, olhando para -Y)
    def corpo(s, w, d, h, cor, base='pedra_e', hb=.35, z0=0, quinas=None, barrado=None, cy=0):
        """Paredes de reboco com base e, se pedir, cunhais e barrado pintado."""
        s.caixa(cor, (w, d, h), (0, cy, z0 + h / 2), mat='reboco', var=0, sub=.55)
        if base: s.caixa(base, (w + .1, d + .1, hb), (0, cy, z0 + hb / 2), mat='pedra', var=.03, sub=.6)
        if barrado:
            s.caixa(barrado, (w + .05, d + .05, .5), (0, cy, z0 + (hb if base else 0) + .25), mat='reboco', var=0, sub=.6)
        if quinas:
            for sx in (-1, 1):
                for sy in (-1, 1): s.caixa(quinas, (.3, .3, h - hb - .02), (sx * (w / 2 - .1), cy + sy * (d / 2 - .1), z0 + hb / 2 + h / 2), mat='reboco', var=0, sub=.7)
                n = max(3, round((h - hb) / .4)); a = (h - hb) / n   # pedras do cunhal da frente, uma larga e uma estreita
                for k in range(n): e = .27 if k % 2 else .4; s.caixa(quinas, (e, .335, a - .045), (sx * (w / 2 + .058 - e / 2), cy - d / 2 + .1, z0 + hb + a * (k + .5)), mat='reboco', var=.035, bevel=.02)
    def janela(s, x, z, w=.8, h=1.1, y=0, cor='verde_e', mold='branco', arco=False, folhas=True, floreira=False, vidros=2):
        """z = centro. Fica encostada na parede em y."""
        with s.em((x, y, z)):
            s.caixa('vidro', (w, .05, h), (0, -.015, 0), mat='janela', bevel=0, var=.03); t = .09
            if arco:
                n = 10; s.prisma('vidro', [(math.cos(math.pi * i / n) * w / 2, h / 2 + math.sin(math.pi * i / n) * w / 2) for i in range(n + 1)], .05, (0, -.015, 0), 'janela'); s.arco(mold, w / 2, w / 2 + t, .12, (0, -.05, h / 2), 'reboco')
            else: s.caixa(mold, (w + 2 * t + .06, .15, t * 1.1), (0, -.06, h / 2 + t / 2), mat='reboco', var=.02)
            s.caixa(mold, (w + 2 * t + .12, .2, t), (0, -.08, -h / 2 - t / 2), mat='reboco', var=.02)
            if not arco and w > .5:   # sobreverga e mãos-francesas do peitoril
                s.caixa(mold, (w + 2 * t + .2, .24, .05), (0, -.09, h / 2 + t + .05), mat='reboco', var=.02, bevel=0)
                for sx in (-1, 1): s.caixa(mold, (.08, .13, .13), (sx * w * .42, -.05, -h / 2 - t - .06), mat='reboco', var=.02, bevel=0)
            for sx in (-1, 1): s.caixa(mold, (t, .12, h), (sx * (w / 2 + t / 2), -.05, 0), mat='reboco', var=.02)
            for k in range(1, vidros): s.caixa(mold, (.04, .06, h), (-w / 2 + w * k / vidros, -.04, 0), mat='pintado', bevel=0)
            for zz in (-.17, .17): s.caixa(mold, (w, .06, .035), (0, -.04, zz * h), mat='pintado', bevel=0)
            if folhas:
                for sx in (-1, 1):
                    f = w * .48
                    with s.em((sx * (w / 2 + t + f / 2 + .02), -.05, 0), sx * -7):
                        s.caixa(cor, (f, .045, h + .04), (0, 0, 0), var=.04)
                        for k in range(7): s.caixa(rgb(cor) * .8, (f * .76, .03, .05), (0, -.03, -h * .4 + k * h * .133), (22, 0, 0), bevel=0, var=.03)
            if floreira: s.floreira(0, -.16, -h / 2 - .2, w + .1)
    def floreira(s, x, y, z, w):
        s.caixa('madeira', (w, .24, .2), (x, y, z))
        for k in range(int(w / .13)):
            px = x - w / 2 + .1 + k * .13; s.esf(s.r.choice(['folha', 'folha_c']), .1, (px, y + s.r.uniform(-.04, .04), z + .13), (1, 1, .8), seg=6, an=5, var=.1)
            if s.r.random() < .8: s.esf(s.r.choice(['#d9453a', '#e58fb0', '#f2c14e', '#f6eee0', '#c9486a']), .055, (px + .03, y - .05, z + .22), seg=6, an=4)
    def porta(s, x, z=0, w=1.0, h=2.0, y=0, cor='madeira', mold='branco', dupla=False, vidro=False, arco=False, degrau=True):
        """z = soleira."""
        with s.em((x, y, z)):
            t = .11; n = 2 if dupla else 1; f = w / n
            for k in range(n):
                cx = -w / 2 + f * (k + .5); s.caixa(cor, (f - .015, .07, h), (cx, -.02, h / 2), var=.03)
                for zz, hh in ((.24, .3), (.66, .42)):
                    if vidro and zz > .5: s.caixa('vidro', (f * .66, .03, h * hh), (cx, -.055, h * zz), mat='janela', bevel=0)
                    else: s.caixa(rgb(cor) * 1.16, (f * .66, .05, h * hh), (cx, -.045, h * zz), var=.03, bevel=.02)
                s.esf('ouro', .035, (cx + (f * .4 if k == 0 else -f * .4), -.09, h * .47), mat='metal', seg=7, an=5)
            for sx in (-1, 1): s.caixa(mold, (t, .16, h), (sx * (w / 2 + t / 2), -.05, h / 2), mat='reboco', var=.02)
            if arco:
                m = 10; s.prisma('vidro', [(math.cos(math.pi * i / m) * w / 2, h + math.sin(math.pi * i / m) * w / 2) for i in range(m + 1)], .05, (0, -.015, 0), 'janela'); s.arco(mold, w / 2, w / 2 + t, .16, (0, -.05, h), 'reboco')
            else: s.caixa(mold, (w + 2 * t + .08, .19, t), (0, -.06, h + t / 2), mat='reboco', var=.02)
            if degrau: s.caixa('pedra_c', (w + .5, .5, max(.12, z * .6)), (0, -.28, -z + max(.12, z * .6) / 2), mat='pedra')
    def cornija(s, w, z, cor='branco', y=0, prof=.18, h=.16):
        s.caixa(cor, (w, prof, h * .5), (0, y - prof / 2 + .03, z), mat='reboco', var=0); s.caixa(cor, (w + .1, prof * 1.6, h * .4), (0, y - prof * .8 + .05, z + h * .42), mat='reboco', var=0)
    def toldo(s, x, z, w, prof, c1, c2, y=0, desce=.45):
        """Toldo listrado com babado."""
        n = max(4, int(w / .32)); L = math.hypot(prof, desce); a = math.degrees(math.atan2(desce, prof))
        for k in range(n):
            c = c1 if k % 2 == 0 else c2; cx = x - w / 2 + w * (k + .5) / n
            s.caixa(c, (w / n, L, .035), (cx, y - prof / 2, z - desce / 2), (a, 0, 0), 'pintado', 0, .02); s.cil(c, w / n / 2, .03, (cx, y - prof + .01, z - desce - .1), (90, 0, 0), 'pintado', 10); s.caixa(c, (w / n, .03, .12), (cx, y - prof, z - desce - .05), mat='pintado', bevel=0, var=.02)
        for sx in (-1, 1): s.caixa('ferro', (.03, prof, .03), (x + sx * (w / 2 - .05), y - prof / 2, z - desce - .02), mat='metal', bevel=0)
    def placa(s, t, x, z, w, h, cor='madeira_e', letra='creme', y=0, tam=None, mold='ouro'):
        s.caixa(mold, (w + .1, .06, h + .1), (x, y - .04, z), var=.02); s.caixa(cor, (w, .08, h), (x, y - .055, z), var=.02); s.texto(t, tam or h * .72, letra, (x, y - .1, z + h * .03), larg=w * .9)
    def lampiao(s, x, z, y=0):
        s.caixa('ferro', (.04, .32, .04), (x, y - .16, z + .22), mat='metal', bevel=0); s.caixa('ferro', (.2, .2, .04), (x, y - .32, z + .16), mat='metal'); s.caixa('#ffe3a0', (.14, .14, .22), (x, y - .32, z + .03), mat='janela', bevel=0); s.caixa('ferro', (.18, .18, .03), (x, y - .32, z - .1), mat='metal')
    # ---- miudezas
    def barril(s, x, y, z=0, r=.27, h=.7, cor='madeira'):
        n = 14; pf = [(r * .84, 0), (r * .97, h * .25), (r, h * .5), (r * .97, h * .75), (r * .84, h), (0, h - .02)]; s.torno(cor, pf, (x, y, z), 'madeira', n)
        for q, k in ((.16, .94), (.8, .955)): s.torno('ferro', [(r * k + .012, h * q), (r * k + .018, h * q + .06)], (x, y, z), 'metal', n)
    def saco(s, x, y, z=0, cor='#c9ae7c', e=1.0, rz=0):
        s.esf(cor, .27 * e, (x, y, z + .24 * e), (1, .72, .98), 'reboco', 10, 8, ruga=.03, rot=(0, 0, rz)); s.esf(cor, .1 * e, (x, y, z + .5 * e), (1.1, .8, .8), 'reboco', 8, 5)
    def caixote(s, x, y, z=0, w=.6, h=.42, cheio=None, rz=0):
        with s.em((x, y, z), rz):
            for sy in (-1, 1):
                for k in range(3): s.caixa('madeira_c', (w, .03, h / 3 - .02), (0, sy * w * .36, h * (k + .5) / 3), var=.1)
            for sx in (-1, 1):
                for k in range(3): s.caixa('madeira_c', (.03, w * .7, h / 3 - .02), (sx * w * .48, 0, h * (k + .5) / 3), var=.1)
            s.caixa('madeira_e', (w * .94, w * .68, .03), (0, 0, h * .6 if cheio else .03), bevel=0)
            if cheio:
                for i in range(5):
                    for j in range(3): s.esf(cheio, w * .1, (-w * .37 + i * w * .185, -w * .22 + j * w * .22, h * .72 + s.r.uniform(0, .05)), seg=7, an=5, var=.12)
    def vaso(s, x, y, z=0, r=.2, flor=None, alto=.35):
        s.torno('terracota', [(r * .65, 0), (r, alto * .85), (r * 1.12, alto * .85), (r * 1.12, alto), (r * .9, alto), (0, alto * .92)], (x, y, z), 'telha', 12)
        for k in range(9):
            a = k * 2.4; q = r * .75 * math.sqrt(k / 9); s.esf(s.r.choice(['folha', 'folha_c']), r * .55, (x + math.cos(a) * q, y + math.sin(a) * q, z + alto + r * .4), (1, 1, .9), seg=7, an=5, var=.12)
            if flor: s.esf(flor, r * .24, (x + math.cos(a) * q * 1.3, y + math.sin(a) * q * 1.3, z + alto + r * .85), seg=6, an=4, var=.1)
    def banco(s, x, y, rz=0, w=1.5, cor='madeira_c'):
        with s.em((x, y, 0), rz):
            for k in range(3): s.caixa(cor, (w, .12, .045), (0, -.16 + k * .14, .44))
            for k in range(2): s.caixa(cor, (w, .035, .12), (0, .2 + k * .025, .62 + k * .16), (-10, 0, 0))
            for sx in (-1, 1): s.caixa('ferro', (.06, .4, .06), (sx * w * .4, 0, .38), mat='metal'); s.caixa('ferro', (.06, .06, .4), (sx * w * .4, -.17, .2), mat='metal'); s.caixa('ferro', (.06, .06, .9), (sx * w * .4, .19, .45), (-6, 0, 0), 'metal')
    def mastro(s, x, y, h, faixas, w=1.3, z=0):
        s.cil('#d9d6cc', .05, h, (x, y, z), mat='metal', r2=.035, lados=8); s.esf('ouro', .09, (x, y, z + h), mat='metal', seg=8, an=6); s.cil('pedra_c', .35, .25, (x, y, z), mat='pedra', lados=8, suave=False)
        s.bandeira((x + .04, y, z + h - .15), w, faixas)
    def bandeira(s, pos, w, faixas):
        """faixas: função (u, v) -> cor, com u, v de 0 a 1 (v para baixo)."""
        nx, ny = 22, 16; h = w * .68; vs = []; cs = []; fs = []; uv = []
        for j in range(ny):
            for i in range(nx):
                for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    u, v = a / nx, b / ny; vs.append((u * w, math.sin(u * 7 + v) * .07 * u, -v * h - .06 * u * u)); cs.append(rgb(faixas((i + .5) / nx, (j + .5) / ny)))
                k = len(vs) - 4; fs += [[k + 3, k + 2, k + 1, k], [k, k + 1, k + 2, k + 3]]; uv += [[(0, 0)] * 4] * 2
        with s.em(pos): s.bruto(vs, fs, uv, 'branco', 'pintado', 0, False, cs)
    # ---- fechar o modelo
    def malha(s, ao=True, chao=True, forca=.5, alcance=1.5, raios=20):
        mats = sorted({p[4] for p in s.p}); vs = []; fs = []; uv = []; cs = []; mi = []; su = []
        for v, f, u, c, m, sv in s.p:
            n = len(vs); vs += v; cs += list(c)
            for a, b in zip(f, u): fs.append([i + n for i in a]); uv.append(b); mi.append(mats.index(m)); su.append(sv)
        me = bpy.data.meshes.new(s.nome); me.from_pydata([v[:] for v in vs], [], fs); me.update()
        ul = me.uv_layers.new(name='UVMap'); ul.data.foreach_set('uv', [x for u in uv for q in u for x in q])
        me.polygons.foreach_set('material_index', mi); me.polygons.foreach_set('use_smooth', su)
        for m in mats: me.materials.append(material(m))
        cor = np.array([cs[l.vertex_index] for l in me.loops])
        if ao:
            ext = [Vector((-60, -60, -.01)), Vector((60, -60, -.01)), Vector((60, 60, -.01)), Vector((-60, 60, -.01))] if chao else []
            bvh = BVHTree.FromPolygons([v[:] for v in vs] + ext, fs + ([[len(vs), len(vs) + 1, len(vs) + 2, len(vs) + 3]] if chao else []))
            rd = random.Random(1); dirs = []
            for i in range(raios):
                z = math.sqrt((i + .5) / raios); a = i * 2.39996; r = math.sqrt(1 - z * z); dirs.append((math.cos(a) * r, math.sin(a) * r, z))
            memo = {}; nl = me.corner_normals; k = np.empty(len(me.loops))
            for i, l in enumerate(me.loops):
                n = nl[i].vector; ch = (l.vertex_index, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if ch not in memo:
                    o = me.vertices[l.vertex_index].co + n * .02; q = n.to_track_quat('Z', 'X'); t = 0
                    for d in dirs:
                        h = bvh.ray_cast(o, q @ Vector(d), alcance)
                        if h[0] is not None: t += 1 - h[3] / alcance
                    memo[ch] = max(.22, 1 - t / raios)
                k[i] = memo[ch]
            f = 1 - forca * (1 - k); cor = cor * np.stack([f ** .85, f, f ** 1.05], 1)
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); at.data.foreach_set('color', np.hstack([np.clip(cor, 0, 1), np.ones((len(cor), 1))]).ravel())
        o = bpy.data.objects.new(s.nome, me); bpy.context.collection.objects.link(o); return o

def material(nome):
    m = bpy.data.materials.get(nome)
    if m: return m
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .85
    vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'Col'; g = nt.nodes.new('ShaderNodeGamma'); g.inputs[1].default_value = 2.2; nt.links.new(vc.outputs[0], g.inputs[0]); s = g.outputs[0]
    if PREVIA and nome in ESC:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(TEXT + nome + '.png', check_existing=True); mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1
        nt.links.new(s, mx.inputs[6]); nt.links.new(t.outputs[0], mx.inputs[7]); s = mx.outputs[2]
    nt.links.new(s, b.inputs['Base Color']); return m
PREVIA = False

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def exportar(o, arq):
    os.makedirs(os.path.dirname(arq), exist_ok=True); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', use_selection=True, export_yup=True, export_vertex_color='ACTIVE', export_animations=False, export_materials='EXPORT', export_image_format='NONE')

def previa(obs, arq, passo=9, cols=4, orto=None, res=1800, prop=.62):
    sc = bpy.context.scene
    for i, o in enumerate(obs): o.location = ((i % cols) * passo, -(i // cols) * passo * 1.25, 0)
    lin = (len(obs) - 1) // cols + 1
    bpy.ops.mesh.primitive_plane_add(size=300, location=(0, 0, 0)); ch = bpy.context.active_object; mc = bpy.data.materials.new('ch'); mc.use_nodes = True; mc.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.23, .33, .05, 1); ch.data.materials.append(mc)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.7, .82, .95, 1); bg.inputs[1].default_value = .75
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sc.collection.objects.link(s); s.data.energy = 3.4; s.data.color = (1, .95, .85); s.rotation_euler = (.75, -.35, -.5)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = orto or cols * passo * 1.08
    p, y = math.radians(42), math.radians(18); d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p))); al = Vector(((cols - 1) * passo / 2, -(lin - 1) * passo * 1.25 / 2, 1.8)); c.location = al + d * 120; c.data.clip_end = 400; c.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 14; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = res; sc.render.resolution_y = int(res * prop); sc.render.filepath = arq; bpy.ops.render.render(write_still=True)
