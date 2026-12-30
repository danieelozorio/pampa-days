class_name ItensErva
## Tudo o que a expansão "Do Erval ao Chimarrão" acrescenta ao catálogo (itens.gd chama somar()): o ramo fresco,
## a tesoura de poda, a embalagem, as ervas a granel e os pacotes. Também guarda as tabelas de receitas, níveis de
## qualidade e preços; a conta de verdade fica em producao_erva.gd.
##
## Qualidade: cada erva pronta tem 5 versões. "erva_fina" é a comum; "erva_fina_q2" a "erva_fina_q5" são as melhores,
## com o preço já multiplicado. Assim a mochila (que só guarda id e quantidade) sabe a qualidade sem mudar o save.

const Q_NOMES := ["Comum", "Boa", "Superior", "Excelente", "Especial"]
const Q_PONTOS := [0.0, 45.0, 60.0, 75.0, 88.0]     # a partir de quantos pontos (0 a 100) vale cada estrela
const Q_PRECO := [1.0, 1.12, 1.25, 1.4, 1.6]
const Q_CORES := ["#d9cdb4", "#a8cf7a", "#7fc7c2", "#f2c65a", "#f39a5c"]

const BASICOS := {
	"tesoura_poda": {"nome": "Tesoura de poda", "tipo": "ferramenta", "preco": 380,
		"dica": "Na erva-mate pronta, aperte F: poda o pé e colhe 2 ramos frescos. O pé rebrota"},
	"ramo_erva": {"nome": "Ramo de erva-mate fresca", "um": "1 ramo de erva fresca", "varios": "%d ramos de erva fresca", "tipo": "colheita", "venda": 25,
		"dica": "Da poda do erval. Vende assim mesmo, ou vira erva na ervateira"},
	"embalagem": {"nome": "Embalagem de papel", "um": "1 embalagem", "varios": "%d embalagens", "tipo": "material", "preco": 40, "lote": 10,
		"dica": "Para empacotar a erva na ervateira. Pacote de 10"},
}

## Ervas prontas. granel e pacote: preço de venda da comum. energia: quanto rende cada mate. forca: pontos de variedade no concurso.
const VARIEDADES := {
	"tradicional": {"nome": "tradicional", "granel": 62, "pacote": 75, "energia": 18, "forca": 6, "cor": "#3f7d3a", "cor2": "#7fa043", "dica": "Moagem de sempre, com folha e pauzinho."},
	"fina": {"nome": "moída fina", "granel": 72, "pacote": 85, "energia": 18, "forca": 8, "cor": "#5f9a35", "cor2": "#a4cc59", "dica": "Quase um pó, verde vivo. Mate cremoso."},
	"grossa": {"nome": "moída grossa", "granel": 76, "pacote": 90, "energia": 18, "forca": 9, "cor": "#7a6a2e", "cor2": "#a99a4a", "dica": "Folha graúda, não entope a bomba e dura mais."},
	"marcela": {"nome": "com marcela", "granel": 94, "pacote": 110, "energia": 20, "forca": 11, "cor": "#c9922a", "cor2": "#f0c84a", "dica": "Erva tradicional com a flor amarela do campo."},
	"nativa": {"nome": "especial nativa", "granel": 130, "pacote": 150, "energia": 22, "forca": 13, "cor": "#214e32", "cor2": "#599447", "dica": "Da erveira velha da mata, seca devagar."},
	"premium": {"nome": "premium da marca", "granel": 172, "pacote": 200, "energia": 25, "forca": 15, "cor": "#7d2620", "cor2": "#e2b23c", "dica": "A mistura da casa, só com erva de três estrelas para cima."},
}
const ORDEM := ["tradicional", "fina", "grossa", "marcela", "nativa", "premium"]

## O que só existe dentro da ervateira (não vai para a mochila).
const MEIO := {
	"sapecada": {"nome": "Erva sapecada", "cor": "#6f8f3a"},
	"seca": {"nome": "Erva seca", "cor": "#a0a455"},
	"cancheada": {"nome": "Erva cancheada", "cor": "#8f9a4a"},
	"sapecada_nat": {"nome": "Nativa sapecada", "cor": "#4f7a35"},
	"seca_nat": {"nome": "Nativa seca", "cor": "#7f8a40"},
	"cancheada_nat": {"nome": "Nativa cancheada", "cor": "#6b7f3a"},
}

const ETAPAS := ["sapeco", "secagem", "cancheamento", "moagem", "mistura", "embalagem"]
const NOME_ETAPA := {"sapeco": "Sapeco", "secagem": "Secagem", "cancheamento": "Cancheamento", "moagem": "Moagem", "mistura": "Mistura", "embalagem": "Embalagem"}
const MAQUINA := {
	"sapeco": ["Forno do sapeco com tacho", "Forno com tambor giratório", "Forno com tambor giratório de ferro"],
	"secagem": ["Barbaquá de tijolo", "Carijo grande com exaustor", "Secador de esteira"],
	"cancheamento": ["Pilão de mão", "Soque de cinco hastes", "Soque de cinco hastes, movido a polia"],
	"moagem": ["Pilão de mão", "Moinho de pedra", "Moinho de pedra com esteira"],
	"mistura": ["", "Bancada de mistura", "Bancada de mistura"],
	"embalagem": ["", "Mesa de embalar com balança", "Linha de embalagem com esteira"]}
const EXPLICA := {
	"sapeco": "O fogo ligeiro tira a água da folha e guarda o verde.",
	"secagem": "Calor manso e demorado, sem fumaça na folha.",
	"cancheamento": "A erva seca vira folha quebrada, graúda.",
	"moagem": "Do ponto da moagem sai o jeito de cada mate.",
	"mistura": "Ervas de cheiro e a receita da casa.",
	"embalagem": "Papel, balança e o rótulo da tua marca."}

## entra: item -> quantidade por porção; sai: [item, quantidade por porção]; min: horas×60 do lote (não depende do tamanho);
## nivel: da ervateira; rep: nível de reputação (1 a 5); lenha: gasta lenha; estrelas: qualidade mínima do que entra.
## "granel:x" e "pacote:x" valem para qualquer qualidade (o lote usa uma qualidade de cada vez).
const RECEITAS := {
	"sapeco": {"etapa": "sapeco", "nome": "Sapecar os ramos do erval", "entra": {"ramo_erva": 3}, "sai": ["sapecada", 2], "min": 60, "nivel": 1, "lenha": true},
	"sapeco_nat": {"etapa": "sapeco", "nome": "Sapecar a erva nativa", "entra": {"erva": 3}, "sai": ["sapecada_nat", 1], "min": 60, "nivel": 2, "lenha": true},
	"secagem": {"etapa": "secagem", "nome": "Secar a erva sapecada", "entra": {"sapecada": 1}, "sai": ["seca", 1], "min": 360, "nivel": 1, "lenha": true},
	"secagem_nat": {"etapa": "secagem", "nome": "Secar a nativa", "entra": {"sapecada_nat": 1}, "sai": ["seca_nat", 1], "min": 360, "nivel": 2, "lenha": true},
	"cancheamento": {"etapa": "cancheamento", "nome": "Canchear a erva seca", "entra": {"seca": 1}, "sai": ["cancheada", 1], "min": 120, "nivel": 1},
	"cancheamento_nat": {"etapa": "cancheamento", "nome": "Canchear a nativa", "entra": {"seca_nat": 1}, "sai": ["cancheada_nat", 1], "min": 120, "nivel": 2},
	"moagem_tradicional": {"etapa": "moagem", "nome": "Moagem tradicional", "entra": {"cancheada": 1}, "sai": ["granel:tradicional", 1], "min": 120, "nivel": 1},
	"moagem_fina": {"etapa": "moagem", "nome": "Moagem fina", "entra": {"cancheada": 1}, "sai": ["granel:fina", 1], "min": 150, "nivel": 2},
	"moagem_grossa": {"etapa": "moagem", "nome": "Moagem grossa", "entra": {"cancheada": 1}, "sai": ["granel:grossa", 1], "min": 120, "nivel": 2},
	"moagem_nativa": {"etapa": "moagem", "nome": "Moagem da nativa", "entra": {"cancheada_nat": 1}, "sai": ["granel:nativa", 1], "min": 120, "nivel": 2},
	"mistura_marcela": {"etapa": "mistura", "nome": "Erva com marcela", "entra": {"granel:tradicional": 2, "marcela": 1}, "sai": ["granel:marcela", 2], "min": 60, "nivel": 2, "rep": 2},
	"mistura_premium": {"etapa": "mistura", "nome": "Premium da marca", "entra": {"granel:fina": 2, "granel:nativa": 1}, "sai": ["granel:premium", 2], "min": 60, "nivel": 3, "rep": 3, "estrelas": 3},
	"pacote_tradicional": {"etapa": "embalagem", "nome": "Empacotar a tradicional", "entra": {"granel:tradicional": 1, "embalagem": 1}, "sai": ["pacote:tradicional", 1], "min": 30, "nivel": 2},
	"pacote_fina": {"etapa": "embalagem", "nome": "Empacotar a moída fina", "entra": {"granel:fina": 1, "embalagem": 1}, "sai": ["pacote:fina", 1], "min": 30, "nivel": 2},
	"pacote_grossa": {"etapa": "embalagem", "nome": "Empacotar a moída grossa", "entra": {"granel:grossa": 1, "embalagem": 1}, "sai": ["pacote:grossa", 1], "min": 30, "nivel": 2},
	"pacote_marcela": {"etapa": "embalagem", "nome": "Empacotar a com marcela", "entra": {"granel:marcela": 1, "embalagem": 1}, "sai": ["pacote:marcela", 1], "min": 30, "nivel": 2, "rep": 2},
	"pacote_nativa": {"etapa": "embalagem", "nome": "Empacotar a especial nativa", "entra": {"granel:nativa": 1, "embalagem": 1}, "sai": ["pacote:nativa", 1], "min": 30, "nivel": 2},
	"pacote_premium": {"etapa": "embalagem", "nome": "Empacotar a premium", "entra": {"granel:premium": 1, "embalagem": 1}, "sai": ["pacote:premium", 1], "min": 30, "nivel": 3, "rep": 3},
}

const PRECO_LENHA := 20

## Nível 1: levantar o barbaquá do avô (liberado pela Dona Iara, missão "O velho barbaquá").
const OBRA_1 := {"nome": "Levantar o barbaquá do avô", "pilas": 1500, "custo": {"tabua": 40, "pedra": 15, "prego": 40},
	"texto": "Limpar a tapera, refazer o galpão e o alpendre e acender de novo o forno e o barbaquá de tijolo do avô.",
	"ganho": "Sapeco, secagem, cancheamento e a primeira moagem, em lotes de 12.",
	"feito": "O barbaquá do avô voltou a fumegar! F na porta do galpão para entrar e começar o primeiro lote."}

## Catálogo completo: os itens de sempre mais os da erva, com as versões de qualidade.
static func somar(base: Dictionary) -> Dictionary:
	var d := base.duplicate()
	for id in BASICOS:
		d[id] = BASICOS[id]
	for v in ORDEM:
		var x: Dictionary = VARIEDADES[v]
		d["erva_" + v] = {"nome": "Erva " + x.nome, "um": "1 saquinho de erva " + x.nome, "varios": "%d saquinhos de erva " + x.nome, "tipo": "produto", "venda": x.granel,
			"mate": x.energia, "erva": v, "dica": x.dica + " A granel. Vende, ou ceve na cuia"}
		d["pac_" + v] = {"nome": "Pacote de erva " + x.nome, "um": "1 pacote de erva " + x.nome, "varios": "%d pacotes de erva " + x.nome, "tipo": "produto", "venda": x.pacote,
			"mate": x.energia, "erva": v, "pacote": true, "dica": x.dica + " Com o rótulo da tua marca"}
	var com_q: Array = ["erva_cancheada"]
	for v in ORDEM:
		com_q.append_array(["erva_" + v, "pac_" + v])
	for id in com_q:
		for q in range(2, 6):
			var it: Dictionary = d[id].duplicate()
			it.base = id
			it.q = q
			it.nome = "%s (%s)" % [d[id].nome, Q_NOMES[q - 1].to_lower()]
			it.um = "%s (%s)" % [d[id].um, Q_NOMES[q - 1].to_lower()]
			it.varios = "%s (%s)" % [d[id].varios, Q_NOMES[q - 1].to_lower()]
			it.venda = int(round(float(d[id].venda) * float(Q_PRECO[q - 1])))
			d["%s_q%d" % [id, q]] = it
	return d

## "erva_fina_q3" -> "erva_fina". O que não tem versão volta igual.
static func base(id: String) -> String:
	return id.substr(0, id.length() - 3) if id.length() > 3 and id.substr(id.length() - 3, 2) == "_q" else id

static func qualidade(id: String) -> int:
	return int(id.right(1)) if base(id) != id else 1

static func com_q(id: String, q: int) -> String:
	return id if q <= 1 else "%s_q%d" % [id, clampi(q, 2, 5)]

static func estrelas(pontos: float) -> int:
	var q := 1
	for i in Q_PONTOS.size():
		if pontos >= float(Q_PONTOS[i]):
			q = i + 1
	return q

## Erva que vai na cuia: granel, pacote ou a cancheada.
static func de_mate(id: String) -> bool:
	return base(id) == "erva_cancheada" or Itens.ITENS.get(id, {}).has("mate")

## Erva pronta feita na ervateira (granel ou pacote).
static func pronta(id: String) -> bool:
	return Itens.ITENS.get(id, {}).has("erva")

static func variedade(id: String) -> String:
	return str(Itens.ITENS.get(id, {}).get("erva", ""))

static func nome(id: String) -> String:
	return MEIO[id].nome if MEIO.has(id) else Itens.nome(id)

## Energia de um mate com esta erva: a da variedade e mais um pouco pela qualidade.
static func energia(id: String) -> int:
	var b := int(Itens.ITENS.get(id, {}).get("mate", 15))
	return mini(b + [0, 1, 2, 3, 4][qualidade(id) - 1], maxi(b, 25))
