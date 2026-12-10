# Pampa Days (Godot 4.7)

Projeto Godot do Pampa Days, migrado do protótipo em three.js.
Renderizador: Compatibility (roda no navegador e no editor web).

## Abrir no editor web (sem instalar nada)
1. Abra https://editor.godotengine.org/releases/latest/ (Chrome ou Edge).
2. Clique em "Start Godot editor", depois "Import" e escolha o arquivo pampa-days-godot.zip.
3. Abra o projeto e aperte F5 (ou o botão ▶) para jogar.

## Pastas
- cenas/Main.tscn: cena principal (câmera, sol, ambiente, HUD).
- scripts/sol.gd: o sol anda com a hora (nasce a leste às 6h, passa por cima pendendo ao norte, se põe a oeste às 19h; de noite a lua faz o mesmo caminho). Cores e força da luz por hora na tabela CORES. Regras: sol nunca abaixo de 20° (sombra no máximo ~2,7× a altura), sombra mais clara com sol baixo, luz suave só no Juca (camada 2). Ambiente é uma cor (no Compatibility o ambiente do céu não obedece a energia). A caixa da sombra acompanha a câmera em main.gd (_ajustar_camera). As chaves "keys" e "sunoff" do mapa.json não são mais usadas.
- Para testar a luz na versão web: acrescente ?hora=18.5 ao endereço.
- cenas/Mundo.tscn: o sítio do Dia 1 (croqui de 2026-12-09): construções largadas, lavouras com mato, arroio e ponte quebrada.
  É gerado por ferramentas/construir_sitio.gd a partir de ferramentas/cena_sitio.json (que sai do ../sitio/gerar.py).
  Peças repetidas (grama, cercas, tábuas) usam o nó InstanciasFixas (scripts/instancias.gd).
- cenas/personagens/: jogador, NPCs (SeuBento, DonaCida, Tonho, SeuLauro) e animais.
- scripts/main.gd: movimento, colisão, câmera, relógio, dia e noite, NPCs e animais.
- scripts/hud.gd: placas do HUD, barra de itens (ícones renderizados na hora), avisos, painéis (dormir, caixa de remessa, resumo da manhã), ficha da área e mapa (tecla M).
- scripts/roca.gd: a roça. Quadrados de 1 m afofados e molhados, pés plantados e o crescimento a cada noite.
- scripts/itens.gd: catálogo de itens e culturas (preços em pilas, dias para colher, tamanho do balde), tocos e pedras (OBSTACULOS), melhoria das ferramentas (MELHORIA) e consertos (CONSERTOS, com o custo de cada um).
- scripts/limpeza.gd: tocos, toras e pedras da lavoura. Nível 2 aparece maior e mais escuro, bloqueia a passagem e só sai com ferramenta de aço.
- scripts/obras.gd: bancada do pai (ao lado da casa), conserto da ponte e das construções. Construção consertada troca o modelo pelo *_ok.glb.
- assets/modelos/conserto/: bancada.glb e recursos.glb (ícones de lenha, pedra, tábua, prego e corda), feitos com ../blender/scripts/conserto.py a partir dos KayKit (CC0).
- ferramentas/teste_limpeza.gd (teste sem tela) e ferramentas/captura_obras.gd (capturas com xvfb).
- dados/mapa.json: áreas (nome, descrição, "no jogo"), lavouras (grade de 1 m, saco de semente = 3 × 3), obstáculos do mato, colisão, ponte quebrada, cores do dia.
- assets/: malhas, materiais, texturas e a fonte Baloo 2 (licença OFL).
- assets/modelos/sitio/: casa pequena, galinheiro, chiqueiro, celeiro, estábulo, ponte, poço, casinha do Pingo, caixa de remessa e peças de cerca (Blender, ../blender/scripts/sitio.py).
- assets/modelos/: juca.glb (jogador) e os modelos antigos da estância (casa, galpão, silos), que não estão mais no mapa.
- ferramentas/importar_prototipo.gd: conversor usado uma vez para trazer o mapa do three.js.

## Controles
WASD ou setas: andar · Shift: correr · F: usar · 1 a 0 (ou Q/Tab): escolher item · E: ver área · M: mapa · H: +3 horas · + e −: zoom.
Arrastar na tela (toque ou mouse) também anda. No toque aparecem os botões Usar e Ver.

## O laço de plantar, colher e vender
- Pá: afofa 1 quadrado da lavoura (tira o capim do quadrado). Tocos e pedras bloqueiam até serem tirados.
- Saco de semente: planta 3 × 3 em volta do quadrado marcado, só em terra afofada e livre. Cenoura 4 dias, milho 6, abóbora 9.
- Balde: rega 1 quadrado, 12 regadas; enche no poço ou na beira do arroio. Só cresce o pé que foi regado no dia (ou com chuva).
- Pé pronto: F colhe com qualquer item na mão.
- Caixa de remessa: com a colheita escolhida, F põe tudo na caixa; paga na manhã seguinte. Sem colheita na mão, F abre o pedido de sementes (chega na hora).
- Dia: começa às 6h (o primeiro às 8h). F na porta de casa dorme; às 2h o Juca cai no sono onde estiver. Estações de 28 dias; 20% de chance de chuva a partir do dia 3.
- Salvar: scripts/salvar.gd grava sozinho (cada hora do jogo, ao dormir, ao fechar a página) em user://pampa_days.json e no localStorage; botão Jogo salva ou recomeça. Teste: ferramentas/teste_salvar.gd.
- Energia (100): gastos em Itens.ENERGIA; dormir enche (menos depois da meia-noite); comer colheita com F repõe; desmaio (2h ou energia 0) acorda às 9h com metade.
- Ainda não tem: estação matando a lavoura.

## Limpar e consertar o sítio
- Machado tira tocos (3 feixes de lenha) e troncos (4); picareta quebra pedras (3 pedras). Dois golpes cada.
- Nível 2, maiores e mais escuros: tora grande (8 lenha) e pedregulho (8 pedras). Só 6 no mapa (3 de cada lado do arroio), fora das trilhas. Só saem com o machado ou a picareta de aço, que vão ser feitos no ferreiro da cidade (ainda não existe; Itens.MELHORIA e main.melhorar_ferramenta já estão prontos para ele).
- Bancada do pai (encostada na casa, lado oeste): serra 1 feixe de lenha em 1 tábua.
- Lenha, pedra, tábua, prego e corda não ocupam a barra: aparecem embaixo das pilas. Tábua, prego (pacote de 10) e corda também se compram na caixa de remessa.
- F perto da ponte ou de uma construção abre o conserto: ponte 12 tábuas, 20 pregos, 2 cordas (abre a lavoura de lá); galinheiro 10 tábuas, 15 pregos, 1 corda; chiqueiro 20 pedras, 4 tábuas, 10 pregos; estábulo 15 tábuas, 10 pedras, 20 pregos, 2 cordas; celeiro 25 tábuas, 20 pedras, 40 pregos, 2 cordas.
- Construções consertadas ainda não têm bichos (próxima etapa). Tocos e pedras não voltam a nascer.

Créditos dos modelos: Quaternius Stylized Nature MegaKit e Kenney Nature/Food kits (CC0).
