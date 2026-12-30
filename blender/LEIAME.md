# Modelos do Blender (Pampa Days)

Peças modeladas no Blender 5.3 por script Python, no estilo da prancha de tons
(pampa-days/arte/paleta-conceito.json): cor pintada em cada vértice (cada tábua e
cada telha com seu tom), sem contorno preto, cantos chanfrados.

- modelos/casa.blend, galpao.blend (galpão + silos), gaucho.blend: abrir no Blender.
- modelos/*.glb: o que vai para o Godot (projeto/assets/modelos/).
- scripts/: o código que gera cada modelo. Para refazer:
  `python casa.py -- <pasta_saida>` (com o módulo bpy) ou
  `blender -b -P casa.py -- <pasta_saida>`.
  lib.py tem a paleta (PAL) e as peças básicas; pecas.py tem telhado, janela, tábuas e pedras.
- scripts/godot/: config_import.py (materiais com cor de vértice), trocar_modelos.py
  (troca as caixas antigas do Mundo.tscn pelos .glb) e build_captura.sh (capturas).
- previas/: renderizações no Blender. capturas/: antes e depois dentro do jogo.

Medidas no Godot: casa centrada em (31,5; 4,25), galpão e silos em (30,4; 15),
mesma pegada das caixas antigas, então a colisão do mapa não mudou.
O gaúcho olha para +X e tem PernaE, PernaD, BracoE e BracoD com a origem na
articulação (o main.gd anima esses nós).

Observação técnica: a cor de vértice é gravada com o valor sRGB, porque o Godot
lê o COLOR_0 do glTF como sRGB; no Blender um nó Gama 2,2 mostra a cor certa.

## Juca (jogador, desde 2026-12-09)
Gerado no Tripo (/mnt/project-files/Juca.glb, 5 milhões de triângulos, sem esqueleto).
scripts/juca.py prepara para o jogo: reduz para 16 mil triângulos, escala para 1,5 m,
deixa só a textura de cor em 1K, baixa os braços na própria malha até ficarem retos (giro rígido no ombro medido, 10° para fora; sem dobra no cotovelo), cria o esqueleto (raiz, quadril, tronco, cabeça, coxa,
canela, pé, braço, antebraço, mão) com pesos por região do corpo (o peso automático do
Blender falha nessa malha) e as animações parado, andar e correr.
Uso: `python juca.py -- Juca.glb <saida> [triângulos] [--previa]`.
No Godot: assets/modelos/juca.glb, cenas/personagens/Jogador.tscn (o Juca vai girado 90°
porque o glTF olha para +Z e o jogo usa +X); main.gd toca as animações em _animar_jogador.
O gaúcho (gaucho.glb) ficou guardado para virar NPC.

## Juca com animações KayKit (2026-12-09)
- Script: scripts/juca_kaykit.py (`python juca_kaykit.py -- <juca_base.blend> <pasta KayKit> <saida> [--previa]`).
- O esqueleto do Juca segue o Rig_Medium da KayKit (mesmos nomes e hierarquia: root, hips, spine, chest, head, upperarm/lowerarm/wrist/hand, upperleg/lowerleg/foot/toes, handslot.l/r), então qualquer animação Rig_Medium do pacote serve nele.
- Braços: no parado, andar e correr o script refaz o braço para ficar reto para baixo (82° abaixo da horizontal), mantendo só o balanço frente/trás de até 30°, e quase tira a dobra do cotovelo.
- Animações no juca.glb (nome no jogo ← nome KayKit): parado←Idle_A, andar←Walking_A, correr←Running_A, Idle_B, Walking_B, pular←Jump_Full_Short, interagir←Interact, colher←PickUp, usar_item←Use_Item, jogar←Throw, cavar←Dig, cavando←Digging, martelando←Hammering, serrando←Sawing, cortando←Chopping, trabalhar←Work_A, trabalhando←Working_A, segurando←Holding_A, pescar_lancar/esperar/recolher/fisgar←Fishing_*, acenar←Waving, comemorar←Cheering, sentado_chao, sentado_cadeira.
- Licença: KayKit Character Animations 1.1, CC0 (uso livre, inclusive comercial). Crédito opcional: Kay Lousberg, www.kaylousberg.com.

## Cavalo crioulo (2026-12-09)
- Origem: CAVALOS.glb que o Ozório gerou no Tripo (folha com 9 cavalos numa malha só). Usado o baio de crina preta (linha de cima, à esquerda).
- scripts/cavalo/um.py `-- CAVALOS.glb 0 2` separa o cavalo da folha; base.py alinha, escala para 1,55 m e assa a cor numa textura 1K própria (o atlas do Tripo espalha os 9 cavalos); cavalo.py faz o esqueleto de quadrúpede (raiz, corpo, pescoco, cabeca, cauda1/2, coxa/canela/casco por perna), pesos por região e as animações parado, pastar, andar e galope (loop no .import).
- No jogo: cenas/personagens/Cavalo.tscn, tipo "cavalo" em mapa.json → animals (piquete), main.gd toca andar/parado/pastar no AnimationPlayer. Os outros 8 cavalos da folha podem virar variações com o mesmo script (trocar a célula no um.py).

## Kit misto e Umbu (2026-12-09)
- scripts/natureza/kit_misto.py: separa a folha "tree (1) misto" (Tripo) em 15 peças (Arvore, Pinheiro, ArvoreSeca, TroncoCaido, Toco, Arbusto1/2, ArbustoFlor, ArbustoFrutas, Touceira, Pedra1-4, Tora), reduz (300 a 3 mil triângulos), base no chão, medidas em metros, textura de cor 1K (verdes puxados para a prancha: natureza_misto.png).
- scripts/natureza/umbu.py: "ancient tree" reduzida para 12 mil triângulos, 6 m, mais uma copa de bolotas com os verdes da prancha em cor de vértice (UmbuCopa).
- No Godot: assets/modelos/natureza/*.glb → ferramentas/malhas_natureza.gd grava as malhas em assets/malhas/malha_natureza_*.res; sitio/kit.json tem as entradas Misto/* e Arvores/Umbu; sitio/gerar.py usa nos tocos e pedras das lavouras, no capão e em volta do umbu (grupo Natureza, com sombra).
- scripts/graficos/natureza.py: natureza redesenhada (araucárias, umbu, pinheiros, copas, arbustos, xaxim, pedras, tocos, toras, canteiro, hortênsia), uso python3 natureza.py -- ../../../projeto/assets/modelos/natureza/graficos.glb; quem troca no jogo é projeto/scripts/graficos/modelos.gd.
- scripts/natureza/rasteira.py (capins, trevo, flores, samambaia, banhado, junco, capim-dos-pampas), arvores.py (butiazeiro, espinilho, salgueiro, figueira, moitas e copas redondas) e jardim.py (couve, cenoura e tomate da horta, vasos, canteiro, marcela): vegetação de 2026-12-30, cada um grava o .glb de mesmo nome em projeto/assets/modelos/natureza/. Uso no alto de cada script; quem põe no jogo são scripts/graficos/modelos.gd e vegetacao.gd.

## Culturas da roça (2026-12-29)
- scripts/culturas/culturas.py: oito culturas por código (cenoura, milho, trigo, tomate, morango, abóbora, batata-doce, uva), sete fases e três variações de cada, mais as miudezas da terra. Uso: python3 culturas.py -- ../../../projeto/assets/modelos/culturas [cultura,cultura]; depois `godot --headless --path projeto --import`.
- scripts/culturas/planta.py: a oficina (folhas de contorno recortado, lâminas arqueadas, folha composta, caule, fruto de torno, flor, palha) e a convenção da malha: uma superfície, cor de vértice em sRGB, alfa = vento, UV.x = brilho, UV.y = flexibilidade.

## Ferramentas na mão do Juca (2026-12-09)
- scripts/ferramentas.py: pá, machado, martelo, serrote, picareta e balde da KayKit RPG Tools Bits (CC0, Kay Lousberg), escala 38 a 50%, metal azulado puxado para cinza neutro. Saída modelos/ferramentas.glb → projeto/assets/modelos/ferramentas/.
- No jogo (main.gd, seção "ferramentas"): BoneAttachment3D no osso handslot.r do Juca; tecla F escolhe pela situação: toco → machado (golpe), pedra → picareta (golpe), canteiro arado → balde (regar), mato da lavoura → pá (cavando), ponte → serrote (serrar), lugar para consertar → martelo (martelar). Por enquanto é só o gesto; o efeito (tirar toco etc.) entra com o ciclo da roça.
- 2026-12-10: balanço dos braços no andar/correr agora segue a perna do mesmo lado (GINGA em juca_kaykit.py: até 35° andando e 50° correndo, braço junto do corpo). handslot.l/r refeitos no centro do punho com o eixo do cabo para a frente (polegar); ferramentas.py vira a pá (lâmina para baixo), pendura o balde pela alça (com a alça junta) e aumenta o martelo.
- 2026-12-10 (pedido do Ozório: "Está errado ainda machado, martelo, balde, serrote"): scripts/gestos.py cria 4 gestos próprios com as duas mãos sobre o juca.blend da KayKit (uso: python gestos.py -- modelos/juca.blend <saida>): golpe (machado/picareta erguidos à frente da cabeça e golpe para baixo, 1,2 s), martelar (de cima para baixo, mão esquerda segurando o prego, loop), serrar (vai e volta com a lâmina quase deitada, mão esquerda firmando a tábua, loop) e regar (balde à frente, mão esquerda ergue o fundo e o balde tomba, 1,8 s). As mãos seguem alvos de IK e o resultado é assado (bake); os quaternions são deixados com sinal contínuo, senão a interpolação dá uma volta errada no meio do gesto. O braço chibi alcança só ~0,38 m do ombro: poses acima disso não fecham.
- Eixos: no Blender o cabo da ferramenta é o Z dela e deve ir no Z do handslot. O Godot mantém os eixos locais do osso como no Blender, mas a malha chega convertida para Y para cima, então main.gd gira a malha 90° em X ao prender no BoneAttachment3D. Sem isso a ferramenta ficava girada 90° na mão no jogo (era o "mal encaixado").
- 2026-12-14 (Gabriel: "não estão encaixando certo nenhum deles"): o osso handslot.r fica na beira do punho, uns 3 cm
  atrás do meio da mão do Juca de agora. main.ENCAIXE leva todos os itens para o meio da palma (medido na malha) e
  main.AJUSTE_MAO acerta cada um ao longo do cabo (martelo, machado, picareta e tesoura pegos mais longe da cabeça; a cuia
  apoiada na palma). A mão do Juca é aberta, sem ossos de dedo, e chata no plano errado (o cabo atravessava a palma).
- Mão fechada (2026-12-14, projeto/scripts/punho.gd): no começo do jogo o main faz duas cópias da malha do Juca. Nelas a
  mão gira 90° em volta do antebraço (a largura da mão vai para o eixo do cabo) e os dedos dobram em volta do cabo
  (Punho.eixo(), onde as ferramentas ficam). Uma cópia fecha só a direita, a outra as duas (golpe, cavando, martelar).
  main._fechar_mao troca a malha só durante o gesto com item. Cabos da KayKit afinados a 70% (main.FINO) para caber no punho.
  Conferir: `projeto/ferramentas/captura_ferramentas.gd` (o jogo de verdade, cada item no gesto que usa; vista lado ou mao).
- Balde agora a 34%, machado e martelo 62%, picareta 58% (para ler de cima). Antes e depois: capturas/ferramentas_gestos_antes_depois.png; prévia no Blender: previas/gestos_ferramentas.png.

- 2026-12-10 (Ozório: itens entrando no chapéu): machado/picareta erguem só até 50° da vertical e o martelo até 72°, à frente do rosto; mais alto atravessa a aba (r ~0,37 m entre z 1,2 e 1,35). scripts/gestos_colisao.py confere quadro a quadro se a ferramenta entra na malha do Juca (uso: python gestos_colisao.py <juca.blend>).

## Cuia de chimarrão (2026-12-14)
- scripts/cuia/cuia.py -- <white_mesh.glb> <saida>: pinta a malha branca do Gabriel (sem cor, 192 mil triângulos) com as cores
  da foto de referência puxadas para a prancha, em cor de vértice: pé de madeira escura entalhada, cabaça caramelo lustrosa com
  manchas escuras, borda e bomba de prata, erva em monte. As partes saem pela altura e pela distância ao eixo; cada uma é
  reduzida em separado (uns 2,2 mil triângulos no total, 62 KB). 26 cm de ponta a ponta (maior que a de verdade, para ler
  na tela), origem no meio da cabaça, onde a mão segura. Saída cuia.glb → projeto/assets/modelos/ferramentas/.
- No Godot a cuia vai no handslot.r sem o giro de 90° das ferramentas: fica de pé no Y do osso, que aponta para cima no
  gesto usar_item. O bruto (white_mesh) não está no repositório; está em /mnt/project-files/cuia/ do projeto.

- scripts/cuia/erva_da_cuia.py -- <cuia.glb> <saida.glb>: troca só a erva da cuia pronta por um barranco inclinado de erva
  moída, com a água e a espuma do outro lado. Cuia e bomba ficam iguais; pode rodar de novo no próprio resultado.

## Erva-mate (2026-12-30)
- scripts/erva_mate/planta.py: as peças (folha serrilhada com nervura, galho, cachinho de fruto, torrão, copa) e a paleta.
- scripts/erva_mate/erva.py -- <saida>: erva_mate.glb (`erva_mate_<0..7>_<a|b|c>`) → projeto/assets/modelos/culturas/ e
  erva_nativa.glb (`erva_nativa_<cheia|colhida>_<a|b|c>`) → projeto/assets/modelos/lugares/.
- scripts/erva_mate/itens.py -- <saida>: erva_itens.glb (Muda, Maco, Saco) → projeto/assets/modelos/ e os ícones
  sem_erva_mate.png, erva.png e erva_cancheada.png → projeto/assets/icones/ (`--so-modelos` pula os ícones).
- Uma superfície por malha, sem textura: cor no vértice, alfa = quanto balança no vento, UV.x = brilho, UV.y = flexibilidade
  (1 no broto, 0 na madeira). Adulta com uns 5 mil triângulos, nativa com uns 10 mil; o Godot faz os LODs ao importar.
- As cores saem mais saturadas do que a planta de verdade porque a luz do jogo escurece e azula a folha na sombra.

## Balde, foice e vara de pesca do Gabriel (2026-12-14)
- scripts/itens_gabriel/itens_gabriel.py -- <balde.glb> <foice.glb> <vara.glb> <saida>: modelos com textura (120 mil
  triângulos e textura 2048 cada) reduzidos (balde 2,5 mil, foice e vara 6 mil: menos que isso a UV das peças finas
  rasga e a textura vira pontinhos), textura 512 em JPEG, sem o alfa da textura (também virava pontinhos), na posição
  de pegar: balde pendurado pela pegada de madeira (troca o balde da KayKit), foice com a mão logo acima do manete,
  vara com a mão no meio do cabo. 130 a 280 KB cada. No Godot a vara fica girada 45° do Y do osso (de pé, a boia na frente).

## Tesoura de tosquia (2026-12-14)
- scripts/tesoura/tesoura.py -- <white_mesh.glb> <saida>: pinta a malha branca do Gabriel (87 mil triângulos) com as cores
  da imagem de referência: lâminas e mola de aço com manchas de ferrugem, cabos de madeira com veio e dois rebites em cada.
  Madeira é onde a peça é grossa (entre 43% e 79% do comprimento); o resto é chapa de aço. Reduzida para 1,8 mil
  triângulos (46 KB), 34 cm, origem no meio dos cabos e pontas para +Z (o eixo do cabo, como em ferramentas.py).
- No Godot vai no handslot.r com o mesmo giro das ferramentas. Bruto em /mnt/project-files/tesoura/ do projeto.

## Relevo nas peças lisas (scripts/godot/relevo.py)
Nenhuma peça do jogo tem normal map. As que usam só cor de vértice (sítio, casa, galpão,
silos, gaúcho) pareciam pintura chapada. O relevo.py assa da própria geometria um mapa
`relevo/<peça>_relevo.png` (verde = oclusão nas frestas, vermelho = brilho nas quinas) e
liga num material próprio da peça (`relevo/<peça>_<material>.tres`). Peças com textura
ou já tratadas são puladas. Cópia dos .glb antigos em `assets/modelos/originais/`.

    python -I relevo.py projeto/assets/modelos --so-conferir   # só mostra o que cada peça usa
    python -I relevo.py projeto/assets/modelos                 # trata as lisas
    python -I relevo.py projeto/assets/modelos --so celeiro    # só uma peça

Precisa do Blender como módulo Python (`pip install bpy`, Python 3.13). Rodar o
config_import.py de novo devolve as peças para o mat_pintado e desliga o relevo.
## Vaca e ovelha (2026-12-10)
- Origem: VACA.glb (folha do Tripo com 4 vacas iguais, sem cor, 2 por andar em diagonal) e "ovelha 3d modelo.glb" (uma ovelha, 5M de triângulos soltos), geradas pelo Ozório.
- Vaca: scripts/vaca/base.py separa uma vaca, alinha (olhando para -Y) e põe com 1,2 m. pintar.py faz UV automático e pinta uma textura 1K por texel a partir da posição 3D (focinho, olhos, chifres, orelhas, coleira, sino, cascos e manchas), nas 4 pelagens da referência do Ozório: preta, caramelo, marrom e avermelhada. vaca.py: esqueleto e animações do cavalo, medidos para a vaca.
- Ovelha: scripts/ovelha/base.py reduz para 9 mil triângulos, alinhar.py alinha pelos pés (a cabeça vem virada para a esquerda dela) e põe com 1,0 m. pintar.py: lã com sombra nas dobras (classe.py mede a rugosidade), cara, orelhas, olhos e pernas; pelagens branca, marrom e preta. ovelha.py: esqueleto e animações.
- glb sem textura; as texturas (vaca_*.png, ovelha_*.png) vão em projeto/assets/modelos/animais e o jogo veste cada bicho com a pelagem (bichos.gd, PELAGENS).
- Prévias: previas/vaca_pelagens.png, ovelha_pelagens.png, vaca_animacoes.png, ovelha_animacoes.png.

## Galinha, porco e ovelha de pescoço reto (2026-12-10)
- Origem: "galinha 3d modelo.glb" e "modelo 3d de porco.glb" do Tripo (esses já vêm com cor). Reduzidos com otimizar_ia.py (4 mil triângulos, cor assada em 1K) e girados para olhar para -Y com scripts/galinha/girar.py (galinha 0,6 m, porco 0,75 m).
- Galinha: scripts/galinha/cores.py recolore só as penas da textura do Tripo, mantendo a sombra; crista, barbela, bico, olhos e pés ficam (escolhidos pela posição 3D de cada texel e pela cor). Pelagens: amarela, carijó, ruiva, branca, preta e pintada. galinha_rig.py: esqueleto de ave (corpo, pescoço, cabeça, rabo, 2 pernas) e animações parado, pastar (bica e cisca), olhar e andar. var.py faz a prévia das pelagens.
- Porco: scripts/porco/porco_rig.py, o esqueleto de quadrúpede da ovelha medido para o porco (pernas curtinhas, cabeça sem pescoço). Pelagem única "rosa" (a cor do Tripo, um pouco mais saturada no jogo).
- Ovelha: endireitar.py gira a cabeça (que vinha torta para o lado) 66° e alisa a emenda antes de pintar. Ordem: base → alinhar → endireitar → pintar → ovelha.py. A ovelha ganhou a animação "olhar" (vira a cabeça e volta), que o jogo toca de vez em quando quando ela está parada (main.gd, _animais; vale para todo bicho que tiver "olhar").
- Prévias: previas/galinha_pelagens.png, galinha_animacoes.png, porco_animacoes.png.

## Cachorros: Pingo e pastor alemão (2026-12-10)
- Origem: "cachorro 3d modelo.glb" (o Pingo, já com cor), "pastor alemão filhote.glb" (com cor) e "pastor alemao adulto.glb" (sem cor), do Tripo.
- Pingo e filhote: otimizar_ia.py (5 mil triângulos, cor assada, --img FORA), galinha/girar.py com 0° (já olham para -Y) e escala: Pingo 0,5 m, filhote 0,45 m.
- Adulto: caes/base_adulto.py (0,8 m, reduz para 6,5 mil faces) e caes/pintar_adulto.py, que pinta preto e castanho pela posição 3D (sela, máscara do focinho, testa, orelhas, rabo) e pelas peças soltas do modelo (coleira vermelha, placa dourada, olhos, língua, unhas).
- caes/cao_rig.py: esqueleto de quadrúpede da ovelha com medidas por cachorro (CAES: adulto, pingo, filhote); animações parado (abana o rabo), pastar (fareja), olhar, andar e galope. caes/pernas.py mede onde ficam as patas.
- No jogo: assets/modelos/animais/cao_pingo|cao_filhote|cao_pastor (.glb + .png), cenas Pingo, PastorFilhote, PastorAdulto. Prévias: previas/caes_animacoes.png, cao_pastor_pintado.png, cao_pastor_animacoes.png.


## Parado, andar e correr próprios do Juca (2026-12-12)
- Pedido do Ozório: "deixar ele mais vivo parado e refazer o andar e o correr".
- scripts/movimento.py (`python movimento.py -- modelos/juca.blend <saida>`) roda sobre o juca.blend que já tem as animações KayKit e os gestos (gestos.py). Troca parado/andar/correr por versões próprias (as da KayKit ficam no .blend como *_kaykit, sem exportar) e acrescenta parado_olhar, parado_pe e parado_alongar.
- Tudo é calculado quadro a quadro: pernas por IK de dois ossos com o pé numa trilha no chão (apoio andando para trás em velocidade constante, balanço em arco, calcanhar sobe atrás na corrida), quadril sobe e desce e gira, peito gira ao contrário, cabeça olha à frente, braços partem da pose do parado KayKit (retos para baixo) e balançam contra a perna.
- Pé de apoio: andar 2,0 m/s (0,47 s por ciclo), correr 4,2 m/s (0,4 s). No jogo (projeto/scripts/juca_mov.gd) o andar é 2,8 m/s e o correr 6 m/s; o pé desliza ~15% para as pernas não ficarem frenéticas.
- O jogo toca um dos gestos do parado depois de 6 a 11 s parado.
- Capturas: capturas/juca-movimento/ (juca_hoje = antes, juca_novo = depois). Quadros de lado ou de cima: projeto/ferramentas/captura_juca.gd.

## Casa do Tripo nos 3 níveis (2026-12-12)
Ozório gerou as três fases da casa no Tripo numa malha só, com base de grama
(pasta dele `casas/Automatico/20261212_170737_590107`, arquivo `Fontes/casas.glb`).
Scripts em `scripts/casas_tripo/` (rodam com o bpy do venv, caminhos em /tmp/casas):
- `p1.py`: espelha em X (puxado e chaminé para o oeste, onde há lugar), corta a base de grama
  (faces abaixo de z −0,205) e as ilhas soltas, e separa as três casas pelo x.
- `p2.py`: no verso põe janelas de verdade (vidro, moldura, venezianas) e a porta dos fundos
  verde com degrau, por cima da parede (raycast); reduz para 9k/11k/13k triângulos; escala 12,
  parede leste em x 29,8 e fundos em z 3,7 do mundo; chão em CHAO.
- `exp.py`: vira as faces da malha do Tripo (vinham do avesso: no Godot só aparecia o lado de
  dentro) e exporta `casa.glb` (nível 1), `casa_n2.glb` e `casa_n3.glb`. Textura 2048 em JPEG.
- `p3.py`/`render.py`: prévias de frente e verso em Cycles.
No Godot os três .glb usam o material do próprio arquivo (`_subresources={}`), sem relevo.
Alturas: 4,8 / 5,0 / 5,2 m (fileira de trás, pode passar de 1,5 m).
O `casa_kit` do sitio.py ficou como `casa_kit*.glb`, fora do jogo.

## Casa principal do Hunyuan3D (2026-12-13)
- O Daniel gerou a casa nova na própria máquina com o Hunyuan3D-2 (pasta dele
  `casa_nivel_1/Automatico/20261213_173535_726763`, arquivo `Fontes/casa_nivel_1.glb`, 120 mil triângulos, textura 2048).
- `scripts/casas_tripo/casa_hunyuan.py -- casa_nivel_1.glb <saida.glb> [--previa <pasta>]`: tira a base de grama e os tufos
  soltos (ficam o banco e a roda da frente), põe no verso duas janelas com venezianas e a porta dos fundos verde com degrau,
  reduz para 40 mil triângulos (com 12 ou 24 mil o telhado abre frestas), escala 4,2 (porta de 1,8 m) e posiciona no nó
  Construcoes/Casa: porta no x 26,5 do mundo, parede da frente no z 9,0, paredes de x 23,3 a 29,7 e fundos no z 6,0.
- Sai em `projeto/assets/modelos/sitio/casa.glb` (nível 1).
- A casa nova é mais rasa que a antiga: `obras.gd` libera a faixa de trás (z 4,0 a 5,5) em todos os níveis.

## Casas dos níveis 2 e 3 do Hunyuan3D (2026-12-13)
- O Gabriel mandou `casa_nivel_2.glb` (com o puxado da cozinha) e `casa_nivel_3.glb` (sobrado com sacada e alpendre),
  no mesmo formato da do nível 1 (120 mil triângulos, textura 2048). Não estão no repositório.
- `scripts/casas_tripo/casa_hunyuan_n2n3.py -- <2|3> casa_nivel_N.glb <saida.glb> [--previa <pasta>]`: o mesmo tratamento do
  nível 1 (base de grama, porta dos fundos, 40 mil triângulos, escala 4,2 para a porta ficar do mesmo tamanho), mais:
  - não espelha: o puxado fica a leste como no modelo (parede no x 30,15, antes da casinha do cachorro) e a chaminé
    grande a oeste, como no nível 1; os degraus da frente são guardados (a limpeza dos tufos apagava);
  - nível 2: parede da frente no z 9,0 e fundos no z 6,0, como o nível 1; o verso vem liso e ganha duas janelas;
  - nível 3: o sobrado é mais raso e tem alpendre fundo, então os fundos ficam no z 6,0, a parede no z 7,9 e o alpendre
    chega ao z 9,2.
- Saem em `projeto/assets/modelos/sitio/casa_n2.glb` e `casa_n3.glb`; `obras.gd` só acrescenta a colisão do puxado
  (`PUXADO_N2`, `PUXADO_N3`).

## Personagem de IA para o Mixamo (2026-12-10)
- scripts/mixamo/preparar_mixamo.py: importa (.glb/.gltf/.fbx/.obj), apaga câmeras, luzes, ossos e vazios, junta tudo numa malha, solda vértices repetidos, reduz para N triângulos mantendo UV e textura, deixa de pé olhando para a frente (descobre a frente pela ponta dos pés), centraliza na origem com os pés no chão, escala para a altura pedida e exporta FBX com a textura de cor embutida. Depois reabre o FBX para conferir.
- Uso: `python preparar_mixamo.py -- <entrada> <saida.fbx> [--tris 30000] [--altura 1.5] [--textura 2048] [--frente auto|-y|+y|-x|+x] [--deitado] [--girar G] [--facetado] [--previa]` (ou `blender -b -P preparar_mixamo.py -- ...`).
- Teste: Juca.glb (4,95 milhões de triângulos) → mixamo/juca_mixamo.fbx, 30 mil triângulos, 4,3 MB, 1,5 m, textura 2K embutida, prévia em mixamo/juca_mixamo_previa.png. Leva ~2,5 min aqui, quase tudo na importação e na redução.

## Celeiro do Hunyuan3D (2026-12-13)
- O Gabriel mandou `celereiro_1.glb` (celeiro vermelho de telhado em gambrel, com anexo a leste e estrado dos latões a oeste;
  120 mil triângulos, textura 2048). Não está no repositório.
- `scripts/celeiro_hunyuan.py -- 1 celeiro_1.glb <pasta_saida> [--previa <pasta>]`: reduz para 40 mil triângulos, escala 4,2 (a das casas),
  sem espelhar; portão no x 39 do mundo, parede da frente no z 9,64 e fundos no z 3,8, como o celeiro antigo (a porta do interior,
  em `interiores.gd`, continua no lugar). Sai `celeiro_ok.glb` (consertado) e `celeiro.glb` (largado: a mesma malha com a pintura
  desbotada e mais escura).
- No Godot os dois usam o material do próprio arquivo (`_subresources={}`), sem relevo.
- Nível 2 repintado (2026-12-14): `scripts/celeiro_repintar.py -- celeiro_n2.glb saida.glb` refaz o telhado (águas inteiras, sem telha solta) e a pintura limpa com a prancha, sem mudar forma nem tamanho.
- Nível 2 (`celereiro_2.glb` do Gabriel: dois celeiros ligados por um meio com passagem): `celeiro_hunyuan.py -- 2 celeiro_2.glb <pasta>`
  sai `celeiro_n2.glb`, escala 5,6, do x 34,2 ao 45,2, frente no z 9,64 e fundos no z 5,2. A porta do interior passa para o
  portão da esquerda (`fora_n2` em `interiores.gd`, x 36,8); colisão em `obras.gd` (`celeiro_2`).
- Nível 2 trocado (2026-12-13) pelo `celeiro novo 2.glb` do Gabriel (Tripo, 17 mil triângulos, sem textura nem cor):
  `scripts/celeiro_tripo_n2.py -- celeiro_novo_2.glb celeiro_n2.glb [--previa <pasta>]`. Cada face ganha uma parte pela
  forma (telhado, parede, arremate saliente, vão fundo, rodapé de pedra, beiral por baixo); faces soltas seguem a vizinhança.
  Cada parte tem a cor da prancha e um desenho (tábuas em pé com fresta, fileiras de telhas, pedras com rejunte) e a sombra
  das frestas; o Cycles assa tudo numa textura 2048 (UV automático) que vai dentro do .glb. Parede: galpão (luz) 1,5x mais
  clara, porque a frente fica na sombra (sol do norte). Escala 11,1, do x 34,1 ao 45,2, frente no z 9,64 e fundos no z 4,5;
  portão da esquerda no x 36,65 (`fora_n2`). No Godot usa o material do próprio arquivo (`_subresources={}`).
  O `celeiro_hunyuan.py -- 2` ficou só de histórico.
- Nível 2 trocado de novo (2026-12-14) pelo `red barn 3d model.glb` do Gabriel: a mesma malha do Tripo, agora com a textura
  pintada. `scripts/celeiro_red_n2.py -- red_barn_3d_model.glb celeiro_n2.glb [--previa <pasta>] [--faces 9000]` reduz a
  malha (17 mil -> 9 mil triângulos) e recolore a textura com a prancha guardando o desenho do Tripo; telhado e parede têm
  regras separadas (o vermelho e o laranja são parecidos), escolhidas pelas faces do telhado no mapa UV. Mesmas medidas e
  mesma porta (`fora_n2`) de antes. O `celeiro_tripo_n2.py` e o `celeiro_repintar.py` ficaram de histórico.

## Cores da prancha nas casas e no celeiro (2026-12-13)
- `scripts/prancha.py`: recolore a textura com a prancha do jogo (`prototipo-web/arte/paleta-conceito.json`, o PAL do `lib.py`).
  Cada regra liga um tom do modelo (CIELAB) a um tom da prancha; cada pixel anda para o tom mais perto e guarda o próprio
  detalhe. Casa: telha -> telhado `#7A563B`, reboco -> creme `#E9DCC0`, madeira, pedra; folhas ficam. Celeiro: parede -> galpão
  `#542512`, arremate, telha -> o mesmo telhado das casas, pedra e madeira.
- `casa_hunyuan.py`, `casa_hunyuan_n2n3.py` e `celeiro_hunyuan.py` já chamam a prancha antes de exportar.
- `scripts/recolorir_prancha.py -- <casa|celeiro> <entrada.glb> <saida.glb>`: para um .glb já pronto (foi usado na casa do
  nível 1, cujo bruto é do Daniel). Rodar uma vez só: de novo, puxa as cores outra vez.

## Vila, CTG, mata, lagoa, Missões e Acampamento (2026-12-23)
Tudo modelado por script em scripts/lugares (sem modelo de IA). Uso: `python3 scripts/lugares/<script>.py -- <saida> [nomes] [--previa imagem.png]`.
- kit_lugares.py: as ferramentas de modelar (telhado de telha, janela, porta, placa, pedra) e o exportador. A cor vai no vértice e o material leva só o nome da textura (reboco, madeira, telha, pedra, metal, palha, janela); lugares.gd troca pelo material do jogo.
  Forma dos telhados: telhado2/telhado4 têm `galbo` (a curva do telhado antigo), cumeeira com argamassa, `testeira`, `renda` (lambrequim) e `calha`; há ainda chamine (com chapéu de telha), mansarda (água-furtada), lanternim (com galo dos ventos) e trepadeira. Peça fina e solta (renda, folha) leva uma face só: com frente e verso o LOD do Godot junta as duas e ela some.
  Mudou uma construção? Rode ferramentas/assar_oclusao.gd, `--import` e as fotos do mapa (captura_lugares_novos.gd ... mapas:<id>).
- texturas.py: texturas cinza que se repetem e o relevo delas (projeto/assets/texturas/lugares).
- vila.py: prédios e peças da Vila. outros.py: CTG, lagoa, mata, Missões e a placa da estrada. Saída em projeto/assets/modelos/lugares.
- acampamento.py: piquetes, palco, pira, costelão, cuia gigante, pavilhão, pórtico, Usina do Gasômetro, roda-gigante (base, aro e cabines separados, o jogo gira) e barracas do Acampamento Farroupilha. As placas saem em branco: o texto é do jogo.
- ervateira.py: tapera, os três níveis da ervateira, as máquinas e peças de dentro (`erv_*`), a tesoura de poda e as peças do Festival do Chimarrão. Prédios saem em projeto/assets/modelos/sitio, peças em .../lugares; `--pecas` ou `--construcoes` exporta só um grupo.
- moveis.py: móveis das lojas (projeto/assets/modelos/lugares/moveis).
- rosto_pintado.py: a pintura do rosto de cada pessoa (ROSTOS), mais barba e bigode; usado por pessoas.py. Depois de regerar os .glb, apague os .jpg extraídos junto com os .import deles, importe no Godot e deixe `compress/mode=1` nos .import novos.
- pala.py: o pala (poncho) de quem está em PALAS no pessoas.py: mede o corpo de braços abaixados (animação `parado`), monta o pano com gola em V, listras e franja e passa os pesos do corpo para ele. Mede com a cabeça já aumentada como no jogo (CABECA, igual a lugares.CABECA), porque a gola e os ombros da camisa seguem o osso da cabeça; a gola do pala nasce debaixo do lenço.
- pessoas.py, tirar_cordao: apaga dos moradores o cordão do chapéu do Juca (laço no pescoço e relevo na bochecha). Captura do pescoço de todos: projeto/ferramentas/captura_pescocos.gd.
- pessoas.py: os 25 moradores e as seis moças (`moca_<nome>`), com o corpo, o esqueleto e os pesos do Juca e roupa, cabelo e chapéu próprios (projeto/assets/modelos/pessoas). As animações são as do Juca: lugares.pessoa() troca só a malha.

## Moças do Tripo (moca_tripo.py)
`python3 blender/scripts/lugares/moca_tripo.py -- <tripo.glb> <saida.glb> [triangulos]` prepara uma moça gerada no Tripo
(imagem feita no Gemini) para o jogo: reduz a malha, levanta os braços da pose A até 12° abaixo da pose T do Juca
(os ossos do braço dele pendem 12° para fora nas animações), escala uniforme para o ombro cair no osso do ombro (z 0,80),
pesos próprios (ombro macio, mão no osso do pulso, saia presa ao quadril e puxada devagar pelas pernas, botas no pé/canela)
e exporta com os ossos do Juca. No jogo: `ALVO` em `lugares.gd` (1,17 para a Anita), `SEM_AUMENTO_CABECA` e `Rostos.SEM_MODELAR`.
