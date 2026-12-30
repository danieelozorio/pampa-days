# Natureza redesenhada: araucárias, copas, arbustos, xaxim, pedras, tocos e toras, com variações.
# uso: python3 natureza.py -- <saida.glb>     (o jogo usa projeto/assets/modelos/natureza/graficos.glb)
#      python3 natureza.py --copas nuvens.json   refaz copas.json a partir dos pontos das copas antigas
# Tudo nasce da mesma receita: um miolo escuro de poucos lados e, por fora, folhas soltas de 2 triângulos com
# a normal da massa (não a da folha), para a luz correr macia pela copa. Sem textura e sem recorte de
# transparência: não serrilha e pesa pouco no navegador.
# Cor de vértice: folhas em luz linear (o shader usa direto); madeira e pedra em sRGB (como o kit dos lugares).
# Alfa da cor nas folhas: quanto a ponta balança (0 no miolo, 1 na ponta).
# As copas do sítio seguem copas.json (blocos medidos nas copas antigas), então a silhueta de cada árvore fica.
import sys, os, math, json, random
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
MATERIAIS = ('folha_g', 'casca', 'pedra_g')
LADO = {'casca': 1.6, 'pedra_g': 1.8}   # metros por volta da textura


def lin(h):
    h = h.lstrip('#'); c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def srgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def uni(v):
    v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def suave(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)


class Peca:
    """Triângulos com normal, cor e UV por vértice."""
    def __init__(s, nome, semente):
        s.nome = nome; s.r = random.Random(semente); s.v = []; s.n = []; s.c = []; s.uv = []; s.f = []; s.m = []
    def soma(s, vs, ns, cs, fs, mat, uvs=None):
        k = len(s.v); s.v += [tuple(v) for v in vs]; s.n += [tuple(uni(n)) for n in ns]
        s.c += [tuple(c) if len(c) == 4 else (*c, 0.0 if mat == 'folha_g' else 1.0) for c in cs]
        s.uv += uvs if uvs is not None else [(0, 0)] * len(vs)
        s.f += [tuple(i + k for i in f) for f in fs]; s.m += [mat] * len(fs)
    def tubo(s, pontos, raios, lados, cor, cor2=None, mat='casca', lobo=None, fecha=False):
        """Tubo que segue os pontos. lobo(anel, angulo) deforma o raio; cor2 é a cor da ponta."""
        P = [np.array(p, float) for p in pontos]; cor2 = cor if cor2 is None else cor2; vs = []; cs = []; uv = []; ns = []; d = 0
        n = lados + 1; e = LADO[mat]
        for i, p in enumerate(P):
            t = uni(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]); a = uni(np.cross(t, (0, 1, 0) if abs(t[1]) < .9 else (1, 0, 0))); b = np.cross(t, a)
            if i: d += np.linalg.norm(p - P[i - 1])
            q = i / (len(P) - 1)
            for k in range(n):
                g = k / lados * math.tau; R = raios[i] * (lobo(i, g) if lobo else 1); o = a * math.cos(g) + b * math.sin(g); vs.append(p + o * R); ns.append(o)
                cs.append((np.array(cor) * (1 - q) + np.array(cor2) * q) * (.9 + .16 * math.sin(g * 3 + i * 1.7))); uv.append((d / e, k / lados * math.tau * max(raios) / e))
        fs = []
        for i in range(len(P) - 1):
            for k in range(lados):
                x = i * n + k; fs += [(x, x + 1, x + n + 1), (x, x + n + 1, x + n)]
        # normal de verdade (os lobos e o afunilar contam)
        V = np.array(vs); N = np.zeros_like(V)
        for f in fs:
            q = np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]); N[list(f)] += q
        for i in range(len(P)): N[i * n] += N[i * n + lados]; N[i * n + lados] = N[i * n]
        if np.sum(N * np.array(ns)) < 0: N = -N; fs = [f[::-1] for f in fs]
        s.soma(vs, N, np.clip(cs, 0, 1), fs, mat, uv)

    # ---- folhagem
    def miolo(s, c, r, cor, z_corta=-.45, sub=1, outros=(), n_up=.35, jit=.08):
        V, F = ico(sub); vs = []; ns = []
        for v in V: k = 1 + s.r.uniform(-jit, jit); vs.append(np.array(c) + v * r * k); ns.append(uni(v / r) + np.array((0, 0, n_up)))
        fs = []
        for f in F:
            m = (V[f[0]] + V[f[1]] + V[f[2]]) / 3
            if m[2] < z_corta: continue
            q = np.array([vs[i] for i in f])
            if any(all(np.sum(((q - o[0]) / (o[1] * .86)) ** 2, axis=1) < 1) for o in outros): continue
            fs.append(tuple(f))
        usa = sorted({i for f in fs for i in f}); mp = {i: k for k, i in enumerate(usa)}
        s.soma([vs[i] for i in usa], [ns[i] for i in usa], [np.array(cor) * (.75 + .35 * (V[i][2] * .5 + .5)) for i in usa], [tuple(mp[i] for i in f) for f in fs], 'folha_g')
    def folha(s, base, dire, up, comp, larg, cor_b, cor_p, normal, dobra=.18, meio=.45):
        """Losango dobrado: base, dois lados e ponta."""
        d = uni(dire); l = uni(np.cross(d, up)); u = uni(np.cross(l, d)); b = np.array(base)
        vs = [b, b + d * comp * meio + l * larg / 2 + u * larg * dobra, b + d * comp - u * comp * .06, b + d * comp * meio - l * larg / 2 + u * larg * dobra]
        cm = (np.array(cor_b) + np.array(cor_p)) / 2
        nl = np.array(normal, float)
        s.soma(vs, [nl, nl + l * .3, nl + d * .15, nl - l * .3], [(*cor_b, .15), (*cm, .5), (*cor_p, 1), (*cm, .5)], [(0, 1, 2), (0, 2, 3)], 'folha_g')


_ico = {}
def ico(sub):
    if sub in _ico: return _ico[sub]
    p = (1 + 5 ** .5) / 2
    V = [uni(v) for v in [(-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1)]]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(sub):
        memo = {}; G = []
        def meio(a, b):
            k = (min(a, b), max(a, b))
            if k not in memo: V.append(uni(V[a] + V[b])); memo[k] = len(V) - 1
            return memo[k]
        for a, b, c in F: x, y, z = meio(a, b), meio(b, c), meio(c, a); G += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        F = G
    _ico[sub] = V, F; return V, F

def esfera_fib(n):
    for i in range(n):
        z = 1 - 2 * (i + .5) / n; r = math.sqrt(1 - z * z); a = i * 2.39996; yield np.array((math.cos(a) * r, math.sin(a) * r, z))

def copa(nome, sem, blocos, folhas, comp, larg, tons, miolo, flores=None, sub=1, zmin=-.35, nucleo=.84, fundo=(.8, .95)):
    """Massa de folhas larga: um miolo por bloco e folhas espalhadas por fora, viradas para cima e caídas na ponta."""
    m = Peca(nome, sem); r = m.r
    B = [(np.array(b[:3]), np.array(b[3:])) for b in blocos]; P = np.array([b[0] for b in B]); R = np.array([b[1] for b in B])
    lo, hi = (P - R).min(0), (P + R).max(0); cen = (lo + hi) / 2; meio = (hi - lo) / 2; area = [(q[0] * q[1] + q[0] * q[2] + q[1] * q[2]) for q in R]
    def luz(p):   # sombra de dentro para fora e de baixo para cima
        return (.5 + .5 * suave(.45, 1.0, float(np.linalg.norm((p - cen) / meio)))) * (.62 + .48 * suave(0, 1, (p[2] - lo[2]) / (hi[2] - lo[2])))
    for i, (c, q) in enumerate(B): m.miolo(c, q * nucleo, np.array(miolo) * luz(c + (0, 0, q[2] * .5)), zmin - .1, sub, [B[j] for j in range(len(B)) if j != i])
    tot = sum(area)
    for i, (c, q) in enumerate(B):
        n = int(folhas * area[i] / tot * 1.45); tom_b = r.uniform(-.12, .12)
        for d in esfera_fib(n):
            if d[2] < zmin: continue
            d = uni(d + np.array([r.uniform(-.16, .16) for _ in range(3)])); p = c + d * q * r.uniform(*fundo)
            if any(np.sum(((p - B[j][0]) / (B[j][1] * .88)) ** 2) < 1 for j in range(len(B)) if j != i): continue
            nm = uni(d / q); t = uni(np.cross(nm, uni([r.uniform(-1, 1) for _ in range(3)])))
            dire = t * .85 + nm * .45 + np.array((0, 0, -.25)); L = comp * r.uniform(.75, 1.25)
            tom = np.array(tons[min(len(tons) - 1, int(r.random() ** 1.3 * len(tons)))]) * (1 + tom_b + r.uniform(-.1, .1)) * luz(p)
            n2 = uni(nm * .62 + uni((p - cen) / meio) * .5 + np.array((0, 0, .3)) + np.array([r.uniform(-.2, .2) for _ in range(3)]))
            m.folha(p, dire, nm, L, larg * L / comp, tom * .72, tom * 1.18, n2)
    if flores:
        cs, nf, tam = flores
        for d in esfera_fib(nf * 2):
            if d[2] < 0: continue
            i = r.randrange(len(B)); c, q = B[i]; p = c + uni(d + np.array([r.uniform(-.3, .3) for _ in range(3)])) * q * 1.02
            if any(np.sum(((p - B[j][0]) / B[j][1]) ** 2) < 1 for j in range(len(B)) if j != i): continue
            k = np.array(r.choice(cs)); a0 = r.random() * 6; nm = uni((p - c) / q)
            ax = uni(np.cross(nm, (.3, .9, .2))); ay = np.cross(nm, ax); vs = [p + nm * tam * .5]; 
            for g in range(5): vs.append(p + (ax * math.cos(a0 + g * 1.2566) + ay * math.sin(a0 + g * 1.2566)) * tam + nm * tam * .15)
            m.soma(vs, [nm + (0, 0, .4)] * 6, [(*(k * .8), .4)] + [(*np.clip(k * 1.1, 0, 1), .6)] * 5, [(0, g + 1, (g + 1) % 5 + 1) for g in range(5)], 'folha_g')
    return m

# ------------------------------------------------------------------ araucária
PINHO = [lin(h) for h in ('#537d33', '#628d39', '#48722f', '#719840')]
def tufo(m, c, s, dire, fora, espinhos, tom, ao):
    """Grimpa: almofada baixa com folhas em ponta saindo para todo lado, como a ponta do galho do pinheiro."""
    r = m.r; q = np.array((s, s, s * .5)); c = np.array(c)
    m.miolo(c, q * .74, tom * .34 * ao, -.2, 0, (), .9, .1)
    for k, d in enumerate(esfera_fib(int(espinhos * 1.5))):
        if d[2] < -.32: continue
        d = uni(d + np.array([r.uniform(-.2, .2) for _ in range(3)])); L = s * r.uniform(.62, .92) * (1.12 if d[2] < .4 else .8)
        p = c + d * q * .5; dd = uni(d * (1, 1, .8) + dire * .3 + np.array((0, 0, .12))); t = tom * r.uniform(.85, 1.2) * ao
        m.folha(p, dd, (0, 0, 1) if abs(dd[2]) < .85 else (1, 0, 0), L, s * .27, t * .55, t * 1.35, uni(d * .65 + fora * .35 + np.array((0, 0, .75))), .25, .5)

def araucaria(nome, sem, H, andares, raio_t=.27):
    """Taça: braços que saem do alto do tronco, abrem e sobem na ponta. Tronco com os anéis dos galhos que caíram."""
    m = Peca(nome, sem); r = m.r; casca, topo = srgb('#6f5947'), srgb('#8d7560')
    inc = [r.uniform(-.12, .12), r.uniform(-.12, .12)]; eixo = lambda z: np.array((inc[0] * (z / H) ** 2 * H * .3, inc[1] * (z / H) ** 2 * H * .3, z))
    zs = [-.12, .1, .45]; rs = [1.75, 1.35, 1.02]
    for k in range(6): z = H * (.15 + .105 * k); zs += [z - .05, z + .02]; rs += [.98 - .085 * k, 1.1 - .085 * k]
    zs += [H * .86, H * 1.04]; rs += [.4, .16]
    fase = r.random() * 6
    m.tubo([eixo(z) for z in zs], [raio_t * x for x in rs], 9, casca, topo, lobo=lambda i, a: 1 + (.13 if i < 2 else .03) * math.sin(a * 4 + fase) + (.05 if i < 3 else .0) * math.sin(a * 7))
    zt = max(z + R * .35 for z, R, n, s in andares) * H; zb = min(z for z, R, n, s in andares) * H
    for an, (z, R, n, s) in enumerate(andares):
        giro = r.random() * 6
        for k in range(n):
            a = giro + (k + r.uniform(-.22, .22)) * math.tau / n; q = R * H * r.uniform(.84, 1.08); d = np.array((math.cos(a), math.sin(a), 0)); o = eixo(z * H + r.uniform(-.12, .12))
            sobe = q * r.uniform(.3, .42); P = [o, o + d * q * .5 + (0, 0, sobe * .1), o + d * q + (0, 0, sobe)]
            m.tubo(P, [.07 * H / 7, .05 * H / 7, .03 * H / 7], 4, casca * .8, casca * .7)
            tom = PINHO[r.randrange(4)] * r.uniform(.9, 1.1)
            lado = np.array((-d[1], d[0], 0)) * r.choice((-1, 1))
            for t, e, desv in ((1.0, 1.0, 0), (.66, .8, .3)) if R > .2 else ((1.0, 1.0, 0),):
                p = P[1] + (P[2] - P[1]) * (t * 2 - 1) if t > .5 else P[0]
                p = p + lado * desv * s * H + (0, 0, .1 * H / 7); ao = (.62 + .38 * suave(.35, 1, np.linalg.norm(p[:2]) / (R * H))) * (.72 + .28 * suave(zb, zt, p[2]))
                tufo(m, p, s * H * e * r.uniform(.9, 1.1), d, uni((p[0], p[1], .2)), 24 if t == 1.0 else 17, tom, ao)
    tufo(m, eixo(H * 1.08), .075 * H, np.zeros(3), np.array((0, 0, 1.)), 22, PINHO[1], 1.0); return m

# ------------------------------------------------------------------ umbu e pinheiro
def umbu(nome, sem):
    """Tronco de umbu velho: base inchada que escorre em raízes, e vários troncos que abrem para segurar a copa."""
    m = Peca(nome, sem); r = m.r; c0, c1 = srgb('#d6c2a8'), srgb('#e8d8c0'); musgo = srgb('#a3b368'); N = 28; raizes = 7; fase = .6
    sulco = [r.uniform(-.04, .04) for _ in range(N)]
    def lobo(i, a):   # gomos fundos embaixo, que somem para cima
        g = max(0, .5 + .5 * math.cos(a * raizes + fase + .5 * math.sin(a * 2))); return 1 + (.62, .5, .34, .22, .14, .09, .06)[i] * (g ** 1.5 - .3) + sulco[int(round(a / math.tau * N)) % N]
    m.tubo([(0, 0, -.12), (0, 0, .08), (.0, .01, .3), (.02, .02, .62), (.03, .02, 1.0), (.04, .02, 1.4), (.05, .02, 1.62)], [1.32, 1.12, .93, .8, .72, .68, .5], N, c0 * .8, c1, lobo=lobo)
    # raízes que saem do pé e afundam na grama
    for k in range(raizes):
        a = (k * math.tau - fase) / raizes + r.uniform(-.1, .1); L = r.uniform(1.65, 2.2); w = r.choice((-1, 1)) * r.uniform(.12, .3); P = []
        for t, z in ((.28, .42), (.42, .27), (.6, .17), (.8, .08), (1.0, -.1)): b = a + w * (t - .3) * 1.4; P.append((math.cos(b) * L * t, math.sin(b) * L * t, z))
        m.tubo(P, [.26, .23, .17, .115, .05], 7, c0 * .95, c0 * .72, lobo=lambda i, g: 1 + .08 * math.sin(g * 3 + i))
        if k % 2: b = a - w * .8; p = np.array(P[2]); d = np.array((math.cos(b - w), math.sin(b - w), 0)); m.tubo([p, p + d * .35 - (0, 0, .06), p + d * .75 - (0, 0, .24)], [.12, .09, .04], 6, c0 * .85, c0 * .7)
    # troncos: cada um sai da base, abre em curva e se divide em dois dentro da copa
    for k, (a, ab, h, g) in enumerate(((.3, 1.9, 3.9, .33), (1.7, 1.75, 4.1, .29), (2.9, 1.8, 3.8, .32), (4.1, 1.85, 4.0, .3), (5.3, 1.6, 4.2, .27), (.9, .35, 4.7, .3))):
        d = np.array((math.cos(a), math.sin(a), 0)); l = np.array((-d[1], d[0], 0)); tor = r.uniform(-.2, .2); cen = np.array((.04, .02, 0))
        P = [cen + d * .3 + (0, 0, .95), cen + d * (.36 + ab * .1) + (0, 0, 1.6), cen + d * ab * .5 + l * tor + (0, 0, 2.35), cen + d * ab * .82 + l * tor * .6 + (0, 0, h - .75), cen + d * ab * 1.1 + (.3, .2, h)]
        m.tubo(P, [g * 1.45, g * 1.12, g * .86, g * .62, g * .3], 9, c1 * .95, c1 * .8, lobo=lambda i, q, f=k: 1 + .07 * math.sin(q * 3 + f + i * .8))
        for s in (-1, 1): p = P[2] if s > 0 else P[3]; q = uni(d * .7 + l * s * .9 + np.array((0, 0, 1.0))); m.tubo([p, p + q * .7, p + q * 1.35 + d * .2], [g * .55, g * .38, g * .15], 6, c1 * .88, c1 * .75)
    for i, (x, y, z) in enumerate(m.v):   # sombra na dobra e no pé, musgo do lado sul
        q = np.array(m.c[i][:3]) * (.62 + .38 * suave(-.05, .7, z)) * (.72 + .28 * suave(4.2, 2.4, z)); t = .5 * suave(.1, .9, m.n[i][2] * .7 - y * .35 + .35 * math.sin(x * 4 + z * 3)) * suave(1.5, .1, z)
        m.c[i] = (*np.clip(q * (1 - t) + musgo * t * .8, 0, 1), 1.0)
    return m
def copa_umbu(nome, sem):
    """Guarda-chuva largo e baixo, de folha miúda e fechada, em almofadas."""
    r = random.Random(sem); B = [(.62, .4, 5.15, 1.5, 1.4, .92)]
    for k in range(5): a = k * math.tau / 5 + .4; B.append((.62 + math.cos(a) * 1.45, .4 + math.sin(a) * 1.4, 4.75 + r.uniform(-.12, .15), 1.18, 1.12, .82))
    for k in range(9): a = k * math.tau / 9 + r.uniform(-.1, .1); q = r.uniform(.94, 1.06); B.append((.62 + math.cos(a) * 2.35 * q, .4 + math.sin(a) * 2.2 * q, 3.98 + r.uniform(-.2, .16), r.uniform(.86, 1.02), r.uniform(.84, .98), r.uniform(.62, .74)))
    return copa(nome, sem, B, 2300, .5, .27, [lin(h) for h in ('#5a8a36', '#4f7f33', '#6a993e', '#7ba447')], lin('#35552b'), nucleo=.62, fundo=(.5, 1.0))
def tronco_pinheiro(nome, sem, H):
    m = Peca(nome, sem); fase = m.r.random() * 6; c = srgb('#6d4a35')
    m.tubo([(0, 0, -.2), (0, 0, .08), (0, 0, .45), (0, 0, 1.4), (0, 0, H * .55), (0, 0, H * .96)], [.44, .32, .235, .205, .14, .03], 9, c * .85, srgb('#8d6143'), lobo=lambda i, a: 1 + (.3, .2, .07, .03, .02, 0)[i] * math.sin(a * 4 + fase) + .04 * math.sin(a * 9 + i))
    return m
def pinheiro(nome, sem, H, z0, R, andares, tons):
    """Pinheiro de galhos em andares: cada galho cai e levanta a ponta, com dedos de agulha dos dois lados."""
    m = Peca(nome, sem); r = m.r; giro = r.random() * 6
    for i in range(andares):
        q = i / (andares - 1); z = z0 + (H - z0) * (q ** .92) * .93; Ra = R * (1 - q) ** .82 + .2; n = max(5, round(11 - 6 * q)); giro += 1.1; ao = .62 + .42 * q
        m.miolo((0, 0, z - .05), np.array((Ra * .56, Ra * .56, (H - z0) / andares * .85)), lin('#24421f') * ao, -1, 0, (), .5, .1)
        for k in range(n):
            a = giro + (k + r.uniform(-.2, .2)) * math.tau / n; L = Ra * r.uniform(.86, 1.1); d = np.array((math.cos(a), math.sin(a), 0)); l = np.array((-d[1], d[0], 0)); cai = L * r.uniform(.3, .4) * (1 - q * .5); tom = r.choice(tons) * r.uniform(.88, 1.14)
            ponto = lambda t: d * L * t + np.array((0, 0, z + .12 - cai * math.sin(min(1, t * 1.1) * 1.75)))
            fora = uni(d * .55 + np.array((0, 0, .8)))
            m.folha(ponto(.12), ponto(.8) - ponto(.12), (0, 0, 1), L * .8, L * .46, tom * .34 * ao, tom * .75 * ao, fora, .22, .6)   # massa do galho
            D = 4 if q < .75 else 3
            for g in range(D):
                t = .34 + .58 * g / D; p = ponto(t); w = L * (.46 - .3 * (t - .3))
                for s in (-1, 1): m.folha(p, d * (.62 + .3 * t) + l * s * (.8 - .3 * t) + np.array((0, 0, -.2 + r.uniform(-.1, .12))), (0, 0, 1), w * r.uniform(.85, 1.12), w * .36, tom * (.5 + .2 * t) * ao, tom * (1.02 + .28 * t) * ao, uni(fora + l * s * .35), .3, .42)
            m.folha(ponto(.76), d + np.array((0, 0, -.05)), (0, 0, 1), L * .34, L * .15, tom * .75 * ao, tom * 1.38 * ao, fora, .3, .4)
    for k in range(6): a = k * math.tau / 6; m.folha((0, 0, H * .93), (math.cos(a) * .35, math.sin(a) * .35, 1), (math.cos(a), math.sin(a), 0), H * .085, .12, tons[0] * .7, tons[0] * 1.35, uni((math.cos(a), math.sin(a), .7)))
    return m

# ------------------------------------------------------------------ xaxim (samambaia-açu)
def xaxim(nome, sem, H=1.62, n=11):
    m = Peca(nome, sem); r = m.r; fase = r.random() * 6
    m.tubo([(0, 0, -.1), (.01, 0, .25), (.03, .02, H * .6), (.04, .03, H)], [.3, .21, .17, .2], 9, srgb('#4a3222'), srgb('#7a563a'), lobo=lambda i, a: 1 + .12 * math.sin(a * 5 + fase + i))
    for anel, (nn, inc, comp, alt) in enumerate(((n, 0, 1.28, .34), (n - 5, .4, .85, .55))):
        for k in range(nn):
            a = (k + inc + r.uniform(-.15, .15)) * math.tau / nn; d = np.array((math.cos(a), math.sin(a), 0)); l = np.array((-d[1], d[0], 0)); L = comp * r.uniform(.88, 1.1)
            tom = lin(r.choice(('#5c9338', '#6da343', '#4f8433'))) * r.uniform(.9, 1.15)
            ponto = lambda t: np.array((.04, .03, H)) + d * L * (t * .98) + np.array((0, 0, alt * math.sin(t * 2.5) - .42 * t * t))
            N = 8
            for i in range(N):   # pares de folíolos: dentados dos dois lados da nervura
                t0 = .04 + .93 * i / N; t1 = t0 + 1.12 / N; p0, p1 = ponto(t0), ponto(min(1, t1)); w = .27 * L * math.sin(math.pi * min(1, .16 + t0 * .84)) ** .8; c = tom * (.6 + .5 * t0); nm = uni(np.cross(p1 - p0, l)); nm = nm if nm[2] > 0 else -nm
                for s in (-1, 1):
                    pt = p1 + l * s * w - (0, 0, w * .35) + (p1 - p0) * .25
                    m.soma([p0, p1, pt], [nm + (0, 0, .7), nm + (0, 0, .7), nm + l * s * .5 + (0, 0, .5)], [(*(c * .7), t0 * .5), (*(c * .85), t1 * .5), (*np.clip(c * 1.3, 0, 1), .8)], [(0, 1, 2)], 'folha_g')
            p0, p1 = ponto(.93), ponto(1.06); m.soma([p0 - l * .03, p0 + l * .03, p1], [(0, 0, 1)] * 3, [(*tom, .7)] * 3, [(0, 1, 2)], 'folha_g')
    return m

# ------------------------------------------------------------------ pedras
def bloco(m, c, tam, rz, pontos, cor, musgo, chanfro=.06, chato=.0, mat='pedra_g', terra=True, liq=None):
    """Pedra lascada: casco convexo de poucos pontos, planos grandes e quina chanfrada mais clara."""
    import bpy, bmesh
    r = m.r; bm = bmesh.new()
    for d in esfera_fib(pontos):
        k = r.uniform(.82, 1.08); v = d + np.array([r.uniform(-.28, .28) for _ in range(3)]); v = uni(v) * k
        v = np.sign(v) * np.abs(v) ** .82; bm.verts.new((v[0], v[1], max(v[2], -.75)))
    h = bmesh.ops.convex_hull(bm, input=bm.verts[:]); bmesh.ops.delete(bm, geom=list({g for g in h['geom_interior'] + h['geom_unused'] if isinstance(g, bmesh.types.BMVert)}), context='VERTS')
    cs, sn = math.cos(rz), math.sin(rz); z0 = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        x, y, z = v.co; x *= tam[0] / 2; y *= tam[1] / 2; v.co = (x * cs - y * sn + c[0], x * sn + y * cs + c[1], (z - z0) / 1.8 * tam[2] + c[2])
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(16), verts=bm.verts[:], edges=bm.edges[:]); bm.faces.ensure_lookup_table()
    grandes = bm.faces.layers.int.new('g')
    for f in bm.faces: f[grandes] = 1
    if chanfro: bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=min(tam) * chanfro, segments=1, profile=.6, affect='EDGES', clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update()
    # normal pesada pela área: a face grande fica plana e o chanfro faz a passagem
    base = srgb(cor); mg = srgb(musgo) if musgo else None; e = LADO[mat]; vn = {}
    for v in bm.verts: s_ = np.zeros(3); [s_.__iadd__(np.array(f.normal) * f.calc_area() ** 1.5) for f in v.link_faces]; vn[v] = uni(s_)
    top = max(v.co.z for v in bm.verts); f1, f2 = r.random() * 9, r.random() * 9
    for f in bm.faces:
        tom = 1 + (r.uniform(-.09, .09) if f[grandes] else .16); nf = np.array(f.normal); k = max(range(3), key=lambda i: abs(nf[i])); ax = [i for i in range(3) if i != k]; vs = []; ns = []; cv = []; uv = []
        if nf[2] < -.8: continue
        for v in f.verts:
            p = np.array(v.co); n = vn[v]; q = base * tom * (.62 + .42 * suave(0, .55, (p[2] - c[2]) / max(tam[2], .01)) if terra else 1) * (.9 + .16 * max(0, n[2]))
            if mg is not None:   # musgo por cima e do lado da sombra (sul: -Y do Blender vira +Z)
                t = suave(.55, .95, n[2] + .28 * math.sin(p[0] * 5.1 / max(tam[0], .4) + f1) + .22 * math.sin(p[1] * 6.3 / max(tam[1], .4) + f2)) * .85; q = q * (1 - t) + mg * r.uniform(.86, 1.0) * t
            vs.append(p); ns.append(n if not f[grandes] else uni(n * .35 + nf * .65)); cv.append(np.clip(q, 0, 1)); uv.append((p[ax[0]] / e, p[ax[1]] / e))
        m.soma(vs, ns, cv, [(0, i, i + 1) for i in range(1, len(vs) - 1)], mat, uv)
    bm.free(); return top

CINZA = ('#9a8570', '#8c7a65', '#a08e75', '#857563')
def pedra(nome, sem, tam, pontos=15, extra=2, musgo='#6f8a42'):
    m = Peca(nome, sem); r = m.r
    bloco(m, (0, 0, -.04), tam, r.random() * 6, pontos, CINZA[sem % 4], musgo)
    for k in range(extra):
        a = r.random() * 6; e = r.uniform(.24, .4); bloco(m, (math.cos(a) * tam[0] * .42, math.sin(a) * tam[1] * .42, -.03), (tam[0] * e, tam[1] * e, tam[2] * e * 1.1), r.random() * 6, 9, CINZA[r.randrange(4)], None, .07)
    return m
def rochedo(nome, sem, s):
    m = Peca(nome, sem); r = m.r
    for x, y, tx, ty, tz, p in ((0, .1, 1.55, 1.25, 1.5, 17), (-.62, -.18, 1.0, .9, .95, 14), (.66, -.12, .95, .85, .72, 13), (.15, -.5, .7, .6, .45, 11), (-.2, .45, .9, .7, 1.05, 13)):
        bloco(m, (x * s, y * s, -.12 * s), (tx * s, ty * s, tz * s), r.random() * 6, p, r.choice(('#8b8478', '#7d776d', '#979083')), '#64823b', .05)
    return m
def basalto(nome, sem, w, h):
    """Paredão em colunas de seis lados, quebradas em degraus, com musgo nos patamares."""
    m = Peca(nome, sem); r = m.r; n = int(w / .62); e = LADO['pedra_g']
    for k in range(n):
        for j in range(3):
            x = -w / 2 + w * (k + .5) / n + (j % 2) * .3; y = j * .55; H = h * (r.uniform(.86, 1.0) if j else r.uniform(.5, .9)); a0 = r.uniform(-.15, .15); cor = srgb(r.choice(('#8a8478', '#7b766c', '#938c7f', '#807d76'))); z = -.15; R = .42
            corta = [H] if j else sorted((r.uniform(.35, .6) * H, H))
            for i, zt in enumerate(corta):
                dx, dy = r.uniform(-.03, .03), r.uniform(-.03, .03); topo = i == len(corta) - 1; aneis = ((z, R), (zt - .06, R * .985), (zt, R * .86)); vs = []
                P = [[np.array((x + dx + math.cos(a0 + g * math.tau / 6) * q, y + dy + math.sin(a0 + g * math.tau / 6) * q, zz)) for g in range(6)] for zz, q in aneis]
                for g in range(6):
                    if j and math.sin(a0 + (g + .5) * math.tau / 6) > .3 and j < 2: continue   # costas: nunca aparecem
                    a = a0 + (g + .5) * math.tau / 6; o = np.array((math.cos(a), math.sin(a), 0)); h2 = (g + 1) % 6; t = cor * r.uniform(.9, 1.08)
                    q = [P[0][g], P[0][h2], P[1][h2], P[1][g]]; m.soma(q, [o] * 4, [t * (.55 if z < 0 else .85)] * 2 + [t] * 2, [(0, 1, 2), (0, 2, 3)], 'pedra_g', [(p[0] / e + p[1] / e, p[2] / e) for p in q])
                    q = [P[1][g], P[1][h2], P[2][h2], P[2][g]]; m.soma(q, [o + (0, 0, .3)] * 2 + [o * .4 + (0, 0, 1)] * 2, [np.clip(t * 1.2, 0, 1)] * 4, [(0, 1, 2), (0, 2, 3)], 'pedra_g', [(p[0] / e + p[1] / e, p[2] / e) for p in q])
                mus = topo and r.random() < .75; mg = srgb(r.choice(('#64823b', '#75934a', '#587536'))); q = [P[2][g] for g in range(6)] + [np.mean(P[2], 0) + (0, 0, .07 if mus else .01)]
                m.soma(q, [(0, 0, 1)] * 7, [(mg * .85 + cor * .15 if mus and g % 3 else cor * 1.05) for g in range(6)] + [mg * 1.08 if mus else cor], [(g, (g + 1) % 6, 6) for g in range(6)], 'pedra_g', [(p[0] / e, p[1] / e) for p in q]); z = zt
    for k in range(int(w * 1.5)): bloco(m, (r.uniform(-w / 2, w / 2), r.uniform(-.8, -.42), -.08), (r.uniform(.45, .85), r.uniform(.4, .7), r.uniform(.3, .6)), r.random() * 6, 10, r.choice(('#7d776c', '#8a8377')), '#64823b' if k % 2 else None, .05)
    return m

# ------------------------------------------------------------------ madeira caída
def corte(m, centro, eixo, raio, pontos, claro='#d9a873', simples=False):
    """Topo serrado: borda de casca, alburno claro e anéis até o cerne."""
    e = LADO['casca']; n = len(pontos); C = np.array(centro); eixo = uni(eixo); aneis = ((1.0, '#6b4a33', 0), (.9, '#8a6040', .012), (.86, claro, .004), (.62, '#c08a57', .004), (.57, '#dcae78', .004), (.3, '#b9814e', .004), (.24, '#d3a069', .004)); aneis = (aneis[0], aneis[2], aneis[3], aneis[5]) if simples else aneis; vs = []; cs = []
    for q, h, z in aneis:
        for p in pontos: vs.append(C + (np.array(p) - C) * q + eixo * z); cs.append(srgb(h))
    vs.append(C + eixo * .004); cs.append(srgb('#a8713f')); fs = []
    for i in range(len(aneis) - 1):
        for k in range(n): a, b = i * n + k, i * n + (k + 1) % n; fs += [(a, b, b + n), (a, b + n, a + n)]
    k0 = (len(aneis) - 1) * n; fs += [(k0 + k, k0 + (k + 1) % n, len(vs) - 1) for k in range(n)]
    f = fs[0]
    if np.dot(np.cross(vs[f[1]] - vs[f[0]], vs[f[2]] - vs[f[0]]), eixo) < 0: fs = [f[::-1] for f in fs]
    m.soma(vs, [eixo] * len(vs), cs, fs, 'casca', [(p[0] / e * .3, p[1] / e * .3) for p in vs])
def toco(nome, sem, H, R, raizes, musgo):
    m = Peca(nome, sem); r = m.r; L = 12; fase = r.random() * 6; torto = np.array((r.uniform(-.05, .05), r.uniform(-.05, .05), 0)); casca = srgb('#83604a')
    sul = [r.uniform(-.05, .05) for _ in range(L + 1)]; sul[L] = sul[0]
    def lobo(i, a):
        k = int(round(a / math.tau * L)); p = max(0, math.cos(a * raizes + fase)) ** 1.6; return 1 + (.95, .5, .14, .04, .02)[i] * p + sul[k] * (1 if i > 1 else .4)
    zs = [-.05, .07, .22, H * .7, H]; inclina = r.uniform(.05, .14); P = [np.array((0, 0, z)) + torto * z / H for z in zs]
    k0 = len(m.v); m.tubo(P, [R * 1.12, R * 1.08, R * 1.0, R * .92, R * .9], L, casca * .72, casca * 1.15, lobo=lobo)
    # topo inclinado, como corte de machado
    for i in range(k0 + 4 * (L + 1), len(m.v)): x, y, z = m.v[i]; m.v[i] = (x, y, z + x / R * inclina * .5)
    topo = [m.v[k0 + 4 * (L + 1) + k] for k in range(L)]; corte(m, np.mean(topo, 0), (-inclina * .5 / 1, 0, 1), R, topo)
    if musgo:
        mg = srgb('#6f8a42')
        for i in range(k0, len(m.v)):
            x, y, z = m.v[i]; t = .75 * suave(.2, .9, math.sin(math.atan2(y, x) * 1 + 1.2)) * suave(H * .95, H * .2, z)
            if z < H * .93: m.c[i] = (*(np.array(m.c[i][:3]) * (1 - t) + mg * t), 1.0)
    return m
def tora(nome, sem, comp, R, ang, musgo):
    m = Peca(nome, sem); r = m.r; d = np.array((math.cos(ang), math.sin(ang), 0)); L = 12; fase = r.random() * 6; c = srgb('#86634a'); curva = r.uniform(-.06, .06); l = np.array((-d[1], d[0], 0))
    P = [d * comp * t + l * curva * (1 - (2 * t) ** 2) + np.array((0, 0, R * .92)) for t in (-.5, -.44, -.15, .16, .45, .5)]; k0 = len(m.v)
    m.tubo(P, [R * .95, R * 1.04, R * .97, R * 1.0, R * .95, R * .86], L, c * .95, c * 1.08, lobo=lambda i, a: 1 + .05 * math.sin(a * 5 + fase + i * .6) + .03 * math.sin(a * 9 - i))
    k1 = len(m.v)
    corte(m, P[0], -d, R, [m.v[k0 + k] for k in range(L)], simples=True); corte(m, P[-1], d, R, [m.v[k0 + 5 * (L + 1) + k] for k in range(L)], simples=True)
    # toco de galho quebrado
    o = P[2] + np.array((0, 0, R * .5)) + l * R * .5; g = uni(l * .8 + np.array((0, 0, .9)) + d * .3); k2 = len(m.v); m.tubo([o, o + g * R * .9], [R * .3, R * .24], 5, c * .8, c); corte(m, o + g * R * .9, g, R * .24, [m.v[k2 + 6 + k] for k in range(5)], simples=True)
    for i in range(k0, k1):   # sombra embaixo, musgo em cima
        x, y, z = m.v[i]; q = np.array(m.c[i][:3]) * (.55 + .5 * suave(0, R * 1.3, z))
        if musgo: t = .8 * suave(.6, 1.0, m.n[i][2] + .3 * math.sin((x * d[0] + y * d[1]) * 6 + fase)); q = q * (1 - t) + srgb('#6f8a42') * t
        m.c[i] = (*np.clip(q, 0, 1), 1.0)
    return m

# ------------------------------------------------------------------ lista
VERDE = [lin(h) for h in ('#5f8f33', '#6f9d3a', '#568531', '#83ac45')]
def arvores():
    C = json.load(open(AQUI + '/copas.json')); s = {}
    # um verde para cada árvore do sítio, perto do que cada uma já tinha
    TONS = {'commontree_1_2': VERDE, 'commontree_2_2': [lin(h) for h in ('#5a8a36', '#4f7f33', '#6a993e', '#7ba447')], 'commontree_3_2': [lin(h) for h in ('#6b9a35', '#7ba83c', '#5f8d32', '#93b849')],
            'commontree_4_2': [lin(h) for h in ('#5d8c35', '#6c9a3c', '#527f31', '#80a846')], 'commontree_5_2': [lin(h) for h in ('#7a9f38', '#8bae41', '#688f34', '#a2bd50')]}
    for k, t in TONS.items(): s[k] = (lambda k=k, t=t: copa(k, 3 + len(k), C[k], 500, .47, .26, t, lin('#3f6430')))
    s['natureza_umbucopa'] = lambda: copa_umbu('natureza_umbucopa', 17); s['natureza_umbu'] = lambda: umbu('natureza_umbu', 9)
    PA, PB = [lin(h) for h in ('#4a7a3c', '#558741', '#3f6d38')], [lin(h) for h in ('#4f8048', '#447340', '#5c8c4a')]
    s['pinheiro_tronco'] = lambda: tronco_pinheiro('pinheiro_tronco', 5, 6.8)
    s['pinheiro_a1'] = lambda: pinheiro('pinheiro_a1', 21, 7.1, 1.75, 2.3, 9, PA); s['pinheiro_a2'] = lambda: pinheiro('pinheiro_a2', 33, 7.2, 1.55, 2.15, 9, PB)
    s['pinheiro_b1'] = lambda: pinheiro('pinheiro_b1', 26, 7.15, 1.3, 2.65, 9, PB); s['pinheiro_b2'] = lambda: pinheiro('pinheiro_b2', 38, 7.05, 1.4, 2.5, 8, PA)
    F = lambda *h: [lin(x) for x in h]
    s['arbusto1'] = lambda: copa('arbusto1', 11, C['natureza_arbusto1'], 195, .2, .115, F('#5c8a36', '#6b9a3e', '#4f7c33'), lin('#2f4f28'), sub=0, zmin=-.6)
    s['arbusto2'] = lambda: copa('arbusto2', 12, C['natureza_arbusto2'], 210, .19, .12, F('#6f9540', '#7fa548', '#5f8638'), lin('#38542b'), sub=0, zmin=-.6)
    s['arbustoflor'] = lambda: copa('arbustoflor', 13, C['natureza_arbustoflor'], 150, .15, .09, F('#5f8f3a', '#6e9e42', '#528035'), lin('#32542a'), (F('#f3c7da', '#ec9fc0', '#f7e6ee'), 20, .06), 0, -.6)
    s['arbustofrutas'] = lambda: copa('arbustofrutas', 14, C['natureza_arbustofrutas'], 140, .14, .085, F('#568538', '#649440', '#4b7833'), lin('#2f4f28'), (F('#c7362c', '#d9483a', '#a82a2a'), 18, .045), 0, -.6)
    A = lambda e: ((.70, .30, 6, .078 * e), (.83, .335, 8, .088 * e), (.94, .255, 6, .082 * e), (1.02, .13, 4, .072 * e))
    s['araucaria_a1'] = lambda: araucaria('araucaria_a1', 71, 6.9, A(1))
    s['araucaria_a2'] = lambda: araucaria('araucaria_a2', 85, 7.1, ((.66, .24, 5, .07), (.80, .35, 8, .09), (.92, .30, 7, .086), (1.01, .15, 4, .074)))
    s['araucaria_a3'] = lambda: araucaria('araucaria_a3', 93, 6.7, ((.78, .34, 8, .092), (.91, .31, 8, .088), (1.01, .17, 5, .08)), .3)
    s['araucaria_b1'] = lambda: araucaria('araucaria_b1', 72, 5.5, A(1.08), .24)
    s['araucaria_b2'] = lambda: araucaria('araucaria_b2', 88, 5.7, ((.60, .27, 6, .08), (.74, .33, 7, .092), (.88, .28, 6, .09), (1.0, .17, 4, .08)), .23)
    for k, (x, h, n) in enumerate(((101, 1.62, 11), (108, 1.4, 10))): s[f'xaxim_{k + 1}'] = lambda k=k, x=x, h=h, n=n: xaxim(f'xaxim_{k + 1}', x, h, n)
    return s
def soltos():
    s = {}
    P = {'pedra1': ((.88, .8, .66), 15, 1), 'pedra2': ((.6, .54, .36), 13, 0), 'pedra4': ((.78, .72, .5), 14, 1)}
    for k, (t, p, x) in P.items():
        for v in range(3): s[f'{k}_{v + 1}'] = lambda k=k, t=t, p=p, x=x, v=v: pedra(f'{k}_{v + 1}', 40 + v * 7 + len(s) + ord(k[-1]), (t[0] * (1, .94, 1.04)[v], t[1] * (1, 1.08, .9)[v], t[2] * (1, .86, 1.08)[v]), p, x, '#5a7430' if v != 1 else '#747a45')
    s['toco_1'] = lambda: toco('toco_1', 51, .56, .235, 5, False); s['toco_2'] = lambda: toco('toco_2', 57, .47, .26, 4, True); s['toco_3'] = lambda: toco('toco_3', 63, .62, .22, 6, False)
    s['tora_1'] = lambda: tora('tora_1', 52, 1.66, .2, .85, False); s['tora_2'] = lambda: tora('tora_2', 58, 1.5, .215, .85, True); s['tora_3'] = lambda: tora('tora_3', 69, 1.72, .185, .85, True)
    s['rochedo_a'] = lambda: rochedo('rochedo_a', 76, 1.0); s['rochedo_a2'] = lambda: rochedo('rochedo_a2', 79, 1.0); s['rochedo_b'] = lambda: rochedo('rochedo_b', 81, .62)
    s['basalto_a'] = lambda: basalto('basalto_a', 74, 4.0, 3.6); s['basalto_b'] = lambda: basalto('basalto_b', 75, 4.0, 3.0)
    s['canteiro_1'] = lambda: canteiro('canteiro_1', 38, ('#f2c14e', '#f3e9da', '#d9453a')); s['canteiro_2'] = lambda: canteiro('canteiro_2', 44, ('#e58fb0', '#f3e9da', '#c94a6a'))
    AZ, RO, LI = '#8494d8', '#c08fce', '#a6b0e6'
    for k, c in enumerate(((AZ, LI, AZ), (RO, LI, '#dba6cf'), (AZ, RO, LI))): s[f'hortensia_{k + 1}'] = lambda k=k, c=c: hortensia(f'hortensia_{k + 1}', 60 + k, c)
    return s

# ------------------------------------------------------------------ jardim da praça
def canteiro(nome, sem, cores):
    """Roda de pedras talhadas, folhagem baixa e flores em anéis."""
    m = Peca(nome, sem); r = m.r; N = 16; e = LADO['pedra_g']; terra = srgb('#5d4029')
    for k in range(N):   # pedra a pedra, com a junta aparecendo
        a0, a1 = (k + .035) / N * math.tau, (k + .965) / N * math.tau; am = (a0 + a1) / 2; cor = srgb('#bdb3a0') * r.uniform(.86, 1.06); h = .23 + r.uniform(-.015, .015); o = np.array((math.cos(am), math.sin(am), 0)); P = lambda a, q, z: np.array((math.cos(a) * q, math.sin(a) * q, z))
        perfil = ((1.25, -.02, .6), (1.25, h - .05, 1.0), (1.2, h, 1.15), (1.06, h, 1.1), (1.02, h - .1, .6)); ns = (o, o + (0, 0, .3), o * .3 + (0, 0, 1), -o * .2 + (0, 0, 1), -o)
        vs = [P(a, q, z) for q, z, _ in perfil for a in (a0, a1)]; m.soma(vs, [n for n in ns for _ in (0, 1)], [np.clip(cor * t, 0, 1) for _, _, t in perfil for _ in (0, 1)], [f for i in range(4) for f in ((i * 2, i * 2 + 1, i * 2 + 3), (i * 2, i * 2 + 3, i * 2 + 2))], 'pedra_g', [(am * 1.25 / e + (j % 2) * .27, (j // 2) * .12) for j in range(10)])
    m.soma([(0, 0, .19)] + [(math.cos(k / N * math.tau) * 1.1, math.sin(k / N * math.tau) * 1.1, .15) for k in range(N)], [(0, 0, 1)] * (N + 1), [terra] * (N + 1), [(0, k + 1, (k + 1) % N + 1) for k in range(N)], 'casca')
    verdes = [lin(h) for h in ('#4f7d33', '#5f8f3a', '#6d9c42')]
    for k in range(190):
        q = 1.0 * math.sqrt((k + .5) / 190); a = k * 2.39996; o = np.array((math.cos(a), math.sin(a), 0)); d = uni(o * r.uniform(.2, 1) + np.array((r.uniform(-.6, .6), r.uniform(-.6, .6), r.uniform(.5, 1.1)))); t = r.choice(verdes) * r.uniform(.85, 1.15)
        m.folha(o * q * .95 + (0, 0, .17 + .06 * (1 - q)), d, o + (0, 0, .5), r.uniform(.24, .33), .17, t * .55, t * 1.15, uni(d * .4 + (0, 0, 1)))
    for k in range(62):
        q = .98 * math.sqrt((k + .5) / 62); a = k * 2.39996 + .8; flor(m, np.array((math.cos(a) * q, math.sin(a) * q, .37 + .09 * (1 - q) + r.uniform(-.02, .03))), uni((math.cos(a) * q * .4 + r.uniform(-.2, .2), math.sin(a) * q * .4 + r.uniform(-.2, .2), 1)), r.uniform(.075, .1), lin(cores[min(len(cores) - 1, int(q * len(cores)))]) * r.uniform(.88, 1.1))
    return m
def flor(m, p, n, tam, cor, miolo=None):
    a0 = m.r.random() * 6; ax = uni(np.cross(n, (.3, .9, .2))); ay = np.cross(n, ax); mi = lin('#e0b040') if miolo is None else miolo; vs = [p + n * tam * .1]
    for g in range(10): q = tam * (1 if g % 2 else .52); vs.append(p + (ax * math.cos(a0 + g * .6283) + ay * math.sin(a0 + g * .6283)) * q + n * tam * (.3 if g % 2 else .12))
    m.soma(vs, [n + (0, 0, .4)] * 11, [(*mi, .5)] + [(*np.clip(cor * (1.12 if g % 2 else .7), 0, 1), .6) for g in range(10)], [(0, g + 1, (g + 1) % 10 + 1) for g in range(10)], 'folha_g')
def hortensia(nome, sem, cores):
    """Moita redonda de folha larga com cachos de florzinhas (bola facetada com pétalas por fora)."""
    m = copa(nome, sem, ((0, 0, .28, .5, .5, .34), (.26, .14, .24, .34, .32, .26), (-.24, .2, .23, .34, .33, .25), (-.02, -.3, .22, .36, .3, .25)), 190, .24, .16, [lin(h) for h in ('#4d7f38', '#5c9040', '#44702f')], lin('#2f5128'), zmin=-.4); r = m.r
    for k in range(13):
        a = k * 2.39996; q = .56 * math.sqrt((k + .3) / 13); p = np.array((math.cos(a) * q, math.sin(a) * q, .36 + .3 * (1 - (q / .58) ** 2))); s = r.uniform(.125, .155); cor = lin(cores[r.randrange(len(cores))]) * r.uniform(.9, 1.08)
        m.miolo(p, np.array((s, s, s * .8)) * .9, cor * .62, -.3, 0, (), .3, .04)
        for d in esfera_fib(22):
            if d[2] < -.2: continue
            c = p + d * (s, s, s * .8); t = uni(np.cross(d, (.2, .5, .8))); b = np.cross(d, t); g = r.random() * 6; e1 = t * math.cos(g) + b * math.sin(g); e2 = np.cross(d, e1); z = s * .36; k2 = cor * r.uniform(.92, 1.2)
            m.soma([c + e1 * z, c + e2 * z, c - e1 * z, c - e2 * z], [d + (0, 0, .4)] * 4, [(*np.clip(k2 * x, 0, 1), .5) for x in (1.1, .92, 1.1, .92)], [(0, 1, 2), (0, 2, 3)], 'folha_g')
    return m
def medir_copas(arq):
    """Blocos (centro e raios) das copas antigas, por agrupamento dos pontos."""
    d = json.load(open(arq)); s = {}; K = {'commontree_1_2': 11, 'commontree_2_2': 11, 'commontree_3_2': 12, 'commontree_4_2': 9, 'commontree_5_2': 10, 'natureza_umbucopa': 16, 'natureza_arbusto1': 5, 'natureza_arbusto2': 6, 'natureza_arbustoflor': 5, 'natureza_arbustofrutas': 4}
    for n, k in K.items():
        P = np.array(d[n]); P = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1); rd = np.random.RandomState(4); C = [P[rd.randint(len(P))]]
        while len(C) < k: C.append(P[np.argmax(np.min([np.sum((P - c) ** 2, 1) for c in C], 0))])
        C = np.array(C)
        for _ in range(40): q = np.argmin([np.sum((P - c) ** 2, 1) for c in C], 0); C = np.array([P[q == i].mean(0) if np.any(q == i) else C[i] for i in range(k)])
        lo, hi = P.min(0), P.max(0); med = np.median([np.percentile(np.linalg.norm(P[q == i] - C[i], axis=1), 80) for i in range(k)]); L = []
        for i in range(k):
            R = np.clip(np.percentile(np.abs(P[q == i] - C[i]), 88, axis=0), med * .8, med * 1.4) * (1.44 if 'arbusto' not in n else 1.05); R = np.minimum(R, np.maximum(np.minimum(C[i] - lo, hi - C[i]) * 1.2, med * .7)); L.append([round(float(x), 3) for x in (*C[i], *R)])
        s[n] = L
    json.dump(s, open(AQUI + '/copas.json', 'w'), indent=0)

def exportar(pecas, arq):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); mats = {n: bpy.data.materials.new(n) for n in MATERIAIS}; obs = []
    for mt in mats.values(): mt.use_backface_culling = True
    for fn in pecas.values():
        m = fn(); me = bpy.data.meshes.new(m.nome); me.from_pydata(m.v, [], m.f); usa = [n for n in mats if n in m.m]
        for n in usa: me.materials.append(mats[n])
        me.polygons.foreach_set('material_index', [usa.index(x) for x in m.m]); me.polygons.foreach_set('use_smooth', [True] * len(m.f)); lv = [l.vertex_index for l in me.loops]
        me.uv_layers.new(name='UVMap').data.foreach_set('uv', [x for i in lv for x in m.uv[i]])
        me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.clip(np.array(m.c), 0, 1).ravel()); me.normals_split_custom_set_from_vertices(m.n)
        o = bpy.data.objects.new(m.nome, me); bpy.context.collection.objects.link(o); obs.append(o); d = o.dimensions; print(f'PECA {m.nome:20s} {len(m.f):5d} tri  {d.x:.2f} x {d.z:.2f} x {d.y:.2f}', flush=True)
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_animations=False, export_materials='EXPORT', export_image_format='NONE')

if __name__ == '__main__':
    if '--copas' in sys.argv: medir_copas(sys.argv[sys.argv.index('--copas') + 1])
    else: exportar({**arvores(), **soltos()}, sys.argv[sys.argv.index('--') + 1])
