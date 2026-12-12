import bpy, bmesh, sys, math, json, numpy as np
sys.path.insert(0,'/tmp/casas')
from render import render
from mathutils import Vector, Matrix
bpy.ops.wm.open_mainfile(filepath='/tmp/casas/p1.blend')
CHAO = -0.195          # altura do modelo que vira o chão (o pé fica enterrado um pouco)
S = 12.0               # metros por unidade do modelo
LESTE = 3.3            # parede leste no x local da casa (mundo x 29,8)
FUNDO = 3.3            # fundos no y local (mundo z 3,7)
def mat(nome, cor, rug=.85):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    h = cor.lstrip('#'); c = [int(h[i:i+2],16)/255 for i in (0,2,4)]
    c = [x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c]
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rug
    return m
M = {'mold': mat('casa_moldura', '#7A5232'), 'vid': mat('casa_vidro', '#22302F', .35), 'ven': mat('casa_veneziana', '#5C3B24'),
     'porta': mat('casa_porta', '#5E7A58'), 'ferro': mat('casa_ferro', '#2B2B2B', .5)}
JAN = {  # x, z centro, largura, altura (unidades do modelo, antes da escala), no verso (+Y)
 'casa_n1': {'jan': [(0.832, -0.10, .13, .105), (0.544, -0.10, .14, .105)], 'porta': (0.694, .10)},
 'casa_n2': {'jan': [(0.195, -0.10, .16, .105), (-0.078, -0.10, .095, .105), (-0.173, -0.10, .085, .105)], 'porta': (0.042, .10)},
 'casa_n3': {'jan': [(-0.488, 0.022, .13, .085), (-0.671, 0.022, .10, .085), (-0.491, -0.105, .135, .11), (-0.913, -0.105, .085, .105)], 'porta': (-0.699, .12)},
}
def caixa(bm, mat_i, c, t):
    r = bmesh.ops.create_cube(bm, size=1)
    for v in r['verts']:
        v.co = Vector((c[0] + v.co.x * t[0], c[1] + v.co.y * t[1], c[2] + v.co.z * t[2]))
    for f in {f for v in r['verts'] for f in v.link_faces}:
        f.material_index = mat_i
def parede_y(obj, x, z):
    ok, loc, nor, idx = obj.ray_cast(Vector((x, 1.0, z)), Vector((0, -1, 0)))
    return loc.y if ok else None
saida = {}
for nome in ('casa_n1', 'casa_n2', 'casa_n3'):
    o = bpy.data.objects[nome]
    base_mats = len(o.data.materials)
    for k in ('mold', 'vid', 'ven', 'porta', 'ferro'):
        o.data.materials.append(M[k])
    idx = {k: base_mats + i for i, k in enumerate(('mold', 'vid', 'ven', 'porta', 'ferro'))}
    bm = bmesh.new(); bm.from_mesh(o.data)
    d = .004   # espessura (unidades do modelo)
    for (x, zc, w, h) in JAN[nome]['jan']:
        ys = [parede_y(o, x + dx, zc + dz) for dx in (-w/3, 0, w/3) for dz in (-h/3, h/3)]
        ys = [y for y in ys if y is not None]
        y = max(ys) + .002
        caixa(bm, idx['vid'], (x, y + d/2, zc), (w * .62, d, h * .8))
        for (cx, cz, tw, th) in [(x, zc + h*.42, w*.7, .008), (x, zc - h*.42, w*.74, .01), (x - w*.33, zc, .008, h*.84), (x + w*.33, zc, .008, h*.84),
                                 (x, zc, .005, h*.8), (x, zc, w*.62, .005)]:
            caixa(bm, idx['mold'], (cx, y + d, cz), (tw, d*1.6, th))
        for s in (-1, 1):   # venezianas abertas, cobrindo a mancha borrada das laterais
            caixa(bm, idx['ven'], (x + s * (w*.33 + w*.17), y + d/2, zc), (w*.32, d, h*.86))
            for k in range(4):
                caixa(bm, idx['mold'], (x + s * (w*.33 + w*.17), y + d*1.3, zc - h*.3 + k * h*.2), (w*.3, d*.6, .004))
    # porta dos fundos (verde, como a da frente), do chão até ~1,9 m
    x, w = JAN[nome]['porta']
    zt = CHAO + .165
    ys = [parede_y(o, x + dx, z) for dx in (-w/3, 0, w/3) for z in (CHAO + .03, CHAO + .1)]
    ys = [y for y in ys if y is not None]
    y = max(ys) + .002
    caixa(bm, idx['porta'], (x, y + d/2, (CHAO + zt) / 2), (w * .78, d, zt - CHAO))
    for k in range(5):
        caixa(bm, idx['mold'], (x - w*.39 + w*.195*(k+.5), y + d*1.2, (CHAO + zt)/2), (.002, d*.5, zt - CHAO - .01))
    for (cx, cz, tw, th) in [(x - w*.45, (CHAO + zt)/2, .012, zt - CHAO + .01), (x + w*.45, (CHAO + zt)/2, .012, zt - CHAO + .01), (x, zt + .005, w + .01, .012)]:
        caixa(bm, idx['mold'], (cx, y + d, cz), (tw, d*1.8, th))
    caixa(bm, idx['ferro'], (x + w*.28, y + d*1.8, (CHAO + zt)/2), (.006, d, .004))
    # degrau de pedra na porta
    caixa(bm, idx['mold'], (x, y + .012, CHAO + .004), (w * 1.1, .03, .012))
    bm.to_mesh(o.data); bm.free()
    # reduz a malha (a pintura do Tripo fica na textura)
    alvo = {'casa_n1': 9000, 'casa_n2': 11000, 'casa_n3': 13000}[nome]
    n0 = len(o.data.polygons)
    dm = o.modifiers.new('red', 'DECIMATE'); dm.ratio = min(1.0, alvo / n0)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier='red')
    # escala e posição: parede leste em x 3,3; fundos em y 3,3; o chão em z 0
    v = np.array([x.co[:] for x in o.data.vertices])
    xmax, ymax = v[:,0].max(), v[:,1].max()
    # glTF: frente do modelo (-Y no Blender) vira +Z no Godot (sul); fundos (+Y) = norte
    M_ = Matrix.Translation((LESTE, FUNDO, 0)) @ Matrix.Scale(S, 4) @ Matrix.Translation((-xmax, -ymax, -CHAO))
    o.data.transform(M_)
    o.data.update()
    v = np.array([x.co[:] for x in o.data.vertices])
    saida[nome] = dict(tris=len(o.data.polygons), antes=n0, x=[round(v[:,0].min(),2), round(v[:,0].max(),2)],
                       y=[round(v[:,1].min(),2), round(v[:,1].max(),2)], z=round(v[:,2].max(),2),
                       mundo_x=[round(26.5 + v[:,0].min(),2), round(26.5 + v[:,0].max(),2)], mundo_z=[round(7 - v[:,1].max(),2), round(7 - v[:,1].min(),2)])
    print(nome, saida[nome])
json.dump(saida, open('/tmp/casas/medidas.json', 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/casas/p2.blend')
