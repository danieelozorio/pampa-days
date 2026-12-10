# Peças da etapa "limpar e consertar o sítio":
#  - bancada.glb: a bancada do pai, encostada na casa (serra, martelo, rebolo
#    para afiar e melhorar as ferramentas, pilha de tábuas).
#  - recursos.glb: um objeto por item da mochila (Lenha, Pedra, Tabua, Prego,
#    Corda), usados nos ícones da barra.
# Peças dos KayKit Resource Bits e RPG Tools Bits (CC0) recoloridas pela paleta.
# uso: KITS=<pasta com res/ e rpg/> python conserto.py -- <pasta_saida>
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
from lib import *
import kit

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SAIDA = args[0] if args else '/tmp/saida'
P = dict(PAL)
P.update({'velha': '#8A7560', 'velha_sombra': '#5E5246', 'velha_luz': '#A39079', 'escuro': '#2A2420'})

def novo():
    limpar()
    lib._mats.clear()
    lib._pecas.clear()

def cores_kk():
    return kit.recolor_mapa([('#8B5A3C', P['madeira']), ('#C8956A', P['madeira_luz']), ('#E0B48A', P['madeira_luz']),
                             ('#7A7F8C', P['metal']), ('#A8AEB8', P['metal_luz']), ('#4A4E58', P['metal_escuro']),
                             ('#F2C14E', '#FFD36B'), ('#D9453A', '#B55A3A'), ('#3F7FBF', '#6A6866'), ('#E8E0D0', P['creme'])])

def cores_pedra():
    return kit.recolor_mapa([('#7A7F8C', P['pedra']), ('#A8AEB8', P['pedra_luz']), ('#4A4E58', P['pedra_sombra']),
                             ('#8B5A3C', P['pedra']), ('#C8956A', P['pedra_luz'])], padrao=P['pedra'])

# ================================================================ bancada
def bancada():
    """Bancada de 1,6 × 0,7 m, tampo a 0,85 m (cabe na régua de 1,2 m do meio do mapa).
    Frente para -Y (vira +Z no Godot, de frente para a câmera)."""
    novo(); rnd = random.Random(91)
    W, D, H = 1.6, .7, .85
    ck = cores_kk()
    # tampo grosso de tábuas
    x = -W / 2
    while x < W / 2 - 1e-3:
        caixa(rnd.choice([P['madeira'], P['madeira_luz'], P['velha_luz']]), (.2 * .97, D, .08), (x + .1, 0, H - .04), bevel=.012, var=.06)
        x += .2
    # pernas e travessas
    for sx in (-1, 1):
        for sy in (-1, 1):
            caixa(P['madeira_sombra'], (.09, .09, H - .08), (sx * (W / 2 - .1), sy * (D / 2 - .08), (H - .08) / 2), bevel=.015)
        caixa(P['madeira'], (.06, D - .16, .07), (sx * (W / 2 - .1), 0, .25), bevel=.01)
    # prateleira de baixo com lenha
    caixa(P['velha'], (W - .2, D - .1, .04), (0, 0, .22), bevel=.01, var=.05)
    for k in range(5):
        cilindro(rnd.choice([P['madeira'], P['madeira_sombra'], P['velha']]), .055, .55, (-.5 + k * .12, .02, .3), rot=(90, 0, rnd.uniform(-8, 8)), lados=8)
    # morsa na ponta e ferramentas em cima
    caixa(P['metal_escuro'], (.16, .14, .12), (W / 2 - .2, -D / 2 + .05, H + .06), bevel=.02, mat='metal')
    caixa(P['metal'], (.04, .2, .06), (W / 2 - .2, -D / 2 - .05, H + .03), bevel=.01, mat='metal')
    kit.peca('saw', (.3, .08, H + .02), 10, ck, fonte='rpg', esc=(.45, .45, .45), rot=(90, 0, 0))
    kit.peca('hammer', (-.5, -.05, H + .03), 100, ck, fonte='rpg', esc=(.4, .4, .4), rot=(90, 0, 0))
    kit.peca('nail', (-.15, -.2, H + .01), 0, ck, fonte='rpg', esc=(.5, .5, .5), rot=(90, 0, 0))
    kit.peca('nail', (-.1, -.15, H + .01), 40, ck, fonte='rpg', esc=(.5, .5, .5), rot=(90, 0, 0))
    # rebolo (pedra de afiar) do lado direito: é nele que se melhora a ferramenta
    kit.peca('grindstone', (W / 2 + .4, 0, 0), 90, ck, fonte='rpg', esc=(.42, .42, .42))
    # tábuas encostadas do lado esquerdo
    for k in range(3):
        caixa(rnd.choice([P['madeira_luz'], P['madeira']]), (.22, .04, 1.1), (-W / 2 - .15 - k * .06, .1 + k * .07, .53), rot=(0, -14 - k * 3, 0), bevel=.01, var=.05)
    return finalizar('Bancada', escurece_base=.15), dict(alvo=(0, 0, .6), dist=5, orto=2.6)

# ================================================================ recursos (ícones)
def recursos():
    novo()
    ck = cores_kk()
    objs = []
    def item(nome, pecas):
        for (arq, fonte, cores, esc, rot) in pecas:
            kit.peca(arq, (0, 0, 0), 0, cores, fonte=fonte, esc=esc, rot=rot)
        o = finalizar(nome, escurece_base=.1)
        objs.append(o)
    item('Lenha', [('Wood_Log_A', 'res', ck, (1, 1, 1), (0, 0, 0))])
    item('Pedra', [('Stone_Chunks_Small', 'res', cores_pedra(), (1, 1, 1), (0, 0, 0))])
    item('Tabua', [('Wood_Planks_Stack_Small', 'res', ck, (1, 1, 1), (0, 0, 0))])
    item('Prego', [('nail', 'rpg', ck, (1, 1, 1), (0, 0, 0))])
    item('Corda', [('rope_bundle_A', 'rpg', ck, (1, 1, 1), (0, 0, 0))])
    return objs, None

for nome, fn in {'bancada': bancada, 'recursos': recursos}.items():
    obj, previa = fn()
    objs = obj if isinstance(obj, list) else [obj]
    if previa and os.environ.get('PREVIA'):
        render_previa(os.path.join(SAIDA, 'previas', f'previa_{nome}.png'), tam=(700, 520), yaw=-18, pitch=40, **previa)
    exportar(os.path.join(SAIDA, f'{nome}.glb'), os.path.join(SAIDA, 'blend', f'{nome}.blend'), objs)
    print('ok', nome, sum(len(o.data.polygons) for o in objs))
