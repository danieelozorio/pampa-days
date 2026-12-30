extends Node
## O que dá para fazer nos lugares de fora do sítio (lugares.gd): lojas, hospital, achados e
## perdidos do delegado, encomendas da praça, colheita da mata, relíquias, tiro de laço,
## churrasco e baile. Guarda o estado de tudo isso (salvar.gd). As janelas estão em paineis.gd.

var jogo: Node
var visitados := {}        # lugar -> true
var hoje := {}             # o que já fez hoje (zera ao acordar)
var colhidos := {}         # "lugar:chave" pego hoje
var encomendas: Array = [] # {quem, item, n, paga, frase, feita}
var caso := {}             # achado do delegado: {lugar, k, coisa, dona, paga, achou}
var casos := 0
var reliquias := {}        # índice -> "mao" (na mochila) ou "museu"
var vacina_ate := 0        # dia em que a vacina da gripe perde o efeito
var _falou := {}           # pessoa -> qual fala vem agora
var _dia_encomendas := 0
var mina := Mina.new()   # a mina das Missões (mina.gd)
var acampamento := Acampamento.new()   # o Acampamento Farroupilha (acampamento.gd)

const HORAS := {"farmacia": [8, 20], "armazem": [7, 21], "padaria": [6, 19], "ferraria": [8, 18], "pecuaria": [8, 18],
	"hospital": [0, 29], "delegacia": [0, 29], "ctg": [9, 26], "museu": [9, 18], "hospitalidade": [8, 24]}

## O que se colhe nos lugares. item: vai para a mochila.
const COLETA := {
	"pinhao": {"nome": "Pinha caída", "texto": "Pinhão da araucária, bom de sapecar no fogo.", "item": "pinhao", "n": 2},
	"marcela": {"nome": "Marcela", "texto": "Flor amarela de campo: vira chá e travesseiro.", "item": "marcela", "n": 2},
	"erva": {"nome": "Pé de erva-mate", "texto": "Erva-mate nativa, no meio da mata.", "item": "erva", "n": 2},
	"concha": {"nome": "Concha", "texto": "Uma concha bonita que a lagoa trouxe.", "item": "concha", "n": 1},
	"reliquia": {"nome": "Relíquia", "texto": "Um vaso guarani inteirinho, debaixo da terra vermelha.", "item": "", "n": 1},
	"achado": {"nome": "Alguma coisa brilhando", "texto": "Parece um objeto perdido.", "item": "", "n": 1},
}

## vende: itens. compra: tipos de item que a loja compra na hora, por taxa × o preço da caixa.
const LOJAS := {
	"farmacia": {"nome": "Farmácia", "pessoa": "farmaceutica", "fala": "Bom dia, Juca! Tem chá para o cansaço, fortificante para o dia puxado e remédio para os bichos.", "vende": ["cha", "fortificante", "remedio"]},
	"armazem": {"nome": "Bolicho do Ataliba", "pessoa": "bolicheiro", "fala": "Buenas! Aqui eu pago na hora, 10% a mais que a caixa de remessa.",
		"vende": ["sem_cenoura", "sem_milho", "sem_abobora", "sem_tomate", "sem_morango", "sem_batata_doce", "sem_uva", "sem_erva_mate", "sem_trigo", "rapadura", "tabua", "prego", "corda", "foice", "vara", "tesoura_poda"], "compra": ["colheita", "produto"], "taxa": 1.1},
	"padaria": {"nome": "Padaria Pão Nosso", "pessoa": "padeira", "fala": "Saiu agora do forno! Leva um pão para a tua avó também.", "vende": ["pao", "cuca"]},
	"pecuaria": {"nome": "Pecuária Campo Bom", "pessoa": "pecuarista", "fala": "Bicho bom é bicho bem tratado. Eu mando entregar no sítio no mesmo dia.", "vende": ["trato", "remedio"], "bichos": true},
	"peixaria": {"nome": "Peixaria do Seu Lauro", "pessoa": "pescador", "fala": "Peixe eu pago 30% a mais que a caixa. Tainha e dourado, então, nem se fala!", "vende": ["vara"], "compra_ids": ["lambari", "jundia", "traira", "tainha", "dourado"], "taxa": 1.3},
	"ervas": {"nome": "Ervas da Iara", "pessoa": "erveira", "fala": "O que a mata dá, a Iara compra: 40% a mais que a caixa. E tenho erva nova para a tua cuia.",
		"vende": ["cha", "tesoura_poda"], "compra_ids": ["pinhao", "marcela", "erva", "cogumelo", "ramo_erva"], "taxa": 1.4, "erva_nova": 25},
	"feira": {"nome": "Feira", "pessoa": "padeira", "fala": "Da nossa mão para a tua! E a tua colheita eu pago 20% a mais que a caixa de remessa.", "vende": ["cuca", "pao", "rapadura"], "compra": ["colheita", "produto"], "taxa": 1.2},
	"doces": {"nome": "Doces", "pessoa": "prenda_rosa", "fala": "Rapadura de melado puro, feita no tacho de cobre.", "vende": ["rapadura", "cuca"]},
}
## O que cada pessoa oferece no botão da conversa.
const ROTULO := {"escola": "Responder a pergunta", "churrasco": "Comer churrasco", "laco": "Tiro de laço", "dancar": "Dançar", "hospital": "Consulta e vacina", "loja:farmacia": "Comprar e vender", "peixaria": "Comprar e vender", "ervas": "Comprar e vender",
	"costelao": "Comer costelão", "feira": "Comprar e vender", "oficina_mate": "Oficina de chimarrão", "osso": "Jogar o osso"}

## Encomendas do mural: [item, mínimo, máximo].
const PEDIDOS := [["cenoura", 3, 8], ["milho", 3, 6], ["abobora", 1, 3], ["trigo", 3, 7], ["ovo", 2, 5], ["leite", 1, 3], ["la", 1, 1], ["lambari", 2, 4],
	["jundia", 1, 2], ["tainha", 1, 2], ["pinhao", 4, 8], ["marcela", 3, 6], ["erva", 4, 8], ["concha", 1, 3], ["cogumelo", 1, 1]]
const VIZINHOS := [["Vô Zeca", "É para o almoço de domingo."], ["Dona Neusa", "A padaria está precisando."], ["Professora Marlene", "Para a feira da escola."],
	["Padre Anselmo", "Para a quermesse da paróquia."], ["Enfermeira Cléo", "Para a sopa do hospital."], ["Patrão Valdomiro", "Para a janta do CTG."], ["Seu Ataliba", "Acabou aqui no bolicho."], ["Tio Nestor", "Gaiteiro também come!"]]
const PAGA_ENCOMENDA := 1.6

## Onde os objetos perdidos podem estar (x, z do lugar).
const ESCONDERIJOS := {
	"vila": [[10.6, 27.4], [69.4, 27.0], [44.6, 44.6]],
	"ctg": [[41.6, 14.2], [24.6, 43.0], [11.0, 24.4]],
	"mata": [[48.8, 29.8], [11.6, 49.0], [44.6, 57.6]],
	"lagoa": [[56.6, 23.0], [12.6, 21.0], [69.6, 31.4]],
	"missoes": [[58.6, 44.8], [18.4, 40.4], [42.4, 21.4]],
	"acampamento": [[82.6, 34.4], [21.4, 24.0], [35.6, 65.0]],
}
const PERDIDOS := [["o relógio de bolso", "Seu Ataliba"], ["a aliança", "Dona Neusa"], ["a gaita de boca", "Tio Nestor"], ["os óculos", "Vô Zeca"], ["a medalha", "Padre Anselmo"], ["o apito", "Guarda Moacir"], ["o anel de formatura", "Professora Marlene"]]

const PERGUNTAS := [
	["Qual planta vira o chimarrão?", ["Erva-mate", "Marcela", "Guaco"]],
	["Em que dia se comemora a Revolução Farroupilha?", ["20 de setembro", "7 de setembro", "15 de novembro"]],
	["De qual árvore vem o pinhão?", ["Araucária", "Umbu", "Figueira"]],
	["Que povo ergueu as igrejas das Missões com os jesuítas?", ["Os guaranis", "Os portugueses", "Os alemães"]],
	["Qual pássaro faz a casa de barro?", ["João-de-barro", "Quero-quero", "Sabiá"]],
	["O que é uma guampa?", ["O chifre do boi", "Uma faca", "Um chapéu"]],
	["Como se chama a roupa típica do gaúcho?", ["Pilcha", "Farda", "Beca"]],
	["Qual é o maior bioma da metade sul do estado?", ["Pampa", "Cerrado", "Caatinga"]],
	["Que instrumento não falta num baile de CTG?", ["A gaita", "A harpa", "O piano"]],
	["O que o quero-quero faz quando alguém chega perto do ninho?", ["Grita e avança", "Foge para longe", "Finge que dorme"]],
	["Que vento frio sopra do sudoeste no inverno gaúcho?", ["Minuano", "Terral", "Siroco"]],
	["O que é um bolicho?", ["Um armazém de campanha", "Um tipo de pão", "Um cavalo novo"]],
]

const FESTAS := preload("res://scripts/festas.gd")
var festas: Node   # as festas do ano e seus jogos (festas.gd)

func iniciar(j: Node) -> void:
	mina.jogo = j
	acampamento.jogo = j
	jogo = j
	festas = FESTAS.new()
	festas.name = "Festas"
	add_child(festas)
	festas.iniciar(j)

# ---------------------------------------------------------------- horários
func _h24() -> float:
	var h: float = fmod(jogo.clock_m / 60.0, 24.0)
	return h + (24.0 if h < 5.0 else 0.0)

## "" se a porta está aberta; senão o aviso.
func fechado(id: String) -> String:
	var h: Array = HORAS.get(id, [0, 29])
	var a := _h24()
	if a >= h[0] and a < h[1]:
		return ""
	return "Fechado. Abre às %dh." % h[0]

## Sábado, das 19h às 2h.
func tem_baile() -> bool:
	# depois da meia-noite o dia do jogo ainda é o mesmo (só vira ao dormir)
	return Calendario.semana(jogo.dia).to_lower().contains("bado") and _h24() >= 19.0

func chegou(id: String) -> void:
	if not visitados.has(id):
		visitados[id] = true
		jogo.hud.aviso("%s: %s" % [jogo.lugares.INFO[id].nome, jogo.lugares.INFO[id].texto])

# ---------------------------------------------------------------- colheita e achados
func tem_coleta(lugar: String, k: String, c: Dictionary) -> bool:
	match c.tipo:
		"achado":
			return not caso.is_empty() and not caso.achou and caso.lugar == lugar and caso.k == k
		"reliquia":
			return not reliquias.has(int(c.i))
	return not colhidos.has(lugar + ":" + k)

func colher(e: Dictionary) -> void:
	var c: Dictionary = e.c
	var info: Dictionary = COLETA[c.tipo]
	if info.item != "" and not jogo.cabe(info.item):
		jogo.hud.aviso("A mochila está cheia.")
		return
	jogo._acao("colher", "", func(): _colheu(e, info))

func _colheu(e: Dictionary, info: Dictionary) -> void:
	if e.c.tipo == "erva":
		jogo.erva_mate.colheu_nativa(e.o)
	(e.o as Node3D).visible = false
	match e.c.tipo:
		"reliquia":
			reliquias[int(e.c.i)] = "mao"
			jogo.hud.aviso("Achou uma relíquia guarani! Leve ao museu, ali do lado. (%d na mochila, %d de 5 achadas)" % [_na_mao(), reliquias.size()])
		"achado":
			caso.achou = true
			jogo.hud.aviso("Achou %s de %s! Leve ao delegado Peixoto, na vila." % [caso.coisa, caso.dona])
		_:
			colhidos[jogo.lugares.ativo + ":" + e.k] = true
			jogo.guardar(info.item, int(info.n))
			jogo.hud.aviso("+%s" % Itens.plural(info.item, int(info.n)))

func _na_mao() -> int:
	return reliquias.values().count("mao")

# ---------------------------------------------------------------- conversar
func conversar(n: Dictionary) -> void:
	if jogo.historia.falar(n):
		return
	if n.nome == "Dona Iara" and jogo.ervateira.missoes.falar_iara(n):
		return
	var i := int(_falou.get(n.nome, 0))
	_falou[n.nome] = i + 1
	var bts: Array = []
	var ac: String = n.get("acao", "")
	if ROTULO.has(ac):
		bts.append([ROTULO[ac], func(): fazer(ac, n.nome, true)])
	var fala: String = n.falas[i % (n.falas as Array).size()]
	var p: Dictionary = jogo.amizade.pessoa(n.nome)
	var dica: String = jogo.amizade.dica_de(n.nome)
	if dica != "":
		fala += "\n\n" + dica + " (anotado no caderno)"
	if not p.is_empty():
		for aviso in jogo.amizade.conversou(n.nome):
			jogo.hud.aviso(aviso)
		bts.append(["Dar presente", func(): jogo.paineis.presente(n)])
		if jogo.ervateira.chimarrao.pode_dividir(n.nome):
			bts.append(["Convidar para um mate", func(): jogo.ervateira.chimarrao.dividir(n.id, n.nome)])
		if n.nome == "Dona Iara":
			bts.append(["O segredo do mate", func(): _fala(n.id, n.nome, jogo.ervateira.missoes.lembrete())])
		var A: Amizade = jogo.amizade
		if p.candidata and A.par == "" and A.coracoes(p.id) >= 4:
			bts.append(["Pedir em namoro", func(): _fala(n.id, n.nome, A.pedir_namoro(p.id, jogo.dia))])
		elif p.candidata and A.par == p.id and A.fase == "namoro" and A.pedido_dia == 0:
			bts.append(["Pedir em casamento", func(): _pedir_casamento(n, p)])
		fala += "\n\nAmizade: %d de %d corações." % [A.coracoes(p.id), A.coracoes_max(p)]   # em texto: a fonte não tem ♥
	bts.append(["Até mais", func(): pass])
	jogo.paineis.conversa(n.id, n.nome, fala, bts)

func _pedir_casamento(n: Dictionary, p: Dictionary) -> void:
	var A: Amizade = jogo.amizade
	var m := A.motivo_sem_pedido(jogo.dia)
	if m != "":
		_fala(n.id, n.nome, "Juca, ainda não. " + m)
		return
	var preco: int = int(A.romance().casamento.alianca_pilas)
	if jogo.pilas < preco:
		_fala(n.id, n.nome, "(O Juca precisa de %d pilas para a aliança. Faltam %d.)" % [preco, preco - jogo.pilas])
		return
	jogo.pilas -= preco
	A.pedir_casamento(jogo.dia)
	jogo.familia._rodar(jogo.familia.cena_pedido(p, A.dia_do_casamento()))

## Fala de uma pessoa com botões (usado pelas atividades).
func _fala(id: String, nome: String, texto: String, bts: Array = []) -> void:
	jogo.paineis.conversa(id, nome, texto, bts + [["Até mais" if bts.is_empty() else "Agora não", func(): pass]])

func _energia(n: float) -> void:
	jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + n)

func _pagar(n: int) -> bool:
	if jogo.pilas < n:
		jogo.hud.aviso("Faltam %d pilas." % (n - jogo.pilas))
		return false
	jogo.pilas -= n
	return true

## Faz a ação de um ponto ou pessoa. Devolve false se o F deve seguir (ex.: vara na água).
## Balcões onde a pessoa que atende também conversa (amizade): primeiro a conversa, com o balcão num botão.
const BALCAO := {"hospital": ["medica", "Dra. Helena"], "loja:farmacia": ["farmaceutica", "Dona Lúcia"]}
func fazer(ac: String, nome := "", direto := false) -> bool:
	if not direto and BALCAO.has(ac) and not jogo.cena.ativa:
		var b: Array = BALCAO[ac]
		var p: Dictionary = jogo.amizade.pessoa(b[1])
		if not p.is_empty() and not p.get("falas", []).is_empty():
			conversar({"id": b[0], "nome": b[1], "falas": p.falas, "acao": ac})
			return true
	if ac == "isadora":
		if jogo.dia < 113:
			jogo.hud.aviso("A mesa do fundo está vazia. O posto novo ainda não tem cabo.")
			return true
		var pi: Dictionary = jogo.amizade.pessoa("Cabo Isadora")
		conversar({"id": "isadora", "nome": "Cabo Isadora", "falas": pi.falas, "acao": "isadora_nada"})
		return true
	if ac.begins_with("erv:"):
		return jogo.ervateira.fazer(ac.substr(4))
	if ac.begins_with("mina:"):
		return mina.agir(ac.substr(5))
	if ac.begins_with("loja:"):
		if jogo.historia.na_loja(ac.substr(5)):
			return true
		jogo.paineis.loja(ac.substr(5))
		return true
	if acampamento.fazer(ac):
		return true
	if ac.begins_with("sair:"):
		jogo.lugares.sair_por(ac.substr(5))
		return true
	match ac:
		"peixaria", "ervas":
			var aberto := _h24() >= 6.0 and _h24() < 20.0
			if aberto:
				jogo.paineis.loja(ac)
			else:
				jogo.hud.aviso("Fechado. Abre às 6h.")
		"encomendas":
			_sortear_encomendas()
			jogo.paineis.encomendas()
		"moer":
			_moer()
		"ferreiro":
			jogo.paineis.ferreiro()
		"hospital":
			_hospital()
		"leito":
			_leito()
		"delegado":
			_delegado()
		"escola":
			_escola()
		"museu":
			_museu()
		"festa":
			festas.abrir()
		"churrasco":
			_churrasco()
		"laco":
			_laco()
		"dancar":
			_dancar()
		"igreja":
			_uma_vez("igreja", 5, 10, "O Juca acendeu uma vela pelo avô. Saiu mais leve. +10 de energia.", "A vela de hoje já está acesa.")
		"cascata":
			_uma_vez("cascata", 0, 20, "Água gelada no rosto! +20 de energia.", "O Juca já se refrescou hoje. Dá para pescar no poço com a vara.")
		"farol":
			if _uma_vez("farol", 0, 10, "Lá de cima dá para ver a lagoa inteira, a vila e até o umbu do avô. +10 de energia.", "O Juca já subiu hoje. Oitenta e dois degraus, uma vez por dia chega."):
				jogo.set_zoom(.5)   # a vista lá de cima
		"coreto":
			if Calendario.semana(jogo.dia).to_lower().begins_with("domingo") and _h24() >= 14 and _h24() < 20:
				_uma_vez("coreto", 0, 15, "A banda tocou um dobrado e a praça inteira bateu palma. +15 de energia.", "A banda já tocou para o Juca hoje.")
			else:
				jogo.hud.aviso("O coreto está quieto. A banda toca no domingo, das 14h às 20h.")
		"chafariz":
			_chafariz()
		"pesca_funda":
			if jogo.item_na_mao() == "vara":
				return false
			jogo.hud.aviso("Aqui é fundo: com a vara na mão, dá tainha e, com sorte, dourado.")
		_:
			return false
	return true

func _uma_vez(k: String, preco: int, en: float, ok: String, ja: String) -> bool:
	if hoje.has(k):
		jogo.hud.aviso(ja)
		return false
	if preco > 0 and not _pagar(preco):
		return false
	hoje[k] = true
	_energia(en)
	jogo._acao("usar_item" if k == "cascata" else "interagir", "")
	jogo.hud.aviso(ok)
	return true

func _chafariz() -> void:
	if hoje.has("chafariz"):
		jogo.hud.aviso("Um pedido por dia, senão a sorte enjoa.")
		return
	if not _pagar(1):
		return
	hoje["chafariz"] = true
	jogo._acao("jogar", "")
	if jogo.sorteio.randf() < .15:
		jogo.pilas += 30
		jogo.hud.aviso("Plim! No fundo do chafariz tinha 30 pilas esquecidas.")
	else:
		jogo.hud.aviso("Plim! O Juca pensou na lavoura cheia.")

# ---------------------------------------------------------------- vila
func _moer() -> void:
	var n: int = jogo.contar("trigo") / 2
	if n < 1:
		_fala("padeira", "Dona Neusa", "Me traz trigo da tua lavoura: a cada 2 feixes eu te devolvo 1 pão quentinho.")
		return
	_fala("padeira", "Dona Neusa", "Que trigo lindo! Troco %s por %s." % [Itens.plural("trigo", n * 2), Itens.plural("pao", n)], [["Trocar", func():
		if not jogo.cabe("pao"):
			jogo.hud.aviso("A mochila está cheia.")
			return
		jogo.gastar("trigo", n * 2)
		jogo.guardar("pao", n)
		jogo.hud.aviso("+%s" % Itens.plural("pao", n))]])

const CONSULTA := 40
const VACINA := 120
func _hospital() -> void:
	if jogo.historia.tentar("falar", "Dra. Helena"):
		return
	var bts: Array = [["Consulta (%d pilas)" % CONSULTA, func():
		if hoje.has("consulta"):
			jogo.hud.aviso("Uma consulta por dia chega. Volte amanhã.")
		elif jogo.energia >= jogo.ENERGIA_MAX:
			jogo.hud.aviso("Pressão boa, coração bom: o Juca está inteiro. Nem cobrei.")
		elif _pagar(CONSULTA):
			hoje["consulta"] = true
			jogo.energia = jogo.ENERGIA_MAX
			jogo.hud.aviso("Soro, vitamina e meia hora de prosa: energia cheia!")]]
	if vacina_ate < jogo.dia:
		bts.append(["Vacina (%d pilas)" % VACINA, func():
			if _pagar(VACINA):
				vacina_ate = jogo.dia + 13
				jogo.hud.aviso("Vacinado! Por 14 dias o trabalho cansa 20% menos.")])
	var t := "Como vai essa saúde, Juca? A consulta devolve a energia toda. "
	t += ("A tua vacina vale por mais %d dia%s." % [vacina_ate - jogo.dia + 1, "" if vacina_ate == jogo.dia else "s"]) if vacina_ate >= jogo.dia else "A vacina da gripe te deixa mais disposto: por 14 dias, o trabalho cansa 20% menos."
	_fala("medica", "Dra. Helena", t, bts)

## Quanto o trabalho cansa (main.cansar).
func esforco() -> float:
	return .8 if vacina_ate >= jogo.dia else 1.0

func _leito() -> void:
	if jogo.energia >= jogo.ENERGIA_MAX:
		jogo.hud.aviso("O Juca está inteiro: não precisa deitar.")
		return
	jogo.hud.perguntar("Descansar?", "Deitar uma hora no leito devolve 20 de energia.", [["Descansar", func():
		jogo.clock_m += 60.0
		_energia(20)
		jogo.hud.aviso("Descansou uma hora. +20 de energia.")], ["Agora não", func(): pass]])

func _delegado() -> void:
	if jogo.historia.tentar("falar", "Delegado Peixoto"):
		return
	const N := "Delegado Peixoto"
	if caso.is_empty():
		if hoje.has("caso"):
			_fala("delegado", N, "Por hoje a vila está em paz. Amanhã alguém perde outra coisa, pode apostar.")
			return
		var r: RandomNumberGenerator = jogo.sorteio
		var ids: Array = ESCONDERIJOS.keys()
		var lugar: String = ids[r.randi() % ids.size()]
		var p: Array = PERDIDOS[r.randi() % PERDIDOS.size()]
		var pg: int = 60 + jogo.lugares.minutos("vila", lugar) * 3 if lugar != "vila" else 60
		var onde: String = jogo.lugares.INFO[lugar].nome if lugar != "vila" else "aqui na vila mesmo"
		_fala("delegado", N, "%s perdeu %s. Foi visto por último: %s. Achando, a recompensa é de %d pilas." % [p[1], p[0], onde, pg], [["Aceitar o caso", func():
			caso = {"lugar": lugar, "k": _chave_achado(lugar, r.randi() % 3), "coisa": p[0], "dona": p[1], "paga": pg, "achou": false}
			hoje["caso"] = true
			jogo.lugares._mostrar_coletas()
			jogo.hud.aviso("Caso aceito: procure %s em %s." % [p[0], onde.replace("aqui na vila mesmo", "algum canto da vila")])]])
	elif caso.achou:
		var pg: int = caso.paga
		jogo.pilas += pg
		casos += 1
		_fala("delegado", N, "Olha só, %s de %s! Bom trabalho, detetive. Aqui estão as tuas %d pilas. Já são %d caso%s resolvido%s." % [caso.coisa, caso.dona, pg, casos, "" if casos == 1 else "s", "" if casos == 1 else "s"])
		caso = {}
	else:
		_fala("delegado", N, "Ainda nada? Procura %s de %s: %s. Costuma brilhar no chão, longe do caminho." % [caso.coisa, caso.dona, jogo.lugares.INFO[caso.lugar].nome],
			[["Largar o caso", func():
				caso = {}
				jogo.lugares._mostrar_coletas()]])

## As chaves dos esconderijos vêm depois da coleta do lugar (lugares._montar_gente).
func _chave_achado(lugar: String, i: int) -> String:
	var dd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/lugar_%s.json" % lugar))
	return "achado%d" % ((dd.coleta as Array).size() + i)

func _escola() -> void:
	const N := "Professora Marlene"
	if _h24() < 7.5 or _h24() >= 17.5:
		jogo.hud.aviso("A escola fechou. Aula das 7h30 às 17h30.")
		return
	if hoje.has("escola"):
		_fala("professora", N, "A pergunta de hoje já foi. Amanhã tem outra!")
		return
	var p: Array = PERGUNTAS[jogo.dia % PERGUNTAS.size()]
	var certa: String = p[1][0]
	var ops: Array = p[1].duplicate()
	for k in jogo.dia % 3:
		ops.push_back(ops.pop_front())
	var bts: Array = []
	for o in ops:
		bts.append([o, func():
			hoje["escola"] = true
			if o == certa:
				jogo.pilas += 20
				_fala("professora", N, "Isso mesmo: %s! Toma 20 pilas da caixinha da escola, para o teu caderno." % certa.to_lower())
			else:
				_fala("professora", N, "Quase! A resposta certa é: %s. Amanhã tem outra pergunta." % certa.to_lower())])
	jogo.paineis.conversa("professora", N, p[0], bts)

func _sortear_encomendas() -> void:
	if _dia_encomendas == jogo.dia:
		return
	_dia_encomendas = jogo.dia
	encomendas.clear()
	var r := RandomNumberGenerator.new()
	r.seed = hash(jogo.dia * 7919 + 13)
	var itens := PEDIDOS.duplicate()
	var quem := VIZINHOS.duplicate()
	for k in 3:
		var p: Array = itens.pop_at(r.randi() % itens.size())
		var v: Array = quem.pop_at(r.randi() % quem.size())
		var n := r.randi_range(p[1], p[2])
		encomendas.append({"quem": v[0], "frase": v[1], "item": p[0], "n": n, "paga": int(ceil(n * int(Itens.ITENS[p[0]].venda) * PAGA_ENCOMENDA / 5.0)) * 5, "feita": false})

func entregar(i: int) -> String:
	var e: Dictionary = encomendas[i]
	if e.feita:
		return "Já entregue."
	if jogo.contar(e.item) < int(e.n):
		return "Faltam %s." % Itens.plural(e.item, int(e.n) - jogo.contar(e.item))
	jogo.gastar(e.item, int(e.n))
	jogo.pilas += int(e.paga)
	e.feita = true
	return "Entregue! %s pagou %d pilas." % [e.quem, int(e.paga)]

# ---------------------------------------------------------------- lojas
func preco_de_compra(loja: String, id: String) -> int:
	return int(round(int(Itens.ITENS[id].get("venda", 0)) * float(LOJAS[loja].taxa)))

## O que está na mochila e a loja compra: [[id, quantos], ...].
func para_vender(loja: String) -> Array:
	var l: Dictionary = LOJAS[loja]
	var r: Array = []
	for v in jogo.mochila:
		if v == null:
			continue
		var it: Dictionary = Itens.ITENS[v.id]
		if it.has("venda") and (it.tipo in l.get("compra", []) or v.id in l.get("compra_ids", [])) and not r.any(func(x): return x[0] == v.id):
			r.append([v.id, jogo.contar(v.id)])
	return r

func vender(loja: String, id: String, n: int) -> String:
	n = mini(n, jogo.contar(id))
	if n < 1:
		return "Não tem mais."
	var t := preco_de_compra(loja, id) * n
	jogo.gastar(id, n)
	jogo.pilas += t
	jogo.ervateira.vendeu(id, n)
	if loja == "armazem":
		jogo.ervateira.abasteceu(id, n)
	return "Vendeu %s por %d pilas." % [Itens.plural(id, n), t]

## Erva nova na cuia (Dona Iara): os mates do dia começam de novo.
func erva_nova() -> String:
	if int(jogo.mates) == 0:
		return "A erva da tua cuia ainda está boa: nenhum mate tomado hoje."
	if hoje.has("erva_nova"):
		return "Uma erva nova por dia: mate demais tira o sono."
	if jogo.pilas < int(LOJAS.ervas.erva_nova):
		return "Faltam %d pilas." % (int(LOJAS.ervas.erva_nova) - jogo.pilas)
	jogo.pilas -= int(LOJAS.ervas.erva_nova)
	hoje["erva_nova"] = true
	jogo.mates = 0
	return "Cuia cevada com erva nova: mais %d mates hoje." % int(Itens.MATE.por_dia)

## Remédio de bicho na mão (bichos.tratar): anima o bicho de uma vez.
func dar_remedio(b: Dictionary) -> void:
	if hoje.has("remedio_" + b.nome):
		jogo.hud.aviso("%s já tomou remédio hoje." % b.nome)
		return
	hoje["remedio_" + b.nome] = true
	jogo._acao("interagir", "", func():
		jogo.gastar("remedio", 1)
		b.amizade = mini(int(Itens.AMIZADE.max), int(b.amizade) + 100)
		jogo.bichos._soltar_coracao(b.a.o.position)
		jogo.hud.aviso("%s tomou o remédio e ficou bem disposto. Meio coração a mais de amizade." % b.nome))

# ---------------------------------------------------------------- CTG
const CHURRASCO := 30
func _churrasco() -> void:
	const N := "Seu Gaudério"
	if _h24() < 10.0:
		_fala("assador", N, "Calma, tchê: a costela entrou no fogo de madrugada. Lá pelas dez está no ponto.")
		return
	if hoje.has("churrasco"):
		_fala("assador", N, "Já repetiu hoje! Amanhã tem mais costela.")
		return
	var preco := 0 if tem_baile() or jogo.metas.cena.festa_em("ctg") != "" else CHURRASCO
	_fala("assador", N, "Costela no ponto, salsichão e pão com alho. %s Devolve 80 de energia." % ("Hoje é por conta da casa!" if preco == 0 else "São %d pilas." % preco), [["Comer", func():
		if preco > 0 and not _pagar(preco):
			return
		hoje["churrasco"] = true
		_energia(80)
		jogo._acao("usar_item", "")
		jogo.hud.aviso("Bah, que churrasco! +80 de energia.")]])

func _dancar() -> void:
	if not tem_baile():
		_fala("prenda_azul", "Anita", "O baile é no sábado, das sete da noite até as duas. Hoje a pista descansa.")
		return
	if hoje.has("baile"):
		_fala("prenda_azul", "Anita", "Já gastei a sola contigo hoje! Sábado que vem tem mais.")
		return
	_fala("prenda_azul", "Anita", "Tio Nestor puxou uma vaneira! Me concede esta dança?", [["Dançar", func():
		hoje["baile"] = true
		_energia(30)
		jogo.pl.f = -PI / 2
		jogo._acao("comemorar", "", Callable(), 3.2)
		var ganhou := ""
		if jogo.cabe("cuca"):
			jogo.guardar("cuca", 1)
			ganhou = " A turma aplaudiu e a Marisa deu uma cuca."
		jogo.hud.aviso("O Juca dançou até suar a camisa! +30 de energia.%s" % ganhou)]])

const LACO_ENTRADA := 15
const LACO_VEZES := 3
const LACO_PREMIO := [0, 15, 45, 120]
func _laco() -> void:
	const N := "Laurindo"
	if _h24() < 8.0 or _h24() >= 19.0:
		jogo.hud.aviso("A cancha fecha de noite. Volte entre 8h e 19h.")
		return
	var feitas := int(hoje.get("laco", 0))
	if feitas >= LACO_VEZES:
		_fala("peao", N, "Teu braço já laçou o que tinha para hoje. Amanhã a vaquinha te espera.")
		return
	_fala("peao", N, "Três armadas por %d pilas. Solta o laço quando a marca passar no verde. Acertou uma, %d pilas; duas, %d; as três, %d!" % [LACO_ENTRADA, LACO_PREMIO[1], LACO_PREMIO[2], LACO_PREMIO[3]],
		[["Laçar", func():
			if _pagar(LACO_ENTRADA):
				hoje["laco"] = feitas + 1
				var c: Array = jogo.lugares.d.laco
				jogo.lugares._por_juca(jogo.lugares.origem.x + c[0], jogo.lugares.origem.y + c[1], 0.0)
				jogo.paineis.laco()]])

func fim_do_laco(acertos: int) -> void:
	var p: int = LACO_PREMIO[clampi(acertos, 0, 3)] * (2 if jogo.metas.cena.festa_em("ctg") in ["rodeio", "chula", "cavalo"] else 1)
	jogo.pilas += p
	if acertos == 3:
		jogo._acao("comemorar", "")
	jogo.hud.aviso(["Nenhuma armada pegou. A vaquinha até piscou.", "Uma armada certa: %d pilas." % p, "Duas de três! %d pilas." % p, "As três, tchê! Prêmio de %d pilas e chapéu para cima!" % p][clampi(acertos, 0, 3)])

# ---------------------------------------------------------------- Missões
const PAGA_RELIQUIA := 60
const PREMIO_RELIQUIAS := 400
func _museu() -> void:
	const N := "Dona Cacilda"
	var n := _na_mao()
	if n == 0:
		var g := reliquias.size()
		_fala("professora", N, "As cinco relíquias estão em casa, graças a ti. O museu te agradece todos os dias." if g >= 5 else "Faltam %d das cinco relíquias. Procura nas ruínas: dentro da nave, atrás dos muros e perto da arcada velha." % (5 - g))
		return
	for i in reliquias:
		reliquias[i] = "museu"
	var t := n * PAGA_RELIQUIA
	var fim := reliquias.size() >= 5
	if fim:
		t += PREMIO_RELIQUIAS
	jogo.pilas += t
	_por_reliquias()
	_fala("professora", N, "Que achado! Limpei e pus no pedestal. O museu te paga %d pilas.%s" % [t, " E com as cinco reunidas, o prêmio de %d está aí no meio!" % PREMIO_RELIQUIAS if fim else ""])

## Relíquias entregues em cima dos pedestais da sala.
func _por_reliquias() -> void:
	var s: Node3D = jogo.interiores._salas.get("museu")
	if s == null:
		return
	for i in reliquias:
		if reliquias[i] == "museu" and s.get_node_or_null("Reliquia%d" % i) == null:
			var mi := MeshInstance3D.new()
			mi.name = "Reliquia%d" % i
			mi.mesh = jogo.lugares._malha_glb("reliquia")
			mi.position = Vector3(1.5 + int(i) * 1.25, .89, .75)
			mi.scale = Vector3.ONE * 1.05
			s.add_child(mi)

# ---------------------------------------------------------------- pesca
## Peixes do lugar onde o Juca está (main.pescar): vazio usa a tabela do sítio.
func peixes() -> Array:
	match jogo.lugares.ativo:
		"lagoa":
			for q in jogo.lugares.d.coisas:
				if q.get("acao", "") == "pesca_funda" and Vector2(jogo.pl.x - jogo.lugares.origem.x - q.x, jogo.pl.z - jogo.lugares.origem.y - q.z).length() < 3.2:
					return [["tainha", .32], ["jundia", .22], ["lambari", .16], ["dourado", .09]]
			return [["lambari", .42], ["jundia", .16], ["tainha", .12]]
		"mata":
			return [["lambari", .38], ["jundia", .24], ["traira", .13]]
		"acampamento":   # o Guaíba
			return [["lambari", .36], ["jundia", .24], ["traira", .1], ["tainha", .08]]
	return []

# ---------------------------------------------------------------- dia e salvar
func nova_manha() -> void:
	hoje.clear()
	mina.nova_manha()
	colhidos.clear()

func liberar() -> Array:
	var r: Array = []
	for id in jogo.lugares.INFO:
		visitados[id] = true
	if mina.fundo < Mina.MAX_ANDAR:
		mina.fundo = Mina.MAX_ANDAR
		mina._cache.clear()
		r.append("elevador da mina")
	r.append_array(festas.liberar())
	if acampamento.liberar():
		r.append("passaporte dos piquetes")
	if reliquias.size() < 5:
		for i in 5:
			if not reliquias.has(i):
				reliquias[i] = "museu"
		_por_reliquias()
		if jogo.lugares.ativo != "":
			jogo.lugares._mostrar_coletas()
		r.append("relíquias das Missões")
	return r

func coletar() -> Dictionary:
	var rl := {}
	for i in reliquias:
		rl[str(i)] = reliquias[i]
	return {"visitados": visitados.keys(), "hoje": hoje, "colhidos": colhidos.keys(), "encomendas": encomendas, "dia_encomendas": _dia_encomendas,
		"caso": caso, "casos": casos, "reliquias": rl, "vacina_ate": vacina_ate, "metas": jogo.metas.coletar(), "festas": festas.coletar(), "mina": mina.coletar(), "acampamento": acampamento.coletar()}

func restaurar(d: Dictionary) -> void:
	for k in d.get("visitados", []):
		visitados[str(k)] = true
	hoje = d.get("hoje", {})
	for k in d.get("colhidos", []):
		colhidos[str(k)] = true
	encomendas = d.get("encomendas", [])
	_dia_encomendas = int(d.get("dia_encomendas", 0))
	caso = d.get("caso", {})
	casos = int(d.get("casos", 0))
	vacina_ate = int(d.get("vacina_ate", 0))
	jogo.metas.restaurar(d.get("metas", {}))
	mina.restaurar(d.get("mina", {}))
	acampamento.restaurar(d.get("acampamento", {}))
	festas.restaurar(d.get("festas", {}) if d.get("festas") is Dictionary else {})
	for k in d.get("reliquias", {}):
		reliquias[int(k)] = str(d.reliquias[k])
