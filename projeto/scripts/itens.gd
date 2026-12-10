class_name Itens
## Catálogo de itens e culturas do Pampa Days (preços em pilas).
## Um saco de semente planta 3 × 3 quadrados: 9 pés, uma colheita por pé.

const ITENS := {
	"pa": {"nome": "Pá", "tipo": "ferramenta", "dica": "Afofa a terra de 1 quadrado da lavoura"},
	"balde": {"nome": "Balde", "tipo": "ferramenta", "dica": "Rega 1 quadrado. Encha no poço ou no arroio"},
	"machado": {"nome": "Machado", "tipo": "ferramenta", "dica": "Corta tocos e troncos e vira lenha. Tora grande só com o machado de aço"},
	"picareta": {"nome": "Picareta", "tipo": "ferramenta", "dica": "Quebra pedras. Pedregulho só com a picareta de aço"},
	"lenha": {"nome": "Lenha", "um": "1 feixe de lenha", "varios": "%d feixes de lenha", "tipo": "material", "dica": "Vem dos tocos. Na bancada vira tábua"},
	"pedra": {"nome": "Pedra", "um": "1 pedra", "varios": "%d pedras", "tipo": "material", "dica": "Vem das pedras da lavoura. Serve para consertar"},
	"tabua": {"nome": "Tábua", "um": "1 tábua", "varios": "%d tábuas", "tipo": "material", "preco": 25, "lote": 1, "dica": "Serve para consertar. Serre lenha na bancada ou compre"},
	"prego": {"nome": "Prego", "um": "1 prego", "varios": "%d pregos", "tipo": "material", "preco": 30, "lote": 10, "dica": "Serve para consertar. Pacote de 10"},
	"corda": {"nome": "Corda", "um": "1 corda", "varios": "%d cordas", "tipo": "material", "preco": 60, "lote": 1, "dica": "Serve para consertar a ponte e as construções"},
	"sem_cenoura": {"nome": "Semente de cenoura", "tipo": "semente", "cultura": "cenoura", "preco": 60,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 4 dias"},
	"sem_milho": {"nome": "Semente de milho", "tipo": "semente", "cultura": "milho", "preco": 100,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 6 dias"},
	"sem_abobora": {"nome": "Semente de abóbora", "tipo": "semente", "cultura": "abobora", "preco": 180,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 9 dias"},
	"cenoura": {"nome": "Cenoura", "um": "1 cenoura", "varios": "%d cenouras", "tipo": "colheita", "venda": 18, "energia": 12, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"milho": {"nome": "Milho", "um": "1 espiga de milho", "varios": "%d espigas de milho", "tipo": "colheita", "venda": 30, "energia": 20, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
	"abobora": {"nome": "Abóbora", "um": "1 abóbora", "varios": "%d abóboras", "tipo": "colheita", "venda": 75, "energia": 45, "dica": "Vende na caixa de remessa, ou coma (F) para recuperar energia"},
}

## dias: dias regados até ficar pronta. item: o que a colheita rende.
const CULTURAS := {
	"cenoura": {"nome": "Cenoura", "dias": 4, "item": "cenoura"},
	"milho": {"nome": "Milho", "dias": 6, "item": "milho"},
	"abobora": {"nome": "Abóbora", "dias": 9, "item": "abobora"},
}

## Energia do Juca (cheia = 100). Quanto cada ação gasta.
## Colher, encher o balde, vender e andar não gastam.
const ENERGIA := {"arar": 2, "regar": 1, "plantar": 1, "golpe": 2, "serrar": 1, "conserto": 15}

const SEMENTES_LOJA := ["sem_cenoura", "sem_milho", "sem_abobora"]
const MATERIAIS_LOJA := ["tabua", "prego", "corda"]

## Ferramentas que sobem de nível no ferreiro (na cidade, ainda por fazer).
## Nível 2 quebra as toras grandes e os pedregulhos. Até lá eles ficam na fazenda,
## poucos e fora das trilhas, para não trancar o jogador.
const NIVEIS := {"machado": ["Machado", "Machado de aço"], "picareta": ["Picareta", "Picareta de aço"]}
const MELHORIA := {
	"machado": {"pilas": 250, "itens": {"pedra": 10, "lenha": 5}},
	"picareta": {"pilas": 250, "itens": {"lenha": 10, "pedra": 5}},
}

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
	"Saída sul": ["Saída sul", "Porteira fechada com corrente. A estrada do sul ainda não tem para onde levar.", "Em breve"],
	"Galinheiro": ["Galinheiro", "Galinheiro caiado, consertado: telhado sem goteira, portinhola e tela no lugar.", "Ter galinhas (em breve)"],
	"Chiqueiro": ["Chiqueiro", "Abrigo de pedra com muro fechado e telhado de zinco novo.", "Criar porcos (em breve)"],
	"Celeiro": ["Celeiro", "Celeiro vermelho consertado, portão no trilho e telhado inteiro.", "Criar vacas e ovelhas (em breve)"],
	"Mangueira": ["Mangueira", "O curral do celeiro, pronto para receber os bichos.", "Soltar vacas e ovelhas (em breve)"],
	"Estábulo": ["Estábulo", "Estábulo de uma baia com porta nova e telhado inteiro.", "Abrigar o cavalo"],
	"Piquete": ["Piquete", "O piquete do cavalo, junto do estábulo.", "Soltar o cavalo"],
}
const ESTACOES := ["Verão", "Outono", "Inverno", "Primavera"]
const DIAS_ESTACAO := 28
const BALDE_MAX := 12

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
