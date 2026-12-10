# Peças prontas dos kits CC0 (Kenney Building Kit, KayKit Resource Bits e
# RPG Tools Bits) trazidas para o estilo do Pampa Days: a cor do atlas de
# cada kit vira cor de vértice, trocada pela paleta do jogo (paleta-conceito).
# Convenção do Kenney: parede de 2 m de largura em Y, 2,4 m de altura, lado de
# fora virado para -X. rotz=90 põe o lado de fora para -Y (frente da casa).
import bpy, math, colorsys, os, random
import numpy as np
from PIL import Image
from mathutils import Matrix, Vector, Euler
import lib

KITS = os.environ.get('KITS', '/tmp/pk')
FONTES = {
    'kenney': (KITS + '/kenney/Models/GLB format/{}.glb', KITS + '/kenney/Models/GLB format/Textures/colormap.png'),
    'res': (KITS + '/res/KayKit_ResourceBits_1.0_FREE/Assets/gltf/{}.gltf', None),
    'rpg': (KITS + '/rpg/KayKit_RPGToolsBits_1.0_FREE/Assets/gltf/{}.gltf', None),
}
_atlas = {}

def _img(caminho):
    if caminho not in _atlas:
        _atlas[caminho] = np.array(Image.open(caminho).convert('RGB')).astype(float) / 255
    return _atlas[caminho]

def _textura_do_material(o):
    for m in o.data.materials:
        if m and m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type == 'TEX_IMAGE' and n.image:
                    return bpy.path.abspath(n.image.filepath) if n.image.filepath else None
    return None

def h2c(h):
    return lib.hex2srgb(h)

def peca(nome, pos=(0, 0, 0), rotz=0.0, cores=None, fonte='kenney', esc=(1, 1, 1), rot=(0, 0, 0),
         escurece_base=.18, var=.05, semente=None, sujeira=0.0):
    """Importa uma peça do kit, posiciona e grava a cor de vértice já recolorida.
    cores(rgb_srgb) -> rgb_srgb decide a cor nova de cada face."""
    arq, atlas = FONTES[fonte]
    antes = set(bpy.data.objects)
    if arq.endswith('.glb') or arq.endswith('.gltf'):
        bpy.ops.import_scene.gltf(filepath=arq.format(nome))
    novos = [o for o in bpy.data.objects if o not in antes]
    rnd = random.Random(semente if semente is not None else hash((nome, pos)) & 0xffff)
    t = 1 + rnd.uniform(-var, var)
    xf = lib._xf(pos, (rot[0], rot[1], rot[2] + rotz), esc)
    saida = []
    for o in novos:
        if o.type != 'MESH':
            continue
        # aplica a hierarquia importada e a transformação pedida
        mw = o.matrix_world.copy()
        o.parent = None
        o.data = o.data.copy()
        o.data.transform(mw)
        o.matrix_world = Matrix.Identity(4)
        o.data.transform(xf)
        img_path = atlas or _textura_do_material(o)
        im = _img(img_path) if img_path and os.path.exists(img_path) else None
        me = o.data
        if 'Col' in me.color_attributes:
            me.color_attributes.remove(me.color_attributes['Col'])
        at = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
        uv = me.uv_layers.active.data if me.uv_layers.active else None
        for p in me.polygons:
            if im is not None and uv is not None:
                u = sum(uv[l].uv[0] for l in p.loop_indices) / p.loop_total
                v = sum(uv[l].uv[1] for l in p.loop_indices) / p.loop_total
                H, W, _ = im.shape
                c = im[int(((1 - v) % 1) * H) % H, int((u % 1) * W) % W]
            else:
                c = np.array([.7, .7, .7])
            c = np.array(cores(tuple(c)) if cores else c)
            if sujeira:
                c = c * (1 - sujeira * rnd.random())
            for li in p.loop_indices:
                z = me.vertices[me.loops[li].vertex_index].co.z
                k = 1 - escurece_base * max(0.0, 1 - z / 1.4)
                cc = np.clip(c * t * k, 0, 1)
                at.data[li].color = (cc[0], cc[1], cc[2], 1)
        me.color_attributes.active_color = at
        while len(me.uv_layers):
            me.uv_layers.remove(me.uv_layers[0])
        o.data.materials.clear()
        o.data.materials.append(lib.material('pintado'))
        o['kit'] = 1
        lib._pecas.append(o)
        saida.append(o)
    for o in novos:
        if o.type != 'MESH':
            bpy.data.objects.remove(o)
    return saida

# ----------------------------------------------------------- recolorações
def _hsv(c):
    return colorsys.rgb_to_hsv(*c)

def _lum(c):
    return .2126 * c[0] + .7152 * c[1] + .0722 * c[2]

def tons(base_hex, ref):
    """Mantém a luz/sombra relativa do kit sobre a cor base da paleta."""
    b = np.array(h2c(base_hex))
    return lambda c: b * min(1.25, _lum(c) / ref)

def recolor_kenney(parede, moldura, porta, madeira, vidro='#2E2C2A', escuro='#2A2420'):
    """Troca as cores do Kenney Building Kit: cinza-azulado = parede,
    branco = molduras, vermelho = porta, madeira = tábuas, laranja = vidro."""
    ref_p = _lum((0xa0 / 255, 0xa8 / 255, 0xc9 / 255))
    ref_m = _lum((0xe7 / 255, 0xe7 / 255, 0xf0 / 255))
    ref_d = _lum((0xc6 / 255, 0x85 / 255, 0x5e / 255))
    ref_r = _lum((0xed / 255, 0x63 / 255, 0x45 / 255))
    fp, fm, fd, fr = tons(parede, ref_p), tons(moldura, ref_m), tons(madeira, ref_d), tons(porta, ref_r)
    vid, esc = np.array(h2c(vidro)), np.array(h2c(escuro))
    def f(c):
        h, s, v = _hsv(c)
        hd = h * 360
        if v < .36 and s < .3:
            return esc
        if s > .55 and 20 <= hd <= 45 and v > .9:
            return vid
        if s > .45 and (hd < 18 or hd > 340):
            return fr(c)
        if s > .25 and 15 <= hd <= 40:
            return fd(c)
        if s < .25 and v > .82:
            return fm(c)
        return fp(c)
    return f

def recolor_mapa(pares, padrao=None):
    """Para os KayKit: lista (hex_kit_aprox, hex_novo); a cor mais próxima vence."""
    ks = [(np.array(h2c(a)), np.array(h2c(b))) for a, b in pares]
    def f(c):
        c = np.array(c)
        d = [np.sum((c - a) ** 2) for a, _ in ks]
        i = int(np.argmin(d))
        a, b = ks[i]
        return b * min(1.3, max(.6, _lum(c) / max(.02, _lum(a))))
    return f
