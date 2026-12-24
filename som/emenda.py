#!/usr/bin/env python3
"""Mede o salto na emenda dos laços (último -> primeiro quadro) de cada .ogg de música e ambiente.
Valor = salto entre o último e o primeiro quadro dividido pelo salto médio entre quadros vizinhos do arquivo todo
(1 = a emenda é igual a qualquer outro ponto do som; até 3 é inaudível).
Uso: python3 som/emenda.py [pasta]"""
import os, subprocess, sys
import numpy as np
P = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "projeto", "assets", "som")
for f in sorted(os.listdir(P)):
    if f.endswith(".ogg") and (f.startswith("musica_") or f.startswith("amb_")):
        x = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(P, f), "-f", "s16le", "-ac", "1", "-ar", "32000", "-"], capture_output=True).stdout, "<i2").astype(float) / 32768
        pico = np.abs(x).max() + 1e-9
        salto = abs(x[0] - x[-1]) / (np.abs(np.diff(x)).mean() + 1e-9)
        ini = np.abs(x[:3200]).max(); fim = np.abs(x[-3200:]).max()
        print(f"{f:22s} duração {len(x)/32000:6.1f}s  salto {salto:5.1f}x  pico fim {fim:.2f}  pico início {ini:.2f}")
