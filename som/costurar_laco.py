#!/usr/bin/env python3
"""Transforma uma música gravada em laço sem buraco nem estalo: tira o silêncio do começo e do fim,
mistura o final com o começo (potência constante) e corta nos cruzamentos por zero.
Uso: python3 som/costurar_laco.py entrada.ogg saida.ogg [segundos_de_mistura=4]
Foi assim que musica_manha.ogg saiu do "Apple Cider" (ver som/LEIAME.md)."""
import subprocess, sys
import numpy as np
SR = 32000
ent, sai = sys.argv[1], sys.argv[2]
F = int(float(sys.argv[3] if len(sys.argv) > 3 else 4) * SR)
x = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", ent, "-f", "s16le", "-ac", "1", "-ar", str(SR), "-"],
                                 capture_output=True, check=True).stdout, "<i2").astype(float) / 32768
ativo = np.where(np.abs(x) > 10 ** (-50 / 20))[0]
x = x[ativo[0]: ativo[-1] + 1]
t = np.linspace(0, np.pi / 2, F)
y = x[: len(x) - F].copy()
y[:F] = x[:F] * np.sin(t) + x[len(x) - F:] * np.cos(t)   # começo entra enquanto o fim sai
s = np.signbit(y); cruz = np.where(s[:-1] & ~s[1:])[0] + 1
y = y[cruz[0]: cruz[-1]]
y = y / np.abs(y).max() * 0.7
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af", "loudnorm=I=-22:TP=-3",
                "-c:a", "libvorbis", "-q:a", "2", sai], input=(np.clip(y, -1, 1) * 32767).astype("<i2").tobytes(), check=True)
print(sai, round(len(y) / SR, 1), "s")
