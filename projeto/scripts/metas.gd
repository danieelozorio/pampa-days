extends Node
## Motivos para voltar ao jogo: metas do dia, caderno do avô (cartas que se abrem aos poucos),
## marcos e álbum de coisas já obtidas. Nada se perde por ficar fora: meta do dia que passou
## só deixa de valer, e as cartas e o álbum nunca somem. Tecla N abre o caderno.
## O resto do jogo só avisa por jogo.guardar (metas.ganhou); o que dá para ler do estado
## (carinho, mate, consertos, dia) é conferido a cada meio segundo.

const FESTA_CENA := preload("res://scripts/festa_cena.gd")
const PEIXES := ["lambari", "jundia", "traira", "tainha", "dourado"]
const BONUS_REDONDO := 60
const SEMANA_REDONDA := 250   # a cada 7 dias redondos
## Cartas do avô: id, título, o que abre, recompensa em pilas, texto e dica da próxima.
const MARCOS := [
	{"id": "colheita", "titulo": "A primeira colheita", "pilas": 40, "dica": "colher qualquer coisa da roça",
		"carta": "Guri, se tu lês isto é porque a terra te deu o primeiro fruto. Não repara se saiu torto, o meu primeiro também saiu. A terra perdoa quem volta no outro dia, e é só isso que ela pede."},
	{"id": "ponte", "titulo": "A ponte de volta", "pilas": 150, "dica": "consertar a ponte do arroio",
		"carta": "Levantei aquela ponte no ano em que tu nasceste. Tua avó atravessou ela contigo no colo, de poncho, debaixo de garoa. Se tá de pé de novo, o sítio inteiro volta a ficar ao teu alcance."},
	{"id": "galinheiro", "titulo": "Cantoria de madrugada", "pilas": 100, "dica": "consertar o galinheiro",
		"carta": "Galinha boa é a que sai de manhã e volta sozinha ao entardecer. Cuida do galinheiro que ele cuida do teu café. Ovo mexido com mate amargo, bah, não existe começo de dia melhor."},
	{"id": "primeiro_peixe", "titulo": "Peixe do arroio", "pilas": 60, "dica": "pescar o primeiro peixe",
		"carta": "Aprendi a esperar com a sanga. Tu jogas a linha, respiras fundo e deixa o dia passar por perto. O peixe é o de menos, guri. O bom é o silêncio."},
	{"id": "amigo_bicho", "titulo": "Um amigo de quatro patas", "pilas": 120, "dica": "chegar a 3 corações de amizade com um bicho ou cão",
		"carta": "Bicho sabe quando alguém gosta dele, não adianta fingir. Um agrado por dia vale mais que um balde de milho de vez em quando. Foi assim que o Pingo me adotou."},
	{"id": "semana", "titulo": "Uma semana de lida", "pilas": 80, "dica": "completar uma semana no sítio",
		"carta": "Sete dias seguidos de lida cansam, eu sei. Mas repara como o sítio já tem outra cara. Senta no degrau, toma um mate e olha a roça. Isso aí foi tu que fez."},
	{"id": "chiqueiro", "titulo": "Casa de porco limpa", "pilas": 100, "dica": "consertar o chiqueiro",
		"carta": "Porco é mais esperto do que dizem. Dá palha limpa e ele te agradece com cogumelo do mato. Tua avó nunca acreditou nisso até ver com os próprios olhos."},
	{"id": "celeiro", "titulo": "O celeiro de pé", "pilas": 150, "dica": "consertar o celeiro",
		"carta": "O celeiro foi o primeiro que levantei, antes de ti. Cada tábua tem um dia de serviço meu. Agora tem um dia teu também, e isso é o que faz de um galpão uma querência."},
	{"id": "vila", "titulo": "Um dia na Vila", "pilas": 80, "dica": "ir até a Vila do Pampa",
		"carta": "Vai na vila de vez em quando. Toma um café na padaria, conversa com o Ataliba no bolicho. Sítio sem vizinho é só um pedaço de chão, guri."},
	{"id": "estacao", "titulo": "Uma estação inteira", "pilas": 200, "dica": "viver uma estação inteira (28 dias)",
		"carta": "Quatro estações e a roça pede quatro coisas diferentes. Quem aprende a ouvir o tempo nunca mais fica sem o que fazer. Se geou cedo, é porque o inverno avisou."},
	{"id": "mil", "titulo": "Mil pilas no bolso", "pilas": 150, "dica": "juntar 1000 pilas",
		"carta": "Dinheiro é só ferramenta. Guarda pro que importa: o conserto que falta, o bicho que chega, a festa com a vizinhança. O resto é fumaça de fogo de chão."},
	{"id": "album", "titulo": "Um sítio cheio de coisas", "pilas": 150, "dica": "juntar 12 coisas diferentes no álbum",
		"carta": "Um dia fiz a lista de tudo o que o sítio já tinha me dado. Era mais do que eu imaginava. Tu também vais ter uma lista assim, e vai achar graça de cada linha."},
	{"id": "tudo_consertado", "titulo": "O sítio de pé", "pilas": 400, "dica": "consertar todas as construções",
		"carta": "Se consertaste tudo, já posso descansar sossegado. Tu não só voltaste, guri: tu ficaste. Tua avó deve estar orgulhosa, e eu também, onde eu estiver."},
	{"id": "ano", "titulo": "Um ano de Pampa Days", "pilas": 500, "dica": "completar um ano no sítio",
		"carta": "Se passou um ano, já não és o rapaz que chegou de mala na mão. És o dono da querência. Foi uma honra te deixar isto. Agora vai, que a lida não espera."},
	{"id": "ctg", "titulo": "Noite no CTG", "pilas": 100, "dica": "ir até o CTG",
		"carta": "Meu pai me levou ao CTG quando eu tinha a tua idade. Entrei de bombacha emprestada e saí de gaita no ombro. Vai lá, guri, o fogo de chão é a melhor escola."},
	{"id": "mata", "titulo": "Mata da Cascata", "pilas": 100, "dica": "visitar a Mata da Cascata",
		"carta": "Na mata tem erva, pinhão e silêncio. Respeita o que é do mato e leva só o que precisa. A Iara sabe mais de erva-mate do que qualquer livro."},
	{"id": "lagoa", "titulo": "Água grande", "pilas": 100, "dica": "visitar a Lagoa dos Barros",
		"carta": "A lagoa me ensinou que o horizonte também pode ser plano. Senta no trapiche de tardezinha, quando a tainha sobe. É hora de mate e de prosa."},
	{"id": "missoes", "titulo": "Pedras antigas", "pilas": 120, "dica": "visitar as Ruínas das Missões",
		"carta": "Antes de nós, outros trabalharam essa terra e deixaram seus vasos debaixo dela. A gente é só mais um capítulo. Trata o chão com respeito."},
	{"id": "acampamento", "titulo": "Setembro no parque", "pilas": 120, "dica": "visitar o Acampamento Farroupilha",
		"carta": "Uma vez levei tua avó ao acampamento, em Porto Alegre. Era tanto fogo de chão que parecia que o Rio Grande inteiro tinha ido almoçar junto. Vai com fome, guri, e volta com amigos."},
	{"id": "leite", "titulo": "Leite da manhã", "pilas": 80, "dica": "recolher o primeiro leite",
		"carta": "Tirar leite cedinho é conversa com a vaca. Fala baixo, aquece a mão e ela te dá o dobro. Sempre foi assim, guri."},
	{"id": "la", "titulo": "Lã e tesoura", "pilas": 80, "dica": "tosquiar a primeira ovelha",
		"carta": "O poncho que tua avó te tricotou tem lã das nossas ovelhas. Cada novelo guarda um verão. Tosquia com calma que a ovelha sente o tremor da mão."},
	{"id": "dourado", "titulo": "O dourado da lagoa", "pilas": 150, "dica": "pescar um dourado",
		"carta": "Dourado fisgado é causo pra contar a vida inteira. Se pegaste um, já podes dizer que tens história de pescador. Só não aumenta o tamanho, que o povo da vila confere."},
	{"id": "casa2", "titulo": "A casa maior", "pilas": 250, "dica": "reformar a casa pela primeira vez",
		"carta": "Sempre quis alargar aquela cozinha para caber a família toda no inverno. Se a reforma saiu, bota o fogão a lenha para acender. Casa cheia aquece mais."},
	{"id": "cinco_coracoes", "titulo": "Amizade de verdade", "pilas": 200, "dica": "chegar a 5 corações com um bicho ou cão",
		"carta": "Cinco corações não se compra com ração. Compra-se com paciência, mate e bom dia dito todo santo dia. Tu mereces esse bichinho."},
	{"id": "redondos7", "titulo": "Semana redonda", "pilas": 150, "dica": "fazer as 3 metas em 7 dias",
		"carta": "Quem faz um pouquinho todo dia, no fim do ano fez muito. Eu aprendi isso da pior maneira: deixando para a semana que vem."},
	{"id": "album25", "titulo": "Álbum cheio", "pilas": 250, "dica": "juntar 25 coisas diferentes no álbum",
		"carta": "Vinte e cinco coisas diferentes! Quando eu tinha a tua idade eu não sabia que o sítio dava tanta coisa. Tu estás conhecendo a querência por dentro e por fora."},
	{"id": "primeira_festa", "titulo": "Fita no peito", "pilas": 200, "dica": "ganhar a fita de uma festa",
		"carta": "A primeira fita da festa eu guardei numa lata de bolacha. Ainda deve estar no armário do quarto. Festa faz parte da lida, guri: quem não festeja esquece por que trabalha."},
	{"id": "quatro_festas", "titulo": "Ano de festas", "pilas": 500, "dica": "participar das 12 festas do ano",
		"carta": "De saco, laço, pinhão e gaita: tu fechaste o ano de festas como povo do Pampa. Só falta eu estar aí para brindar contigo. Brinda por mim, filho."},
	{"id": "dez_mil", "titulo": "Dez mil pilas", "pilas": 400, "dica": "juntar 10 000 pilas",
		"carta": "Dez mil é muito dinheiro, mas olha o que o sítio te devolveu antes dele: companhia, rotina, o gosto do mate. Gasta com juízo e com um pouco de alegria."},
	{"id": "dois_anos", "titulo": "Dois anos de querência", "pilas": 800, "dica": "completar dois anos no sítio",
		"carta": "Dois anos! Tua avó já te vê como o homem da casa, e eu como o campeiro que eu queria ter sido. Vai em frente, o campo é teu. Do teu avô, com saudade."},
]

var jogo: Node
## As festas do ano (festas.gd, em jogo.atividades): calendário e jogos. Os enfeites ficam em festa_cena.gd.
var festas: Node:
	get: return jogo.atividades.festas
var cena: Node              # enfeites e gente das festas na Vila e no CTG (festa_cena.gd)
var hoje: Array = []        # metas de hoje: {tipo, item, alvo, prog, pilas, texto, pago}
var dia_meta := 0
var ontem: Array = []       # tipo+item das metas de ontem (não repete na manhã seguinte)
var redondos := 0           # dias em que fez as 3 metas
var marcos := {}            # id -> dia em que abriu
var lidas := {}             # id -> true
var album := {}             # item -> total já guardado
var _tempo := 0.0
var _legado := false       # save de antes das metas: o que já foi feito abre as cartas sem pagar de novo

func iniciar(j: Node) -> void:
	jogo = j
	cena = FESTA_CENA.new()
	cena.name = "FestaCena"
	add_child(cena)
	cena.iniciar(j)
	sortear()

func _process(dt: float) -> void:
	_tempo += dt
	if _tempo < .5 or jogo == null or jogo.dormindo:
		return
	_tempo = 0.0
	if _legado:
		_legado = false
		_abrir_o_que_ja_foi()
	_conferir()

# ---------------------------------------------------------------- metas do dia
## Metas possíveis hoje, conforme o que o jogador já tem (sempre tem pelo menos 3).
func _possiveis() -> Array:
	var r: Array = []
	var est: int = Calendario.estacao_idx(jogo.dia)
	for c in Itens.CULTURAS:
		if Calendario.cultura_serve(c, est):
			var it: String = Itens.CULTURAS[c].item
			var n: int = 2 + (int(jogo.dia) + it.length()) % 4
			r.append({"tipo": "colher", "item": it, "alvo": n, "pilas": 15 * n + 10, "texto": "Colher %s" % Itens.plural(it, n)})
	r.append({"tipo": "mate", "item": "", "alvo": 2, "pilas": 30, "texto": "Tomar 2 mates na cuia"})
	if jogo.limpeza != null and not jogo.limpeza.lista.is_empty():
		r.append({"tipo": "lenha", "item": "lenha", "alvo": 3, "pilas": 50, "texto": "Juntar 3 feixes de lenha"})
		r.append({"tipo": "pedra", "item": "pedra", "alvo": 3, "pilas": 50, "texto": "Juntar 3 pedras"})
	if jogo.obras.feitos.has("ponte") or jogo.contar("lenha") >= 1:
		r.append({"tipo": "tabua", "item": "tabua", "alvo": 2, "pilas": 45, "texto": "Serrar 2 tábuas na bancada do avô"})
	var bichos := _amigos()
	if bichos > 0:
		var n := mini(3, bichos)
		r.append({"tipo": "carinho", "item": "", "alvo": n, "pilas": 25 * n,
			"texto": "Fazer carinho em %d bicho%s" % [n, "" if n == 1 else "s"]})
	var prod := {}
	for b in jogo.bichos.lista:
		prod[{"galinha": "ovo", "vaca": "leite", "ovelha": "la", "porco": "cogumelo"}.get(str(b.tipo), "")] = true
	for it in prod:
		if it != "":
			r.append({"tipo": "produto", "item": it, "alvo": 2, "pilas": 55, "texto": "Recolher %s" % Itens.plural(it, 2)})
	if jogo.contar("vara") > 0:
		r.append({"tipo": "pesca", "item": "", "alvo": 2, "pilas": 60, "texto": "Pescar 2 peixes"})
	if _obras_feitas() < Itens.CONSERTOS.size() + 4:
		r.append({"tipo": "obra", "item": "", "alvo": 1, "pilas": 120, "texto": "Terminar um conserto ou uma reforma"})
	var vis: Dictionary = jogo.atividades.visitados
	for id in ["vila", "mata", "lagoa", "missoes", "ctg", "acampamento"]:
		if id == "vila" or vis.has("vila"):   # só sugere ir longe depois de conhecer a Vila
			var nome: String = jogo.lugares.INFO[id].nome
			r.append({"tipo": "visita", "item": id, "alvo": 1, "pilas": 70, "texto": "Visitar: %s" % nome})
	if vis.has("ctg"):
		r.append({"tipo": "festa", "item": "churrasco", "alvo": 1, "pilas": 50, "texto": "Comer o churrasco do CTG"})
		r.append({"tipo": "festa", "item": "laco", "alvo": 1, "pilas": 70, "texto": "Tentar o tiro de laço no CTG"})
		if jogo.atividades.tem_baile() or Calendario.semana(jogo.dia).to_lower().contains("bado"):
			r.append({"tipo": "festa", "item": "baile", "alvo": 1, "pilas": 90, "texto": "Dançar no baile do CTG"})
	return r

func _obras_feitas() -> int:
	var n := 0
	for id in Itens.CONSERTOS:
		n += 1 if jogo.obras.feitos.has(id) else 0
	for id in jogo.obras.niveis:
		n += int(jogo.obras.niveis[id]) - 1
	return n

## Meio de jogo paga mais: as metas valem até o triplo lá pelo dia 120.
func fator() -> float:
	return 1.0 + minf(2.0, float(jogo.dia) / 60.0)

func _paga(p: int) -> int:
	return int(round(p * fator() / 5.0)) * 5

func sortear() -> void:
	dia_meta = jogo.dia
	var pool := _possiveis()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * jogo.dia + 13
	hoje.clear()
	var tipos := {}
	var guardadas: Array = []   # ficam de reserva se faltar variedade
	var fh: Dictionary = festas.de_dia(jogo.dia)
	if not fh.is_empty():
		hoje.append({"tipo": "festa_dia", "item": fh.id, "alvo": 1, "pilas": 120, "prog": 0, "pago": false, "base": 0,
			"texto": "Participar da festa: %s (%s)" % [fh.nome, fh.onde]})
		tipos["festa_dia"] = true
	while hoje.size() < 3 and not pool.is_empty():
		var m: Dictionary = pool.pop_at(rng.randi() % pool.size())
		if tipos.has(m.tipo):
			continue
		if ontem.has(m.tipo + m.item) and not guardadas.has(m):
			guardadas.append(m)   # não repete a de ontem, a não ser que não tenha outra
			continue
		tipos[m.tipo] = true
		m["prog"] = 0
		m["pago"] = false
		m["base"] = _obras_feitas()
		hoje.append(m)
	for m in guardadas:
		if hoje.size() < 3 and not tipos.has(m.tipo):
			tipos[m.tipo] = true
			m["prog"] = 0
			m["pago"] = false
			m["base"] = _obras_feitas()
			hoje.append(m)
	for m in hoje:
		m.pilas = _paga(int(m.pilas))

func _amigos() -> int:
	var n: int = jogo.bichos.lista.size()
	if jogo.caes != null:
		n += jogo.caes.caes.size()
	return n

func _carinhos_hoje() -> int:
	var n := 0
	for b in jogo.bichos.lista:
		if bool(b.get("carinho", false)):
			n += 1
	if jogo.caes != null:
		for c in jogo.caes.caes:
			if bool(c.get("carinho", false)):
				n += 1
	return n

## Chamado por jogo.guardar: tudo o que entra na mochila ou nos materiais.
func ganhou(id: String, n: int) -> void:
	if jogo == null or n <= 0:
		return
	id = ItensErva.base(id)   # as estrelas da erva dividem um cartão só
	if not album.has(id):
		album[id] = 0
		var nome: String = Itens.ITENS.get(id, {}).get("nome", id)
		if not Itens.ITENS.get(id, {}).get("tipo", "") in ["ferramenta"] and id != "cuia":
			_aviso("Novo no álbum: %s (%d de %d)" % [nome, album.size(), total_album()])
	album[id] = int(album[id]) + n
	for m in hoje:
		if m.pago:
			continue
		var serve: bool = (m.tipo in ["colher", "lenha", "pedra", "tabua", "produto"] and m.item == id) \
			or (m.tipo == "pesca" and id in PEIXES)
		if serve:
			_avancar(m, int(m.prog) + n)

## Aviso na tela; sem HUD pronto (começo do jogo, testes) fica calado.
func _aviso(t: String) -> void:
	if jogo.hud != null and jogo.hud.get("lbl_aviso") != null:
		jogo.hud.aviso(t)

func _avancar(m: Dictionary, p: int) -> void:
	p = mini(p, int(m.alvo))
	if p == int(m.prog):
		return
	m.prog = p
	if p >= int(m.alvo):
		m.pago = true
		jogo.pilas += int(m.pilas)
		_aviso("Meta cumprida: %s! +%d pilas" % [m.texto, m.pilas])
		if hoje.all(func(o): return o.pago):
			redondos += 1
			var bonus := _paga(BONUS_REDONDO)
			jogo.pilas += bonus
			if redondos % 7 == 0:
				jogo.pilas += _paga(SEMANA_REDONDA)
				jogo.get_tree().create_timer(5.6).timeout.connect(func():
					_aviso("%d dias redondos! Prêmio extra de %d pilas" % [redondos, _paga(SEMANA_REDONDA)]))
			jogo.get_tree().create_timer(2.8).timeout.connect(func():
				_aviso("Dia redondo! As 3 metas feitas: +%d pilas" % bonus))
	else:
		_aviso("%s: %d de %d" % [m.texto, p, m.alvo])

func _conferir() -> void:
	for m in hoje:
		if m.pago:
			continue
		if m.tipo == "carinho":
			_avancar(m, maxi(int(m.prog), _carinhos_hoje()))
		elif m.tipo == "mate":
			_avancar(m, maxi(int(m.prog), int(jogo.mates)))
		elif m.tipo == "festa_dia":
			if festas._tentativas(m.item) > 0:
				_avancar(m, 1)
		elif m.tipo == "visita":
			if jogo.lugares.ativo == m.item:
				_avancar(m, 1)
		elif m.tipo == "festa":
			if jogo.atividades.hoje.has(m.item):
				_avancar(m, 1)
		elif m.tipo == "obra":
			_avancar(m, maxi(int(m.prog), _obras_feitas() - int(m.get("base", 0))))
	for mc in MARCOS:
		if not marcos.has(mc.id) and _cumpriu(mc.id):
			marcos[mc.id] = jogo.dia
			jogo.pilas += int(mc.pilas)
			_aviso("Nova página no caderno do avô: %s (+%d pilas). Aperte N para ler." % [mc.titulo, mc.pilas])

func _abrir_o_que_ja_foi() -> void:
	for v in jogo.mochila:
		if v != null and not album.has(v.id):
			album[v.id] = int(v.n)
	for id in jogo.materiais:
		if int(jogo.materiais[id]) > 0 and not album.has(id):
			album[id] = int(jogo.materiais[id])
	for mc in MARCOS:
		if not marcos.has(mc.id) and _cumpriu(mc.id):
			marcos[mc.id] = jogo.dia
			lidas[mc.id] = true

func total_album() -> int:
	var n := 0
	for id in Itens.ITENS:
		if Itens.ITENS[id].get("tipo", "") != "ferramenta" and id != "cuia" and not Itens.ITENS[id].has("base"):
			n += 1
	return n

func _cumpriu(id: String) -> bool:
	match id:
		"colheita":
			for c in Itens.CULTURAS:
				if album.has(Itens.CULTURAS[c].item):
					return true
			return false
		"ponte", "galinheiro", "chiqueiro", "celeiro":
			return jogo.obras.feitos.has(id)
		"primeiro_peixe":
			return PEIXES.any(func(p): return album.has(p))
		"amigo_bicho":
			for b in jogo.bichos.lista:
				if int(b.amizade) >= 600:
					return true
			if jogo.caes != null:
				for c in jogo.caes.caes:
					if int(c.amizade) >= 600:
						return true
			return false
		"semana": return jogo.dia >= 8
		"vila": return jogo.atividades.visitados.has("vila")
		"estacao": return jogo.dia >= 29
		"mil": return jogo.pilas >= 1000
		"album": return album.size() >= 12
		"tudo_consertado":
			for cid in Itens.CONSERTOS:
				if not jogo.obras.feitos.has(cid):
					return false
			return true
		"ano": return jogo.dia >= 113
		"dois_anos": return jogo.dia >= 225
		"ctg", "mata", "lagoa", "missoes", "acampamento": return jogo.atividades.visitados.has(id)
		"leite": return album.has("leite")
		"la": return album.has("la")
		"dourado": return album.has("dourado")
		"casa2": return jogo.obras.nivel("casa") >= 2
		"cinco_coracoes":
			for b in jogo.bichos.lista:
				if int(b.amizade) >= 1000:
					return true
			if jogo.caes != null:
				for c in jogo.caes.caes:
					if int(c.amizade) >= 1000:
						return true
			return false
		"redondos7": return redondos >= 7
		"album25": return album.size() >= 25
		"primeira_festa": return festas.fitas.size() >= 1
		"quatro_festas": return festas.fitas.size() >= 12
		"dez_mil": return jogo.pilas >= 10000
	return false

# ---------------------------------------------------------------- manhã e gancho
## Linhas do resumo da manhã: como foi ontem, metas de hoje e o que falta para a próxima página.
func nova_manha() -> Array:
	var linhas: Array = []
	var feitas := 0
	for m in hoje:
		if m.pago:
			feitas += 1
	if not hoje.is_empty() and dia_meta < jogo.dia:
		if feitas == hoje.size():
			linhas.append("Ontem foi dia redondo: as 3 metas feitas.")
		elif feitas > 0:
			linhas.append("Ontem: %d de %d metas feitas." % [feitas, hoje.size()])
	ontem = hoje.map(func(m): return m.tipo + m.item)
	sortear()
	linhas.append("Metas de hoje: " + "; ".join(hoje.map(func(m): return m.texto)) + ".")
	var dica := proxima_dica()
	if dica != "":
		linhas.append("Próxima página do caderno do avô: %s." % dica)
	return linhas

func proxima_dica() -> String:
	for mc in MARCOS:
		if not marcos.has(mc.id):
			return mc.dica
	return ""

# ---------------------------------------------------------------- caderno (tecla N)
func abrir() -> void:
	var t: Array = []
	t.append("Metas de hoje (não perde nada se deixar para amanhã):")
	for m in hoje:
		t.append("%s %s (%d de %d) · %d pilas" % ["✔" if m.pago else "•", m.texto, m.prog, m.alvo, m.pilas])
	t.append("")
	var fh: Dictionary = festas.de_dia(jogo.dia)
	if not fh.is_empty():
		t.append("Hoje tem festa: %s, %s!" % [fh.nome, fh.onde])
	t.append("Dias redondos: %d · Álbum: %d de %d coisas · Páginas do avô: %d de %d" % [redondos, album.size(), total_album(), marcos.size(), MARCOS.size()])
	var dica := proxima_dica()
	if dica != "":
		t.append("Próxima página: %s." % dica)
	var novas := _nao_lidas()
	jogo.hud.perguntar("Caderno do Juca", "\n".join(t), [
		["Ver o álbum", func(): abrir_album()],
		["Moradores", func(): jogo.paineis.moradores()],
		["Ler o caderno do avô" + (" (%d nova%s)" % [novas, "" if novas == 1 else "s"] if novas > 0 else ""), func(): ler(_primeira_nao_lida())],
		["Fechar", func(): pass]])

func _nao_lidas() -> int:
	var n := 0
	for id in marcos:
		if not lidas.has(id):
			n += 1
	return n

func _abertos() -> Array:
	return MARCOS.filter(func(m): return marcos.has(m.id))

func _primeira_nao_lida() -> int:
	var ab := _abertos()
	for i in ab.size():
		if not lidas.has(ab[i].id):
			return i
	return maxi(0, ab.size() - 1)

func ler(i: int) -> void:
	var ab := _abertos()
	if ab.is_empty():
		jogo.hud.perguntar("Caderno do avô", "O caderno do avô ainda está fechado. Ele guarda uma carta para cada passo que o Juca der no sítio.\n\nPróxima página: %s." % proxima_dica(), [["Voltar", func(): abrir()]])
		return
	i = clampi(i, 0, ab.size() - 1)
	var mc: Dictionary = ab[i]
	lidas[mc.id] = true
	var bt: Array = []
	if i > 0:
		bt.append(["Anterior", func(): ler(i - 1)])
	if i < ab.size() - 1:
		bt.append(["Próxima", func(): ler(i + 1)])
	bt.append(["Voltar", func(): abrir()])
	jogo.hud.perguntar("%s (%d de %d)" % [mc.titulo, i + 1, ab.size()], "“%s”\n\n— Vô" % mc.carta, bt)

# ---------------------------------------------------------------- álbum
## Cartões de tudo o que o sítio já deu; o que ainda não veio aparece escuro, com "?".
func abrir_album() -> void:
	var hud: Node = jogo.hud
	hud._limpar_painel("Álbum do sítio (%d de %d)" % [album.size(), total_album()])
	hud._texto("Cada coisa nova que passa pelas tuas mãos ganha um cartão. Nada some daqui.", 15)
	var g := GridContainer.new()
	var fl: float = hud._tam(12) / 12.0   # o cartão cresce com a letra quando o HUD está encolhido
	g.columns = clampi(int((hud.raiz.size.x - 90.0) / (100.0 * fl + 8.0)), 2, 5)   # 5 colunas em tela larga, menos no celular em pé
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	hud.p_corpo.add_child(g)
	for id in Itens.ITENS:
		if Itens.ITENS[id].get("tipo", "") == "ferramenta" or id == "cuia" or Itens.ITENS[id].has("base"):
			continue
		var tem := album.has(id)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", EstiloUi.caixa("ouro" if tem else "apagado", 0, 0))
		p.custom_minimum_size = Vector2(100.0 * fl, 112.0)
		g.add_child(p)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(vb)
		var ic := TextureRect.new()
		ic.texture = hud.icone(id)
		ic.custom_minimum_size = Vector2(44, 44)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if tem else Color(0, 0, 0, .55)
		vb.add_child(ic)
		var l: Label = hud._lbl(Itens.ITENS[id].nome if tem else "?", 12, tem)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 80.0 * fl
		vb.add_child(l)
		if tem:
			var q: Label = hud._lbl("×%d" % int(album[id]), 11)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vb.add_child(q)
	jogo.silvestres.cartoes(hud)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	hud.p_corpo.add_child(hb)
	hud._botao(hb, "Voltar", "Voltar", func(): abrir())
	hud._centralizar()

# ---------------------------------------------------------------- salvar
func coletar() -> Dictionary:
	return {"hoje": hoje, "dia_meta": dia_meta, "ontem": ontem, "redondos": redondos, "marcos": marcos, "lidas": lidas.keys(), "album": album}

func restaurar(d: Dictionary) -> void:
	if d.is_empty():
		_legado = true   # save antigo: fica com as metas sorteadas do dia
		return
	redondos = int(d.get("redondos", 0))
	ontem = []
	for k in d.get("ontem", []):
		ontem.append(str(k))
	marcos = {}
	for k in d.get("marcos", {}):
		marcos[str(k)] = int(d.marcos[k])
	lidas = {}
	for k in d.get("lidas", []):
		lidas[str(k)] = true
	album = {}
	for k in d.get("album", {}):
		album[str(k)] = int(d.album[k])
	var h: Array = d.get("hoje", [])
	if int(d.get("dia_meta", 0)) == jogo.dia and h.size() > 0:
		hoje = []
		for m in h:
			if m is Dictionary and m.has("tipo") and m.has("alvo"):
				hoje.append({"tipo": str(m.tipo), "item": str(m.get("item", "")), "alvo": int(m.alvo), "prog": int(m.get("prog", 0)),
					"base": int(m.get("base", 0)), "pilas": int(m.get("pilas", 30)), "texto": str(m.get("texto", "")), "pago": bool(m.get("pago", false))})
