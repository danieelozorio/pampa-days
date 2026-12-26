class_name Acampamento extends RefCounted
## O que se faz no Acampamento Farroupilha (dados/lugar_acampamento.json, sitio/lugares.py), inspirado no
## do Parque Harmonia, em Porto Alegre: passaporte dos piquetes, costelão, oficina de chimarrão, shows,
## Chama Crioula, jogo do osso, roda-gigante, feira e o pôr do sol no Guaíba.
## Entra por atividades.fazer(); o estado que fica no save é o passaporte (coletar e restaurar).

const PIQUETES := 12
const PREMIO := 500
const COSTELAO := 35
const RODA := 15
const OSSO_ENTRADA := 15
const OSSO_VEZES := 3
const OSSO_PREMIO := [0, 15, 45, 120]
const PAGA_OFICINA := 50
const SHOW := [16.0, 24.0]
## Oficina de chimarrão: [pergunta, certa, erradas, por quê].
const OFICINA := [
	["Primeiro passo: quanta erva vai na cuia?", "Dois terços da cuia", ["Até transbordar", "Uma colher"], "Dois terços: sobra lugar para a água."],
	["E agora, o que se faz com a erva?", "Deita a cuia e encosta a erva de um lado", ["Mexe com a bomba", "Soca tudo no fundo"], "A erva fica em pé de um lado só, feito um barranco."],
	["A primeira água, como tem que ser?", "Morna, para a erva inchar", ["Fervendo", "Com gelo"], "Água morna primeiro: fervendo, queima a erva e amarga o mate."],
	["Como entra a bomba?", "Com o dedo tapando o bocal, até o fundo", ["Girando sem parar", "Só encostada por cima"], "Com o bocal tapado a bomba não entope."],
	["Última: e a água do mate, para servir?", "Quente, antes de ferver", ["Fria", "Borbulhando"], "Perto dos 70 graus, quando a chaleira começa a chiar."],
]

var jogo: Node
var carimbos := {}       # número do piquete -> true
var premiado := false

func _at() -> Node:
	return jogo.atividades

## Semana Farroupilha do jogo: 14 a 20 da primavera.
func semana_farroupilha() -> bool:
	return Calendario.estacao_idx(jogo.dia) == 3 and Calendario.dia_estacao(jogo.dia) >= 14 and Calendario.dia_estacao(jogo.dia) <= 20

## Tem música no palco agora (o Som toca o tema, main._musica_festa).
func tem_show() -> bool:
	var h: float = _at()._h24()
	return jogo.lugares.ativo == "acampamento" and h >= SHOW[0] and h < SHOW[1]

## Faz a ação de um ponto do acampamento. Devolve false se não é daqui.
func fazer(ac: String) -> bool:
	if ac.begins_with("piquete:"):
		_visitar(int(ac.substr(8)))
		return true
	match ac:
		"costelao": _costelao()
		"oficina_mate": _oficina(0, 0)
		"show": _show()
		"chama":
			_at()._uma_vez("chama", 0, 10, "O Juca pediu força para a lida e ficou olhando o fogo. +10 de energia.", "O pedido de hoje já está com a chama.")
		"osso": _osso()
		"roda_gigante": _roda()
		"por_do_sol": _por_do_sol()
		"feira", "doces":
			if _at()._h24() >= 8.0 and _at()._h24() < 24.0:
				jogo.paineis.loja(ac)
			else:
				jogo.hud.aviso("Fechado. Abre às 8h.")
		"hospitalidade": _passaporte()
		_: return false
	return true

# ---------------------------------------------------------------- passaporte
func _visitar(i: int) -> void:
	if i < 0 or i >= PIQUETES:
		return
	var h: float = _at()._h24()
	if h < 8.0 or h >= 24.0:
		jogo.hud.aviso("O pessoal do piquete está dormindo. Volte depois das 8h.")
		return
	var nome := ""
	for q in jogo.lugares.d.coisas:
		if q.acao == "piquete:%d" % i:
			nome = q.nome
	if carimbos.has(i):
		_at()._uma_vez("mate_piquete", 0, 10, "%s: sentou, tomou um mate e prosearam um pouco. +10 de energia." % nome, "%s: o passaporte já tem este carimbo." % nome)
		return
	carimbos[i] = true
	jogo._acao("interagir", "")
	if carimbos.size() >= PIQUETES:
		jogo.hud.aviso("%s carimbado: passaporte completo! Leve ao Galpão da Hospitalidade." % nome)
	else:
		jogo.hud.aviso("%s carimbado no passaporte: %d de %d." % [nome, carimbos.size(), PIQUETES])

func _passaporte() -> void:
	const N := "Dona Marlize"
	var n := carimbos.size()
	if premiado:
		_at()._fala("guia", N, "O teu passaporte está ali na parede, com os doze carimbos. Todo mundo pergunta quem é esse tal de Juca!")
	elif n >= PIQUETES:
		_at()._fala("guia", N, "Doze carimbos! Visitaste o acampamento inteiro. O prêmio é de %d pilas." % PREMIO, [["Receber o prêmio", func():
			if premiado:
				return
			premiado = true
			jogo.pilas += PREMIO
			jogo._acao("comemorar", "")
			jogo.hud.aviso("Passaporte completo! +%d pilas." % PREMIO)]])
	else:
		_at()._fala("guia", N, "Bem-vindo ao Galpão da Hospitalidade! Visita os doze piquetes e carimba o passaporte. Já tens %d, falta%s %d. Quem completa ganha %d pilas." % [n, "" if PIQUETES - n == 1 else "m", PIQUETES - n, PREMIO])

# ---------------------------------------------------------------- comida, mate e festa
func _costelao() -> void:
	const N := "Seu Ramão"
	if _at()._h24() < 10.0 or _at()._h24() >= 24.0:
		_at()._fala("assador", N, "A costela ainda está pegando cor. Sai das dez da manhã à meia-noite.")
		return
	if _at().hoje.has("costelao"):
		_at()._fala("assador", N, "Já comeste por dois hoje, vivente! Amanhã tem mais.")
		return
	var preco := 0 if semana_farroupilha() else COSTELAO
	_at()._fala("assador", N, "Costela desmanchando, com farinha e arroz de carreteiro. %s Devolve 80 de energia." % ("Na Semana Farroupilha é por conta do piquete!" if preco == 0 else "São %d pilas." % preco), [["Comer", func():
		if _at().hoje.has("costelao") or (preco > 0 and not _at()._pagar(preco)):
			return
		_at().hoje["costelao"] = true
		_at()._energia(80)
		jogo._acao("usar_item", "")
		jogo.hud.aviso("Carne de soltar do osso! +80 de energia.")]])

## Uma pergunta por vez; as cinco certas pagam e renovam a erva da cuia.
func _oficina(passo: int, certas: int) -> void:
	const N := "Seu Pedroca"
	if _at().hoje.has("oficina_mate"):
		_at()._fala("vovo", N, "A oficina de hoje já foi. Amanhã eu cevo outro contigo.")
		return
	if _at()._h24() < 8.0 or _at()._h24() >= 23.0:
		jogo.hud.aviso("A roda de chimarrão começa às 8h.")
		return
	var q: Array = OFICINA[passo]
	var ops: Array = [q[1]] + q[2]
	for k in (jogo.dia + passo) % 3:
		ops.push_back(ops.pop_front())
	var bts: Array = []
	for o in ops:
		bts.append([o, _responder.bind(passo, certas, o == q[1])])
	jogo.paineis.conversa("vovo", N, "Passo %d de %d. %s" % [passo + 1, OFICINA.size(), q[0]], bts)

func _responder(passo: int, certas: int, ok: bool) -> void:
	const N := "Seu Pedroca"
	var c := certas + (1 if ok else 0)
	var t: String = ("Isso! " if ok else "Quase. ") + OFICINA[passo][3]
	if passo + 1 < OFICINA.size():
		jogo.paineis.conversa("vovo", N, t, [["Próximo passo", _oficina.bind(passo + 1, c)]])
		return
	_at().hoje["oficina_mate"] = true
	_at()._energia(15)
	if c == OFICINA.size():
		jogo.pilas += PAGA_OFICINA
		jogo.mates = 0
		_at()._fala("vovo", N, t + "\n\nMate perfeito, sem errar um passo! Toma %d pilas e erva nova para a tua cuia. +15 de energia." % PAGA_OFICINA)
	else:
		_at()._fala("vovo", N, t + "\n\nAcertaste %d de %d e o mate saiu bom de tomar. +15 de energia. Amanhã tenta os cinco!" % [c, OFICINA.size()])

func _show() -> void:
	if not tem_show():
		jogo.hud.aviso("O palco está em silêncio. Os shows vão das 16h à meia-noite.")
		return
	var en := 30 if semana_farroupilha() else 20
	if _at()._uma_vez("show", 0, en, "O Chico da Gaita puxou uma vaneira e o parque inteiro cantou. +%d de energia." % en, "O Juca já cansou de bater palma hoje. Mas pode ficar ouvindo."):
		jogo.pl.f = PI / 2
		jogo._acao("comemorar", "", Callable(), 2.4)

func _roda() -> void:
	var h: float = _at()._h24()
	if h < 10.0 or h >= 24.0:
		jogo.hud.aviso("A roda-gigante gira das 10h à meia-noite.")
		return
	if _at()._uma_vez("roda_gigante", RODA, 15, "Lá do alto: os piquetes, o Guaíba e a chaminé da usina. +15 de energia.", "Uma volta por dia: a fila está grande."):
		jogo.set_zoom(.5)   # a vista lá de cima

func _por_do_sol() -> void:
	var h: float = _at()._h24()
	var por: float = Calendario.nascer_por(jogo.dia).y
	if h >= por - 1.5 and h < por + .75:
		_at()._uma_vez("por_do_sol", 0, 25, "O sol entrou no Guaíba e o trapiche inteiro bateu palma. +25 de energia.", "O Juca ficou até a última luz.")
	else:
		jogo.hud.aviso("Bonito a qualquer hora. O pôr do sol de hoje é perto das %dh." % int(round(por)))

# ---------------------------------------------------------------- jogo do osso
func _osso() -> void:
	const N := "Osório"
	if _at()._h24() < 9.0 or _at()._h24() >= 24.0:
		jogo.hud.aviso("A cancha do osso abre das 9h à meia-noite.")
		return
	var feitas := int(_at().hoje.get("osso", 0))
	if feitas >= OSSO_VEZES:
		_at()._fala("peao", N, "Por hoje chega de osso, senão o braço cai. Amanhã tem mais.")
		return
	_at()._fala("peao", N, "Três arremessos por %d pilas. Solta o osso quando a marca passar no verde, para cair de pé: é suerte! Uma suerte paga %d pilas; duas, %d; as três, %d." % [OSSO_ENTRADA, OSSO_PREMIO[1], OSSO_PREMIO[2], OSSO_PREMIO[3]],
		[["Jogar", func():
			if _at()._pagar(OSSO_ENTRADA):
				_at().hoje["osso"] = feitas + 1
				jogo.paineis.laco({"titulo": "Jogo do osso", "botao": "Jogar o osso (F)", "dica": "Jogar o osso", "vez": "Arremesso %d de 3. Solte o osso quando a marca passar no verde.",
					"sim": "Suerte! O osso caiu de pé.", "nao": "Deitou... Essa não valeu.", "fim": _fim_do_osso})]])

func _fim_do_osso(acertos: int) -> void:
	var k := clampi(acertos, 0, 3)
	jogo.pilas += int(OSSO_PREMIO[k])
	if k == 3:
		jogo._acao("comemorar", "")
	jogo.hud.aviso(["Nenhuma suerte. O osso hoje estava de mal.", "Uma suerte: %d pilas." % OSSO_PREMIO[1], "Duas suertes! %d pilas." % OSSO_PREMIO[2], "Três suertes, tchê! %d pilas e a cancha aplaudindo." % OSSO_PREMIO[3]][k])

# ---------------------------------------------------------------- salvar
func liberar() -> bool:
	if premiado and carimbos.size() >= PIQUETES:
		return false
	for i in PIQUETES:
		carimbos[i] = true
	premiado = true
	return true

func coletar() -> Dictionary:
	return {"carimbos": carimbos.keys(), "premiado": premiado}

func restaurar(d: Variant) -> void:
	carimbos.clear()
	premiado = false
	if not (d is Dictionary):
		return
	var l = d.get("carimbos", [])
	for k in (l if l is Array else []):
		if (k is float or k is int) and int(k) >= 0 and int(k) < PIQUETES:
			carimbos[int(k)] = true
	premiado = d.get("premiado") is bool and d.premiado
