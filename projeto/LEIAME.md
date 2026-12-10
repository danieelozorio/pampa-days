# Pampa Days (Godot 4.7)

Projeto Godot do Pampa Days, migrado do protótipo em three.js.
Renderizador: Compatibility (roda no navegador e no editor web).

## Abrir no editor web (sem instalar nada)
1. Abra https://editor.godotengine.org/releases/latest/ (Chrome ou Edge).
2. Clique em "Start Godot editor", depois "Import" e escolha o arquivo pampa-days-godot.zip.
3. Abra o projeto e aperte F5 (ou o botão ▶) para jogar.

## Pastas
- cenas/Main.tscn: cena principal (câmera, sol, ambiente, HUD).
- cenas/Mundo.tscn: o sítio do Dia 1 (croqui de 2026-12-09): construções largadas, lavouras com mato, arroio e ponte quebrada.
  É gerado por ferramentas/construir_sitio.gd a partir de ferramentas/cena_sitio.json (que sai do ../sitio/gerar.py).
  Peças repetidas (grama, cercas, tábuas) usam o nó InstanciasFixas (scripts/instancias.gd).
- cenas/personagens/: jogador, NPCs (SeuBento, DonaCida, Tonho, SeuLauro) e animais.
- scripts/main.gd: movimento, colisão, câmera, relógio, dia e noite, NPCs e animais.
- scripts/hud.gd: placas do HUD, ficha da área e mapa (tecla M).
- dados/mapa.json: áreas (nome, descrição, "no jogo"), lavouras (grade de 1 m, saco de semente = 3 × 3), obstáculos do mato, colisão, ponte quebrada, cores do dia.
- assets/: malhas, materiais, texturas e a fonte Baloo 2 (licença OFL).
- assets/modelos/sitio/: casa pequena, galinheiro, chiqueiro, celeiro, estábulo, ponte, poço, casinha do Pingo, caixa de remessa e peças de cerca (Blender, ../blender/scripts/sitio.py).
- assets/modelos/: juca.glb (jogador) e os modelos antigos da estância (casa, galpão, silos), que não estão mais no mapa.
- ferramentas/importar_prototipo.gd: conversor usado uma vez para trazer o mapa do three.js.

## Controles
WASD ou setas: andar · Shift: correr · E: ver área · M: mapa · H: +3 horas · + e −: zoom.
Arrastar na tela (toque ou mouse) também anda.

Créditos dos modelos: Quaternius Stylized Nature MegaKit e Kenney Nature/Food kits (CC0).
