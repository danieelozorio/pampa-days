class_name ProducaoErva
extends RefCounted
## A conta da ervateira: estoque, lotes em cada máquina, qualidade e rendimento. Sem nada de tela.
##
## Tempo: cada lote guarda a hora em que fica pronto em minutos do jogo desde o dia 1 (dia × 1440 + relógio). Dormir,
## viajar, entrar nas salas, salvar e carregar só mudam o relógio: na próxima conferência o lote já venceu e entra no
## estoque, na ordem certa. Lotes da mesma máquina fazem fila (um começa quando o outro acaba).
##
## Qualidade: tudo o que está no meio do caminho tem pontos de 0 a 100; quando dois montes se juntam, vale a média.
## A erva pronta (granel e pacote) fica separada por estrelas no estoque, com o mesmo id que vai para a mochila.

const CAP_LOTE := [12, 30, 72]         # quanto do ingrediente principal cabe num lote, por nível
const FILA := [2, 3, 6]                # lotes por máquina (o que roda e os que esperam)
const CAP_ESTOQUE := [90, 300, 900]
const RITMO := [1.0, .85, .7]          # máquina melhor trabalha mais depressa
const GANHO_NIVEL := [0.0, 3.0, 6.0]   # pontos que a máquina dá em cada etapa que conta
const CONTA := ["sapeco", "secagem", "moagem"]   # etapas em que máquina, prática e capricho mudam a qualidade
const LENHA_CADA := 12

var jogo: Node
var dona: Node                         # ervateira.gd
var estoque := {}                      # id -> {"n", "p"}
var lotes: Array = []                  # {etapa, receita, id_sai, n, p, ini, fim, capricho, usou}
var feitos := 0                        # lotes prontos na vida (a prática do Juca)
var feito_de := {}                     # id base -> quantas unidades já saíram prontas
var campo := {"n": 0, "p": 40.0}       # qualidade média dos ramos que estão na mochila
var campo_nat := {"n": 0, "p": 55.0}
var cuidado := {}                      # "x,z" -> [dias molhado, dias, rebrotas] de cada pé de erva-mate
var gancho: Array = []                 # ferramentas penduradas no depósito (a mochila só tem 10 vagas)
var automatico := false                # nível 3: a máquina passa o lote para a etapa seguinte

func agora() -> float:
	return float(jogo.dia) * 1440.0 + float(jogo.clock_m)

func nivel() -> int:
	return dona.nivel()

func cap_lote() -> int:
	return CAP_LOTE[clampi(nivel(), 1, 3) - 1]

func cap_estoque() -> int:
	return CAP_ESTOQUE[clampi(nivel(), 1, 3) - 1]

func pratica() -> float:
	return minf(10.0, feitos / 3.0)

# ---------------------------------------------------------------- estoque
func tem(id: String) -> int:
	return int(estoque[id].n) if estoque.has(id) else 0

func pontos(id: String) -> float:
	return float(estoque[id].p) if estoque.has(id) else 0.0

func total() -> int:
	var t := 0
	for id in estoque:
		t += int(estoque[id].n)
	for l in lotes:
		t += int(l.n)
	return t

func por(id: String, n: int, p: float) -> void:
	if n <= 0:
		return
	if not estoque.has(id):
		estoque[id] = {"n": 0, "p": 0.0}
	var e: Dictionary = estoque[id]
	e.p = (float(e.p) * int(e.n) + p * n) / float(int(e.n) + n)
	e.n = int(e.n) + n

func gastar(id: String, n: int) -> void:
	if not estoque.has(id):
		return
	estoque[id].n = int(estoque[id].n) - n
	if int(estoque[id].n) <= 0:
		estoque.erase(id)

## O que da mochila serve para a ervateira guardar.
func aceita(id: String) -> bool:
	return id in ["ramo_erva", "erva", "marcela"] or ItensErva.base(id) == "erva_cancheada" or ItensErva.pronta(id)

## Põe n unidades da mochila no estoque. Devolve quantas couberam.
func guardar_da_mochila(id: String, n := 9999) -> int:
	n = mini(mini(n, jogo.contar(id)), cap_estoque() - total())
	if n <= 0 or not aceita(id):
		return 0
	var destino := id
	var p := 40.0
	match ItensErva.base(id):
		"ramo_erva":
			p = float(campo.p)
			campo.n = maxi(0, int(campo.n) - n)
		"erva":
			p = float(campo_nat.p)
		"marcela":
			p = 60.0
		"erva_cancheada":
			destino = "cancheada"
			p = float(ItensErva.Q_PONTOS[ItensErva.qualidade(id) - 1]) + (30.0 if ItensErva.qualidade(id) == 1 else 4.0)
		_:
			p = float(ItensErva.Q_PONTOS[ItensErva.qualidade(id) - 1]) + (30.0 if ItensErva.qualidade(id) == 1 else 4.0)
	jogo.gastar(id, n)
	por(destino, n, p)
	return n

func guardar_tudo() -> int:
	var t := 0
	for v in jogo.mochila.duplicate():
		if v != null and aceita(str(v.id)):
			t += guardar_da_mochila(str(v.id))
	return t

## Pendura no depósito uma ferramenta que não está em uso, e pega de volta. "" se deu certo.
func pendurar(id: String) -> String:
	if Itens.ITENS[id].tipo != "ferramenta" or jogo.contar(id) < 1 or id in gancho:
		return "Essa não dá para pendurar."
	jogo.gastar(id, 1)
	gancho.append(id)
	return ""

func despendurar(id: String) -> String:
	if not id in gancho:
		return "Não está aqui."
	if jogo.contar(id) == 0 and not jogo.guardar(id, 1):
		return "A mochila está cheia."
	gancho.erase(id)
	return ""

## Id com que uma coisa do estoque sai para a mochila ("" se não sai).
func id_mochila(id: String) -> String:
	if id == "cancheada":
		return ItensErva.com_q("erva_cancheada", ItensErva.estrelas(pontos(id)))
	return id if Itens.ITENS.has(id) else ""

## Tira do estoque para a mochila. Devolve quantas foram.
func pegar(id: String, n: int) -> int:
	var fora := id_mochila(id)
	n = mini(n, tem(id))
	if fora == "" or n <= 0 or not jogo.cabe(fora):
		return 0
	var p := pontos(id)
	if not jogo._guardar_item(fora, n):
		return 0
	if id == "ramo_erva":
		_no_campo(campo, n, p)
	gastar(id, n)
	return n

## Direto do estoque para a caixa de remessa (chega em pilas na manhã seguinte).
func para_caixa(id: String, n: int) -> int:
	var fora := id_mochila(id)
	n = mini(n, tem(id))
	if fora == "" or n <= 0 or not Itens.ITENS[fora].has("venda"):
		return 0
	jogo.caixa[fora] = int(jogo.caixa.get(fora, 0)) + n
	gastar(id, n)
	return n

func valor(id: String) -> int:
	var fora := id_mochila(id)
	return int(Itens.ITENS[fora].get("venda", 0)) if fora != "" else 0

# ---------------------------------------------------------------- o que vem do campo
func _no_campo(c: Dictionary, n: int, p: float) -> void:
	var antes: int = mini(int(c.n), jogo.contar("ramo_erva" if c == campo else "erva"))
	c.p = (float(c.p) * antes + p * n) / float(maxi(1, antes + n))
	c.n = antes + n

static func _ch(q: Vector2i) -> String:
	return "%d,%d" % [q.x, q.y]

## Antes de a roça virar o dia: anota se cada pé de erva-mate passou o dia com a terra molhada.
func anotar_dia() -> void:
	var vivos := {}
	for q in jogo.roca.plantas:
		if jogo.roca.plantas[q].cultura != "erva_mate":
			continue
		var k := _ch(q)
		var c: Array = cuidado.get(k, [0, 0, 0])
		c[1] = int(c[1]) + 1
		if jogo.roca.esta_molhado(q):
			c[0] = int(c[0]) + 1
		vivos[k] = c
	cuidado = vivos

## Pontos do ramo de um pé: água em dia, pé que já rebrotou e a safra de inverno.
func pontos_do_pe(q: Vector2i) -> float:
	var c: Array = cuidado.get(_ch(q), [1, 1, 0])
	var agua: float = clampf(float(c[0]) / maxf(1.0, float(c[1])), 0.0, 1.0)
	return 28.0 + 20.0 * agua + minf(7.0, float(c[2]) * 2.5) + (5.0 if Calendario.estacao_idx(jogo.dia) == 2 else 0.0)

## Chamado quando um pé é podado (antes de roca.colher). Soma os ramos na média do que vai na mochila.
func podou(q: Vector2i, n: int) -> float:
	var p := pontos_do_pe(q)
	_no_campo(campo, n, p)
	cuidado[_ch(q)] = [0, 0, int((cuidado.get(_ch(q), [0, 0, 0]) as Array)[2]) + 1]
	return p

# ---------------------------------------------------------------- receitas
## Por que a receita ainda não dá ("" se está liberada).
func trancada(r: String) -> String:
	var c: Dictionary = ItensErva.RECEITAS[r]
	if nivel() < int(c.nivel):
		return "Precisa da ervateira nível %d." % int(c.nivel)
	if dona.reputacao_nivel() < int(c.get("rep", 1)):
		return "Precisa ser %s." % dona.nome_reputacao(int(c.rep)).to_lower()
	return ""

func receitas_de(etapa: String) -> Array:
	return ItensErva.RECEITAS.keys().filter(func(r): return ItensErva.RECEITAS[r].etapa == etapa)

## Ids do estoque que servem para um ingrediente ("granel:fina" aceita qualquer qualidade a partir de min_q).
func _servem(ing: String, min_q: int) -> Array:
	if not ing.contains(":"):
		return [ing] if tem(ing) > 0 or ing == "embalagem" else []
	var b := ("erva_" if ing.begins_with("granel:") else "pac_") + ing.get_slice(":", 1)
	var r: Array = []
	for q in range(5, min_q - 1, -1):
		if tem(ItensErva.com_q(b, q)) > 0:
			r.append(ItensErva.com_q(b, q))
	return r

func _quanto(id: String) -> int:
	return jogo.contar("embalagem") if id == "embalagem" else tem(id)

## Jeitos de fazer a receita com o que tem agora: um por qualidade do ingrediente principal.
## [{"ing": {id -> por porção}, "vezes": quantas porções dá}]. Com lenha e limite do lote já contados.
func opcoes(r: String) -> Array:
	var c: Dictionary = ItensErva.RECEITAS[r]
	var chaves: Array = c.entra.keys()
	var minq := int(c.get("estrelas", 1))
	var saida: Array = []
	for principal in _servem(chaves[0], minq):
		var ing := {principal: int(c.entra[chaves[0]])}
		var vezes: int = mini(_quanto(principal), cap_lote()) / int(c.entra[chaves[0]])
		var ok := true
		for k in chaves.slice(1):
			var melhor := ""
			for s in _servem(k, minq):
				if melhor == "" or _quanto(s) > _quanto(melhor):
					melhor = s
			if melhor == "":
				ok = false
				break
			ing[melhor] = int(c.entra[k])
			vezes = mini(vezes, _quanto(melhor) / int(c.entra[k]))
		if ok and vezes > 0:
			if c.get("lenha", false):
				vezes = mini(vezes, jogo.contar("lenha") * LENHA_CADA / int(c.entra[chaves[0]]))
			if vezes > 0:
				saida.append({"ing": ing, "vezes": vezes})
	return saida

## O que falta para começar um lote (texto pronto; "" se dá).
func falta(r: String) -> String:
	var t := trancada(r)
	if t != "":
		return t
	var c: Dictionary = ItensErva.RECEITAS[r]
	if fila(c.etapa).size() >= FILA[nivel() - 1]:
		return "A fila desta máquina está cheia."
	var p: Array = []
	for k in c.entra:
		var bons: Array = _servem(k, int(c.get("estrelas", 1))).filter(func(s): return _quanto(s) >= int(c.entra[k]))
		if bons.is_empty():
			p.append(nome_ing(k).to_lower() + (" de %d estrelas" % int(c.estrelas) if c.has("estrelas") else ""))
	if c.get("lenha", false) and jogo.contar("lenha") < 1:
		p.append("lenha")
	return "" if p.is_empty() else "Falta " + Itens.juntar(p) + "."

static func nome_ing(k: String) -> String:
	if k.contains(":"):
		return Itens.nome(("erva_" if k.begins_with("granel:") else "pac_") + k.get_slice(":", 1))
	return ItensErva.nome(k)

func lenha_de(r: String, op: Dictionary, vezes: int) -> int:
	var c: Dictionary = ItensErva.RECEITAS[r]
	if not c.get("lenha", false):
		return 0
	return int(ceil(float(int(op.ing.values()[0]) * vezes) / LENHA_CADA))

func duracao(r: String, capricho: bool) -> float:
	return float(ItensErva.RECEITAS[r].min) * RITMO[nivel() - 1] * (1.5 if capricho else 1.0)

## Pontos com que o lote sai: média do que entra, mais a máquina, a prática e o capricho.
func pontos_previstos(r: String, op: Dictionary, capricho: bool) -> float:
	var c: Dictionary = ItensErva.RECEITAS[r]
	var s := 0.0
	var n := 0.0
	for id in op.ing:
		if id == "embalagem":
			continue
		s += pontos(id) * int(op.ing[id])
		n += int(op.ing[id])
	var p := s / maxf(1.0, n)
	if c.etapa in CONTA:
		p += float(GANHO_NIVEL[nivel() - 1]) + pratica() / 3.0 + (3.0 if capricho else 0.0)
	elif c.etapa == "mistura":
		p += 4.0
	return clampf(p, 0.0, 100.0)

func _id_sai(r: String, p: float) -> String:
	var s: String = ItensErva.RECEITAS[r].sai[0]
	if s.contains(":"):
		return ItensErva.com_q(("erva_" if s.begins_with("granel:") else "pac_") + s.get_slice(":", 1), ItensErva.estrelas(p))
	return s

## Começa um lote. Devolve "" se deu certo ou o motivo.
func iniciar_lote(r: String, op: Dictionary, vezes: int, capricho := false) -> String:
	var f := falta(r)
	if f != "":
		return f
	var c: Dictionary = ItensErva.RECEITAS[r]
	var lenha := lenha_de(r, op, vezes)
	if vezes < 1:
		return "Escolha a quantidade."
	if int(op.ing.values()[0]) * vezes > cap_lote():
		return "Cabem %d por lote." % cap_lote()
	for id in op.ing:
		if _quanto(id) < int(op.ing[id]) * vezes:
			return "Falta %s." % nome_ing(id).to_lower()
	if jogo.contar("lenha") < lenha:
		return "Falta lenha: precisa de %d." % lenha
	var p := pontos_previstos(r, op, capricho)
	var usou := {}
	for id in op.ing:
		var q: int = int(op.ing[id]) * vezes
		if id == "embalagem":
			jogo.gastar(id, q)
		else:
			usou[id] = [q, pontos(id)]
			gastar(id, q)
	if lenha > 0:
		jogo.gastar("lenha", lenha)
	var ini := agora()
	for l in fila(c.etapa):
		ini = maxf(ini, float(l.fim))
	lotes.append({"etapa": c.etapa, "receita": r, "id_sai": _id_sai(r, p), "n": int(c.sai[1]) * vezes, "p": p,
		"ini": ini, "fim": ini + duracao(r, capricho), "capricho": capricho, "usou": usou})
	return ""

## Lotes da máquina, do que está rodando ao último da fila.
func fila(etapa: String) -> Array:
	var f: Array = lotes.filter(func(l): return l.etapa == etapa)
	f.sort_custom(func(a, b): return float(a.fim) < float(b.fim))
	return f

func rodando(etapa: String) -> bool:
	var a := agora()
	return lotes.any(func(l): return l.etapa == etapa and float(l.ini) <= a and float(l.fim) > a)

func progresso(l: Dictionary) -> float:
	return clampf((agora() - float(l.ini)) / maxf(1.0, float(l.fim) - float(l.ini)), 0.0, 1.0)

## Passa a limpo: o que venceu entra no estoque, na ordem. Devolve os lotes que ficaram prontos agora.
func conferir() -> Array:
	var prontos: Array = []
	var ate := agora()
	while true:
		var melhor := {}
		for l in lotes:
			if float(l.fim) <= ate and (melhor.is_empty() or float(l.fim) < float(melhor.fim)):
				melhor = l
		if melhor.is_empty():
			break
		lotes.erase(melhor)
		por(melhor.id_sai, int(melhor.n), float(melhor.p))
		feitos += 1
		var b := ItensErva.base(str(melhor.id_sai))
		feito_de[b] = int(feito_de.get(b, 0)) + int(melhor.n)
		prontos.append(melhor)
		if automatico and nivel() >= 3:
			_seguir(melhor)
	return prontos

## Nível 3 no automático: o que saiu de uma máquina já entra na próxima, na hora em que ficou pronto.
const SEGUINTE := {"sapeco": "secagem", "sapeco_nat": "secagem_nat", "secagem": "cancheamento", "secagem_nat": "cancheamento_nat",
	"cancheamento": "moagem_tradicional", "cancheamento_nat": "moagem_nativa"}
func _seguir(l: Dictionary) -> void:
	var r: String = SEGUINTE.get(l.receita, "")
	if r == "" and l.etapa == "moagem":
		r = "pacote_" + ItensErva.variedade(str(l.id_sai))
	if r == "" or trancada(r) != "" or falta(r) != "":
		return
	var ops := opcoes(r)
	if ops.is_empty():
		return
	var op: Dictionary = ops[0]
	for o in ops:
		if o.ing.has(l.id_sai):
			op = o
	var antes := lotes.size()
	if iniciar_lote(r, op, int(op.vezes), bool(l.capricho)) == "" and lotes.size() > antes:
		# a máquina não esperou o jogador olhar: conta desde que a anterior acabou
		var novo: Dictionary = lotes[-1]
		var ini := float(l.fim)
		for o in fila(novo.etapa):
			if o != novo:
				ini = maxf(ini, float(o.fim))
		var d := float(novo.fim) - float(novo.ini)
		novo.ini = minf(ini, float(novo.ini))
		novo.fim = float(novo.ini) + d

## Desiste de um lote que ainda não começou: o que entrou volta inteiro (menos a lenha, que já foi para a pilha do forno).
func cancelar(l: Dictionary) -> bool:
	if not lotes.has(l) or float(l.ini) <= agora():
		return false
	lotes.erase(l)
	for id in l.usou:
		por(id, int(l.usou[id][0]), float(l.usou[id][1]))
	if ItensErva.RECEITAS[l.receita].entra.has("embalagem"):
		jogo.materiais["embalagem"] = int(jogo.materiais.get("embalagem", 0)) + int(l.n)
	# quem estava atrás anda na fila
	var ini := agora()
	for o in fila(l.etapa):
		var d := float(o.fim) - float(o.ini)
		if float(o.ini) > agora():
			o.ini = ini
			o.fim = ini + d
		ini = float(o.fim)
	return true

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	return {"estoque": estoque, "lotes": lotes, "feitos": feitos, "feito_de": feito_de, "campo": campo, "campo_nat": campo_nat, "cuidado": cuidado, "gancho": gancho, "automatico": automatico}

static func _num(v) -> bool:
	return v is int or v is float

func restaurar(d: Dictionary) -> void:
	estoque = {}
	lotes = []
	feito_de = {}
	cuidado = {}
	gancho = []
	if d.get("gancho") is Array:
		for g in d.gancho:
			if Itens.ITENS.has(g) and Itens.ITENS[g].tipo == "ferramenta" and not g in gancho:
				gancho.append(str(g))
	var e = d.get("estoque", {})
	if e is Dictionary:
		for id in e:
			if (Itens.ITENS.has(id) or ItensErva.MEIO.has(id)) and e[id] is Dictionary and _num(e[id].get("n")) and _num(e[id].get("p")) and int(e[id].n) > 0:
				estoque[str(id)] = {"n": int(e[id].n), "p": clampf(float(e[id].p), 0.0, 100.0)}
	var ls = d.get("lotes", [])
	if ls is Array:
		for l in ls:
			if not (l is Dictionary and ItensErva.RECEITAS.has(l.get("receita", "")) and _num(l.get("n")) and _num(l.get("p")) and _num(l.get("ini")) and _num(l.get("fim"))):
				continue
			var sai := str(l.get("id_sai", ""))
			if not (Itens.ITENS.has(sai) or ItensErva.MEIO.has(sai)):
				continue
			var usou := {}
			if l.get("usou") is Dictionary:
				for id in l.usou:
					if l.usou[id] is Array and l.usou[id].size() >= 2:
						usou[str(id)] = [int(l.usou[id][0]), float(l.usou[id][1])]
			lotes.append({"etapa": ItensErva.RECEITAS[l.receita].etapa, "receita": str(l.receita), "id_sai": sai, "n": int(l.n), "p": float(l.p),
				"ini": float(l.ini), "fim": float(l.fim), "capricho": l.get("capricho") == true, "usou": usou})
	feitos = int(d.feitos) if _num(d.get("feitos")) else 0
	if d.get("feito_de") is Dictionary:
		for id in d.feito_de:
			if _num(d.feito_de[id]):
				feito_de[str(id)] = int(d.feito_de[id])
	for k in ["campo", "campo_nat"]:
		var c = d.get(k)
		if c is Dictionary and _num(c.get("n")) and _num(c.get("p")):
			set(k, {"n": int(c.n), "p": float(c.p)})
	if d.get("cuidado") is Dictionary:
		for k in d.cuidado:
			if d.cuidado[k] is Array and d.cuidado[k].size() >= 3:
				cuidado[str(k)] = [int(d.cuidado[k][0]), int(d.cuidado[k][1]), int(d.cuidado[k][2])]
	automatico = d.get("automatico") == true
