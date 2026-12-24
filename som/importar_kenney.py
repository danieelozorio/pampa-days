#!/usr/bin/env python3
"""Troca os efeitos sintetizados pelos gravados da Kenney (CC0): Impact Sounds, Interface Sounds e RPG Audio
(kenney.nl/assets/impact-sounds, /interface-sounds, /rpg-audio). Uso:
  python3 som/importar_kenney.py <pasta com imp/ itf/ rpg/ já descompactados> [pasta_saida]
Cada saída vira mono, 32 kHz, volume nivelado, ogg. Rode som/gerar.py antes (ele faz o resto)."""
import os, subprocess, sys
RAIZ = sys.argv[1]
SAIDA = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "projeto", "assets", "som")
I, F, R = "imp/Audio/", "itf/Audio/", "rpg/Audio/"
MAPA = {
    "passo_grama": [I + f"footstep_grass_00{i}" for i in range(4)],
    "passo_madeira": [I + f"footstep_wood_00{i}" for i in range(4)],
    "passo_terra": [R + f"footstep0{i}" for i in (0, 3, 5, 7)],
    "enxada": [I + f"impactMining_00{i}" for i in range(3)],
    "machado": [R + "chop", I + "impactWood_heavy_001", I + "impactWood_heavy_003"],
    "martelo": [I + "impactMetal_medium_000", I + "impactMetal_medium_002", I + "impactPlank_medium_001"],
    "colher": [R + "cloth1", R + "cloth3", R + "handleSmallLeather"],
    "semear": [R + "cloth2", R + "cloth4", R + "beltHandle1"],
    "jogar": [R + "clothBelt"],
    "porta_abre": [R + "doorOpen_1"],
    "porta_fecha": [R + "doorClose_2"],
    "bau_abre": [R + "metalLatch+" + R + "creak2"],
    "bau_fecha": [R + "creak3+" + R + "dropLeather"],
    "moeda": [R + "handleCoins", R + "handleCoins2"],
    "clique": [F + "click_003"],
    "clique_fundo": [F + "tick_002"],
    "painel_abre": [F + "open_002"],
    "painel_fecha": [F + "close_002"],
    "erro": [F + "error_004"],
    "comemorar": [F + "confirmation_003"],
}
FILTRO = "highpass=f=60,silenceremove=start_periods=1:start_threshold=-50dB,loudnorm=I=-20:TP=-2:LRA=7"
for nome, fontes in MAPA.items():
    for i, fonte in enumerate(fontes):
        alvo = f"{nome}_{i + 1}" if len(fontes) > 1 else nome
        partes = [os.path.join(RAIZ, p + ".ogg") for p in fonte.split("+")]
        ent = sum([["-i", p] for p in partes], [])
        fc = "".join(f"[{k}:a]" for k in range(len(partes))) + f"concat=n={len(partes)}:v=0:a=1,aformat=sample_rates=32000:channel_layouts=mono,{FILTRO}" if len(partes) > 1 \
            else f"aformat=sample_rates=32000:channel_layouts=mono,{FILTRO}"
        cmd = ["ffmpeg", "-y", "-loglevel", "error"] + ent + (["-filter_complex", fc] if len(partes) > 1 else ["-af", fc]) \
            + ["-c:a", "libvorbis", "-q:a", "4", os.path.join(SAIDA, alvo + ".ogg")]
        subprocess.run(cmd, check=True)
    # tira sobras sintetizadas do mesmo nome (ex.: moeda_1 sintetizado, ou nome sem número)
    n = len(fontes)
    for f in os.listdir(SAIDA):
        base, ext = os.path.splitext(f)
        if ext == ".ogg" and base.startswith(nome + "_") and base[len(nome) + 1:].isdigit() and (n == 1 or int(base[len(nome) + 1:]) > n):
            os.remove(os.path.join(SAIDA, f))
    if n > 1 and os.path.exists(os.path.join(SAIDA, nome + ".ogg")):
        os.remove(os.path.join(SAIDA, nome + ".ogg"))
    if n == 1:
        for f in os.listdir(SAIDA):
            if f.startswith(nome + "_") and f[len(nome) + 1:-4].isdigit():
                os.remove(os.path.join(SAIDA, f))
print("ok")
