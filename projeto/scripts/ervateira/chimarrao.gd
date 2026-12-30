class_name Chimarrao
extends RefCounted
## O mate do Juca com a erva dele. 1 saquinho (ou pacote) ceva a cuia para os mates do dia (Itens.MATE.por_dia); a erva
## escolhida diz quanta energia cada mate devolve. Sem erva própria, a cuia segue como sempre: +15 com a erva da casa.
## A favorita se repõe sozinha no primeiro mate do dia, da mochila ou do estoque da ervateira.

var jogo: Node
var dona: Node
var na_cuia := ""        # erva cevada hoje ("" = a da casa)
var favorita := ""       # id base que o Juca quer usar sempre ("" = ainda não escolheu; "casa" = a comum)
var tomados := 0         # mates da própria erva na vida
var dividiu := {}        # pessoa -> true (hoje)

func nova_manha() -> void:
	na_cuia = ""
	dividiu.clear()

## Ervas que dá para cevar agora: [[id, quantas]], das melhores às simples.
func disponiveis() -> Array:
	var r := {}
	for v in jogo.mochila:
		if v != null and ItensErva.de_mate(v.id):
			r[v.id] = int(r.get(v.id, 0)) + int(v.n)
	for id in dona.producao.estoque:
		if ItensErva.pronta(id):
			r[id] = int(r.get(id, 0)) + dona.producao.tem(id)
	var l: Array = []
	for id in r:
		l.append([id, r[id]])
	l.sort_custom(func(a, b): return ItensErva.energia(a[0]) > ItensErva.energia(b[0]))
	return l

func _gastar_um(id: String) -> bool:
	if jogo.contar(id) > 0:
		jogo.gastar(id, 1)
	elif dona.producao.tem(id) > 0:
		dona.producao.gastar(id, 1)
	else:
		return false
	return true

## Ceva a cuia com esta erva. Fica valendo o dia todo.
func por_na_cuia(id: String) -> bool:
	if jogo.contar("cuia") < 1:
		jogo.hud.aviso("Falta a cuia: compre na caixa de remessa, aba Materiais.")
		return false
	if int(jogo.mates) >= int(Itens.MATE.por_dia):
		jogo.hud.aviso("Por hoje chega de mate. Amanhã o Juca ceva com a erva nova.")
		return false
	if na_cuia == id:
		jogo.hud.aviso("A cuia já está cevada com esta erva.")
		return false
	if not _gastar_um(id):
		return false
	na_cuia = id
	favorita = ItensErva.base(id)
	jogo.hud.aviso("Cuia cevada com %s: cada mate devolve %d de energia." % [Itens.nome(id).to_lower(), ItensErva.energia(id)])
	return true

func _repor() -> void:
	if na_cuia != "" or favorita in ["", "casa"]:
		return
	for e in disponiveis():
		if ItensErva.base(e[0]) == favorita and _gastar_um(e[0]):
			na_cuia = e[0]
			return

## F com a cuia na mão. true se esta erva cuidou do mate; false deixa o mate comum de sempre (main.tomar_mate).
func tomar() -> bool:
	if int(jogo.mates) >= int(Itens.MATE.por_dia) or jogo.energia >= jogo.ENERGIA_MAX:
		return false
	if na_cuia == "" and favorita == "" and disponiveis().any(func(e): return ItensErva.pronta(e[0])):
		escolher()
		return true
	_repor()
	if na_cuia == "":
		return false
	var id := na_cuia
	var ganho := ItensErva.energia(id)
	jogo._acao("usar_item", "Cuia", func():
		jogo.mates += 1
		tomados += 1
		jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + ganho)
		jogo.hud.atualizar_barra()
		_vapor()
		Som.tocar("mate", -4.0)
		var resta: int = int(Itens.MATE.por_dia) - int(jogo.mates)
		jogo.hud.aviso("Mate de %s. +%d de energia. %s" % [Itens.nome(id).to_lower(), ganho,
			"A erva lavou: amanhã o Juca ceva de novo." if resta == 0 else "Ainda rende %d mate%s hoje." % [resta, "" if resta == 1 else "s"]]))
	return true

func _vapor() -> void:
	var p: Vector3 = jogo.jogador.position
	jogo.graficos.modulos.particulas.efeito("poeira", p + Vector3(cos(jogo.pl.f) * .3, 1.35, -sin(jogo.pl.f) * .3), {"cor": Color("#f4f1ea"), "n": .8, "area": .05})

## Janela de escolha: a erva da casa e tudo o que o Juca já fez.
func escolher() -> void:
	var hud: Node = jogo.hud
	hud._limpar_painel("Que erva vai na cuia?")
	hud._texto("Um saquinho ceva a cuia para os %d mates do dia. A escolhida se repõe sozinha de manhã, enquanto houver." % int(Itens.MATE.por_dia), 15)
	hud._linha_item("cuia", "Erva da casa", "A de sempre, da lata da avó. +%d de energia por mate, não gasta estoque." % int(Itens.MATE.energia), "Usar", func(_l):
		favorita = "casa"
		if na_cuia != "":
			na_cuia = ""
		hud.fechar_painel()
		hud.aviso("A cuia volta para a erva da casa."))
	for e in disponiveis():
		var id: String = e[0]
		var sub := "+%d de energia por mate · você tem %d" % [ItensErva.energia(id), int(e[1])]
		if na_cuia == id:
			sub = "Está na cuia agora. " + sub
		hud._linha_item(id, Itens.nome(id), sub, "Na cuia" if na_cuia == id else "Cevar", func(_l):
			if por_na_cuia(id):
				hud.fechar_painel())
	hud._botao(jogo.paineis._linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

## Dividir o mate com um morador: gasta 1 mate do dia e soma amizade, uma vez por pessoa por dia.
func pode_dividir(nome: String) -> bool:
	return jogo.contar("cuia") > 0 and int(jogo.mates) < int(Itens.MATE.por_dia) and not dividiu.has(nome) and not jogo.amizade.pessoa(nome).is_empty()

const PROSAS := ["Bah, mate bem cevado é meio caminho andado na amizade.", "Roda de mate é assim: ninguém tem pressa.", "O primeiro é do cevador, o segundo é de quem chegou.", "Esse está espumando bonito. Tu tens mão boa, Juca."]
func dividir(id_pessoa: String, nome: String) -> void:
	if not pode_dividir(nome):
		return
	_repor()
	dividiu[nome] = true
	jogo.mates += 1
	var ganho := 6 if na_cuia == "" else 8 + 3 * ItensErva.qualidade(na_cuia)
	var p: Dictionary = jogo.amizade.pessoa(nome)
	var avisos: Array = jogo.amizade._somar(p.id, ganho)
	var en := int(Itens.MATE.energia) if na_cuia == "" else ItensErva.energia(na_cuia)
	jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + en)
	jogo._acao("usar_item", "Cuia", _vapor)
	var fala: String = PROSAS[(jogo.dia + nome.length()) % PROSAS.size()]
	if na_cuia != "":
		dona.ganhar_rep(.4 * ItensErva.qualidade(na_cuia))
		fala += "\n\nE essa %s é da tua ervateira? %s" % [Itens.nome(ItensErva.base(na_cuia)).to_lower(), ["Dá para o gasto!", "Boa, bem boa.", "Está uma beleza.", "Capricho puro!", "Nunca tomei igual, tchê!"][ItensErva.qualidade(na_cuia) - 1]]
	jogo.atividades._fala(id_pessoa, nome, fala)
	for a in avisos:
		jogo.hud.aviso(a)

func coletar() -> Dictionary:
	return {"na_cuia": na_cuia, "favorita": favorita, "tomados": tomados, "dividiu": dividiu.keys()}

func restaurar(d: Dictionary) -> void:
	na_cuia = d.na_cuia if d.get("na_cuia") is String and ItensErva.de_mate(d.na_cuia) else ""
	favorita = d.favorita if d.get("favorita") is String and (d.favorita == "casa" or Itens.ITENS.has(d.favorita)) else ""
	tomados = int(d.tomados) if (d.get("tomados") is int or d.get("tomados") is float) else 0
	dividiu = {}
	if d.get("dividiu") is Array:
		for n in d.dividiu:
			dividiu[str(n)] = true
