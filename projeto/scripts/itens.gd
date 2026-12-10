class_name Itens
## Catálogo de itens e culturas do Pampa Days (preços em pilas).
## Um saco de semente planta 3 × 3 quadrados: 9 pés, uma colheita por pé.

const ITENS := {
	"pa": {"nome": "Pá", "tipo": "ferramenta", "dica": "Afofa a terra de 1 quadrado da lavoura"},
	"balde": {"nome": "Balde", "tipo": "ferramenta", "dica": "Rega 1 quadrado. Encha no poço ou no arroio"},
	"sem_cenoura": {"nome": "Semente de cenoura", "tipo": "semente", "cultura": "cenoura", "preco": 60,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 4 dias"},
	"sem_milho": {"nome": "Semente de milho", "tipo": "semente", "cultura": "milho", "preco": 100,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 6 dias"},
	"sem_abobora": {"nome": "Semente de abóbora", "tipo": "semente", "cultura": "abobora", "preco": 180,
		"dica": "Planta 3 × 3 em terra afofada. Colhe em 9 dias"},
	"cenoura": {"nome": "Cenoura", "um": "1 cenoura", "varios": "%d cenouras", "tipo": "colheita", "venda": 18, "dica": "Vende na caixa de remessa"},
	"milho": {"nome": "Milho", "um": "1 espiga de milho", "varios": "%d espigas de milho", "tipo": "colheita", "venda": 30, "dica": "Vende na caixa de remessa"},
	"abobora": {"nome": "Abóbora", "um": "1 abóbora", "varios": "%d abóboras", "tipo": "colheita", "venda": 75, "dica": "Vende na caixa de remessa"},
}

## dias: dias regados até ficar pronta. item: o que a colheita rende.
const CULTURAS := {
	"cenoura": {"nome": "Cenoura", "dias": 4, "item": "cenoura"},
	"milho": {"nome": "Milho", "dias": 6, "item": "milho"},
	"abobora": {"nome": "Abóbora", "dias": 9, "item": "abobora"},
}

const SEMENTES_LOJA := ["sem_cenoura", "sem_milho", "sem_abobora"]
const ESTACOES := ["Verão", "Outono", "Inverno", "Primavera"]
const DIAS_ESTACAO := 28
const BALDE_MAX := 12

static func nome(id: String) -> String:
	return ITENS[id].nome if ITENS.has(id) else id

static func plural(id: String, n: int) -> String:
	var it: Dictionary = ITENS.get(id, {})
	if it.has("um"):
		return it.um if n == 1 else it.varios % n
	var nm: String = nome(id).to_lower()
	if it.get("tipo", "") == "semente":
		return ("1 saco de " + nm) if n == 1 else ("%d sacos de %s" % [n, nm])
	return "%d × %s" % [n, nm]
