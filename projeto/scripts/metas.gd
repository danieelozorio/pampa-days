extends Node
## Motivos para voltar ao jogo: metas do dia, caderno do pai (cartas que se abrem aos poucos),
## marcos e álbum de coisas já obtidas. Nada se perde por ficar fora: meta do dia que passou
## só deixa de valer, e as cartas e o álbum nunca somem. Tecla N abre o caderno.
## O resto do jogo só avisa por jogo.guardar (metas.ganhou); o que dá para ler do estado
## (carinho, mate, consertos, dia) é conferido a cada meio segundo.

const PEIXES := ["lambari", "jundia", "traira", "tainha", "dourado"]
const BONUS_REDONDO := 60
## Cartas do pai: id, título, o que abre, recompensa em pilas, texto e dica da próxima.
const MARCOS := [
	{"id": "colheita", "titulo": "A primeira colheita", "pilas": 40, "dica": "colher qualquer coisa da roça",
		"carta": "Filho, se você está lendo isto, é porque a terra deu o primeiro fruto. Não ligue se ficou torto. Eu também errei muito antes de acertar a mão. A terra perdoa quem volta no dia seguinte."},
	{"id": "ponte", "titulo": "A ponte de volta", "pilas": 150, "dica": "consertar a ponte do arroio",
		"carta": "Fiz aquela ponte no ano em que você nasceu. Sua mãe atravessou ela com você no colo. Se está de pé de novo, o sítio inteiro está de volta ao seu alcance."},
	{"id": "galinheiro", "titulo": "Cantoria de manhã", "pilas": 100, "dica": "consertar o galinheiro",
		"carta": "Galinha boa é a que anda solta e volta sozinha à noitinha. Cuide do galinheiro e ele cuida do seu café da manhã."},
	{"id": "primeiro_peixe", "titulo": "Peixe do arroio", "pilas": 60, "dica": "pescar o primeiro peixe",
		"carta": "Aprendi a esperar com o arroio. Você joga a linha, respira e deixa o dia passar por perto. O peixe é o de menos."},
	{"id": "amigo_bicho", "titulo": "Um amigo de quatro patas", "pilas": 120, "dica": "chegar a 3 corações de amizade com um bicho ou cão",
		"carta": "Bicho sabe quando alguém gosta dele. Não adianta fingir. Um carinho por dia vale mais que um balde de milho de vez em quando."},
	{"id": "semana", "titulo": "Uma semana de sítio", "pilas": 80, "dica": "completar uma semana no sítio",
		"carta": "Sete dias seguidos de trabalho cansam, eu sei. Mas repare como o sítio já parece outro. Tome um mate e olhe pra roça: foi você."},
	{"id": "chiqueiro", "titulo": "Casa de porco limpa", "pilas": 100, "dica": "consertar o chiqueiro",
		"carta": "Porco é mais esperto do que dizem. Dê palha limpa e ele te agradece com cogumelo no mato. Sua mãe nunca acreditou nisso, até ver."},
	{"id": "celeiro", "titulo": "O celeiro de pé", "pilas": 150, "dica": "consertar o celeiro",
		"carta": "O celeiro foi o primeiro que levantei, ainda sem você. Cada tábua dele tem um dia de trabalho meu. Agora tem um dia seu também."},
	{"id": "vila", "titulo": "Um dia na Vila", "pilas": 80, "dica": "ir até a Vila do Pampa",
		"carta": "Vá à vila de vez em quando. Conheça a gente, prosa faz bem. Um sítio sem vizinho é só um pedaço de chão."},
	{"id": "estacao", "titulo": "Uma estação inteira", "pilas": 200, "dica": "viver uma estação inteira (28 dias)",
		"carta": "Quatro estações e a roça pede quatro coisas diferentes. Quem aprende a ouvir o tempo, nunca mais fica sem o que fazer."},
	{"id": "mil", "titulo": "Mil pilas no bolso", "pilas": 150, "dica": "juntar 1000 pilas",
		"carta": "Dinheiro é só ferramenta, filho. Guarde para o que importa: o conserto que falta, o bicho que chega, a festa da vizinhança."},
	{"id": "album", "titulo": "Um sítio cheio de coisas", "pilas": 150, "dica": "juntar 12 coisas diferentes no álbum",
		"carta": "Um dia fiz uma lista de tudo o que o sítio já me deu. Tinha mais coisa do que eu imaginava. Você também vai ter uma lista assim."},
	{"id": "tudo_consertado", "titulo": "O sítio de pé", "pilas": 400, "dica": "consertar todas as construções",
		"carta": "Se você consertou tudo, então já posso descansar tranquilo. Você não só voltou: você ficou. Sua mãe deve estar muito orgulhosa, e eu também."},
	{"id": "ano", "titulo": "Um ano de Pampa Days", "pilas": 500, "dica": "completar um ano no sítio",
		"carta": "Se passou um ano, você já não é o rapaz que chegou de mala na mão. É o dono do sítio. Foi uma honra deixar ele pra você."},
]

var jogo: Node
var hoje: Array = []        # metas de hoje: {tipo, item, alvo, prog, pilas, texto, pago}
var dia_meta := 0
var redondos := 0           # dias em que fez as 3 metas
var marcos := {}            # id -> dia em que abriu
var lidas := {}             # id -> true
var album := {}             # item -> total já guardado
var _tempo := 0.0
var _legado := false       # save de antes das metas: o que já foi feito abre as cartas sem pagar de novo

func iniciar(j: Node) -> void:
	jogo = j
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
			r.append({"tipo": "colher", "item": it, "alvo": n, "pilas": 15 * n + 10,
				"texto": "Colher %s" % Itens.plural(it, n)})
	r.append({"tipo": "mate", "item": "", "alvo": 2, "pilas": 30, "texto": "Tomar 2 mates na cuia"})
	if jogo.limpeza != null and not jogo.limpeza.lista.is_empty():
		r.append({"tipo": "material", "item": "lenha", "alvo": 3, "pilas": 50, "texto": "Juntar 3 feixes de lenha"})
		r.append({"tipo": "material", "item": "pedra", "alvo": 3, "pilas": 50, "texto": "Juntar 3 pedras"})
	var bichos := _amigos()
	if bichos > 0:
		var n := mini(3, bichos)
		r.append({"tipo": "carinho", "item": "", "alvo": n, "pilas": 25 * n,
			"texto": "Fazer carinho em %d bicho%s" % [n, "" if n == 1 else "s"]})
	if jogo.contar("vara") > 0:
		r.append({"tipo": "pesca", "item": "", "alvo": 2, "pilas": 60, "texto": "Pescar 2 peixes"})
	return r

func sortear() -> void:
	dia_meta = jogo.dia
	var pool := _possiveis()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * jogo.dia + 13
	hoje.clear()
	var tipos := {}
	while hoje.size() < 3 and not pool.is_empty():
		var m: Dictionary = pool.pop_at(rng.randi() % pool.size())
		if tipos.has(m.tipo) and pool.any(func(o): return not tipos.has(o.tipo)):
			continue   # prefere três tipos diferentes
		tipos[m.tipo] = true
		m["prog"] = 0
		m["pago"] = false
		hoje.append(m)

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
	if not album.has(id):
		album[id] = 0
		var nome: String = Itens.ITENS.get(id, {}).get("nome", id)
		if not Itens.ITENS.get(id, {}).get("tipo", "") in ["ferramenta"] and id != "cuia":
			_aviso("Novo no álbum: %s (%d de %d)" % [nome, album.size(), total_album()])
	album[id] = int(album[id]) + n
	for m in hoje:
		if m.pago:
			continue
		var serve: bool = (m.tipo == "colher" and m.item == id) or (m.tipo == "material" and m.item == id) \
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
			jogo.pilas += BONUS_REDONDO
			jogo.get_tree().create_timer(2.8).timeout.connect(func():
				_aviso("Dia redondo! As 3 metas feitas: +%d pilas" % BONUS_REDONDO))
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
	for mc in MARCOS:
		if not marcos.has(mc.id) and _cumpriu(mc.id):
			marcos[mc.id] = jogo.dia
			jogo.pilas += int(mc.pilas)
			_aviso("Nova página no caderno do pai: %s (+%d pilas). Aperte N para ler." % [mc.titulo, mc.pilas])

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
		if Itens.ITENS[id].get("tipo", "") != "ferramenta" and id != "cuia":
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
	sortear()
	linhas.append("Metas de hoje: " + "; ".join(hoje.map(func(m): return m.texto)) + ".")
	var dica := proxima_dica()
	if dica != "":
		linhas.append("Próxima página do caderno do pai: %s." % dica)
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
	t.append("Dias redondos: %d · Álbum: %d de %d coisas · Páginas do pai: %d de %d" % [redondos, album.size(), total_album(), marcos.size(), MARCOS.size()])
	var dica := proxima_dica()
	if dica != "":
		t.append("Próxima página: %s." % dica)
	var novas := _nao_lidas()
	jogo.hud.perguntar("Caderno do Juca", "\n".join(t), [
		["Ler o caderno do pai" + (" (%d nova%s)" % [novas, "" if novas == 1 else "s"] if novas > 0 else ""), func(): ler(_primeira_nao_lida())],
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
		jogo.hud.perguntar("Caderno do pai", "O caderno do pai ainda está fechado. Ele guarda uma carta para cada passo que o Juca der no sítio.\n\nPróxima página: %s." % proxima_dica(), [["Voltar", func(): abrir()]])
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
	jogo.hud.perguntar("%s (%d de %d)" % [mc.titulo, i + 1, ab.size()], "“%s”\n\n— Pai" % mc.carta, bt)

# ---------------------------------------------------------------- salvar
func coletar() -> Dictionary:
	return {"hoje": hoje, "dia_meta": dia_meta, "redondos": redondos, "marcos": marcos, "lidas": lidas.keys(), "album": album}

func restaurar(d: Dictionary) -> void:
	if d.is_empty():
		_legado = true   # save antigo: fica com as metas sorteadas do dia
		return
	redondos = int(d.get("redondos", 0))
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
					"pilas": int(m.get("pilas", 30)), "texto": str(m.get("texto", "")), "pago": bool(m.get("pago", false))})
