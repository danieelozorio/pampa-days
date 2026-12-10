# Sítio do Dia 1 (croqui de 2026-12-09)

Como refazer o cenário depois de mudar o layout:

1. `python3 -I gerar.py ../projeto kit.json`: pinta assets/texturas/chao.png, grava dados/mapa.json
   (áreas, lavouras, colisão, ponte) e ferramentas/cena_sitio.json (peças que o Godot monta).
   O layout (prédios, lavouras, trilhas, cercas, porteiras) fica no começo do gerar.py.
2. Modelos: `python ../blender/scripts/sitio.py -- <saida>` (bpy), copiar os .glb para
   projeto/assets/modelos/sitio/, `godot --headless --import`, `python3 -I config_import_sitio.py ../projeto`
   e importar de novo.
3. `godot --headless --path ../projeto --script res://ferramentas/construir_sitio.gd` gera cenas/Mundo.tscn.

kit.json lista as malhas e materiais dos kits Quaternius/Kenney já no projeto (árvores, capim, flores, pedras).
patch_main.py foi a troca feita uma vez no main.gd e no hud.gd (já aplicada).

## Chão (shader) e bordas decoradas — 2026-12-09
- gerar.py também grava assets/texturas/terreno_mascara.png (8 px/m, RGBA: R trilhas, G lavoura 1 = arada / 0,5 = mato, B terra batida, A barranco do arroio) e terreno_ruido.png (ruído tileável 256 px).
- assets/shaders/terreno.gdshader (material mat_terreno_sitio.tres no Chao): manchas na grama, borda de trilha irregular por ruído, centro claro e borda úmida, dois sulcos com filete de grama na estrada principal (estrada_z = 14,5), terra batida na frente das portas, cercas e currais, micro-relevo por normal.
- O chão é só visual: colisão e grade continuam vindo do mesmo layout (mapa.json), então nada sai do lugar.
- Seção "bordas decoradas" do gerar.py espalha tufos, flores, trevos, pedrinhas e cascalho pelas bordas de trilha, pés de cerca e em volta das construções, nunca dentro da lavoura, da água nem no meio da trilha. Trilhas pequenas (galinheiro, chiqueiro, poço, piquete, mangueira) ganham pedras de passo (pecas/PedraPasso).
- Capim usa assets/shaders/capim_vento.gdshader (balanço ao vento por vértice, fase pela posição de cada instância).
- Capturas em sitio/capturas/terreno-shader-*.png.

## Construções com o kit (2026-12-09)
- casa, galinheiro, chiqueiro, celeiro e estábulo vêm de blender/scripts/sitio.py (casa_kit, galinheiro_kit...). As versões antigas seguem lá como casa_v1 etc.
- blender/scripts/kit.py importa peças do Kenney Building Kit e dos KayKit (zips em blender/kits-cc0/, CC0) e troca as cores do atlas pela paleta (cor de vértice). Rode com KITS=<pasta com kenney/, res/, rpg/ descompactados>.
- O kit não tem telhado inclinado: telhados são agua_canal (telha colonial ou zinco calmo).
- Colisão, pegada e altura das construções não mudaram.
