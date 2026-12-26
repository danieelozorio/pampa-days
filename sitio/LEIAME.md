# Sítio do Dia 1 (croqui de 2026-12-09)

Como refazer o cenário depois de mudar o layout:

1. `python3 -I gerar.py ../projeto kit.json`: pinta assets/texturas/chao.png, grava dados/mapa.json
   (áreas, lavouras, colisão, ponte) e ferramentas/cena_sitio.json (peças que o Godot monta).
   O layout (prédios, lavouras, trilhas, cercas, porteiras) fica no começo do gerar.py.
   Moitas, pedras e tocos de enfeite (MOITA_R) e os postes do varal entram na colisão só no fim, para não mudar o sorteio do resto.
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

## Reformar, ampliar e o campo do sul (2026-12-12)
- Croqui aprovado: proposta_ampliacao.png. O mapa tem 56 × 76 m: os 50 m de antes (MH0) são sorteados igual a antes (tocos, pedras e saves não mudam) e a área nova do sul (açude, potreiro, lavoura do sul de 12 sacos) usa sorteio próprio (rnd3), com obstáculos no fim da lista.
- Ao comprar o campo (aba Obras da caixa de remessa, depois de todos os consertos), obras.gd abre a porteira sul e a lavoura do sul com os dados de mapa.json → "sul".
- Construções ampliadas: blender/scripts/sitio.py, `ampliado()` gera casa_n2, casa_n3, galinheiro_n2, chiqueiro_n2, celeiro_n2, estabulo_n2 (NIVEL). Copiar para assets/modelos/sitio, importar, aplicar os materiais externos só nos .import novos e rodar relevo.py --so com os novos.
- O que cada ampliação muda no mapa (colisão, cercas que somem, zonas, cercados) fica em obras.gd GEOMETRIA; custos e ganhos em itens.gd AMPLIACOES.
- Açude: malha em elipse montada pelo construir_sitio.gd com assets/materiais/mat_agua_acude.tres (feito à mão; copiar o material pelo código grava os uniforms vazios). Congela junto com o arroio.
- Teste: ferramentas/teste_obras.gd; capturas: ferramentas/captura_ampliacao.gd (em capturas/ampliacao/).
- Cerca do potreiro tirada (2026-12-14): gerar.py ainda sorteia as peças e marca a colisão dela durante o sorteio (SEM_CERCA), para os tocos e pedras do sul não mudarem, e só solta essas células antes de gravar.

## Lugares fora do sítio: lugares.py (2026-12-23)
`python3 sitio/lugares.py [vila ctg mata lagoa missoes acampamento] [--previa pasta]` desenha a Vila, o CTG, a mata, a lagoa, as Missões e o Acampamento Farroupilha:
ruas, relevo, água, colisão, prédios, plantas, moradores e pontos de F. Grava projeto/dados/lugar_<id>.json e a máscara do chão
(R trilha, G calçamento, B terra batida ou areia, A água). É determinístico e avisa se algum ponto ficar sem caminho.
