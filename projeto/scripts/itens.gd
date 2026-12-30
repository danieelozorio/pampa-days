class_name Itens
## Catálogo de itens e culturas do Pampa Days (preços em pilas).
## Um saco de semente planta 3 × 3 quadrados: 9 pés, uma colheita por pé.

## Os itens de sempre. ITENS (abaixo) junta com os da ervateira (ervateira/itens_erva.gd): use sempre ITENS.
static var ITENS: Dictionary = ItensErva.somar(BASE)
const BASE := {
	"pa": {"nome": "Enxada", "tipo": "ferramenta", "preco": 80, "dica": "Afofa a terra de 1 quadrado da lavoura"},
	"balde": {"nome": "Regador", "tipo": "ferramenta", "preco": 60, "dica": "Rega 1 quadrado. Encha no poço ou no arroio"},
	## Foice e vara de pesca (modelos do Gabriel, 2026-12-14): compra na caixa de remessa, aba Materiais.
	"foice": {"nome": "Foice", "tipo": "ferramenta", "preco": 400, "dica": "Colhe de uma vez os pés prontos em volta (3 × 3)"},
	"vara": {"nome": "Vara de pesca", "tipo": "ferramenta", "preco": 200, "dica": "Na beira do arroio ou do açude, aperte F para pescar"},
	"machado": {"nome": "Machado", "tipo": "ferramenta", "preco": 100, "dica": "Corta tocos e troncos e vira lenha. Tora grande só com o machado de aço"},
	"picareta": {"nome": "Picareta", "tipo": "ferramenta", "preco": 120, "dica": "Quebra pedras. Pedregulho só com a picareta de aço"},
	## Cuia de chimarrão (modelo do Gabriel, 2026-12-14): não gasta, F toma um mate (ver MATE).
	## Tesoura de tosquia (modelo do Gabriel, 2026-12-14): vem com a primeira ovelha; só ela tira a lã.
	"tesoura": {"nome": "Tesoura de tosquia", "tipo": "ferramenta", "dica": "Com ela na mão, aperte F na ovelha de lã pronta para tosquiar"},
	"cuia": {"nome": "Cuia de chimarrão", "tipo": "ferramenta", "preco": 60, "dica": "Aperte F para tomar um mate: +15 de energia. Rende 4 mates por dia, depois a erva lava"},
	"lenha": {"nome": "Lenha", "um": "1 feixe de lenha", "varios": "%d feixes de lenha", "tipo": "material", "dica": "Vem dos tocos. Na bancada vira tábua"},
	"pedra": {"nome": "Pedra", "um": "1 pedra", "varios": "%d pedras", "tipo": "material", "dica": "Vem das pedras da lavoura. Serve para consertar"},
	"tabua": {"nome": "Tábua", "um": "1 tábua", "varios": "%d tábuas", "tipo": "material", "preco": 25, "lote": 1, "dica": "Serve para consertar. Serre lenha na bancada ou compre"},
	"prego": {"nome": "Prego", "um": "1 prego", "varios": "%d pregos", "tipo": "material", "preco": 30, "lote": 10, "dica": "Serve para consertar. Pacote de 10"},
	"corda": {"nome": "Corda", "um": "1 corda", "varios": "%d cordas", "tipo": "material", "preco": 60, "lote": 1, "dica": "Serve para consertar a ponte e as construções"},
	"sem_cenoura": {"nome": "Semente de cenoura", "tipo": "semente", "cultura": "cenoura", "preco": 60,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 4 dias. Dá o ano todo"},
	"sem_milho": {"nome": "Semente de milho", "tipo": "semente", "cultura": "milho", "preco": 100,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 6 dias. Primavera e verão"},
	"sem_abobora": {"nome": "Semente de abóbora", "tipo": "semente", "cultura": "abobora", "preco": 180,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 9 dias. Verão e outono"},
	"sem_tomate": {"nome": "Semente de tomate", "tipo": "semente", "cultura": "tomate", "preco": 120,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 5 dias e dá de novo a cada 3. Verão e outono. A geada forte queima"},
	"sem_morango": {"nome": "Semente de morango", "tipo": "semente", "cultura": "morango", "preco": 140,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 5 dias e dá de novo a cada 2. Primavera e outono. A geada forte queima"},
	"sem_batata_doce": {"nome": "Muda de batata-doce", "tipo": "semente", "cultura": "batata_doce", "preco": 90,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 6 dias, de uma vez. Outono e inverno"},
	"sem_uva": {"nome": "Muda de uva", "tipo": "semente", "cultura": "uva", "preco": 220,
		"dica": "Planta 3 × 3 em terra afofada, com parreira. Colhe em 8 dias e dá de novo a cada 4. Verão e outono. A geada forte queima"},
	"sem_erva_mate": {"nome": "Muda de erva-mate", "tipo": "semente", "cultura": "erva_mate", "preco": 160,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 9 dias e dá de novo a cada 5. Inverno e primavera. Aguenta a geada"},
	"sem_trigo": {"nome": "Semente de trigo", "tipo": "semente", "cultura": "trigo", "preco": 70,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 5 dias. Outono e inverno"},
	"cenoura": {"nome": "Cenoura", "um": "1 cenoura", "varios": "%d cenouras", "tipo": "colheita", "venda": 18, "energia": 12, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"milho": {"nome": "Milho", "um": "1 espiga de milho", "varios": "%d espigas de milho", "tipo": "colheita", "venda": 30, "energia": 20, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"abobora": {"nome": "Abóbora", "um": "1 abóbora", "varios": "%d abóboras", "tipo": "colheita", "venda": 75, "energia": 45, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"tomate": {"nome": "Tomate", "um": "1 tomate", "varios": "%d tomates", "tipo": "colheita", "venda": 35, "energia": 15, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"morango": {"nome": "Morango", "um": "1 morango", "varios": "%d morangos", "tipo": "colheita", "venda": 24, "energia": 10, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"uva": {"nome": "Uva", "um": "1 cacho de uva", "varios": "%d cachos de uva", "tipo": "colheita", "venda": 55, "energia": 14, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"batata_doce": {"nome": "Batata-doce", "um": "1 batata-doce", "varios": "%d batatas-doces", "tipo": "colheita", "venda": 32, "energia": 25, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"erva_cancheada": {"nome": "Erva-mate cancheada", "um": "1 maço de erva cancheada", "varios": "%d maços de erva cancheada", "tipo": "colheita", "venda": 45, "dica": "Do erval da roça. Vende na caixa, ceva na cuia ou vai moer na ervateira. Com a tesoura de poda colhe ramos"},
	"trigo": {"nome": "Trigo", "um": "1 feixe de trigo", "varios": "%d feixes de trigo", "tipo": "colheita", "venda": 26, "dica": "Vende na caixa de remessa. Não dá para comer cru"},
	"trato": {"nome": "Trato", "um": "1 porção de trato", "varios": "%d porções de trato", "tipo": "material", "preco": 40, "lote": 10,
		"dica": "Ração dos bichos. Vai para o depósito de trato, ao lado do galinheiro. Pacote de 10"},
	## Porção tirada do depósito (bichos.gd DEPOSITO): vai na mochila até o cocho.
	"porcao": {"nome": "Porção de trato", "um": "1 porção de trato", "varios": "%d porções de trato", "tipo": "racao",
		"dica": "Leve até o cocho, dentro da construção, e aperte F: 1 porção por bicho por dia"},
	## Da mina (mina.gd, andares 1 a 5). Vendem na caixa de remessa.
	"argila": {"nome": "Argila", "um": "1 torrão de argila", "varios": "%d torrões de argila", "tipo": "produto", "venda": 25, "dica": "Do fundo da mina. Vende na caixa de remessa"},
	"cobre": {"nome": "Cobre", "um": "1 pedaço de cobre", "varios": "%d pedaços de cobre", "tipo": "produto", "venda": 90, "dica": "Veio de cobre da mina. Vende na caixa de remessa"},
	## Da mina, andares 6 a 20 (mina.gd). Vendem na caixa de remessa.
	"ferro": {"nome": "Ferro", "um": "1 barra de minério de ferro", "varios": "%d minérios de ferro", "tipo": "produto", "venda": 60, "dica": "Do veio de ferro da mina. Vende na caixa; o Germano usa para reforçar ferramentas"},
	"carvao": {"nome": "Carvão", "um": "1 pedaço de carvão", "varios": "%d pedaços de carvão", "tipo": "produto", "venda": 35, "dica": "Carvão de pedra da mina. Vende na caixa; o Germano usa na brasa"},
	"quartzo": {"nome": "Quartzo", "um": "1 cristal de quartzo", "varios": "%d cristais de quartzo", "tipo": "produto", "venda": 80, "dica": "Cristal claro da mina. Vende na caixa"},
	"prata": {"nome": "Prata", "um": "1 pedaço de prata", "varios": "%d pedaços de prata", "tipo": "produto", "venda": 160, "dica": "Veio de prata do fundo da mina. Vende na caixa"},
	"ametista": {"nome": "Ametista", "um": "1 ametista", "varios": "%d ametistas", "tipo": "produto", "venda": 220, "dica": "Geodo roxo da mina. Vende bem na caixa"},
	"ouro": {"nome": "Ouro", "um": "1 pepita de ouro", "varios": "%d pepitas de ouro", "tipo": "produto", "venda": 350, "dica": "Do fundo da terra. Vende muito bem na caixa"},
	"opala": {"nome": "Opala", "um": "1 opala", "varios": "%d opalas", "tipo": "produto", "venda": 500, "dica": "Pedra rara do fundo da terra. Vende muito bem na caixa"},
	"fossil": {"nome": "Fóssil", "um": "1 fóssil", "varios": "%d fósseis", "tipo": "produto", "venda": 280, "dica": "Bicho de pedra de milhões de anos. Vende na caixa"},
	"ovo": {"nome": "Ovo", "um": "1 ovo", "varios": "%d ovos", "tipo": "produto", "venda": 30, "energia": 10, "dica": "Da galinha. Vende na caixa de remessa, ou coma (F)"},
	"leite": {"nome": "Leite", "um": "1 garrafa de leite", "varios": "%d garrafas de leite", "tipo": "produto", "venda": 70, "energia": 20, "dica": "Da vaca. Vende na caixa de remessa, ou beba (F)"},
	"la": {"nome": "Lã", "um": "1 novelo de lã", "varios": "%d novelos de lã", "tipo": "produto", "venda": 180, "dica": "Da ovelha, a cada 3 dias. Vende na caixa de remessa"},
	"lambari": {"nome": "Lambari", "um": "1 lambari", "varios": "%d lambaris", "tipo": "produto", "venda": 20, "energia": 8, "dica": "Peixe miúdo do arroio. Vende na caixa de remessa, ou coma (F)"},
	"jundia": {"nome": "Jundiá", "um": "1 jundiá", "varios": "%d jundiás", "tipo": "produto", "venda": 60, "energia": 15, "dica": "Bagre de couro do fundo. Vende na caixa de remessa, ou coma (F)"},
	"traira": {"nome": "Traíra", "um": "1 traíra", "varios": "%d traíras", "tipo": "produto", "venda": 120, "energia": 25, "dica": "Peixe brabo, difícil de fisgar. Vende na caixa de remessa, ou coma (F)"},
	## Coisas dos lugares de fora (atividades.gd): colhidas na mata, na lagoa e no campo.
	"pinhao": {"nome": "Pinhão", "um": "1 pinhão", "varios": "%d pinhões", "tipo": "produto", "venda": 14, "energia": 10, "dica": "Da araucária, na Mata da Cascata. A Dona Iara paga mais. Ou coma (F)"},
	"marcela": {"nome": "Marcela", "um": "1 ramo de marcela", "varios": "%d ramos de marcela", "tipo": "produto", "venda": 12, "dica": "Flor de chá do campo. A Dona Iara paga mais que a caixa de remessa"},
	"erva": {"nome": "Erva-mate", "um": "1 maço de erva-mate", "varios": "%d maços de erva-mate", "tipo": "produto", "venda": 16, "dica": "Erva nativa da mata. A Dona Iara paga mais que a caixa de remessa"},
	"concha": {"nome": "Concha", "um": "1 concha", "varios": "%d conchas", "tipo": "produto", "venda": 25, "dica": "Da praia da lagoa. Vende no bolicho da vila ou na caixa de remessa"},
	"tainha": {"nome": "Tainha", "um": "1 tainha", "varios": "%d tainhas", "tipo": "produto", "venda": 90, "energia": 25, "dica": "Peixe da lagoa. A peixaria paga mais. Ou coma (F)"},
	"dourado": {"nome": "Dourado", "um": "1 dourado", "varios": "%d dourados", "tipo": "produto", "venda": 220, "energia": 35, "dica": "O rei do rio, raro: só na ponta do trapiche. A peixaria paga mais"},
	## Comida e remédio das lojas da Vila.
	"pao": {"nome": "Pão caseiro", "um": "1 pão", "varios": "%d pães", "tipo": "comida", "preco": 20, "energia": 30, "dica": "Da padaria da vila. Coma (F): +30 de energia"},
	"cuca": {"nome": "Cuca de uva", "um": "1 cuca", "varios": "%d cucas", "tipo": "comida", "preco": 45, "energia": 60, "dica": "Da padaria da vila. Coma (F): +60 de energia"},
	"rapadura": {"nome": "Rapadura", "um": "1 rapadura", "varios": "%d rapaduras", "tipo": "comida", "preco": 15, "energia": 18, "dica": "Do bolicho. Coma (F): +18 de energia"},
	"cha": {"nome": "Chá de marcela", "um": "1 chá de marcela", "varios": "%d chás de marcela", "tipo": "comida", "preco": 30, "energia": 40, "dica": "Beba (F): +40 de energia"},
	"fortificante": {"nome": "Fortificante", "um": "1 fortificante", "varios": "%d fortificantes", "tipo": "comida", "preco": 90, "energia": 100, "dica": "Beba (F): +100 de energia"},
	"remedio": {"nome": "Remédio de bicho", "um": "1 remédio de bicho", "varios": "%d remédios de bicho", "tipo": "remedio", "preco": 60, "dica": "Com ele na mão, aperte F num bicho: sobe meio coração de amizade"},
	"ovo_pato": {"nome": "Ovo de pato", "um": "1 ovo de pato", "varios": "%d ovos de pato", "tipo": "produto", "venda": 60, "energia": 15, "dica": "Dos patos do açude. Vende na caixa de remessa, ou coma (F)"},
	"mel": {"nome": "Mel", "um": "1 pote de mel", "varios": "%d potes de mel", "tipo": "produto", "venda": 70, "energia": 30, "dica": "Das abelhas da colmeia. Vende na caixa de remessa, ou coma (F)"},
	"cogumelo": {"nome": "Cogumelo", "um": "1 cogumelo", "varios": "%d cogumelos", "tipo": "produto", "venda": 90, "energia": 15, "dica": "O porco fuça e acha no chiqueiro. Vende na caixa de remessa, ou coma (F)"},
}

## Bichos. casa: conserto que libera o bicho; cercado: onde ele anda (bichos.gd).
## produto a cada N dias, se comeu no cocho na véspera. Quantos cabem: CAPACIDADE.
const BICHOS := {
	"galinha": {"nome": "Galinha", "casa": "galinheiro", "cercado": "galinheiro", "preco": 300, "produto": "ovo", "a_cada": 1,
		"acao": "Pegar o ovo", "nomes": ["Pintada", "Carijó", "Ruiva", "Branquinha", "Penosa", "Cocó", "Garnizé", "Pedrês", "Faceirinha", "Xica"]},
	"porco": {"nome": "Porco", "casa": "chiqueiro", "cercado": "chiqueiro", "preco": 700, "produto": "cogumelo", "a_cada": 2,
		"acao": "Pegar o cogumelo", "nomes": ["Toicinho", "Rosinha", "Bolota", "Fuça", "Linguiça", "Torresmo", "Pançudo", "Bacon", "Lambão", "Tutu"]},
	"vaca": {"nome": "Vaca", "casa": "celeiro", "cercado": "mangueira", "preco": 1200, "produto": "leite", "a_cada": 1,
		"acao": "Tirar o leite", "nomes": ["Mimosa", "Malhada", "Estrela", "Pitanga", "Jabuticaba", "Faceira", "Baronesa", "Moura", "Pintassilga", "Graúna", "Bonina", "Serena"]},
	"ovelha": {"nome": "Ovelha", "casa": "celeiro", "cercado": "mangueira", "preco": 900, "produto": "la", "a_cada": 3,
		"acao": "Tosquiar", "nomes": ["Lanuda", "Nuvem", "Merina", "Chimarrita", "Algodão", "Floquinho", "Pelega", "Neblina", "Cardada", "Fofura", "Geada", "Macela"]},
}
## Amizade de 0 a 1000 (5 corações de 200). Quanto cada coisa muda por dia.
const AMIZADE := {"carinho": 15, "comeu": 8, "fome": -30, "max": 1000}
const BICHOS_LOJA := ["galinha", "porco", "ovelha", "vaca"]
## Quantos bichos cabem em cada construção, por nível (1 = consertada, 2 = ampliada).
## O celeiro é dividido: vacas e ovelhas somadas. Pedido do Gabriel (2026-12-13).
## O estábulo já conta 3 cavalos, mas a compra de cavalos ainda não existe.
const CAPACIDADE := {"galinheiro": [5, 10], "chiqueiro": [5, 10], "celeiro": [10, 20], "estabulo": [1, 3]}

## dias: dias regados até ficar pronta. item: o que a colheita rende.
## rebrota: se existir, o pé fica de pé sem fruta depois da colheita e dá outra em tantos dias regados;
## sem rebrota, o pé some de uma vez na colheita.
## estacoes: em que estações pega (0 verão, 1 outono, 2 inverno, 3 primavera; ver Calendario).
## Na virada da estação, o que não serve mais para a estação nova murcha.
const CULTURAS := {
	"cenoura": {"nome": "Cenoura", "dias": 4, "item": "cenoura", "estacoes": [0, 1, 2, 3]},
	"milho": {"nome": "Milho", "dias": 6, "item": "milho", "estacoes": [3, 0], "rebrota": 3},
	"abobora": {"nome": "Abóbora", "dias": 9, "item": "abobora", "estacoes": [0, 1], "rebrota": 4},
	"tomate": {"nome": "Tomate", "dias": 5, "item": "tomate", "estacoes": [0, 1], "rebrota": 3},
	"morango": {"nome": "Morango", "dias": 5, "item": "morango", "estacoes": [3, 1], "rebrota": 2},
	"batata_doce": {"nome": "Batata-doce", "dias": 6, "item": "batata_doce", "estacoes": [1, 2]},
	"uva": {"nome": "Uva", "dias": 8, "item": "uva", "estacoes": [0, 1], "rebrota": 4},
	"erva_mate": {"nome": "Erva-mate", "dias": 9, "item": "erva_cancheada", "estacoes": [2, 3], "rebrota": 5},
	"trigo": {"nome": "Trigo", "dias": 5, "item": "trigo", "estacoes": [1, 2]},
}

## Energia do Juca (cheia = 100). Quanto cada ação gasta.
## Colher, encher o balde, vender e andar não gastam.
const ENERGIA := {"arar": 2, "regar": 1, "plantar": 1, "golpe": 2, "serrar": 1, "conserto": 15, "obra": 25, "trato": 1, "tirar": 1, "pescar": 2, "ceifar": 2, "descer": 3, "podar": 1}

## Chimarrão: cada mate repõe energia; a erva rende uns mates por dia e é trocada ao acordar.
const MATE := {"energia": 15, "por_dia": 4}

## Pesca (vara perto da água): cada lançada gasta energia e pode vir peixe ou nada.
## chance: de 0 a 1, na ordem; o que sobra é "só beliscou". Lambari morde mais no fim da tarde (fala do Seu Lauro).
const PEIXES := [["lambari", .45], ["jundia", .22], ["traira", .08]]
const PESCA_TARDE := 1.3   # das 16h às 19h as chances sobem 30%

const SEMENTES_LOJA := ["sem_cenoura", "sem_milho", "sem_abobora", "sem_tomate", "sem_morango", "sem_batata_doce", "sem_uva", "sem_erva_mate", "sem_trigo"]
const MATERIAIS_LOJA := ["tabua", "prego", "corda"]
## Ferramentas que se compram uma vez (aba Materiais).
const FERRAMENTAS_LOJA := ["pa", "balde", "machado", "picareta", "cuia", "foice", "tesoura_poda", "vara"]   # enxada, regador e machado também vêm no baú da casa

## Ferramentas que sobem de nível no ferreiro (a ferraria da Vila: paineis.ferreiro).
## Nível 2 quebra as toras grandes e os pedregulhos. Até lá eles ficam na fazenda,
## poucos e fora das trilhas, para não trancar o jogador.
const NIVEIS := {"machado": ["Machado", "Machado de aço"], "picareta": ["Picareta", "Picareta de aço", "Picareta reforçada"],
	"pa": ["Enxada", "Enxada de aço", "Enxada reforçada"],
	"balde": ["Regador", "Regador de aço", "Regador reforçado"]}
const MELHORIA := {
	"machado": {"pilas": 250, "itens": {"pedra": 10, "lenha": 5}},
	"picareta": {"pilas": 250, "itens": {"lenha": 10, "pedra": 5}},
	"pa": {"pilas": 200, "itens": {"tabua": 3, "pedra": 8}},   # nível 2: afofa 3 quadrados em linha
	"balde": {"pilas": 200, "itens": {"tabua": 3, "pedra": 8}},   # nível 2: rega 3 quadrados em linha
}
## Nível 3: picareta abre os andares 16 a 20 da mina; pá afofa 3 × 3 (nível 2 afofa 3 em linha).
const MELHORIA_3 := {"picareta": {"pilas": 600, "itens": {"ferro": 10, "carvao": 10, "prata": 4}},
	"pa": {"pilas": 500, "itens": {"ferro": 8, "carvao": 6}},   # nível 3: afofa 3 × 3
	"balde": {"pilas": 500, "itens": {"ferro": 8, "carvao": 6}}}   # nível 3: rega 3 × 3

## Tocos e pedras da lavoura. nivel 2 só sai com a ferramenta de aço.
## golpes: quantos golpes com a ferramenta do mesmo nível (a de aço tira 1 golpe).
const OBSTACULOS := {
	"toco": {"nome": "Toco", "nivel": 1, "ferramenta": "machado", "golpes": 2, "item": "lenha", "n": 3},
	"tronco": {"nome": "Tronco", "nivel": 1, "ferramenta": "machado", "golpes": 2, "item": "lenha", "n": 4},
	"tora": {"nome": "Tora grande", "nivel": 2, "ferramenta": "machado", "golpes": 3, "item": "lenha", "n": 8},
	"pedra": {"nome": "Pedra", "nivel": 1, "ferramenta": "picareta", "golpes": 2, "item": "pedra", "n": 3},
	"pedregulho": {"nome": "Pedregulho", "nivel": 2, "ferramenta": "picareta", "golpes": 3, "item": "pedra", "n": 8},
}

## Bancada: 1 feixe de lenha serrado vira 1 tábua.
const TABUAS_POR_LENHA := 1

## Consertos. zonas: áreas do mapa onde o F abre o conserto. modelo: nó em Mundo/Construcoes
## trocado pelo *_ok.glb (a ponte só liga as tábuas novas).
const CONSERTOS := {
	"ponte": {"nome": "Ponte", "zonas": ["Ponte quebrada"], "modelo": "Ponte",
		"custo": {"tabua": 12, "prego": 20, "corda": 2},
		"feito": "A ponte voltou! A lavoura de lá está aberta: mais 52 sacos de semente."},
	"galinheiro": {"nome": "Galinheiro", "zonas": ["Galinheiro"], "modelo": "Galinheiro",
		"custo": {"tabua": 10, "prego": 15, "corda": 1},
		"feito": "Galinheiro consertado: telhado sem goteira, portinhola e tela no lugar. Já dá para ter galinhas."},
	"chiqueiro": {"nome": "Chiqueiro", "zonas": ["Chiqueiro"], "modelo": "Chiqueiro",
		"custo": {"pedra": 20, "tabua": 4, "prego": 10},
		"feito": "Chiqueiro consertado: muro de pedra fechado, telhado novo e porteira."},
	"estabulo": {"nome": "Estábulo", "zonas": ["Estábulo", "Piquete"], "modelo": "Estabulo",
		"custo": {"tabua": 15, "pedra": 10, "prego": 20, "corda": 2},
		"feito": "Estábulo consertado: porta nova e telhado inteiro. O piquete volta a funcionar."},
	"celeiro": {"nome": "Celeiro", "zonas": ["Celeiro", "Mangueira"], "modelo": "Celeiro",
		"custo": {"tabua": 25, "pedra": 20, "prego": 40, "corda": 2},
		"feito": "Celeiro consertado: portão de correr no trilho e telhado inteiro. A mangueira volta a funcionar."},
}
## Texto das áreas depois do conserto: [descrição, "no jogo"].
const ZONAS_CONSERTADAS := {
	"Ponte quebrada": ["Ponte", "A ponte de madeira com tábuas e corrimão novos. Leva para a lavoura de lá.", "Atravessar o arroio"],
	"Lavoura de lá": ["Lavoura de lá", "Do outro lado do arroio, tomada pelo capim, com tocos e pedras. Limpando tudo, cabem 52 sacos de semente.", "Limpar o mato e abrir canteiros"],
	"Saída sul": ["Saída sul", "Porteira fechada com corrente. Do outro lado fica o campo do vizinho.", "Em breve"],
	"Galinheiro": ["Galinheiro", "Galinheiro caiado, consertado: telhado sem goteira, portinhola e tela no lugar.", "Ter galinhas (compre na caixa de remessa)"],
	"Chiqueiro": ["Chiqueiro", "Abrigo de pedra com muro fechado e telhado de zinco novo.", "Criar porcos (compre na caixa de remessa)"],
	"Celeiro": ["Celeiro", "Celeiro vermelho consertado, portão no trilho e telhado inteiro.", "Criar vacas e ovelhas (compre na caixa de remessa)"],
	"Mangueira": ["Mangueira", "O curral do celeiro, pronto para receber os bichos.", "As vacas e as ovelhas pastam aqui. O cocho fica dentro do celeiro"],
	"Estábulo": ["Estábulo", "Estábulo de uma baia com porta nova e telhado inteiro.", "Abrigar o cavalo"],
	"Piquete": ["Piquete", "O piquete do cavalo, junto do estábulo.", "Soltar o cavalo"],
}
## Reformar e ampliar (2026-12-12, pedido do Ozório): a casa duas vezes, as outras construções
## uma vez cada, depois do conserto. Cada passo: pilas + material; a obra fica pronta na hora
## (o Juca martela, como no conserto) e o modelo vira <id>_n<nivel>.glb (sitio.py, ampliado()).
## energia: energia máxima do Juca (a casa maior descansa melhor).
## O interior das construções vem depois: obras.nivel(id) diz qual planta usar.
const AMPLIACOES := {
	"casa": [
		{"nome": "Reformar a casa e fazer o puxado", "pilas": 2500, "custo": {"tabua": 30, "pedra": 20, "prego": 40},
			"texto": "Caiar tudo de novo, trocar as telhas quebradas, abrir as janelas tapadas e erguer um puxado para a cozinha do lado oeste.",
			"ganho": "Energia máxima do Juca: 100 para 120.", "energia": 120,
			"feito": "Casa reformada! Paredes caiadas, telhado inteiro e um puxado novo para a cozinha. O Juca descansa melhor: energia máxima 120."},
		{"nome": "Fazer o sobrado", "pilas": 6000, "custo": {"tabua": 60, "pedra": 30, "prego": 80, "corda": 4},
			"texto": "Subir um segundo andar com sacada e estender o alpendre na frente toda da casa.",
			"ganho": "Energia máxima do Juca: 120 para 140.", "energia": 140,
			"feito": "O sobrado ficou pronto! Quarto novo lá em cima e alpendre na frente toda. Energia máxima 140."},
	],
	"galinheiro": [
		{"nome": "Ampliar o galinheiro", "pilas": 1200, "custo": {"tabua": 15, "prego": 20, "corda": 2},
			"texto": "Casinha mais larga e funda, com mais ninhos, e o cercado de tela mais comprido, com poleiro.",
			"ganho": "Galinhas: 5 para 10.",
			"feito": "Galinheiro ampliado: cabem 10 galinhas."},
	],
	"chiqueiro": [
		{"nome": "Ampliar o chiqueiro", "pilas": 1500, "custo": {"pedra": 40, "tabua": 8, "prego": 15},
			"texto": "O abrigo de pedra e o muro do cercado crescem para o oeste, com um segundo cocho de pedra.",
			"ganho": "Porcos: 5 para 10.",
			"feito": "Chiqueiro ampliado: cabem 10 porcos."},
	],
	"celeiro": [
		{"nome": "Ampliar o celeiro", "pilas": 3000, "custo": {"tabua": 35, "pedra": 20, "prego": 50, "corda": 3},
			"texto": "Um puxado de zinco no lado leste e a mangueira mais larga, até perto do piquete.",
			"ganho": "Vacas e ovelhas: 10 para 20.",
			"feito": "Celeiro ampliado: cabem 20 bichos, entre vacas e ovelhas."},
	],
	"estabulo": [
		{"nome": "Ampliar o estábulo", "pilas": 2000, "custo": {"tabua": 25, "pedra": 10, "prego": 30, "corda": 2},
			"texto": "Uma segunda baia com selaria e o piquete mais comprido para o leste.",
			"ganho": "Cavalos: 1 para 3 (o cavalo vem de presente do Valdomiro) e piquete maior.",
			"feito": "Estábulo ampliado: cabem 3 cavalos e o piquete ficou maior."},
	],
	## O nível 1 da ervateira (levantar o barbaquá do avô) está em ItensErva.OBRA_1: obras.proxima() o devolve antes destes.
	"ervateira": [
		{"nome": "Erguer a pequena ervateira", "pilas": 6000, "custo": {"tabua": 100, "pedra": 40, "prego": 80, "ferro": 10},
			"texto": "Galpão de tijolo com porta larga, tambor giratório no forno, soque de cinco hastes, moinho de pedra e mesa de embalar.",
			"ganho": "Lotes de 30, moagem fina e grossa, misturas, pacotes, encomendas e a tua marca na fachada.",
			"feito": "A pequena ervateira está de pé! Entre e crie a marca da família na aba Minha marca."},
		{"nome": "Fazer a ervateira regional", "pilas": 18000, "custo": {"tabua": 200, "pedra": 80, "prego": 120, "ferro": 20},
			"texto": "Dois andares de tijolo e madeira entalhada, torre de secagem, esteiras, depósito, área de expedição, escritório e jardim.",
			"ganho": "Lotes de 72, máquinas mais rápidas, passagem automática entre etapas, erva premium e contratos da região.",
			"feito": "A ervateira regional abriu as portas! As esteiras estão rodando e o letreiro se vê da estrada."},
	],
}
## Ordem em que aparecem na aba Obras da caixa de remessa.
const OBRAS_LOJA := ["casa", "galinheiro", "chiqueiro", "celeiro", "estabulo", "ervateira"]
const NOMES_OBRA := {"casa": "Casa", "galinheiro": "Galinheiro", "chiqueiro": "Chiqueiro", "celeiro": "Celeiro", "estabulo": "Estábulo", "ervateira": "Ervateira"}

## Comprar o campo do vizinho, ao sul (croqui aprovado em 2026-12-12): açude, potreiro e
## mais 12 sacos de lavoura. Só depois de consertar tudo (ponte e as 4 construções).
const CAMPO_SUL := {"nome": "Campo do vizinho", "pilas": 8000,
	"texto": "O vizinho do sul vende o campo dele: um açude, um potreiro para as vacas e as ovelhas pastarem e terra para mais 12 sacos de semente.",
	"feito": "O campo do sul é do Juca! A porteira sul está aberta: açude, potreiro e a lavoura nova."}

const BALDE_MAX := 12
## Água que o regador leva em cada nível (nível 2 e 3 regam mais quadrados por vez).
const REGADOR_AGUA := [12, 36, 72]

static func nome(id: String) -> String:
	return ITENS[id].nome if ITENS.has(id) else id

## Lista de custo legível: "12 tábuas, 20 pregos e 2 cordas".
static func lista(custo: Dictionary) -> String:
	var p: Array = []
	for id in custo:
		p.append(plural(id, int(custo[id])))
	return juntar(p)

static func juntar(p: Array) -> String:
	if p.size() <= 1:
		return "".join(p)
	return ", ".join(p.slice(0, p.size() - 1)) + " e " + p[-1]

static func plural(id: String, n: int) -> String:
	var it: Dictionary = ITENS.get(id, {})
	if it.has("um"):
		return it.um if n == 1 else it.varios % n
	var nm: String = nome(id).to_lower()
	if it.get("tipo", "") == "semente":
		return ("1 saco de " + nm) if n == 1 else ("%d sacos de %s" % [n, nm])
	return "%d × %s" % [n, nm]
