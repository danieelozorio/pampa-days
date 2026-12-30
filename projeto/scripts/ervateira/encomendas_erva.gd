class_name EncomendasErva
extends RefCounted
## Encomendas de erva e contratos semanais. Aparecem ofertas (somem em 3 dias se ninguém pegar); aceitar é opcional.
## Aceita, a encomenda tem prazo; entregue com a erva do estoque ou da mochila, paga na hora mais que a caixa de
## remessa. Contrato: a mesma entrega toda semana, com bônus no fim.

const MAX_OFERTAS := 3
const MAX_ACEITAS := 3
## [quem, recado, variedades, pacote?, mínimo, máximo, estrelas mínimas, dias, pagamento × venda, reputação, reputação mínima, nível mínimo]
const COMPRADORES := [
	["Dona Iara", "É para as benzeduras da semana, guri. A tradicional me serve.", ["tradicional"], false, 3, 5, 1, 6, 1.35, 6, 1, 1],
	["Seu Ataliba", "O pessoal do bolicho pede erva que não entope a bomba.", ["grossa", "tradicional"], true, 5, 9, 1, 6, 1.3, 7, 1, 2],
	["Enfermeira Cléo", "Plantão comprido no posto. Manda uma erva honesta.", ["tradicional", "fina"], false, 4, 6, 1, 6, 1.35, 6, 1, 1],
	["Vô Zeca", "Quero a grossa, daquela que dura a tarde toda.", ["grossa"], false, 3, 5, 2, 7, 1.4, 8, 1, 2],
	["Patrão Valdomiro", "Tem festa no CTG e a gauderiada toma mate que é uma barbaridade.", ["tradicional", "fina", "grossa"], true, 10, 15, 2, 8, 1.35, 16, 2, 2],
	["Família da Dona Neusa", "Com marcela, para os guris dormirem bem.", ["marcela"], true, 4, 7, 2, 7, 1.4, 12, 2, 2],
	["Dra. Helena", "Recomendo a com marcela para os meus pacientes. A tua é boa?", ["marcela"], false, 3, 6, 3, 7, 1.5, 12, 2, 2],
	["Professora Marlene", "Vai ser a aula de história do mate. Trinta alunos e uma cuia grande!", ["nativa", "tradicional"], true, 3, 5, 2, 7, 1.45, 10, 2, 2],
	["Comerciante da fronteira", "Levo para Rivera e Livramento. Só me interessa coisa fina.", ["premium"], true, 6, 10, 3, 9, 1.5, 26, 3, 3],
	["Hotel de Pelotas", "Nossos hóspedes perguntam pela erva da mata nativa.", ["nativa", "premium"], true, 6, 9, 3, 9, 1.5, 24, 3, 2],
	["Exportadora do Porto", "Um lote para mostrar o Pampa lá fora. Tem que ser especial.", ["premium", "nativa"], true, 10, 16, 4, 11, 1.65, 40, 4, 3],
]
## [quem, recado, variedade, quantidade por semana, semanas, estrelas, pagamento, reputação por entrega, bônus, reputação mínima, nível mínimo]
const CONTRATOS := [
	["Venda da Vila", "Uma prateleira só com a tua marca, o mês inteiro.", "tradicional", 10, 4, 1, 1.3, 8, 400, 3, 2],
	["Cooperativa da Campanha", "Distribuímos por sete cidades. Toda semana, sem falhar.", "fina", 20, 4, 2, 1.35, 14, 900, 3, 3],
	["Casa do Gaúcho, Porto Alegre", "A erva grossa do Juca na capital!", "grossa", 24, 4, 3, 1.45, 18, 1400, 4, 3],
]

var jogo: Node
var dona: Node
var ofertas: Array = []
var aceitas: Array = []
var entregues := 0
var prox := 1
var _novas := false      # chegou oferta desde a última vez que o painel abriu

func _paga(id: String, n: int, fator: float) -> int:
	var bonus := 1.1 if dona.reputacao_nivel() >= 5 else 1.0
	return int(round(float(Itens.ITENS[id].venda) * n * fator * bonus / 5.0)) * 5

## Uma oferta nova que o jogador consegue cumprir (reputação e nível).
func sortear() -> bool:
	if dona.nivel() < 1 or ofertas.size() >= MAX_OFERTAS:
		return false
	var r: RandomNumberGenerator = jogo.sorteio
	var rn: int = dona.reputacao_nivel()
	var ocupados: Array = (ofertas + aceitas).map(func(o): return o.quem)
	if rn >= 3 and dona.nivel() >= 2 and r.randf() < .3:
		var cs: Array = CONTRATOS.filter(func(c): return rn >= int(c[9]) and dona.nivel() >= int(c[10]) and not c[0] in ocupados)
		if not cs.is_empty():
			var c: Array = cs[r.randi() % cs.size()]
			var idc := ItensErva.com_q("pac_" + c[2], c[5])
			ofertas.append({"id": prox, "quem": c[0], "recado": c[1], "item": "pac_" + c[2], "n": c[3], "q": c[5], "dias": 7, "paga": _paga(idc, c[3], c[6]),
				"rep": c[7], "some": jogo.dia + 4, "semanas": c[4], "bonus": c[8], "prazo": 0})
			prox += 1
			_novas = true
			return true
	var bons: Array = COMPRADORES.filter(func(c): return rn >= int(c[10]) and dona.nivel() >= int(c[11]) and not c[0] in ocupados)
	if bons.is_empty():
		return false
	var b: Array = bons[r.randi() % bons.size()]
	var vs: Array = b[2].filter(func(v): return _da_para_fazer(v))
	if vs.is_empty():
		return false
	var v: String = vs[r.randi() % vs.size()]
	var pac: bool = b[3] and dona.nivel() >= 2
	var item: String = ("pac_" if pac else "erva_") + v
	var n := r.randi_range(b[4], b[5])
	ofertas.append({"id": prox, "quem": b[0], "recado": b[1], "item": item, "n": n, "q": b[6], "dias": b[7], "paga": _paga(ItensErva.com_q(item, b[6]), n, b[8]),
		"rep": b[9], "some": jogo.dia + 3, "semanas": 1, "bonus": 0, "prazo": 0})
	prox += 1
	_novas = true
	return true

func _da_para_fazer(v: String) -> bool:
	for r in ItensErva.RECEITAS:
		if ItensErva.RECEITAS[r].sai[0] == "granel:" + v:
			return dona.producao.trancada(r) == ""
	return false

func nova_manha() -> Array:
	var linhas: Array = []
	ofertas = ofertas.filter(func(o): return int(o.some) >= jogo.dia)
	for o in aceitas.duplicate():
		if jogo.dia > int(o.prazo):
			aceitas.erase(o)
			dona.ganhar_rep(-4.0)
			linhas.append("O prazo da encomenda de %s passou. A fama de erveiro sentiu um pouco." % o.quem)
		elif jogo.dia == int(o.prazo):
			linhas.append("Hoje é o último dia da encomenda de %s: %s." % [o.quem, Itens.plural(o.item, int(o.n))])
	if dona.nivel() >= 1 and jogo.sorteio.randf() < (.55 if ofertas.is_empty() else .3) and sortear():
		linhas.append("Chegou encomenda de erva: %s. Veja o quadro na ervateira." % ofertas[-1].quem)
	return linhas

func tem_nova() -> bool:
	return _novas and not ofertas.is_empty()

func viu() -> void:
	_novas = false

func aceitar(id: int) -> String:
	if aceitas.size() >= MAX_ACEITAS:
		return "Já tem %d encomendas em aberto. Entregue uma antes." % MAX_ACEITAS
	for o in ofertas:
		if int(o.id) == id:
			ofertas.erase(o)
			o.prazo = jogo.dia + int(o.dias)
			aceitas.append(o)
			return ""
	return "Essa oferta já saiu do quadro."

func recusar(id: int) -> void:
	ofertas = ofertas.filter(func(o): return int(o.id) != id)

## Ids que servem para a encomenda, dos mais simples aos melhores (não gasta à toa a erva boa). Pacote vale por granel.
func _servem(o: Dictionary) -> Array:
	var r: Array = []
	for q in range(int(o.q), 6):
		r.append(ItensErva.com_q(o.item, q))
	if String(o.item).begins_with("erva_"):
		for q in range(int(o.q), 6):
			r.append(ItensErva.com_q(String(o.item).replace("erva_", "pac_"), q))
	return r

func tenho(o: Dictionary) -> int:
	var n := 0
	for id in _servem(o):
		n += dona.producao.tem(id) + jogo.contar(id)
	return n

func entregar(id: int) -> String:
	for o in aceitas:
		if int(o.id) != id:
			continue
		if tenho(o) < int(o.n):
			return "Faltam %d de %s com pelo menos %d estrela%s." % [int(o.n) - tenho(o), Itens.nome(o.item).to_lower(), int(o.q), "" if int(o.q) == 1 else "s"]
		var falta := int(o.n)
		for it in _servem(o):
			var a: int = mini(falta, dona.producao.tem(it))
			dona.producao.gastar(it, a)
			falta -= a
			var b: int = mini(falta, jogo.contar(it))
			if b > 0:
				jogo.gastar(it, b)
			falta -= b
			if a + b > 0:
				dona.vendeu(it, a + b)
			if falta <= 0:
				break
		jogo.pilas += int(o.paga)
		entregues += 1
		dona.ganhar_rep(float(o.rep))
		Som.tocar("moeda")
		o.semanas = int(o.semanas) - 1
		var t := "Entregue! %s pagou %d pilas." % [o.quem, int(o.paga)]
		if int(o.semanas) > 0:
			o.prazo = jogo.dia + 7
			t += " Faltam %d entrega%s do contrato, uma por semana." % [int(o.semanas), "" if int(o.semanas) == 1 else "s"]
		else:
			aceitas.erase(o)
			if int(o.bonus) > 0:
				jogo.pilas += int(o.bonus)
				t += " Contrato cumprido: mais %d de bônus!" % int(o.bonus)
		dona.missoes.conferir()
		return t
	return "Essa encomenda não está mais aberta."

func coletar() -> Dictionary:
	return {"ofertas": ofertas, "aceitas": aceitas, "entregues": entregues, "prox": prox}

func _limpa(l) -> Array:
	var r: Array = []
	if not l is Array:
		return r
	for o in l:
		if not (o is Dictionary and o.get("quem") is String and Itens.ITENS.has(o.get("item", ""))):
			continue
		var ok := true
		for k in ["id", "n", "q", "dias", "paga", "rep", "some", "semanas", "bonus", "prazo"]:
			if not (o.get(k) is int or o.get(k) is float):
				ok = false
				break
			o[k] = int(o[k])
		if ok:
			o["recado"] = str(o.get("recado", ""))
			r.append(o)
	return r

func restaurar(d: Dictionary) -> void:
	ofertas = _limpa(d.get("ofertas"))
	aceitas = _limpa(d.get("aceitas"))
	entregues = int(d.entregues) if (d.get("entregues") is int or d.get("entregues") is float) else 0
	prox = int(d.prox) if (d.get("prox") is int or d.get("prox") is float) else 1
	for o in ofertas + aceitas:
		prox = maxi(prox, int(o.id) + 1)
