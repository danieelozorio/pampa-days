# Móveis das salas da vila, do CTG e do museu (projeto/scripts/salas_lugares.gd).
# uso: python3 moveis.py -- <pasta_saida> [nome ...] [--previa arquivo.png]
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_lugares import M
from vila import rodar, roda

def balcao(nome, sem, w, cor='madeira', topo='madeira_c', friso=None):
    def fn():
        m = M(nome, sem); m.caixa(cor, (w, .55, .92), (0, 0, .46), sub=.4); m.caixa(topo, (w + .12, .72, .07), (0, -.02, .96), sub=.5); m.caixa('madeira_e', (w + .03, .58, .1), (0, 0, .05))
        n = max(2, int(w / .6))
        for k in range(n): m.caixa(friso or 'madeira_e', (w / n - .14, .03, .56), (-w / 2 + w * (k + .5) / n, -.285, .5)); m.caixa(cor, (w / n - .24, .035, .46), (-w / 2 + w * (k + .5) / n, -.3, .5))
        return m
    return fn
def registradora(m, x, z):
    m.caixa('#8a5f3c', (.42, .36, .16), (x, 0, z + .08)); m.caixa('ouro', (.36, .26, .2), (x, .03, z + .24), (-18, 0, 0), 'metal', .04); m.caixa('ouro', (.3, .06, .16), (x, .1, z + .42), mat='metal'); m.caixa('#f5f1e6', (.22, .02, .09), (x, .06, z + .43), mat='pintado')
    for k in range(8): m.cil('#f5f1e6', .018, .03, (x - .12 + (k % 4) * .08, -.12 + (k // 4) * .06, z + .22 + (k // 4) * .05), mat='pintado', lados=8)
def balanca(m, x, z):
    m.caixa('#a8332a', (.3, .3, .1), (x, 0, z + .05), mat='metal', bevel=.03); m.cil('#c9ccd0', .15, .02, (x, 0, z + .17), mat='metal'); m.cil('#c9ccd0', .02, .08, (x, 0, z + .1), mat='metal'); m.cil('#f5f1e6', .1, .03, (x, -.13, z + .16), (75, 0, 0), 'pintado')
def balcao_loja():
    m = balcao('balcao_loja', 101, 2.8)(); registradora(m, -.95, 1.0); balanca(m, .85, 1.0)
    for k in range(3): m.torno('#bfe0e0', [(.09, 1.0), (.1, 1.16), (.06, 1.2), (.065, 1.24)], (.05 + k * .24, .1, 0), 'pintado', 12); m.cil(['#d3322b', '#f0c02f', '#8a5a30'][k], .08, .12, (.05 + k * .24, .1, 1.01), mat='pintado')
    return m
def balcao_branco():
    m = balcao('balcao_branco', 102, 2.8, '#e9eee9', '#bcd8cc', '#4f8f6d')(); registradora(m, -.95, 1.0); m.caixa('#2f9e60', (.3, .1, .1), (.95, -.02, 1.15), mat='pintado'); m.caixa('#2f9e60', (.1, .1, .3), (.95, -.02, 1.15), mat='pintado', var=0)
    m.torno('#e8e2d2', [(.12, 1.0), (.14, 1.1), (.13, 1.13)], (.25, .0, 0), 'pintado', 12); m.cil('#c9ccd0', .015, .26, (.25, 0, 1.06), (0, 28, 0), 'metal', 6); return m
def pao(m, x, y, z, c='#c98a45', L=.26, rz=0): m.esf(c, .5, (x, y, z), (L, L * .55, L * .42), 'telha', 9, 6, rot=(0, 0, rz))
def vitrine_paes():
    m = M('vitrine_paes', 103); w = 2.8; m.caixa('#d9a05a', (w, .7, .5), (0, 0, .25), sub=.4); m.caixa('#f5f1e6', (w + .08, .78, .05), (0, 0, .52), mat='reboco')
    for sx in (-1, 0, 1): m.caixa('madeira', (.05, .7, .62), (sx * (w / 2 - .03), 0, .84))
    m.caixa('madeira', (w + .06, .76, .06), (0, 0, 1.16)); m.caixa('madeira_c', (w - .1, .6, .03), (0, .02, .82))
    for k in range(10): pao(m, -1.2 + k * .265, -.12, .61, ['#c98a45', '#b8763a', '#d9a05a'][k % 3], .22, 80); pao(m, -1.2 + k * .265, .16, .61, '#c98a45', .24, 70)
    for k in range(7): m.cil('#e8c88a', .11, .07, (-1.15 + k * .38, -.05, .835), mat='telha', lados=14); m.cil(['#8a3f5a', '#c23b2e', '#5a3520'][k % 3], .09, .02, (-1.15 + k * .38, -.05, .905), mat='pintado', lados=14)
    m.torno('#c98a45', [(0, 1.19), (.2, 1.19), (.17, 1.3), (0, 1.36)], (.9, 0, 0), 'telha', 12); registradora(m, -.95, 1.19); return m
def estante(nome, sem, w, corpo, cheia):
    def fn():
        m = M(nome, sem); h = 2.1
        for sx in (-1, 1): m.caixa(corpo, (.07, .42, h), (sx * w / 2, 0, h / 2))
        m.caixa(corpo, (w, .05, h), (0, .19, h / 2), sub=.6); m.caixa(corpo, (w + .16, .5, .1), (0, 0, h + .03))
        for i in range(5): z = .1 + i * .48; m.caixa(corpo, (w, .4, .05), (0, 0, z)); cheia(m, w, z + .03, i) if i < 4 else None
        return m
    return fn
def remedios(m, w, z, i):
    n = int(w / .15); cs = ['#7a4a22', '#3f7a5a', '#4a7fa8', '#e8e2d2', '#b8573a', '#e0c25a']
    for k in range(n):
        x = -w / 2 + .1 + k * (w - .2) / (n - 1); c = m.r.choice(cs); h = m.r.uniform(.16, .28)
        if i == 0: m.caixa(m.r.choice(['#f5f1e6', '#dbe9e2', '#4f8f6d']), (.13, .2, .2), (x, -.03, z + .1), mat='pintado')
        else: m.cil(c, .048, h, (x, -.05, z), mat='pintado', lados=9); m.cil('#e8e2d2', .03, .05, (x, -.05, z + h), mat='pintado', lados=7); m.caixa('#f5f1e6', (.07, .01, .08), (x, -.1, z + h * .45), mat='pintado', bevel=0)
def secos(m, w, z, i):
    if i == 0:
        for k in range(int(w / .5)): m.saco(-w / 2 + .3 + k * .5, -.02, z, ['#c9ae7c', '#b89a68', '#d6c090'][k % 3], .72, k * 40)
        return
    n = int(w / .2)
    for k in range(n):
        x = -w / 2 + .13 + k * (w - .26) / (n - 1); q = m.r.random()
        if q < .45: m.cil(m.r.choice(['#c23b2e', '#36618a', '#e0a13a', '#2f7d46']), .08, .2, (x, -.04, z), mat='metal', lados=12); m.cil('#c9ccd0', .082, .015, (x, -.04, z + .2), mat='metal', lados=12)
        elif q < .75: m.caixa(m.r.choice(['#e8d2a0', '#c9523c', '#6a8a3c', '#e0a13a']), (.15, .16, m.r.uniform(.2, .32)), (x, -.04, z + .14), mat='pintado')
        else: m.torno(m.r.choice(['#d9e8e0', '#e8d9a0']), [(.07, 0), (.08, .06), (.08, .2), (.05, .25)], (x, -.04, z), 'pintado', 10)
def paes(m, w, z, i):
    n = int(w / .27)
    for k in range(n): pao(m, -w / 2 + .18 + k * (w - .36) / (n - 1), -.04, z + .07, m.r.choice(['#c98a45', '#b8763a', '#d9a05a', '#a8683a']), m.r.uniform(.2, .27), m.r.uniform(60, 110))
def forno_pao():
    m = M('forno_pao', 107); m.caixa('#b0563a', (2.0, 1.3, .8), (0, 0, .4), mat='pedra', sub=.35); m.torno('#c4694a', [(.98, .8), (.95, 1.1), (.75, 1.5), (.4, 1.75), (0, 1.82)], mat='pedra', lados=18); m.arco('pedra_e', .3, .44, .2, (0, -.86, .98), 'pedra', n=8, blocos=True); m.caixa('#1a1412', (.62, .1, .36), (0, -.9, .98), mat='pedra'); m.cil('#ff8a2f', .24, .04, (0, -.96, .92), (90, 0, 0), 'janela', 10)
    m.caixa('pedra', (.42, .42, 1.3), (.3, .35, 2.1), mat='pedra'); m.caixa('madeira_c', (.24, .5, .03), (-1.2, -.55, 1.3), (70, 0, 0)); m.cil('madeira', .02, 1.2, (-1.2, -.45, .05), lados=6); return m
def fornalha():
    m = M('fornalha', 108); m.caixa('pedra', (1.7, 1.2, .85), (0, 0, .42), mat='pedra', sub=.32); m.caixa('#241c18', (1.1, .7, .06), (0, -.05, .86), mat='pedra')
    for k in range(26): m.pedra(m.r.choice(['#ff7a1f', '#ffae35', '#e2461a', '#3a2c26']), (.16, .16, .13), (m.r.uniform(-.45, .45), m.r.uniform(-.32, .22), .92), mat='janela')
    m.prisma('#4a4a4e', [(-.85, 0), (.85, 0), (.32, .9), (-.32, .9)], .95, (0, .1, 1.7), 'metal'); m.caixa('#4a4a4e', (.55, .55, .9), (0, .1, 3.0), mat='metal'); [m.cil('ferro', .03, .9, (sx * .75, -.35, .85), mat='metal', lados=6) for sx in (-1, 1)]
    m.torno('#7a4a2c', [(.05, 0), (.34, .12), (.36, .5), (.1, .7)], (1.25, 0, .3), 'madeira', 12); return m
def bigorna():
    m = M('bigorna', 109); m.cil('madeira', .3, .52, (0, 0, 0), lados=12); m.caixa('#5a5d63', (.3, .24, .1), (0, 0, .57), mat='metal'); m.caixa('#6a6d73', (.18, .16, .12), (0, 0, .67), mat='metal'); m.caixa('#7a7d83', (.5, .22, .14), (0, 0, .8), mat='metal'); m.cil('#7a7d83', .09, .28, (.25, 0, .8), (0, 90, 0), 'metal', 10, .015); m.cil('madeira_c', .02, .36, (-.12, -.02, .9), (0, 80, 25), lados=6); m.caixa('#55585e', (.09, .16, .08), (.22, .13, .93), (0, 0, 25), 'metal'); return m
def painel_ferramentas():
    m = M('painel_ferramentas', 110); m.caixa('madeira', (2.4, .06, 1.3), (0, 0, .65), sub=.5)
    for k in range(7):
        x = -1.0 + k * .33; m.cil('madeira_c', .022, .7, (x, -.07, .2), lados=6)
        if k % 3 == 0: m.caixa('#7a7d83', (.22, .07, .1), (x, -.07, .95), mat='metal')
        elif k % 3 == 1: m.prisma('#8f9296', [(0, -.08), (.2, -.12), (.2, .14), (0, .08)], .04, (x, -.07, .9), 'metal')
        else: m.arco('#6a6d73', .08, .12, .03, (x, -.07, .95), 'metal', 200, 520, 8)
    return m
def leito():
    m = M('leito', 111)
    for x in (-.42, .42):
        for y in (-.95, .95): m.cil('#e8ecee', .03, .95 if y > 0 else .7, (x, y, 0), mat='metal', lados=8)
    for y, h in ((.95, .9), (-.95, .66)): m.caixa('#e8ecee', (.86, .04, .05), (0, y, h), mat='metal'); m.caixa('#e8ecee', (.86, .03, .05), (0, y, h - .22), mat='metal')
    m.caixa('#dfe6e8', (.88, 1.9, .06), (0, 0, .42), mat='metal'); m.caixa('#f7f7f2', (.86, 1.86, .18), (0, 0, .54), mat='reboco', bevel=.05); m.caixa('#7fb0c4', (.9, 1.2, .1), (0, -.32, .61), mat='reboco', bevel=.05); m.caixa('#f7f7f2', (.92, .26, .11), (0, .3, .615), mat='reboco', bevel=.04); m.caixa('#ffffff', (.6, .36, .13), (0, .7, .68), mat='reboco', bevel=.06); return m
def biombo():
    m = M('biombo', 112)
    for k in range(3):
        with m.em((-.7 + k * .7, .06 * (k % 2), 0), 12 * (1 if k % 2 else -1)):
            m.caixa('#bfe0d6', (.64, .02, 1.35), (0, 0, .95), mat='reboco'); 
            for sx in (-1, 1): m.cil('#e8ecee', .02, 1.72, (sx * .34, 0, 0), mat='metal', lados=7)
            for z in (.26, 1.66): m.caixa('#e8ecee', (.68, .035, .035), (0, 0, z), mat='metal')
    return m
def armario_medico():
    m = estante('armario_medico', 113, 1.5, '#f0f2ee', remedios)(); m.caixa('#c23b2e', (.24, .04, .08), (0, -.24, 2.14), mat='pintado'); m.caixa('#c23b2e', (.08, .045, .24), (0, -.24, 2.14), mat='pintado'); return m
def mesa_escritorio():
    m = balcao('mesa_escritorio', 114, 1.7)(); m.caixa('#f5f1e6', (.3, .22, .02), (-.2, -.08, 1.01), (0, 0, 12), 'pintado'); m.caixa('#36618a', (.24, .3, .06), (.45, .05, 1.03), (0, 0, -8), 'pintado'); m.caixa('#7a3a22', (.24, .3, .05), (.46, .05, 1.085), (0, 0, 6), 'pintado')
    m.cil('#2f7d46', .16, .12, (-.62, .08, 1.3), mat='pintado', lados=12, r2=.07); m.cil('ouro', .018, .3, (-.62, .08, 1.0), mat='metal', lados=6); m.cil('ouro', .09, .025, (-.62, .08, 1.0), mat='metal'); m.caixa('#241c18', (.2, .16, .1), (.12, .12, 1.05), mat='metal'); m.cil('#241c18', .035, .26, (0, .12, 1.14), (0, 90, 0), 'metal', 8); return m
def cela():
    m = M('cela', 115); w, h = 2.8, 2.3
    for k in range(15): m.cil('#5a5d63', .026, h, (-w / 2 + k * w / 14, 0, 0), mat='metal', lados=7)
    for z in (.05, 1.15, h): m.caixa('#4a4d53', (w + .06, .07, .07), (0, 0, z), mat='metal')
    for x in (.35, 1.15): m.caixa('#4a4d53', (.07, .09, h), (x, 0, h / 2), mat='metal')
    m.caixa('#7a7d83', (.18, .12, .24), (.36, -.03, 1.1), mat='metal'); m.cil('ouro', .03, .02, (.36, -.1, 1.12), (90, 0, 0), 'metal', 8); return m
def quadro_avisos():
    m = M('quadro_avisos', 116); m.caixa('madeira', (1.9, .06, 1.2), (0, 0, .6)); m.caixa('#b98d58', (1.76, .05, 1.06), (0, -.02, .6), mat='palha')
    for k in range(6):
        x, z = -.6 + (k % 3) * .6, .34 + (k // 3) * .52; m.caixa(['#f5efdc', '#efe0b8', '#e8d2a0'][k % 3], (.4, .015, .44), (x, -.05, z), (0, m.r.uniform(-5, 5), 0), 'pintado', 0); m.esf(['#d9a97a', '#c08a5a'][k % 2], .08, (x, -.055, z + .03), (1, .2, 1.1), 'pintado', 9, 6); m.caixa('#4a2f1c', (.2, .02, .03), (x, -.065, z + .1), mat='pintado', bevel=0); m.caixa('#a8332a', (.28, .01, .05), (x, -.06, z - .15), mat='pintado', bevel=0)
    return m
def racao():
    m = M('racao', 117)
    for i in range(3):
        for k in range(4 - i): m.esf(['#d6c090', '#c9ae7c', '#dfcfa6'][(k + i) % 3], .5, (-.84 + k * .56 + i * .28, 0, .15 + i * .24), (.54, .74, .27), 'reboco', 10, 7); m.caixa(['#2f7d46', '#a8332a'][(i + k) % 2], (.24, .3, .02), (-.84 + k * .56 + i * .28, 0, .285 + i * .24), mat='pintado', bevel=0)
    return m
def selas():
    m = M('selas', 118)
    for x in (-.65, .65):
        with m.em((x, 0, 0)):
            for sy in (-1, 1): m.caixa('madeira', (.07, .07, .95), (0, sy * .3, .46), (sy * 14, 0, 0))
            m.cil('madeira', .1, .8, (0, .4, .9), (90, 0, 0), lados=10); m.esf('#efe6d0', .5, (0, 0, .94), (.72, .78, .3), 'reboco', 12, 7, ruga=.06); m.esf('#7a3f22', .5, (0, 0, 1.03), (.5, .62, .3), 'telha', 12, 8); m.torno('#6a351c', [(.0, 0), (.17, .02), (.13, .13), (0, .16)], (0, .27, 1.08), 'telha', 10); m.cil('#6a351c', .05, .14, (0, -.27, 1.1), mat='telha', lados=8)
            for sx in (-1, 1): m.caixa('#7a3f22', (.03, .3, .5), (sx * .3, 0, .78), (0, sx * -12, 0), 'telha'); m.arco('#c9ccd0', .06, .085, .04, (sx * .36, 0, .5), 'metal', 0, 360, 8)
    return m
def mesa_longa():
    m = M('mesa_longa', 119); m.caixa('madeira_c', (3.4, .85, .08), (0, 0, .78), sub=.4); m.caixa('#a8332a', (3.0, .3, .012), (0, 0, .828), mat='reboco', bevel=0)
    for x in (-1.4, 1.4): m.caixa('madeira', (.12, .7, .74), (x, 0, .37))
    for y in (-.72, .72):
        m.caixa('madeira_c', (3.3, .3, .06), (0, y, .46))
        for x in (-1.3, 1.3): m.caixa('madeira', (.1, .24, .44), (x, y, .22))
    for k in range(4): m.cil('#e8e2d2', .13, .02, (-1.2 + k * .8, -.22, .83), mat='pintado', lados=14); m.cil('#c23b2e' if k % 2 else '#6b8a3a', .05, .14, (-1.0 + k * .8, .2, .83), mat='pintado', lados=10)
    m.torno('#5a3a22', [(.09, .83), (.11, .92), (.08, 1.0), (.06, 1.02)], (0, 0, 0), 'telha', 12); return m
def palco():
    m = M('palco', 120); m.caixa('madeira_c', (4.2, 2.0, .3), (0, 0, .15), sub=.35)
    for k in range(9): m.caixa(['#d3322b', '#f0c02f', '#2f7d46'][k % 3], (.46, .02, .2), (-1.86 + k * .465, -1.01, .15), mat='pintado')
    for x in (-1.3, 0): m.cil('madeira', .16, .45, (x, .4, .3), lados=12)
    m.torno('#b8683a', [(.0, 0), (.22, .02), (.2, .24), (.12, .34), (.18, .5), (.16, .62), (0, .64)], (1.3, .6, .32), 'telha', 14); m.caixa('#3a2416', (.06, .05, .7), (1.3, .56, 1.2)); return m
def lareira():
    m = M('lareira', 121); m.caixa('pedra', (2.2, .7, 1.2), (0, 0, .6), mat='pedra', sub=.3); m.caixa('pedra_c', (2.5, .85, .14), (0, -.02, 1.27), mat='pedra'); m.caixa('#1a1412', (1.2, .1, .8), (0, -.34, .42), mat='pedra'); m.caixa('pedra', (1.3, .55, 1.6), (0, .05, 2.1), mat='pedra', sub=.3)
    for k in range(3): m.cil('#4a3324', .07, .8, (-.4 + k * .1, -.42, .1 + k * .09), (0, 90, k * 14 - 14), lados=8)
    for k in range(10): m.pedra(m.r.choice(['#ff7a1f', '#ffae35', '#ffd05a']), (.16, .1, .18), (m.r.uniform(-.38, .38), -.44, m.r.uniform(.16, .4)), mat='janela')
    m.esf('#efe6d0', .16, (0, -.36, 1.62), (1, .5, 1.1), 'pintado', 10, 7)
    for sx in (-1, 1): m.cil('#e8dcc0', .045, .45, (sx * .12, -.36, 1.7), (0, sx * 62, 0), 'pintado', 8, .01)
    return m
def pedestal():
    m = M('pedestal', 122); m.caixa('#e8dcc4', (.7, .7, .12), (0, 0, .06), mat='pedra'); m.caixa('#f0e6d2', (.56, .56, .72), (0, 0, .46), mat='pedra'); m.caixa('#e8dcc4', (.68, .68, .08), (0, 0, .85), mat='pedra'); m.caixa('ouro', (.3, .02, .1), (0, -.29, .62), mat='metal'); return m
def painel_museu():
    m = M('painel_museu', 123); m.caixa('missoes', (2.4, .08, 1.3), (0, 0, .65), mat='pedra'); m.caixa('#f0e6d2', (2.2, .06, 1.1), (0, -.03, .65), mat='reboco')
    m.prisma('missoes', [(-.8, 0), (-.8, .4), (-.6, .62), (-.35, .5), (0, .75), (.35, .5), (.5, .62), (.5, .9), (.8, .9), (.8, 0)], .02, (0, -.065, .3), 'pintado'); [m.caixa('#f0e6d2', (.16, .025, .3), (x, -.075, .45), mat='pintado', bevel=0) for x in (-.4, 0, .35)]
    return m
TODOS = dict(balcao_loja=balcao_loja, balcao_branco=balcao_branco, vitrine_paes=vitrine_paes, estante_remedios=estante('estante_remedios', 104, 2.4, '#e9eee9', remedios), estante_secos=estante('estante_secos', 105, 2.4, 'madeira', secos), estante_paes=estante('estante_paes', 106, 2.0, 'madeira_c', paes),
    forno_pao=forno_pao, fornalha=fornalha, bigorna=bigorna, painel_ferramentas=painel_ferramentas, leito=leito, biombo=biombo, armario_medico=armario_medico, mesa_escritorio=mesa_escritorio, cela=cela, quadro_avisos=quadro_avisos, racao=racao, selas=selas, mesa_longa=mesa_longa, palco=palco, lareira=lareira, pedestal=pedestal, painel_museu=painel_museu)
if __name__ == '__main__': rodar(TODOS, 6, 4.2)
