# Pampa Days (Godot 4.8)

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
  Colisão: grade de 0,5 m do mapa.json (prédios, cercas, árvores, moitas, pedras e tocos de enfeite, água) e, para o que anda,
  cápsulas (main.CORPO): o Juca esbarra em bichos, cães e pessoas e eles param antes de entrar nele; quem já está encostado
  sempre consegue sair. As cápsulas são menores que o modelo (só o miolo), e galinha e pintinho não barram.
  O cão contorna cerca e parede pelos lados e, se ficar 2 s sem sair do lugar, aparece perto de onde ia.
  Ver nível 1, 2 ou 3 (menu Jogo) troca também a colisão das construções (obras.colisao_nos_niveis).
  Teste: ferramentas/teste_colisao.gd.
- scripts/interiores.gd: o Juca entra nas construções. F na porta de casa entra; a sala (7 × 5 m: cama, fogão a lenha, mesa do chimarrão,
  cômoda com lampião) fica montada longe do mapa (cada sala tem a sua "origem"), na mesma cena, então o tempo, os bichos e o salvar seguem iguais.
  Depois do conserto, F na porta do galinheiro (ninhos, poleiro), do chiqueiro (cama de palha, lamaçal), do celeiro (cocho comprido, feno,
  latões de leite) e do estábulo (baia, arreio do pai) também entra. De noite (20h às 6h) os bichos dormem lá dentro: com o Juca na sala
  eles aparecem ali, dá para fazer carinho e pôr trato no cocho de dentro; o cavalo dorme na baia. De dia os abrigos ficam vazios.
  O trato se põe nos cochinhos de dentro (um por bicho), com a caixa de trato ali; cada bicho dorme no seu lugar. Ampliada, a construção tem a sala maior ("n2").
  Cortina escura na troca, câmera parada no meio da sala e mais perto, parede da frente baixinha (vista em corte).
  Sai andando pela porta ou com F nela. Salvar lá dentro grava a porta de fora e os bichos no cercado. Móveis: cama, cômoda, prateleira, retratos, mesa, cadeiras, poltrona, abajur e banquinho do KayKit Furniture Bits (CC0, assets/modelos/moveis_kaykit; a textura do kit foi repintada: azul virou vermelho de coberta, amarelo virou couro); tapete, cabide, plantas, capacho, banco e caixote do Kenney Furniture Kit (CC0, assets/modelos/moveis, cores trocadas em interiores._movel); o resto (cama, fogão a lenha, ninhos, baia, feno) é feito de caixas e cilindros no próprio script.
  Texturas: palha e madeira pintadas (cinza, tileáveis, 512 px, relevo suave; sem fio fino para não serrilhar) em assets/texturas/interior, ligadas pela cor da peça em interiores._mat (triplanar); valem para todos os interiores. Lá dentro o sol não faz sombra (sol.abafado).
  Teste: ferramentas/teste_interiores.gd; capturas: captura_interiores.gd (xvfb).
- scripts/decoracao.gd: decoração da casa e do pátio. Compra na caixa de remessa (aba Decoração, 19 peças: móveis KayKit/Kenney que o jogo já tem e barril, roda de carroça, poste com lampião e canteiro feitos no script). Modo decorar: tecla V ou Jogo → Decorar; Q/Tab troca a peça, R gira (45°), F coloca, T move (pega a mais perto), X guarda a mais perto, V/Esc sai (também há botões na tela). A peça aparece transparente 1 m na frente do Juca, grade de 25 cm; quadros grudam na parede. Não vale na lavoura nem onde há móvel/parede. Salva em "decoracao" (save antigo abre sem peças); "Liberar tudo" dá 2 de cada. Teste: ferramentas/teste_decoracao.gd; captura: captura_decoracao.gd (xvfb).
- scripts/lugares.gd: a Vila, o CTG, a Mata da Cascata, a Lagoa e as Ruínas das Missões (ver "Lugares fora do sítio").
  scripts/atividades.gd (o que se faz neles), scripts/paineis.gd (as janelas) e scripts/salas_lugares.gd (as salas por dentro).
- scripts/tela_inicial.gd: tela inicial (Continuar só com jogo salvo, Novo jogo com confirmação, Opções); pulada nos testes sem tela.
- scripts/estilo_ui.gd: cara da interface (caixas lisas de vidro, faixa vermelha, grega fina; o destaque muda com a estação), desenhada em código; ícones e logotipo em assets/interface/.
- scripts/hud.gd: placas do HUD (tema em estilo_ui.gd: vidro, erva ou pala; o padrão é vidro), barra de itens (ícones renderizados na hora), avisos, painéis (dormir, caixa de remessa, resumo da manhã), ficha da área e mapa (tecla M). Em tela estreita (menos de 540 px de largura) o HUD inteiro encolhe (`_ajustar_escala`) e os botões de cima ficam só com ícone; em tela baixa as janelas escondem a barra e os botões de cima. `teste_telas` abre cada janela em 4 tamanhos e falha se algum botão sair da tela. No jogo a coluna da esquerda é compacta (data, pilas e energia; a ajuda de teclas some depois de 3 minutos de jogo e fica no menu Jogo; as metas do dia abrem ao clicar no título); o zoom tem − e +.
  A ficha fica acima da barra e abaixo do relógio, dos botões e do nome da área, em qualquer tamanho de janela (o texto rola se não couber); os painéis também rolam. Capturas em vários tamanhos, fora e dentro da casa: captura_fichas.gd (xvfb).
- scripts/roca.gd: a roça. Quadrados de 1 m afofados e molhados, pés plantados e o crescimento a cada noite.
  A terra afofada tem duas leiras arredondadas por metro e uma textura de torrões gerada no próprio script (sem arquivo), presa ao mundo para os quadrados emendarem; molhada fica mais escura. Captura: `ferramentas/captura_arado.gd`.
- scripts/itens.gd: catálogo de itens e culturas (preços em pilas, dias para colher, tamanho do balde), tocos e pedras (OBSTACULOS), melhoria das ferramentas (MELHORIA) e consertos (CONSERTOS, com o custo de cada um).
- scripts/irrigacao.gd: irrigação em 3 etapas (aba Obras da caixa de remessa; começa depois da ponte): valas de terra com a água do arroio (6 m), roda d'água com pás curvas e respingo (12 m) e cata-vento com canos (tudo, pede o campo do sul). Rega de madrugada os quadrados afofados no alcance; terra afofada no alcance já fica molhada. Salva em obras.irrigacao (save antigo abre com 0). Teste: ferramentas/teste_irrigacao.gd; captura: captura_irrigacao.gd (xvfb).
- scripts/limpeza.gd: tocos, toras e pedras da lavoura. Nível 2 aparece maior e mais escuro, bloqueia a passagem e só sai com ferramenta de aço.
- scripts/obras.gd: bancada do pai (ao lado da casa), conserto da ponte e das construções. Construção consertada troca o modelo pelo *_ok.glb.
- assets/modelos/conserto/: bancada.glb e recursos.glb (ícones de lenha, pedra, tábua, prego e corda), feitos com ../blender/scripts/conserto.py a partir dos KayKit (CC0).
- ferramentas/teste_limpeza.gd (teste sem tela) e ferramentas/captura_obras.gd (capturas com xvfb).
- dados/mapa.json: áreas (nome, descrição, "no jogo"), lavouras (grade de 1 m, saco de semente = 3 × 3), obstáculos do mato, colisão, ponte quebrada, cores do dia.
- assets/: malhas, materiais, texturas e a fonte Baloo 2 (licença OFL).
- assets/modelos/sitio/: casa pequena, galinheiro, chiqueiro, celeiro, estábulo (os cinco feitos no kit da Vila: ../blender/scripts/lugares/celeiro_vila.py, fazenda_vila.py, materiais do lugares.gd via meta "estilo_vila", casa_vila.py), ponte, poço, casinha do Pingo, caixa de remessa e peças de cerca (Blender, ../blender/scripts/sitio.py).
- assets/modelos/: juca.glb (jogador) e os modelos antigos da estância (casa, galpão, silos), que não estão mais no mapa.
- ferramentas/importar_prototipo.gd: conversor usado uma vez para trazer o mapa do three.js.
- Nitidez das texturas: `python3 ferramentas/nitidez.py` (de dentro de projeto/) afia madeira, pedra, plantas, bichos e as casas, liga os mipmaps e guarda a cobertura das folhas de longe; parte sempre do original guardado no git (ferramentas/nitidez.json), então dá para rodar de novo com `--forca 1.5`, `--so tabuas,Leaves` ou `--desfazer`. Textura nova ou regerada: ponha em RECEITAS e rode. scripts/nitidez.gd (autoload) liga o filtro anisotrópico em todo material 3D, os dos .glb também. Comparar: ferramentas/captura_nitidez.gd (xvfb, sempre no gráfico alto).
- Gráficos leves (scripts/graficos.gd, menu Jogo): sem MSAA, cena a 75%, sombra simples, metade do capim e sem filtro anisotrópico (2,6x mais leve que o alto no navegador). Sem escolha salva, liga sozinho se os primeiros segundos ficarem abaixo de 40 qps ou se o jogo cair abaixo de 25 depois. Medir: ferramentas/medir_desempenho.gd.

## Controles
WASD ou setas: andar · Shift: correr · F: usar · 1 a 0 (ou Q/Tab): escolher item · E: ver área · M: mapa · H: +3 horas · + e −: zoom.
No toque aparecem os botões Usar e Ver.

**Clicar para andar** (padrão; em Jogo → Mouse dá para trocar por "Arrastar (joystick)", em que arrastar
na tela anda como um joystick; a escolha fica gravada em `user://controles.cfg`):
clique esquerdo no chão leva o Juca até lá pelo caminho mais curto, contornando cercas, casas, tocos
e a água; segurando o botão ele segue o cursor. Clique esquerdo num bicho, num cão, numa porta, na
caixa de remessa ou no depósito de trato: anda até lá e faz o mesmo que o F. Clique direito em
qualquer lugar: anda até lá e usa o que está na mão (num quadrado da lavoura, para do lado dele,
Dentro das salas, clicar na porta (ou no vão da parede) leva o Juca até ela e ele sai sozinho (só até 0,8 m da porta, e bicho, móvel e item têm prioridade) (`interiores.porta_do_clique`, `teste_porta_clique.gd`). virado para ele). Shift corre, o teclado continua valendo e cancela o clique. O caminho é um A* numa
grade de meio metro com a mesma colisão do teclado (`scripts/clique_mov.gd`); lá fora a grade do mapa
é preenchida aos poucos e refeita quando a colisão muda. Marca amarela no chão onde clicou.
Teste: `ferramentas/teste_clique.gd`; captura com clique de verdade: `ferramentas/captura_clique.gd`.

## O laço de plantar, colher e vender
- Pá: afofa 1 quadrado da lavoura (tira o capim do quadrado). Tocos e pedras bloqueiam até serem tirados.
- Saco de semente: planta 3 × 3 em volta do quadrado marcado, só em terra afofada e livre. Cenoura 4 dias, milho 6, abóbora 9, tomate 5, morango 5.
- Balde: rega 1 quadrado, 12 regadas; enche no poço ou na beira do arroio. Só cresce o pé que foi regado no dia (ou com chuva).
- Pé pronto: F colhe com qualquer item na mão.
- Fases do pé: semente, crescendo, pronto e, nas que rebrotam, pé colhido (escuro, com cabinhos; no dia antes de dar de novo ganha flor). Cada cultura tem folha e cor próprias (`FOLHAS` em `roca.gd`, shader `planta_vento.gdshader` com balanço ao vento). Mirando um pé aparece o letreiro com os dias que faltam. Milho (rebrota em 3 dias regados) e abóbora (4) rebrotam; cenoura e trigo somem na colheita (`rebrota` em `Itens.CULTURAS`, estágio 3). Teste: `ferramentas/teste_plantio.gd`; captura: `captura_plantas.gd`.
- Culturas novas: tomate (verão e outono, 5 dias, volta a cada 3) e morango (primavera e outono, 5 dias, volta a cada 2); sementes na loja a 120 e 140 pilas, a geada forte queima os dois. Frutas vêm do kit da Kenney.
- Culturas do Sul: batata-doce (outono e inverno, 6 dias, colhe de uma vez, muda 90 pilas), uva em parreira (verão e outono, 8 dias, volta a cada 4, 220 pilas, geada forte queima) e erva-mate (inverno e primavera, 9 dias, poda e volta a cada 5, 160 pilas, aguenta a geada; rende erva cancheada, 45 pilas).
- Caixa de remessa: com a colheita ou o produto escolhido, F põe tudo na caixa; paga na manhã seguinte. Sem nada para vender na mão, F abre o pedido (sementes, materiais e bichos, chegam na hora).
- Dia: começa às 6h (o primeiro às 8h). F na cama, dentro de casa, dorme (e o Juca acorda lá dentro); às 2h o Juca cai no sono onde estiver. Estações de 28 dias; 20% de chance de chuva a partir do dia 3.
- Teclas de teste da lavoura: F9 enche a mochila de sementes (5 sacos de cada), F6 pula para o próximo dia (como dormir), F7 rega todos os quadrados arados, F8 vai para o início da próxima estação (depois F6 para o dia virar). main._tecla_teste().
- Liberar tudo (botão Jogo → Liberar tudo, pergunta antes): de graça, conserta a ponte e as construções, faz todas as reformas, abre o campo do sul, dá machado e picareta de aço, enche os cercados de bichos e traz o filhote de pastor. Para testar e mostrar o jogo; fica no save. main.liberar_tudo(); teste: ferramentas/teste_liberar.gd.
- Ver as construções (botão Jogo → Nível 1, Nível 2, Nível 3, Como estão): mostra a casa e as outras construções em cada nível de reforma (a casa vai até o 3, as outras até o 2; o nível 1 é a construção consertada). É só a aparência: colisão, bichos e save não mudam, e consertar ou reformar volta aos modelos de verdade. obras.mostrar_nivel(); teste em ferramentas/teste_obras.gd.
- Salvar: scripts/salvar.gd grava sozinho (cada hora do jogo, ao dormir, ao fechar a página) em user://pampa_days.json e no localStorage; botão Jogo salva ou recomeça. Grava com arquivo temporário, cópia (.bak) e contador; ao ler recusa save corrompido ou com posição fora do mundo e limita quantidades e quadrados. Scripts com --script usam save separado (_teste). Testes: ferramentas/teste_salvar.gd, teste_salvar_robusto.gd e teste_salvar_web.js (navegador).
- Salvar: scripts/salvar.gd grava sozinho (cada hora do jogo, ao dormir, ao fechar a página) em user://pampa_days.json e no localStorage; botão Jogo salva ou recomeça. Grava com arquivo temporário, cópia (.bak) e contador; ao ler recusa save corrompido, manda o Juca para a porteira se a posição estiver fora do mundo e limita quantidades e quadrados. Scripts com --script usam save separado (_teste). Testes: ferramentas/teste_salvar.gd, teste_salvar_robusto.gd e teste_salvar_web.js (navegador).
- Energia (100): gastos em Itens.ENERGIA; dormir enche (menos depois da meia-noite); comer colheita com F repõe; desmaio (2h ou energia 0) acorda às 9h com metade.
- Cuia de chimarrão (desde 2026-12-14): vem na mochila (save antigo ganha ao carregar, main.dar_cuia). Com ela na barra, F toma um mate: +15 de energia, até 4 por dia; depois "a erva lavou" e só no dia seguinte (Itens.MATE, main.tomar_mate, conta salva em "mates"). Gesto usar_item com a cuia de pé na mão. Teste: ferramentas/teste_cuia.gd; captura: captura_mao.gd (xvfb).
- Estação e lavoura: cada cultura pega só em algumas estações (cenoura o ano todo, milho primavera e verão, abóbora verão e outono, trigo outono e inverno; Itens.CULTURAS.estacoes). Na virada da estação o pé que não serve mais murcha e some (roca.nova_manha). Avisos: ao plantar tarde demais, ao olhar o pé e nos últimos 3 dias da estação. Teste: ferramentas/teste_estacoes.gd.

## Limpar e consertar o sítio
- Machado tira tocos (3 feixes de lenha) e troncos (4); picareta quebra pedras (3 pedras). Dois golpes cada.
- Nível 2, maiores e mais escuros: tora grande (8 lenha) e pedregulho (8 pedras). Só 6 no mapa (3 de cada lado do arroio), fora das trilhas. Só saem com o machado ou a picareta de aço, feitos pelo Germano, na ferraria da Vila (Itens.MELHORIA: 250 pilas e material cada).
- Bancada do pai (encostada na casa, lado oeste): serra 1 feixe de lenha em 1 tábua.
- Lenha, pedra, tábua, prego e corda não ocupam a barra: aparecem embaixo das pilas. Tábua, prego (pacote de 10) e corda também se compram na caixa de remessa.
- F perto da ponte ou de uma construção abre o conserto: ponte 12 tábuas, 20 pregos, 2 cordas (abre a lavoura de lá); galinheiro 10 tábuas, 15 pregos, 1 corda; chiqueiro 20 pedras, 4 tábuas, 10 pregos; estábulo 15 tábuas, 10 pedras, 20 pregos, 2 cordas; celeiro 25 tábuas, 20 pedras, 40 pregos, 2 cordas.
- Tocos e pedras não voltam a nascer.

## Bichos
- scripts/bichos.gd. Comprar na caixa de remessa, aba Bichos, ou na pecuária da Vila. Só depois do conserto: galinha (300 pilas) no galinheiro, porco (700) no chiqueiro, vaca (1200) e ovelha (900) na mangueira do celeiro. Cada um ganha um nome (Mimosa, Pintada, Toicinho...).
- Quantos cabem (Itens.CAPACIDADE, nível 1 / ampliado): galinheiro 5 / 10 galinhas, chiqueiro 5 / 10 porcos, celeiro 10 / 20 entre vacas e ovelhas somadas, estábulo 1 / 3 cavalos (a compra de cavalos ainda não existe).
- Trato: pacote de 10 porções na caixa de remessa (40 pilas). Vai para o depósito de trato (tulha entre o galinheiro e a casa, bichos.DEPOSITO); o estoque aparece embaixo das pilas. F no depósito tira para a mochila as porções que faltam nos cochos hoje (item "Porção de trato"). Dentro de cada construção tem uma caixa de trato (F dá as porções que faltam ali, do mesmo estoque) e um cochinho separado para cada bicho que cabe, em fileiras (não tem cocho lá fora). O celeiro é de corredor deitado (cresce para o lado na ampliação): baias em cima e embaixo, uma para cada vaca ou ovelha, com o cochinho virado para o corredor. F num cochinho põe 1 porção nele; o montinho de trato aparece no cochinho cheio. Sem porção, milho na mão vale 2 porções.
- De noite cada bicho come 1 porção. Quem comeu amanhece com o produto: ovo (galinha, todo dia), leite (vaca, todo dia), cogumelo (porco fuça, a cada 2 dias), lã (ovelha, a cada 3 dias). Produto pronto aparece em cima do bicho; F pega. O que sobra no cocho estraga de noite.
- F num bicho sem produto pronto: carinho (1 por dia, coração sobe). Amizade de 0 a 1000 (5 corações): carinho +15, comer +8, ficar sem trato −30, dia sem carinho −5. Com 700 ou mais, às vezes dá produto em dobro.
- Ovo, leite e cogumelo se comem (F) para energia; tudo se vende na caixa de remessa.
- Foice e vara de pesca (desde 2026-12-14, modelos do Gabriel): compram-se uma vez na caixa de remessa, aba Materiais (foice 400, vara 200 pilas; Itens.FERRAMENTAS_LOJA). Foice: F na lavoura colhe de uma vez os pés prontos do quadrado e dos 8 em volta (main.ceifar, gasta 2 de energia). Vara: F na beira do arroio ou do açude lança a linha; sai lambari (45%), jundiá (22%), traíra (8%) ou nada; das 16h às 19h morde 30% mais (Itens.PEIXES, main.sortear_peixe, 2 de energia). Os peixes se vendem ou se comem. O balde também é modelo do Gabriel agora (mesmo item). Teste: ferramentas/teste_pesca.gd.
- Tesoura de tosquia (desde 2026-12-14): vem com a primeira ovelha comprada (save antigo com ovelha ganha ao carregar; main.dar_tesoura). A lã só sai com ela escolhida na barra: F na ovelha de lã pronta, gesto trabalhando com a tesoura na mão. Teste: ferramentas/teste_tesoura.gd.
- Por dentro as salas não seguem o tamanho de fora. Ampliada, a sala cresce ("n2" em interiores.SALAS) e ganha os cochinhos a mais (galinheiro 10, chiqueiro 10, celeiro 20, estábulo 3 baias).
- Pasto do campo do sul (desde 2026-12-14, pedido do Gabriel): o potreiro não tem mais cerca. De dia, fora do inverno, vacas e ovelhas ficam soltas pelo campo do sul todo (mapa.sul.potreiro, 1,5–54,5 × 50–73,5): andam uns passos para um lado, às vezes vão para perto de outro bicho da tropa e param um bom tempo pastando (main._passeio_no_pasto). Só vão por caminho livre (main.caminho_de_bicho): desviam do açude, das cercas, das moitas e das lavouras. Captura: ferramentas/captura_pasto.gd.
- Das 20h às 6h os bichos ficam dentro da construção, cada um parado no seu lugar fixo, na frente do seu cochinho (interiores.lugar_de; o cavalo na sua baia) (entrando lá, o Juca vê os bichos dormindo: scripts/interiores.gd).
- Vaca e ovelha são os modelos do Tripo, com esqueleto e animações (parado, pastar, andar) feitos no Blender (../blender/LEIAME.md). Cada vaca comprada vem numa pelagem (preta, caramelo, marrom, avermelhada) e cada ovelha também (branca, marrom, preta); a pelagem fica salva. Galinha (amarela, carijó, ruiva, branca, preta, pintada) e porco também são do Tripo, animados. Quem tem a animação "olhar" (ovelha, galinha, porco) às vezes olha em volta quando está parado.
- Teste: ferramentas/teste_bichos.gd (sem tela), captura_bichos.gd, captura_trato.gd e captura_lugares.gd (xvfb).

## Lugares fora do sítio
- F na porteira leste (ou oeste) abre a estrada: escolha o lugar num cartão com foto. A viagem gasta de 25 a 80 minutos do relógio. Em cada lugar, F na "Parada da estrada" (de qualquer lado do abrigo) ou no fim da estrada abre a mesma janela; um anel e uma seta amarela mostram os dois pontos. Quem não volta até as 2h acorda em casa às 9h, como no desmaio.
- Cada lugar é montado na mesma cena, longe do sítio (x a partir de 380), só na primeira visita. main.gd passa colisão, altura do chão, câmera, zonas e F para lugares.gd quando o Juca está lá. Dados: dados/lugar_<id>.json e assets/texturas/lugares/mascara_<id>.png, gerados por ../sitio/lugares.py (que também confere se dá para chegar andando em tudo).
- Vila do Pampa: farmácia (8h às 20h: chá, fortificante, remédio de bicho), bolicho do Ataliba (7h às 21h: compra colheita e produtos na hora, 10% acima da caixa de remessa), padaria (6h às 19h; no forno, 2 feixes de trigo viram 1 pão), ferraria (8h às 18h: machado e picareta de aço), pecuária (8h às 18h: bichos, trato, remédio), hospital (24h: consulta 40 pilas enche a energia uma vez por dia; vacina 120 pilas faz o trabalho cansar 20% menos por 14 dias; leito), delegacia (24h: um caso de objeto perdido por dia, escondido num dos lugares), escola (pergunta do dia, 20 pilas), igreja, coreto (banda no domingo, 14h às 20h), chafariz e mural com 3 encomendas por dia (pagam 60% acima da caixa).
- CTG: churrasco (80 de energia, 1 vez por dia, 30 pilas; de graça na noite de baile), tiro de laço (15 pilas, 3 rodadas por dia, prêmios de 15, 45 e 120) e baile no sábado, das 19h às 2h.
- Festas do ano (scripts/festas.gd, teste_festas.gd): 3 por estação, de 14h às 20h (Natal e fandango à noite), com jogo para participar. Verão: corrida de saco (dia 7, Vila), natação (14, Lagoa), guerra de tomate (21, Vila). Outono: corrida de cavalos (7, CTG), festa do pinhão (14, Mata), rodeio de laço (21, CTG). Inverno: concurso do churrasco (7, CTG), fandango da gaita (14, Vila), torneio de pesca (21, Lagoa). Primavera: chula da Semana Farroupilha (20, CTG), ceia de Natal com amigo secreto (25, Vila), virada do ano com fogos (28, Lagoa). Em dia de festa o resumo da manhã avisa (e 2 dias antes), e a "Largada das festas" do lugar mostra uma seta amarela. Seis tipos de jogo: corrida, alvo, pegar, barra, ritmo, presentes. Nota de 0 a 100 vira medalha (bronze 30, prata 55, ouro 80); prêmio de 20 a 160 pilas, 2 tentativas por festa (paga só a diferença) e +25 de energia. A melhor fita de cada festa fica salva (Largada fora de festa mostra a próxima e as fitas).
- Mata da Cascata: pinhão, marcela e erva-mate rebrotam todo dia; a Dona Iara paga 40% a mais por eles e renova a erva da cuia (25 pilas); banho de cascata (20 de energia); pesca no poço.
- Lagoa dos Barros: conchas, farol, peixaria (30% a mais pelos peixes) e a ponta do trapiche, onde saem tainha e dourado.
- Ruínas das Missões: cinco relíquias escondidas; o museu paga 60 pilas por cada uma e 400 pelas cinco.
- Mina do Pampa (scripts/mina.gd, teste_mina.gd): a boca (barranco, túnel escorado, caminho de terra) fica ao lado das Ruínas das Missões, no canto sudeste. Pedras são malhas sem musgo geradas no código (Mina.malha_rocha); cada andar tem a sua cor. Cada andar é uma
  sala sorteada de novo a cada dia (pedra, veio de argila, veio de cobre; mais cobre quanto mais fundo). Quebra com a picareta
  (2 a 3 golpes, 3 energia por descida), escada de mão para descer e subir, sempre com caminho livre até a escada e a saída.
  20 andares em 4 faixas: Pedreira (1-5: pedra, argila, cobre), Veio de ferro (6-10: ferro, carvão, quartzo), Prata (11-15:
  prata, ametista, ouro) e Fundo da terra (16-20: opala, fósseis e ouro). Elevador nos andares 5, 10, 15 e 20 (e na entrada, depois
  de chegar lá): pergunta para onde ir entre os já visitados. Descer do 5 para o 6 exige picareta de aço (nível 2, Germano) e do
  15 para o 16 a reforçada (nível 3: Germano faz por 600 pilas, 10 ferro, 10 carvão e 4 prata, só depois da de aço); sem luta. Todo minério vende na caixa (argila 25, carvão 35, ferro 60, quartzo 80, cobre 90,
  prata 160, ametista 220, fóssil 280, ouro 350, opala 500). Cada faixa tem um marco que muda de lugar conforme o andar: máquina velha e vagão tombado (ferro), lago subterrâneo (prata), cristais gigantes ou costelas de fóssil (fundo). Minérios: cristais facetados e pepitas de metal. O save guarda o andar, o mais fundo, o lugar no andar e as
  rochas quebradas hoje; save antigo abre sem mina.
- Preços, horários e textos: constantes no começo de atividades.gd. Tudo fica no jogo salvo ("lugar" e "atividades").
- Mapa (tecla M) e cartões da estrada usam fotos tiradas do próprio jogo. Se mudar um lugar, refaça com `xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_lugares_novos.gd -- projeto/assets/texturas/lugares mapas`.
- Teste: ferramentas/teste_lugares.gd. Capturas: captura_lugares_novos.gd.

## Cachorros
- scripts/caes.gd. O Pingo (velhinho) segue o Juca perto de casa. Na manhã do dia 3 chega um filhote de pastor alemão (sem nome: o jogador escolhe no primeiro F, numa caixa de texto do hud.pedir_nome), que segue o Juca mais longe e dá voltinhas perto dele.
- Parar de seguir: depois do carinho do dia, F no cão alterna entre "fica" (volta para perto da casinha e dá voltinhas lá) e "vem" (segue de novo). No menu Jogo, os botões Seguir o Juca e Ficar em casa valem para todos. Fica no save (campo fica). O nome do filhote é pedido só no primeiro F: com "Depois", ele fica "Filhote" e o F passa a ser carinho e fica/vem.
- Carinho com F uma vez por dia: +8 de amizade (5 corações = 1000, uns 125 dias, mais de um ano de 112 dias). O filhote vai ficando maior aos poucos e, na manhã em que chega a 5 corações, vira o pastor adulto. Tudo fica salvo (Salvar, chave "caes").
- Teste: ferramentas/teste_caes.gd; capturas: captura_caes.gd.

Créditos dos modelos: Quaternius Stylized Nature MegaKit e Kenney Nature/Food kits (CC0).

## Camada de vida nos personagens (2026-12-24)
- scripts/vida.gd (SkeletonModifier3D, roda depois das animações, em espaço do esqueleto): respiração no peito e nas costas e cabeça que acompanha quem está perto. Entra no esqueleto do Juca (main._criar_personagens) e de todas as pessoas da Vila e do CTG (lugares.pessoa), que usam o mesmo esqueleto. As pessoas viram a cabeça para o Juca a até 5 m (limite de 57°, não torce o pescoço se ele está atrás); o Juca só respira.
- Teste: projeto/ferramentas/teste_vida.gd. Captura: ferramentas/captura_vida.gd (saída em capturas/vida/).

## Cavalo para montar (2026-12-24)
- scripts/cavalgada.gd: com o estábulo consertado, o cavalo se compra na caixa de remessa (aba Bichos) ou na pecuária da Vila por 2500 pilas. F perto do cavalo monta, F montado desce. Montado, o Juca anda 1,5x mais rápido no passo e 1,4x na corrida (JucaMov.montaria; passos largos "trote_m" e "galope_m" feitos das pernas do galope, velocidade da animação presa à do chão; quadril na sela seguindo o sobe e desce) pelos mesmos caminhos livres (cerca, água e portas valem igual); funciona na estrada e na Vila. Na porta de uma construção o Juca desce sozinho. O cavalo deixado na rua volta ao piquete na manhã seguinte. Guarda "cavalo": {meu} no save (save antigo abre sem ele); Liberar tudo dá o cavalo. Teste: ferramentas/teste_cavalo.gd.

## Contorno, tamanho e vida dos bichos (2026-12-24)
- scripts/contorno.gd + assets/shaders/contorno.gdshader: contorno escuro (casco invertido em material_overlay, largura em pixels da tela) no Juca (1,3 px), nas pessoas (1,1) e nos bichos (1,0); Contorno.tamanho muda o tamanho do corpo. O Juca ficou 1,3x maior; as pessoas têm altura própria (lugares.ALTURA: crianças menores, patrão e peão maiores).
- scripts/vida_bicho.gd: nos bichos respira, o rabo balança (cães abanam mais, ainda mais com o Juca perto) e a cabeça acompanha o Juca a até 5 m. Entra por main._cena em todo esqueleto com osso "corpo".
- Captura: ferramentas/captura_gente.gd.
- Rodada 2 (nota 6,0 no PR 81): vida.gd agora também anima o corpo: andar e correr sobem e descem a cada passo, inclinam para a frente e balançam de lado; ferramenta e trabalho jogam o corpo para dentro do golpe; parado respira fundo, passa o peso de um pé para o outro e olha em volta; cabeça maior (Juca 1,12x, pessoas 1,1 a 1,3x). Pessoas maiores e com largura própria (lugares.CORPO: altura, largura, cabeça). Faixa de quadros: ferramentas/captura_vida.gd.
- Roupas e adereços (scripts/acessorios.gd, peças presas aos ossos): poncho/xale por morador (peão, patrão, pecuarista, pescador, gaiteiro, guia, vovó) e avental (padeira, assador, ferreiro, bolicheiro, erveira, enfermeira) em cores diferentes; o Juca ganha facão nas costas, cuia de chimarrão no quadril e esporas nas botas. Captura: ferramentas/captura_roupas.gd. Atenção: captura_gente e vários testes chamam Salvar.apagar (apagam o save do jogo no PC); faça cópia antes.
- Rostos (Acessorios.rosto): bigode, barba, óculos, coque e maria-chiquinha por morador (TRACOS), presos ao osso da cabeça. Golpe mais marcado (Vida._golpe: puxa para trás, bate e volta; o quadril desce na batida). Facão na bainha no quadril direito e cuia maior no esquerdo.
- Rodada 5 (nota 7,6 no PR 87): scripts/rostos.gd modela a malha da cabeça por tipo (homem, mulher, criança, idoso, Juca): olhos, nariz, boca, queixo, bochechas e testa, com variação fixa por pessoa (semente do id); a textura acompanha os vértices. Poncho com forma de verdade (gola, abertura em V, dobras, barra e franjas; Acessorios.poncho_malha). Bigode, barba e avental de acessório saíram: os moradores já trazem isso na malha. Facão em bainha maior no quadril. Capturas: ferramentas/captura_roupas.gd -- ids antes|depois.
- Rodada 6 (nota 8,4 no PR 87): rostos visíveis na câmera alta: chapéus com a aba 38% mais curta e a frente erguida (Rostos, lista CHAPEU) e a cabeça um pouco erguida (Vida.inclinar_cabeca). Ponchos com trama de lã e listras. Corpos diferentes: barriga por pessoa (lugares.BARRIGA, osso spine alargado e o peito compensa). Facão com anéis de prata, guarda-mão e fio no cabo. Capturas: ferramentas/captura_roupas.gd -- ids nome_alta anims.
- Rodada 7 (nota 8,8): sobrancelhas mais grossas, olhos 12% maiores e barba mais cheia (Rostos.BARBADOS) para o rosto ler no zoom normal; óculos mais grossos; manchas brancas chapadas das texturas das pessoas viraram creme de lã com trama (ferramentas/texturas_gente.gd, roda uma vez e regrava os .jpg); facão com bainha de couro marrom-avermelhado; os dois guardas ficam diferentes (lugares.VARIANTES: o Seu Aparício é mais alto, magro, de roupa mais quente e bigode grisalho; pessoa(id, nome)).
- Câmera de conversa (main._process, hud.painel_com_pessoa): em conversa e loja a câmera chega perto (zoom 1,55x, foco no ponto entre o Juca e a pessoa mais perto, `_pessoa_perto`) e volta ao normal ao fechar. É câmera ortogonal: só muda o tamanho e o ponto seguido, então não atravessa parede e os limites do mapa e das salas continuam valendo. Captura: ferramentas/captura_conversa.gd. O retrato da conversa acompanha a altura de cada pessoa (paineis.retrato). Remendos escuros dentro do pano claro das texturas saíram (ferramentas/texturas_remendos.gd).

## Som e música (2026-12-24)
- `scripts/som.gd` (autoload `Som`): músicas ambientes em laço (manhã, tarde, noite, chuva, dentro de casa) que trocam com fade de 3 s conforme hora, chuva e lugar; ambientes (vento, chuva, grilos, pássaros); efeitos das ações (enxada, machado, martelo, serra, regar, colher, pescar), passos por chão, portas, caixa de remessa, moedas, botões, bichos e sino da manhã. Efeitos repetidos têm variantes (`nome_1`, `nome_2`...) para não cansar.
- Volume de Música e de Sons no menu Jogo, salvo em `user://som.cfg` (separado do save do jogo). Barramentos: Musica, Efeitos, Ambiente.
- Os efeitos são gravados CC0 da Kenney, a música da manhã é gravada CC0 e o resto sai de `som/gerar.py`; veja `som/LEIAME.md`. Total ~3 MB.
- No navegador o som só começa depois do primeiro clique ou tecla.
- Teste: `godot --headless --path projeto --script res://ferramentas/teste_som.gd`. Para tocar algo novo: `Som.tocar("nome")`.

## Metas, caderno do pai e álbum (2026-12-24)
- scripts/metas.gd (tecla N): 3 metas por dia (colher, mate, lenha/pedra, carinho, pescar; sorteadas pelo dia, só as que o jogador já pode fazer), pagam pilas e, com as 3, "dia redondo" (+60). Meta que passou só deixa de valer: nada se perde por ficar fora.
- 11 tipos de meta (colher, mate, lenha, pedra, tábua, carinho, produto, pesca, obra, visita a um lugar, festa do CTG); não repete a de ontem. Álbum com cartões (botão no caderno). 14 cartas do pai (MARCOS) abrem com marcos do jogo (primeira colheita, ponte, galinheiro, 3 corações, Vila, estação, ano...) e pagam pilas uma vez. Álbum: tudo o que já passou por main.guardar.
- Resumo da manhã mostra o dia de ontem, as metas de hoje e a dica da próxima carta. Salvo dentro de "atividades.metas"; save antigo abre as cartas já merecidas sem pagar de novo.
- Teste: ferramentas/teste_metas.gd.

## História (2026-12-24)
- Roteiro em `HISTORIA.md` (três anos, laços, escolhas, despedidas). Motor em `scripts/historia.gd`, textos e cenas em `scripts/historia_dados.gd` (CENAS e NOS; é só editar o texto).
- Cenas em balão de conversa (retrato + respostas), contadas uma vez: ao chegar num lugar (1ª vez), ao falar com alguém (`falar`), no balcão (`loja`), no F na mãe (`mae`) e depois do resumo da manhã (`manha`). Escolhas (`fatos`) e cenas passadas (`vistas`) ficam no save em "historia"; save antigo abre vazio e as cenas que cabem passam nos dias seguintes. Outras falas leem os fatos (ex.: Ataliba reage a perdoar ou cobrar a dívida).
- Despedidas: dias 100 a 112 o Pingo anda devagar; no dia 113 ele parte (escolha do lugar, some do sítio e não volta ao carregar); uma estação depois (dia 141 em diante, com a vila lembrando do Pingo no meio) a mãe cansa (escolha de levá-la ver o pôr do sol na Lagoa); depois ela se despede, a mãe sai da horta, enterro e a vila cuida do Juca.
- Base de cena reutilizável (`scripts/cena.gd`, `main.cena`): `cena.rodar(passos, ao_fim)` com passos `preto`, `vinheta` (bordas escuras), `camera` (ponto e zoom, devagar), `por` (põe Juca, mãe, Pingo, ou a mãe sentada na lagoa; pose deitado/sentada), `musica` (tema calmo que já existe; Som.tema_cena), `hora`, `fala` (balão com retrato e letra a letra, F/Espaço/clique avança, com pausa entre as falas), `escolha` (botões grandes, 1 a 3 no teclado), `faz` e `espera`. O jogo para durante a cena (dormindo = true) e o painel do jogo some. Passos documentados no topo do arquivo; `cena.auto` (segundos) deixa os balões passarem sozinhos, para teste e captura. Todas as conversas da história usam os mesmos balões. As cenas encenadas ficam em `historia_dados.gd` (ENC): despedida do Pingo (dia 113), passeio na lagoa e despedida da mãe. Depois delas fica no sítio uma cruzinha com flores (`historia.montar_memoriais`, volta ao carregar o save). O casamento e os filhos usam a mesma base. Capturas: `ferramentas/captura_cenas.gd` (xvfb).
- Ganchos: `atividades.conversar` e `fazer("loja:")`, `lugares.viajar`, `main.usar` (F na mãe) e `main._virar_dia`. Teste: `ferramentas/teste_historia.gd`.

## Presentes e amizade (amizade.gd, dados/amizade.json)
- F numa pessoa com ficha em `amizade.json`: aparece "Dar presente" e os corações dela. Conversa (1 por dia) +4; presente conforme o gosto: adora +60, gosta +30, neutro +8, não gosta −15, odeia −40 (aniversário: ×5). Limite de 1 presente por dia e 2 por semana. Nunca perde pontos por ficar dias sem visitar.
- 200 pontos = 1 coração. Candidatas (Helena, Anita, Lúcia, Jandira, Lígia, Isadora) vão a 10 corações (jogando normal, uns 280 dias); as comuns, a 5. Cada nível libera uma marca (`liberar`), que o jogo consulta com `jogo.amizade.liberado("marca")`.
- Isadora entra com o PR das seis moças (retrato `isadora`); depois dele, tire `existe: false` dela em amizade.json. Namoro, casamento e filhos entram nos próximos PRs. Teste: `ferramentas/teste_amizade.gd`. Salvo na chave `amizade` (save antigo abre vazio).


## Metas, festas vestidas e cartas (2026-12-24)
- Calendário e jogos das 12 festas: scripts/festas.gd (PR 108). Aqui só o visual e as metas.
- scripts/festa_cena.gd (filho de metas.gd, `jogo.metas.cena`): nos dias de festa, de 2 h antes do começo até o fim do horário da festa, o lugar da festa (Vila, CTG, Mata ou Lagoa) ganha festões de bandeirola com lâmpadas (acendem à noite), barracas, fogo de chão, mastros, bancos e 6 a 9 pessoas extras (assando, dançando ou torcendo, passeando, sentadas, gaiteiro). Cada festa tem a sua cara (TEMAS: cores, fogos, mastros, brilho das luzes: o Natal e a virada brilham mais; a chula tem bandeiras do RS e do Brasil). Tudo é desmontado quando a festa passa. O cartão da estrada mostra "Festa hoje". Teste: ferramentas/teste_festa_cena.gd; capturas: captura_festas.gd (xvfb).
- Som: `metas.cena.musica()` devolve "festa_<id>" (id da festa de festas.gd) enquanto o Juca está no lugar dela dentro do horário, senão "".
- No CTG em dia de festa o churrasco sai de graça e o laço paga em dobro (cavalo, rodeio e chula).
- A 1ª meta do dia vira "participar da festa" quando tem festa (cumpre ao jogar uma vez).
- Metas pagam até 3× lá pelo dia 120 (metas.fator()); a cada 7 dias redondos tem prêmio extra. 29 cartas do pai; a última de festas pede as 12.
- Cada festa tem peça central e arranjo próprios (festa_cena.gd: TEMAS e `_central`): faixa de chegada e sacos, pódio, carroça de tomate, pista com cerca, tacho de pinhão, palanque, grelha, pista de dança, balança de peixe, tablado das bandeiras, pinheiro de Natal, mastros de fogos. Fogueiras têm brasa acesa (sem miolo preto). Mata: a festa fica ao norte da trilha e as árvores grandes saem da clareira (`CLAREIRAS` em lugares.gd). A gente da festa se mexe: dois passeantes dão a volta na praça, o guri anda entre as barracas e quem comemora alterna palma e conversa (`alterna`); quem fala com eles ouve falas de festa. Custo medido com `ferramentas/medir_festas.gd` (xvfb): +15 a 23% de chamadas de desenho e +160 a 240 objetos com festa montada; peças pequenas não fazem sombra.
- Dona Cida (a Mãe do Juca, no sítio): visual próprio, feito da malha da erveira com textura nova (ferramentas/textura_dona_cida.gd gera assets/modelos/pessoas/dona_cida.jpg), rosto tipo "mae", xale vermelho e passeio pela horta (main._visual_novo_mae, MAE_PARADAS). O modelo quadradão antigo (cenas/personagens/DonaCida.tscn e outros) não é mais usado por ninguém em jogo. Moradores têm cabeça 1,4x.
- Caderno (N) → Moradores: uma página por pessoa com retrato, corações, aniversário e gostos já descobertos ("?" no resto). Os gostos se descobrem dando presente (a reação revela) ou por dicas que outros moradores contam na conversa (`dicas` em amizade.json). O painel de presente mostra retrato, corações e a marca do que já se sabe de cada item. Captura: ferramentas/captura_amizade.gd.
