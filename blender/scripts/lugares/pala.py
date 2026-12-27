# Pala (poncho) dos moradores: o pano é medido sobre o corpo de braços abaixados (pose "parado"), então apoia nos ombros e
# cobre as mangas; depois volta para a pose de descanso com os pesos do corpo que está embaixo, bem alisados, e assim
# acompanha braços, barriga e pernas nas animações. Usado por pessoas.py.
import math
import bpy, bmesh
import numpy as np
from PIL import Image
from scipy import ndimage
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

SEG, ANEIS = 72, 22
OSSOS = ['hips', 'spine', 'chest', 'upperarm.l', 'upperarm.r', 'lowerarm.l', 'lowerarm.r', 'upperleg.l', 'upperleg.r']

def rgb(c): return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float)
def suave(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def poses(arm, acao='parado', quadro=1):
    """Matriz de cada osso: descanso -> pose da ação."""
    arm.data.pose_position = 'POSE'; ad = arm.animation_data or arm.animation_data_create()
    ad.action = bpy.data.actions[acao]
    if hasattr(ad, 'action_slot') and ad.action.slots: ad.action_slot = ad.action.slots[0]
    bpy.context.scene.frame_set(quadro); bpy.context.view_layer.update()
    r = {b.name: np.array(b.matrix @ b.bone.matrix_local.inverted()) for b in arm.pose.bones}
    arm.animation_data_clear()
    for b in arm.pose.bones: b.matrix_basis = Matrix.Identity(4)
    arm.data.pose_position = 'REST'; bpy.context.view_layer.update()
    return r

def textura(arq, base, barra, tam=512):
    """u dá a volta no corpo, v desce da gola à barra: fundo de lã, listras finas em grupos e barra larga."""
    b, l = rgb(base), rgb(barra); claro = b + (255 - b) * .28; escuro = b * .62
    v = np.linspace(0, 1, tam); cor = np.tile(b, (tam, 1))
    def faixa(a, z, c): cor[(v >= a) & (v < z)] = c
    faixa(0, .05, l)                                                  # vivo da gola
    for c0 in (.42, .66):
        faixa(c0, c0 + .016, escuro); faixa(c0 + .026, c0 + .062, l); faixa(c0 + .072, c0 + .088, claro); faixa(c0 + .098, c0 + .114, escuro)
    faixa(.86, .875, claro); faixa(.89, 1.01, l)
    im = np.repeat(cor[:, None], tam, 1)
    y, x = np.mgrid[:tam, :tam]
    im *= (np.where((x // 3 + y // 3) % 2 == 0, .93, 1.0) * (.97 + .03 * np.sin(y * 1.05)))[..., None]      # trama
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(arq, quality=90)

def soltar_camisa(ob, camisa):
    """No Juca, parte da camisa está presa ao osso da cabeça, que o jogo aumenta: os ombros cresciam e furavam o pala.
    Passa esse peso para os outros ossos do ponto (ou para o peito)."""
    me = ob.data; uv = me.uv_layers.active.data; so = {}
    for f in me.polygons:
        m = sum((uv[i].uv for i in f.loop_indices), Vector((0, 0))) / len(f.loop_indices)
        c = f.material_index == 0 and camisa(m.x, m.y)
        for i in f.vertices: so[i] = so.get(i, True) and c
    cab = ob.vertex_groups['head']; peito = ob.vertex_groups['chest']
    for v in me.vertices:
        if not so.get(v.index): continue
        g = {x.group: x.weight for x in v.groups}; h = g.pop(cab.index, 0)
        if h <= 0: continue
        cab.remove([v.index]); t = sum(g.values())
        if t < .15: g[peito.index] = g.get(peito.index, 0) + h; t = sum(g.values())
        for i, w in g.items(): ob.vertex_groups[i].add([v.index], w / t, 'REPLACE')

def fazer(ob, M, cores, arq, roupa_solta, camisa, curto=False, folga=.016):
    """Cria o objeto do pala para o corpo `ob` (malha em pose de descanso). M = poses(arm). roupa_solta(u, v): lenço, que fica por cima."""
    me = ob.data; grupos = [g.name for g in ob.vertex_groups]; uv = me.uv_layers.active.data
    W = np.zeros((len(me.vertices), len(grupos))); co = np.array([v.co[:] for v in me.vertices])
    for v in me.vertices:
        for g in v.groups: W[v.index, g.group] = g.weight
    W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
    Ms = np.array([M[g] for g in grupos]); T = np.einsum('vg,gij->vij', W, Ms)
    pos = np.einsum('vij,vj->vi', T, np.c_[co, np.ones(len(co))])[:, :3]
    ic = grupos.index('head'); ignora = [grupos.index(g) for g in grupos if g.startswith(('head', 'hand', 'wrist', 'lowerleg', 'foot', 'toes'))]
    faces = []
    for f in me.polygons:
        if W[list(f.vertices)][:, ic].mean() > .5: continue
        m = sum((uv[i].uv for i in f.loop_indices), Vector((0, 0))) / len(f.loop_indices)
        if f.material_index == 0 and roupa_solta(m.x, m.y) and f.center.z > .72: continue
        faces.append(f.vertices[:])
    bvh = BVHTree.FromPolygons([Vector(p) for p in pos], faces)
    # a camisa dos ombros fica toda debaixo do pano: sai da malha (só fica a que aparece no V da gola)
    tirar = set()
    for f in me.polygons:
        c = pos[list(f.vertices)].mean(0)
        if f.material_index or c[2] < .745 or abs(math.atan2(c[0], -c[1])) < .5: continue
        m = sum((uv[i].uv for i in f.loop_indices), Vector((0, 0))) / len(f.loop_indices)
        if camisa(m.x, m.y): tirar.add(f.index)
    # raio do corpo por ângulo e altura (de fora para dentro)
    zt, zg, zb = .935, .885, .40; nz = 66      # alto da gola (escondido no lenço), pé da gola, fim
    zs = np.linspace(zt, zb, nz); ang = np.arange(SEG) / SEG * math.tau      # ang 0 = frente (-Y)
    R = np.full((nz, SEG), .07)
    for j, z in enumerate(zs):
        for k, a in enumerate(ang):
            d = Vector((math.sin(a), -math.cos(a), 0)); h = bvh.ray_cast(Vector((0, 0, z)) + d * .9, -d, .9)
            if h[0] is not None: R[j, k] = max(.07, math.hypot(h[0].x, h[0].y))
    R = ndimage.maximum_filter(R, size=(5, 5), mode=('nearest', 'wrap')); R = ndimage.gaussian_filter1d(R, 2.2, axis=1, mode='wrap')
    R = np.maximum.accumulate(R, 0)                                    # o pano cai reto: nunca volta para dentro
    queda = np.clip((zg - zs) / (zg - .5), 0, 1.2)[:, None]
    R = ndimage.gaussian_filter1d(R, 1.4, axis=0, mode='nearest') + folga + .05 * queda ** 1.6
    # gola justa: do pescoço (debaixo do lenço) o pano desce em rampa até a ponta do ombro
    R = np.minimum(R, (.088 + .27 * (np.clip(zg - zs, 0, 1) / .10) ** 1.25)[:, None])
    R = ndimage.gaussian_filter1d(R, 1.5, axis=0, mode='nearest')
    # barra mais curta sobre os braços (as mãos aparecem) e comprida na frente e atrás
    frente = np.abs(np.cos(ang)) ** 1.4
    barra = (.655 - .05 * frente) if curto else (.60 - .125 * frente)
    V = np.zeros((ANEIS, SEG, 3)); vv = np.zeros((ANEIS, SEG))
    for k, a in enumerate(ang):
        # gola em V na frente
        dv = min(a, math.tau - a); z0 = zt - (.165 if not curto else .14) * max(0, 1 - dv / .42)
        z = np.linspace(z0, barra[k], 200); r = np.interp(-z, -zs, R[:, k])
        s = np.r_[0, np.cumsum(np.hypot(np.diff(z), np.diff(r)))]; t = np.linspace(0, s[-1], ANEIS)
        zz = np.interp(t, s, z); rr = np.interp(t, s, r); q = t / s[-1]
        rr = rr * (1 + .035 * suave(.45, 1, q) * math.sin(a * 9 + .6)) + .012 * suave(.5, 1, q) * math.sin(a * 5 + 1)      # dobras
        V[:, k] = np.c_[np.sin(a) * rr, -np.cos(a) * rr, zz]; vv[:, k] = q
    # pesos: do corpo mais próximo, alisados no pano
    kd = KDTree(len(pos)); usados = sorted({i for f in faces for i in f})
    for i in usados: kd.insert(Vector(pos[i]), i)
    kd.balance()
    P = np.zeros((ANEIS, SEG, len(grupos)))
    for j in range(ANEIS):
        for k in range(SEG):
            for _, i, d in kd.find_n(Vector(V[j, k]), 6): P[j, k] += W[i] / (d + .01)
    P[..., ignora] = 0
    for l in 'lr': P[..., grupos.index('chest')] += P[..., grupos.index('lowerarm.' + l)] * .4; P[..., grupos.index('upperarm.' + l)] += P[..., grupos.index('lowerarm.' + l)] * .6; P[..., grupos.index('lowerarm.' + l)] = 0
    P /= np.maximum(P.sum(2, keepdims=True), 1e-6)
    P = ndimage.gaussian_filter(P, (2.5, 3.5, 0), mode=('nearest', 'wrap', 'nearest'))
    P[P < .02] = 0; P /= P.sum(2, keepdims=True)
    # quatro ossos por vértice, como no glTF
    ordem = np.sort(P, 2)[..., -4][..., None]; P = np.where(P >= ordem, P, 0); P /= P.sum(2, keepdims=True)
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in tirar], context='FACES'); bm.to_mesh(me); bm.free()
    vs = []; ps = []; uvs = []; fs = []; dentro = []
    def ponto(p, w, u, v): vs.append(p); ps.append(w); uvs.append((u, 1 - v)); return len(vs) - 1
    idx = np.array([[ponto(V[j, k % SEG], P[j, k % SEG], k / SEG * 6, vv[j, k % SEG]) for k in range(SEG + 1)] for j in range(ANEIS)])
    for j in range(ANEIS - 1):
        for k in range(SEG): fs.append((idx[j, k], idx[j + 1, k], idx[j + 1, k + 1], idx[j, k + 1]))
    # franja: fios que caem da barra, presos aos mesmos ossos
    for k in range(SEG):
        a, b = V[-1, k], V[-1, (k + 1) % SEG]; w = P[-1, k]; m = (a + b) / 2; l = .05 + .008 * math.sin(k * 2.3)
        i = [ponto(p, w, 0, .95) for p in (a * .9 + b * .1, m * .92 + np.array([0, 0, m[2] * .08]) * 1 + (a - m) * .45 - [0, 0, l], m * .92 + np.array([0, 0, m[2] * .08]) + (b - m) * .45 - [0, 0, l], a * .1 + b * .9)]
        fs.append((i[0], i[1], i[2], i[3]))
    # avesso: mesma malha um dedo para dentro, virada ao contrário
    n0 = len(vs); eixo = np.array([1, 1, 0])
    for i in range(n0): vs.append(vs[i] - eixo * vs[i] / max(1e-6, np.linalg.norm(vs[i] * eixo)) * .006); ps.append(ps[i]); uvs.append(uvs[i])
    fs += [tuple(i + n0 for i in f[::-1]) for f in fs]
    vs = np.array(vs); ps = np.array(ps)
    inv = np.linalg.inv(np.einsum('vg,gij->vij', ps, Ms)); desc = np.einsum('vij,vj->vi', inv, np.c_[vs, np.ones(len(vs))])[:, :3]
    mp = bpy.data.meshes.new('pala'); mp.from_pydata([tuple(p) for p in desc], [], [tuple(int(i) for i in f) for f in fs]); mp.update()
    ul = mp.uv_layers.new(name=me.uv_layers.active.name); cl = mp.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    for l in mp.loops: ul.data[l.index].uv = uvs[l.vertex_index]; cl.data[l.index].color = (1, 1, 1, 1)
    for f in mp.polygons: f.use_smooth = True
    textura(arq, *cores)
    mt = bpy.data.materials.new('pala_' + ob.name); mt.use_nodes = True
    tx = mt.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(arq)
    bs = mt.node_tree.nodes['Principled BSDF']; mt.node_tree.links.new(tx.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .95
    mp.materials.append(mt)
    op = bpy.data.objects.new('pala', mp); bpy.context.collection.objects.link(op)
    for g in grupos: op.vertex_groups.new(name=g)
    for i, w in enumerate(ps):
        for g in np.nonzero(w)[0]: op.vertex_groups[int(g)].add([i], float(w[g]), 'REPLACE')
    return op
