"""A erva de dentro da cuia: tira a tampa lisa do modelo e monta o barranco do chimarrão, com a erva em pé de um lado,
fina e granulada, e a água esverdeada com espuma do lado da bomba. A cuia do Gabriel (pé, cabaça, prata, bomba) não muda.
uso: python3 erva_da_cuia.py -- <cuia.glb> <saida.glb>   (depois do cuia.py; pode rodar de novo no mesmo arquivo)"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, noise
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import lib

ENTRADA, SAIDA = sys.argv[sys.argv.index('--') + 1:][:2]
R = .0480                    # raio de dentro da borda
Z0 = .0790                   # onde a erva encosta na prata
ALTO = .036                  # altura do barranco acima da água
BOMBA = 0.0                  # lado da bomba (ângulo): a água fica ali
ERVA, ERVA_LUZ, ERVA_SOMBRA = '#8AA534', '#B4C954', '#5F7A24'
AGUA, ESPUMA = '#6F7D24', '#C9CF86'

lib.limpar()
bpy.ops.import_scene.gltf(filepath=ENTRADA)
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
me = o.data
nome_cor = me.color_attributes[0].name
i_erva = [m.name for m in me.materials].index('cuia_erva')
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == i_erva], context='FACES')
cor_at = (bm.loops.layers.float_color.get(nome_cor) or bm.loops.layers.color.get(nome_cor)
          or bm.verts.layers.float_color.get(nome_cor) or bm.verts.layers.color.get(nome_cor))
no_vert = nome_cor in bm.verts.layers.float_color or nome_cor in bm.verts.layers.color

def mist(a, b, t):
    a, b = lib.hex2srgb(a), lib.hex2srgb(b)
    t = max(0., min(1., t))
    return [x + (y - x) * t for x, y in zip(a, b)]
def suave(a, b, x):
    t = max(0., min(1., (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

def altura(x, y):
    """Barranco: encostado no lado contrário ao da bomba, crista arredondada e queda para a água."""
    u = -(x * math.cos(BOMBA) + y * math.sin(BOMBA)) / R      # 1 no alto do barranco, -1 na bomba
    r = math.hypot(x, y) / R
    h = ALTO * suave(-.42, .52, u) * (1 - .52 * suave(.62, 1.02, r))
    grao = noise.noise(Vector((x * 420, y * 420, 1.7))) * .0011 + noise.noise(Vector((x * 170, y * 170, 4.))) * .0016
    return Z0 + h + grao * suave(-.45, -.2, u), u

def novo(p, c, cs):
    v = bm.verts.new(p); cs[v] = c
    return v
cs = {}
rnd = random.Random(9)
AN, SEG = 11, 34
grade = []
for i in range(AN + 1):
    r = R * i / AN
    linha = []
    for k in range(SEG if i else 1):
        g = math.tau * (k + .5 * (i % 2)) / SEG
        x, y = r * math.cos(g), r * math.sin(g)
        z, u = altura(x, y)
        t = .5 + .5 * noise.noise(Vector((x * 330, y * 330, 7.)))
        c = mist(ERVA_SOMBRA, ERVA_LUZ, .15 + .8 * t * (.75 + .4 * suave(-.4, .5, u)))
        molhada = 1 - suave(-.52, -.18, u)
        c = [a + (b - a) * molhada for a, b in zip(c, mist(AGUA, ESPUMA, .85 * suave(.45, .75, t)))]
        linha.append(novo((x, y, z), c, cs))
    grade.append(linha)
faces = []
for i in range(AN):
    a, b = grade[i], grade[i + 1]
    if i == 0:
        faces += [bm.faces.new((a[0], b[k], b[(k + 1) % SEG])) for k in range(SEG)]
        continue
    for k in range(SEG):
        j = (k + 1) % SEG
        # anéis ímpares andam meio passo: triângulos parecidos, sem estrias
        if i % 2:
            faces += [bm.faces.new((a[k], b[k], b[j])), bm.faces.new((a[k], b[j], a[j]))]
        else:
            faces += [bm.faces.new((a[k], b[k], a[j])), bm.faces.new((a[j], b[k], b[j]))]
# saia: fecha o vão entre a beira do barranco e a prata
saia = [novo((v.co.x, v.co.y, Z0 - .003), mist(ERVA_SOMBRA, AGUA, .4), cs) for v in grade[-1]]
for k in range(SEG):
    j = (k + 1) % SEG
    faces.append(bm.faces.new((grade[-1][k], saia[k], saia[j], grade[-1][j])))
# farelos: pedacinhos de folha e pauzinhos deitados no barranco
for n in range(70):
    g, r = rnd.uniform(0, math.tau), R * math.sqrt(rnd.uniform(0, .80))
    x, y = r * math.cos(g), r * math.sin(g)
    z, u = altura(x, y)
    if u < -.25:
        continue
    pau = n % 9 == 0
    d = Vector((math.cos(n * 2.4), math.sin(n * 2.4), rnd.uniform(-.2, .5))).normalized()
    l = d.cross(Vector((0, 0, 1))).normalized()
    a, b = (.0042, .0007) if pau else (rnd.uniform(.0018, .003), rnd.uniform(.001, .0016))
    p = Vector((x, y, z + .0009))
    c = mist('#A98F4E', '#C4B06C', rnd.random()) if pau else mist(ERVA, '#C3D668', rnd.random())
    vs = [novo(p + d * a, c, cs), novo(p + l * b, c, cs), novo(p - d * a, c, cs), novo(p - l * b, c, cs)]
    f = bm.faces.new(vs)
    f.normal_update()
    if f.normal.z < 0: f.normal_flip()
    faces.append(f)
# camada de bytes: o bmesh guarda em sRGB e o Blender exporta em linear; codifica antes para sair o valor da paleta
if bm.loops.layers.color.get(nome_cor) or bm.verts.layers.color.get(nome_cor):
    cs = {v: [12.92 * x if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055 for x in c] for v, c in cs.items()}
for f in faces:
    f.material_index = i_erva; f.smooth = True
    if not no_vert:
        for l in f.loops: l[cor_at] = (*cs[l.vert], 1)
if no_vert:
    for v, c in cs.items(): v[cor_at] = (*c, 1)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(me); bm.free()
me.color_attributes.active_color = me.color_attributes[nome_cor]
print('triângulos', sum(len(p.vertices) - 2 for p in me.polygons), 'cor', me.color_attributes[0].domain, me.color_attributes[0].data_type)
lib.exportar(os.path.abspath(SAIDA), None, [o])
