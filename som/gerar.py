#!/usr/bin/env python3
"""Gera todos os sons e músicas do Pampa Days do zero (síntese em numpy), sem usar
nenhum áudio de terceiros: obra própria do projeto, livre de direitos (CC0).
Uso: python3 som/gerar.py [pasta_saida]   (padrão: projeto/assets/som)
Precisa de numpy e ffmpeg (libvorbis)."""
import os, subprocess, sys
import numpy as np

SR = 32000
PASTA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "projeto", "assets", "som")
os.makedirs(PASTA, exist_ok=True)
rng = np.random.default_rng(7)


def t_(d): return np.arange(int(d * SR)) / SR
def ruido(d): return rng.standard_normal(int(d * SR))
def env(n, a=0.005, r=0.1):
    e = np.ones(n); na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na); e[-nr:] *= np.linspace(1, 0, nr)[: len(e[-nr:])]
    return e
def expd(d, k): return np.exp(-t_(d) * k)

def filtro(x, lo=None, hi=None):
    """Passa-faixa por FFT (suave, sem chiado de borda)."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(f)
    if lo: g *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi: g *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * g, len(x))

def reverb(x, tempo=1.2, mix=0.25, seed=3):
    r = np.random.default_rng(seed)
    n = int(tempo * SR); ir = r.standard_normal(n) * np.exp(-np.arange(n) / SR * (6.9 / tempo))
    ir = filtro(ir, 200, 5000); ir[0] = 0
    N = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N) * 0.04
    y[: len(x)] += 0
    return x * (1 - mix) + y[: len(x)] * mix * 4

def norm(x, pico=0.85):
    m = np.max(np.abs(x)) or 1
    return x / m * pico

def pad(x, n):
    y = np.zeros(n); y[: min(n, len(x))] = x[:n]; return y

def sal(nome, x, estereo=False):
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype("<i2")
    cam = os.path.join(PASTA, nome + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", cam], input=pcm.tobytes(), check=True)
    print(nome, round(os.path.getsize(cam) / 1024), "KB")

# ---------- instrumentos ----------
def nota_violao(f, d=1.6, vel=1.0):
    """Corda dedilhada (Karplus-Strong): a mesma conta de uma corda de violão de verdade,
    feita bloco a bloco (cada volta do atraso usa a anterior), e depois afinada por reamostragem."""
    N = max(8, int(round(SR / f))); n = int(d * SR)
    y = np.zeros(n + 2 * N + 2)
    exc = filtro(rng.standard_normal(N), None, 2500 + 3500 * vel)   # a palheta
    exc -= exc.mean(); y[2:2 + N] = exc * 0.7 / (np.abs(exc).max() + 1e-9)
    g = 0.996 - 0.02 * (f / 880)   # agudos morrem mais depressa
    for k in range(1, (n + N) // N + 1):
        i = 2 + k * N
        if i + N > len(y): break
        y[i:i + N] = g * 0.5 * (y[i - N:i] + y[i - N - 1:i - 1])
    y = y[2:2 + n + N]
    f0 = SR / N                                      # a altura que o atraso inteiro deu
    idx = np.arange(int(len(y) * f0 / f)) * (f / f0)  # reamostra para a altura certa
    y = np.interp(idx, np.arange(len(y)), y)
    y = pad(y, n)
    y = filtro(y, 70, 6500)
    return y * env(len(y), 0.002, 0.08) * vel

def nota_gaita(f, d, vel=1.0):
    """Acordeão de oito baixos, bem de longe: palheta com vibrato, entra e sai macio."""
    t = t_(d); vib = 1 + 0.004 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(1, t / 0.35)
    y = np.zeros_like(t)
    for det in (-0.004, 0.004):
        ph = 2 * np.pi * np.cumsum(f * (1 + det) * vib) / SR
        for h in range(1, 14):
            y += np.sin(h * ph + h) / h ** 1.25 * (1.0 if h % 2 else 0.7)
    y += 0.03 * filtro(ruido(d), 800, 3000)
    return filtro(y, 120, 3800) * vel * env(len(t), 0.07, 0.3) * 0.35

def nota_pad(f, d, vel=1.0):
    t = t_(d); y = np.zeros_like(t)
    for det in (-0.0035, 0, 0.0035):
        y += np.sin(2 * np.pi * f * (1 + det) * t) + 0.25 * np.sin(4 * np.pi * f * (1 + det) * t)
    return y * vel * env(len(t), 0.9, 1.2) / 3

def nota_sino(f, d=2.5, vel=1.0):
    t = t_(d)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 1.6) + 0.35 * np.sin(2 * np.pi * f * 2.01 * t) * np.exp(-t * 3) \
        + 0.15 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t * 6)
    return y * vel * env(len(t), 0.003, 0.2)

MID = lambda m: 440 * 2 ** ((m - 69) / 12)

def fecha_laco(x):
    """Corta nos cruzamentos por zero (subindo) para que o último quadro emende no primeiro sem estalo."""
    s = np.signbit(x)
    cruz = np.where(s[:-1] & ~s[1:])[0] + 1
    if len(cruz) < 2: return x
    i0 = cruz[0]; i1 = cruz[-1]
    return x[i0:i1]

def musica(nome, raiz, modo, bpm, prog, dens, brilho, pad_vol, voz, seed, compassos=16):
    """Violão de milonga (baixo 3+3+2 e arpejo), pad de fundo e, na segunda metade, uma melodia
    que caminha por graus conjuntos na pentatônica (voz: 'gaita', 'sino' ou 'violao')."""
    r = np.random.default_rng(seed)
    escala = {"M": [0, 2, 4, 5, 7, 9, 11], "m": [0, 2, 3, 5, 7, 8, 10]}[modo]
    pent = {"M": [0, 2, 4, 7, 9], "m": [0, 3, 5, 7, 10]}[modo]
    pent2 = [p + 12 * o for o in (0, 1, 2) for p in pent]
    beat = 60 / bpm; colch = beat / 2
    dur = compassos * 4 * beat
    out = np.zeros(int((dur + 6) * SR))
    def poe(x, tempo, ganho):
        i = max(0, int(tempo * SR))
        if i < len(out): out[i:i + len(x)] += x[: len(out) - i] * ganho
    pos = 4   # posição da melodia na pentatônica
    for c in range(compassos):
        grau = prog[(c // 2) % len(prog)]
        base = raiz + escala[grau % 7]
        terca = 3 if (modo == "m" and grau in (0, 3, 4)) or (modo == "M" and grau in (1, 2, 5)) else 4
        tri = [base, base + terca, base + 7]
        if grau == 6 or (modo == "m" and grau == 1): tri = [base, base + 3, base + 6]
        t0 = c * 4 * beat
        if c % 2 == 0:
            for m in tri: poe(nota_pad(MID(m + 12), 8 * beat + 1, 1), t0, pad_vol * 0.28)
        # baixo da milonga: 0, 3 e 6 colcheias (3+3+2)
        for k, m, v in ((0, tri[0] - 12, 1.0), (3, tri[2] - 12, 0.75), (6, tri[0] - 5 if r.random() < .5 else tri[1] - 12, 0.8)):
            poe(nota_violao(MID(m), 1.6, v), t0 + k * colch + r.normal(0, 0.005), 0.42)
        # arpejo nos tempos que sobram
        for k in (1, 2, 4, 5, 7):
            if r.random() > dens: continue
            m = tri[(k + c) % 3] + 12 + (12 if k in (2, 5) else 0)
            poe(nota_violao(MID(m), 1.2, 0.55 + 0.35 * brilho), t0 + k * colch + r.normal(0, 0.007), 0.2)
        # melodia: só na segunda metade, uma frase por compasso, passos curtos
        if c >= compassos // 2 and voz != "nenhuma" and c % 4 != 3:
            ritmo = [[0, 4], [0, 3, 6], [0, 2, 4, 6], [0, 6]][r.integers(0, 4)] if c % 4 else [[0], [0, 4]][r.integers(0, 2)]
            for j, k in enumerate(ritmo):
                pos = int(np.clip(pos + r.choice([-2, -1, -1, 0, 1, 1, 2]), 2, len(pent2) - 2))
                if k == 0:   # no primeiro tempo, pousa num som do acorde
                    cand = [i for i in range(max(2, pos - 2), min(len(pent2) - 1, pos + 3)) if (pent2[i] % 12) in [(m - raiz) % 12 for m in tri]]
                    if cand: pos = min(cand, key=lambda i: abs(i - pos))
                m = raiz + 24 + pent2[pos] - 12
                dn = (ritmo[j + 1] - k if j + 1 < len(ritmo) else 8 - k) * colch
                if voz == "gaita": poe(nota_gaita(MID(m), min(dn, 2.2) + 0.25), t0 + k * colch, 0.17)
                elif voz == "sino": poe(nota_sino(MID(m + 12), 2.6), t0 + k * colch, 0.15)
                else: poe(nota_violao(MID(m + 12), 1.6, 1.0), t0 + k * colch, 0.22)
    out = reverb(out, 1.5, 0.3, seed)
    n = int(dur * SR)
    final = out[:n].copy(); cauda = out[n:n + int(6 * SR)]
    final[: len(cauda)] += cauda   # a cauda volta ao começo: o laço não corta
    return norm(fecha_laco(final), 0.55)

# ---------- ambientes (laços) ----------
def laco(x, fade=1.0):
    n = int(fade * SR); y = x.copy()
    y[:n] = x[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    return fecha_laco(y[:-n])

def amb_vento():
    x = filtro(ruido(14), 120, 900); t = t_(14)
    x *= 0.5 + 0.5 * np.sin(2 * np.pi * (0.11 * t + 0.05 * np.sin(2 * np.pi * 0.03 * t))) ** 2
    return norm(laco(x), 0.5)
def amb_chuva():
    x = filtro(ruido(12), 900, 9000) * 0.8 + filtro(ruido(12), 4000, 12000) * 0.3
    gotas = np.zeros_like(x)
    for i in rng.integers(0, len(x) - 800, 220):
        gotas[i:i + 600] += filtro(ruido(600 / SR), 2000, 8000) * np.exp(-np.arange(600) / 90) * 0.5
    return norm(laco(x + gotas), 0.6)
def amb_grilos():
    t = t_(12); y = np.zeros_like(t)
    for f0, ritmo, ph in ((4300, 17, 0), (3900, 13, 1.3), (4700, 21, 2.1)):
        g = (np.sin(2 * np.pi * ritmo * t + ph) > 0.2) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.23 * t + ph * 4)) ** 3
        y += np.sin(2 * np.pi * f0 * t) * g * 0.3
    return norm(laco(y), 0.4)
def amb_passaros():
    y = np.zeros(int(16 * SR)); 
    for _ in range(14):
        i = rng.integers(0, len(y) - 12000); f0 = rng.uniform(2200, 4200)
        for k in range(rng.integers(2, 6)):
            d = rng.uniform(0.06, 0.14); t = t_(d)
            f = f0 * (1 + rng.uniform(-0.2, 0.3) * t / d)
            s = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.01, 0.04)
            j = i + int(k * 0.17 * SR); j = min(j, len(y) - 2); s = s[: len(y) - j]; y[j:j + len(s)] += s * 0.4
    y += filtro(ruido(16), 200, 700) * 0.04
    return norm(laco(y), 0.5)
def amb_agua():
    x = filtro(ruido(10), 300, 3500); t = t_(10)
    x *= 0.7 + 0.3 * np.sin(2 * np.pi * 0.7 * t) * np.sin(2 * np.pi * 1.9 * t)
    return norm(laco(x), 0.5)

# ---------- efeitos ----------
def thud(f=90, d=0.25, k=22): 
    t = t_(d); return np.sin(2 * np.pi * (f + 60 * np.exp(-t * 30)) * t) * np.exp(-t * k)
def fx_passo(tipo, i):
    d = 0.16; n = ruido(d)
    if tipo == "terra": x = filtro(n, 150 + 30 * i, 1200 + 150 * i) * expd(d, 28) + 0.5 * thud(80 + 8 * i, d, 35)
    elif tipo == "grama": x = filtro(n, 1500, 7000 - 300 * i) * expd(d, 20) * env(len(n), 0.02, 0.04) * 0.8
    else: x = filtro(n, 200, 2500) * expd(d, 45) * 0.5 + thud(120 + 10 * i, d, 30)
    return norm(x, 0.55)
def fx_enxada(i):
    x = np.concatenate([thud(70 + 6 * i, 0.3, 20) * 1.1, np.zeros(0)])
    x += pad(filtro(ruido(0.3), 300, 2500) * expd(0.3, 12) * 0.5, len(x)); return norm(x)
def fx_machado(i):
    d = 0.4; x = pad(filtro(ruido(0.05), 800, 6000) * expd(0.05, 60), int(d * SR)) * 0.9
    x += thud(140 + 10 * i, d, 14) + 0.3 * np.sin(2 * np.pi * (500 + 40 * i) * t_(d)) * expd(d, 40)
    return norm(x)
def fx_serrar():
    d = 0.9; t = t_(d); mod = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 5 * t))
    x = filtro(ruido(d), 1500, 6500) * mod * env(len(t), 0.03, 0.1) + 0.15 * np.sign(np.sin(2 * np.pi * 380 * t)) * mod
    return norm(x, 0.5)
def fx_martelo(i):
    d = 0.35; t = t_(d)
    x = thud(180, d, 30) + 0.5 * (np.sin(2 * np.pi * 1750 * t) + 0.4 * np.sin(2 * np.pi * 2900 * t)) * np.exp(-t * 28) \
        + pad(filtro(ruido(0.02), 1000, 8000), len(t)) * 0.3
    return norm(x)
def fx_regar():
    d = 1.1; x = filtro(ruido(d), 800, 7000) * env(len(t_(d)), 0.15, 0.3)
    x *= 0.6 + 0.4 * np.sin(2 * np.pi * 9 * t_(d)); return norm(x, 0.5)
def fx_colher(i):
    d = 0.35; x = filtro(ruido(d), 1800, 6000) * np.sin(np.linspace(0, np.pi, int(d * SR))) ** 2 * 0.5
    x += 0.4 * nota_violao(MID(76 + 2 * i), d) ; return norm(x, 0.6)
def fx_semear(i):
    d = 0.4; x = np.zeros(int(d * SR))
    for k in range(7):
        j = int(rng.uniform(0, 0.28) * SR); x[j:j + 300] += filtro(ruido(300 / SR), 3000, 9000) * np.exp(-np.arange(300) / 60)
    return norm(x, 0.5)
def fx_jogar():
    d = 0.5; t = t_(d); x = filtro(ruido(d), 500, 5000) * np.sin(np.pi * t / d) ** 2
    return norm(x, 0.5)
def fx_splash(i):
    d = 0.7; x = filtro(ruido(d), 500, 6500) * expd(d, 7 + i) * env(len(t_(d)), 0.01, 0.1)
    x += 0.4 * thud(160, d, 18); return norm(x, 0.6)
def fx_peixe():
    d = 0.9; t = t_(d); x = pad(fx_splash(0), len(t)) * 0.7
    x += 0.3 * filtro(ruido(d), 2500, 9000) * np.abs(np.sin(2 * np.pi * 14 * t)) * expd(d, 4)
    return norm(x, 0.65)
def fx_porta(abrindo):
    d = 0.9; t = t_(d)
    f = 150 + 90 * (np.sin(np.pi * t / d) if abrindo else 1 - t / d) + 25 * np.sin(2 * np.pi * 23 * t)
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * filtro(ruido(d), 100, 1500) * 0.4 + 0.25 * np.sin(2 * np.pi * np.cumsum(f * 2.0) / SR)
    x = filtro(x, 120, 2400) * env(len(t), 0.08, 0.25) * (0.6 + 0.4 * np.sin(np.pi * t / d))
    toque = pad(thud(100, 0.3, 22), len(t)) * 0.9
    return norm((x * 0.5 + (0 if abrindo else 0) + (toque if not abrindo else pad(thud(90, 0.2, 40) * 0.2, len(t)))), 0.7)
def fx_bau(abrindo):
    d = 0.8; t = t_(d); x = pad(thud(110, 0.25, 25), len(t)) * 0.6
    f = 220 + (160 if abrindo else -60) * t / d
    x += 0.35 * filtro(np.sign(np.sin(2 * np.pi * np.cumsum(f + 30 * np.sin(2 * np.pi * 17 * t)) / SR)), 150, 1800) * env(len(t), 0.03, 0.3)
    x += pad(0.3 * (np.sin(2 * np.pi * 2100 * t_(0.25)) * np.exp(-t_(0.25) * 20)), len(t)) * (1 if abrindo else 0.5)
    if not abrindo: x = np.roll(x, 0)
    return norm(x, 0.7)
def fx_moeda(i):
    d = 0.7; t = t_(d)
    x = (np.sin(2 * np.pi * 1760 * t) + 0.6 * np.sin(2 * np.pi * 2637 * t) * (t > 0.07)) * np.exp(-t * 7) * env(len(t), 0.001, 0.2)
    return norm(x + 0.15 * np.sin(2 * np.pi * 3520 * t) * np.exp(-t * 12), 0.55)
def fx_clique(f, d=0.08):
    t = t_(d); return norm(np.sin(2 * np.pi * f * t) * np.exp(-t * 55) + 0.3 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 80), 0.45)
def fx_painel(abrindo):
    d = 0.25; t = t_(d); f = (500 + 700 * t / d) if abrindo else (1200 - 700 * t / d)
    return norm(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2 * 0.6 + 0.2 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR) * np.exp(-t * 14), 0.4)
def fx_mate():
    d = 1.3; t = t_(d); x = filtro(ruido(d), 1000, 5000) * (np.sin(np.pi * np.clip(t / 0.9, 0, 1)) ** 2) * 0.5
    x *= 0.6 + 0.4 * np.sin(2 * np.pi * 7 * t); x += pad(0.25 * np.sin(2 * np.pi * np.cumsum(220 + 90 * t) / SR)[: int(0.3 * SR)] * np.exp(-t_(0.3) * 10), len(t)) * 0
    return norm(x, 0.5)
def fx_jingle(maior=True):
    notas = [60, 64, 67, 72] if maior else [67, 64, 60]
    x = np.zeros(int(2.4 * SR))
    for k, m in enumerate(notas):
        s = nota_sino(MID(m + 12), 1.6); i = int(k * 0.13 * SR); x[i:i + len(s)] += s * 0.5
    return norm(reverb(x, 1.0, 0.25), 0.6)
def fx_sino_dia():
    x = pad(nota_sino(MID(79), 3.0) + 0.5 * nota_sino(MID(86), 3.0), int(3 * SR)); return norm(reverb(x, 1.4, 0.3), 0.55)
def fx_cama():
    d = 1.4; t = t_(d); x = filtro(ruido(d), 150, 1800) * env(len(t), 0.2, 0.5) * 0.6; x += 0.4 * thud(70, d, 6) * (t < 0.3)
    return norm(x, 0.5)
def vocal(f0s, formantes, d, vib=0.0):
    t = t_(d); f = np.interp(t, np.linspace(0, d, len(f0s)), f0s) * (1 + vib * np.sin(2 * np.pi * 6 * t))
    fase = np.cumsum(f) / SR; src = np.zeros_like(t)
    for h in range(1, 30): src += np.sin(2 * np.pi * h * fase) / h
    y = np.zeros_like(t)
    for fc, bw, g in formantes:
        X = np.fft.rfft(src); fr = np.fft.rfftfreq(len(src), 1 / SR); y += np.fft.irfft(X * g * np.exp(-0.5 * ((fr - fc) / bw) ** 2), len(src))
    return y * env(len(t), 0.03, 0.12)
def fx_vaca(i):
    return norm(vocal([110 - 10 * i, 140, 95], [(550, 150, 1), (1100, 200, .5)], 1.5, 0.01), 0.6)
def fx_ovelha(i):
    d = 0.9; return norm(vocal([380 + 30 * i, 330, 300], [(900, 250, 1), (1800, 300, .6)], d, 0.07) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 28 * t_(d)))), 0.55)
def fx_porco(i):
    d = 0.5; x = vocal([210, 150 - 20 * i, 140], [(500, 150, 1), (1500, 250, .5)], d, 0.0); x *= 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 22 * t_(d)))
    return norm(x + 0.1 * filtro(ruido(d), 400, 2000) * env(len(t_(d))), 0.6)
def fx_galinha(i):
    x = np.zeros(int(0.9 * SR))
    for k in range(4 + i):
        v = vocal([700 + 60 * k, 600 + 40 * k], [(1200, 300, 1), (2600, 400, .5)], 0.09); j = int(k * 0.11 * SR); x[j:j + len(v)] += v
    return norm(x, 0.5)
def fx_cachorro():
    x = vocal([620, 380], [(700, 150, 1), (1500, 250, .6)], 0.22) * 1; return norm(np.concatenate([x, np.zeros(int(0.1 * SR)), x * 0.7]), 0.6)


# ---------- festas (vanera, chamamé, milonga): temas próprios, nada copiado ----------
def bombo(vel=1.0):
    t = t_(0.28); return (np.sin(2 * np.pi * (62 + 45 * np.exp(-t * 28)) * t) * np.exp(-t * 14) + 0.05 * filtro(ruido(0.28), 300, 1500) * np.exp(-t * 30)) * vel
def aro(vel=1.0):
    t = t_(0.09); return filtro(ruido(0.09), 1800, 7000) * np.exp(-t * 55) * vel * 0.5

def rasgueio(notas, tempo_base, poe, vel=1.0, baixo_pra_cima=False):
    """Palhetada: as cordas saem uma depois da outra em poucos milissegundos."""
    for i, m in enumerate(notas if not baixo_pra_cima else notas[::-1]):
        poe(nota_violao(MID(m), 0.55, 0.75 * vel), tempo_base + i * 0.011, 0.17)

def festa(nome, raiz, modo, bpm, grade, prog, seed, motivos, pulso_bombo, balanco=0.0, compassos=16):
    """grade: subdivisões por compasso (6 = vanera/chamamé em 6/8, 8 = milonga em 4/4); motivos: ritmos da gaita
    (lista de listas de (passo, duração em passos)); o violão rasga acordes nos passos de `pulso_bombo` e o bombo marca."""
    r = np.random.default_rng(seed)
    esc = {"M": [0, 2, 4, 5, 7, 9, 11], "m": [0, 2, 3, 5, 7, 8, 10]}[modo]
    passo = 60 / bpm / 2   # um passo = uma colcheia; bpm conta colcheias em pares
    dur = compassos * grade * passo
    out = np.zeros(int((dur + 5) * SR))
    def poe(x, tempo, ganho):
        i = max(0, int(tempo * SR))
        if i < len(out): out[i:i + len(x)] += x[: len(out) - i] * ganho
    def acorde(c):
        g = prog[(c // 2) % len(prog)]
        b = raiz + esc[g % 7]
        ter = 3 if (modo == "m" and g in (0, 3, 4)) or (modo == "M" and g in (1, 2, 5)) else 4
        return [b, b + ter, b + 7]
    # frases de 4 compassos: A, A' (final diferente), B, A'
    def frase(sem):
        rr = np.random.default_rng(sem); pos = rr.integers(9, 13); linha = []
        for c in range(4):
            mot = motivos[rr.integers(0, len(motivos))]
            for (k, d) in mot:
                pos = int(np.clip(pos + rr.choice([-2, -1, -1, 0, 1, 1, 2]), 7, 17))
                linha.append((c, k, d, pos))
        return linha
    A = frase(seed + 1); B = frase(seed + 2)
    for c in range(compassos):
        t0 = c * grade * passo; tri = acorde(c)
        ff = c % 4
        for k in range(grade):
            tk = t0 + k * passo + (balanco * passo if k % 2 else 0)
            if k in pulso_bombo:
                poe(bombo(1.0 if k == 0 else 0.7), tk, 0.5)
                if k == 0: poe(nota_violao(MID(tri[0] - 12), 1.2, 1.0), tk, 0.45)
                else: poe(nota_violao(MID(tri[2] - 12 if k % 2 else tri[0] - 5), 0.9, 0.8), tk, 0.34)
            if (k != 0 and k % 2 == 0) or (grade == 8 and k in (5, 7)):   # palhetadas fora do tempo forte
                rasgueio([tri[0] + 12, tri[1] + 12, tri[2] + 12, tri[0] + 24], tk, poe, 0.9 if k in pulso_bombo else 0.7, k % 2 == 1)
            if k % 2 == 1: poe(aro(0.8), tk, 0.3)
        sec = A if (c // 4) in (0, 1, 3) else B
        if c // 4 == 1 and ff == 3: sec = B
        for (cc, k, d, pos) in sec:
            if cc != ff: continue
            m = raiz + 12 + esc[pos % 7] + 12 * (pos // 7) - 12
            poe(nota_gaita(MID(m + 12), d * passo + 0.2), t0 + k * passo, 0.2)
    out = reverb(out, 1.0, 0.18, seed)
    n = int(dur * SR); final = out[:n].copy(); cauda = out[n:n + int(5 * SR)]; final[: len(cauda)] += cauda
    return norm(fecha_laco(final), 0.6)

def amb_festa():
    """Murmúrio de muita gente: vozes que entram e saem, risadas longe, copos."""
    d = 16; y = filtro(ruido(d), 150, 1800) * 0.08
    for _ in range(80):
        f0 = rng.uniform(95, 260); dd = rng.uniform(0.12, 0.35); fm = [(rng.uniform(450, 800), 120, 1), (rng.uniform(1100, 2300), 220, .5)]
        v = vocal([f0, f0 * rng.uniform(.85, 1.15)], fm, dd, 0.01) * rng.uniform(0.05, 0.2)
        i = rng.integers(0, len(y) - len(v)); y[i:i + len(v)] += v
    for _ in range(14):   # copo batendo
        i = rng.integers(0, len(y) - 4000); y[i:i + 4000] += np.sin(2 * np.pi * rng.uniform(2400, 3800) * t_(4000 / SR)) * np.exp(-t_(4000 / SR) * 35) * 0.03
    return norm(laco(y), 0.5)
def amb_fogo():
    d = 12; y = filtro(ruido(d), 60, 600) * 0.12
    for _ in range(260):
        i = rng.integers(0, len(y) - 700); y[i:i + 600] += filtro(ruido(600 / SR), 1500, 9000) * np.exp(-np.arange(600) / rng.uniform(20, 90)) * rng.uniform(0.15, 0.8)
    return norm(laco(y), 0.5)

def salva_var(base, fn, n):
    for i in range(n): sal(f"{base}_{i + 1}", fn(i))

if __name__ == "__main__":
    # ---- efeitos ----
    for tp in ("terra", "grama", "madeira"): salva_var("passo_" + tp, lambda i, tp=tp: fx_passo(tp, i), 4)
    salva_var("enxada", fx_enxada, 3); salva_var("machado", fx_machado, 3); sal("serrar", fx_serrar())
    salva_var("martelo", fx_martelo, 3); sal("regar", fx_regar()); salva_var("colher", fx_colher, 3)
    salva_var("semear", fx_semear, 3); sal("jogar", fx_jogar()); salva_var("splash", fx_splash, 2); sal("peixe", fx_peixe())
    sal("porta_abre", fx_porta(True)); sal("porta_fecha", fx_porta(False)); sal("bau_abre", fx_bau(True)); sal("bau_fecha", fx_bau(False))
    salva_var("moeda", fx_moeda, 1); sal("clique", fx_clique(900)); sal("clique_fundo", fx_clique(500, 0.1))
    sal("painel_abre", fx_painel(True)); sal("painel_fecha", fx_painel(False)); sal("mate", fx_mate())
    sal("comemorar", fx_jingle(True)); sal("erro", fx_jingle(False) * 0.6); sal("sino_dia", fx_sino_dia()); sal("cama", fx_cama())
    # bichos: gravados (ver som/LEIAME.md); só sintetiza se o arquivo não existir
    if not os.path.exists(os.path.join(PASTA, "vaca.ogg")):
        salva_var("vaca", fx_vaca, 2); salva_var("ovelha", fx_ovelha, 2); salva_var("porco", fx_porco, 2); salva_var("galinha", fx_galinha, 2)
        sal("cachorro", fx_cachorro())
    # ---- ambientes ----
    for n, f in (("amb_vento", amb_vento), ("amb_chuva", amb_chuva), ("amb_grilos", amb_grilos), ("amb_passaros", amb_passaros), ("amb_agua", amb_agua)): sal(n, f())
    # ---- festas (PR das festas: Vila e CTG) ----
    sal("musica_festa_churrasco", festa("churrasco", 55, "M", 76, 6, [0, 3, 4, 0], 101, [[(0, 3), (3, 3)], [(0, 2), (2, 1), (3, 3)], [(0, 1), (1, 1), (2, 1), (3, 3)]], (0, 3)))          # vanera em sol maior
    sal("musica_festa_rodeio", festa("rodeio", 50, "M", 84, 6, [0, 4, 0, 3], 202, [[(0, 2), (2, 1), (3, 2), (5, 1)], [(0, 1), (1, 2), (3, 2), (5, 1)], [(0, 3), (3, 3)]], (0, 2, 4), 0.35))   # chamamé em ré maior, bem sincopado
    sal("musica_festa_pinhao", festa("pinhao", 57, "m", 92, 8, [0, 5, 3, 4], 303, [[(0, 3), (3, 3), (6, 2)], [(0, 2), (2, 2), (4, 4)], [(0, 3), (3, 2), (5, 3)]], (0, 3, 6)))            # milonga em lá menor
    sal("musica_festa_farroupilha", festa("farroupilha", 48, "M", 104, 8, [0, 4, 5, 3], 404, [[(0, 2), (2, 1), (3, 3), (6, 2)], [(0, 3), (3, 3), (6, 1), (7, 1)], [(0, 1), (1, 1), (2, 2), (4, 4)]], (0, 3, 6)))   # milonga campeira em dó maior
    sal("amb_festa", amb_festa()); sal("amb_fogo", amb_fogo())
    # ---- músicas (violão de milonga + pad suave) ----
    # musica_manha: trocada pelo "Apple Cider" gravado (CC0), ver som/LEIAME.md; a sintetizada fica de reserva
    if not os.path.exists(os.path.join(PASTA, "musica_manha.ogg")): sal("musica_manha", musica("manha", 55, "M", 92, [0, 3, 4, 0], 0.85, 1.0, 0.6, "gaita", 11))   # sol maior, claro
    sal("musica_tarde", musica("tarde", 50, "M", 84, [0, 4, 5, 3], 0.8, 0.8, 0.8, "gaita", 22))   # ré maior, morno
    sal("musica_noite", musica("noite", 57, "m", 66, [0, 5, 3, 4], 0.55, 0.4, 1.2, "sino", 33))   # lá menor, calma
    sal("musica_chuva", musica("chuva", 52, "m", 62, [0, 3, 5, 4], 0.5, 0.35, 1.3, "sino", 44))   # mi menor, recolhida
    sal("musica_casa", musica("casa", 48, "M", 76, [0, 5, 3, 4], 0.7, 0.6, 1.0, "violao", 55))      # dó maior, aconchego
