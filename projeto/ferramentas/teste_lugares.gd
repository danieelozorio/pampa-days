extends SceneTree
## Teste sem tela da Vila, do CTG, da mata, da lagoa, das Missões e do Acampamento Farroupilha (lugares.gd, atividades.gd,
## paineis.gd e salas_lugares.gd):
## godot --headless --path projeto --script res://ferramentas/teste_lugares.gd
var m: Node
var L: Node
var A: Node
var falhas := 0
var t := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok    " if c else "FALHA ") + txt)
	if not c:
		falhas += 1

func _por(x: float, z: float) -> void:
	m.pl.x = L.origem.x + x; m.pl.z = L.origem.y + z
	m.acao_t = 0.0

## Aperta o botão do painel com esse texto.
func _botao(txt: String) -> bool:
	for b in (m.hud.p_corpo.find_children("*", "Button", true, false) + m.hud.p_rodape.find_children("*", "Button", true, false)):
		if (b as Button).text.begins_with(txt) and not (b as Button).disabled and not b.is_queued_for_deletion():
			(b as Button).pressed.emit()
			return true
	return false

func _ir(id: String) -> void:
	m.hud.fechar_painel()
	L.viajar(id, true)

## Tudo onde o Juca chega andando a partir de c (grade do clique para andar).
func _alcancados(c: Array) -> Array:
	var g: AStarGrid2D = L.astar
	var ini := Vector2i(int((L.origem.x + c[0]) * 2), int((L.origem.y + c[1]) * 2))
	var visto := {ini: true}
	var fila: Array = [ini]
	while not fila.is_empty():
		var q: Vector2i = fila.pop_back()
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = q + v
			if g.is_in_boundsv(n) and not visto.has(n) and not g.is_point_solid(n):
				visto[n] = true
				fila.append(n)
	return visto.keys().map(func(q): return Vector2((q.x + .5) / 2.0 - L.origem.x, (q.y + .5) / 2.0 - L.origem.y))

func _process(_dt: float) -> bool:
	t += 1
	if t == 3:
		L = m.lugares; A = m.atividades
		m.dormindo = false
		_estrada()
		_todos_os_lugares()
		_salas()
	elif t == 5:
		_lojas()
		_coisas_do_dia()
		_delegado()
		_ctg()
		_missoes_e_mata()
	elif t == 7:
		_salvar_e_dormir()
		_posicao_absurda_nos_lugares()
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false

## Cada lado leva a um vizinho: anda até a beirada e confere onde o Juca aparece, na ida e na volta.
func _saidas(id: String) -> void:
	var lados: Dictionary = L.LADOS[id]
	var tem: Array = L.saidas().map(func(s): return s.lado)
	tem.sort()
	var quer: Array = lados.keys()
	quer.sort()
	_ok(tem == quer, "%s: uma saída para cada lado %s" % [id, quer])
	_ok(L.d.get("coisas", []).all(func(q): return q.acao != "viajar") and L.d.get("pecas", []).all(func(q): return q.n != "parada"), "%s: sem parada de ônibus" % id)
	for lado in lados:
		var para: String = lados[lado]
		_ok(L.LADOS[para].get(L.OPOSTO[lado], "") == id, "%s: %s volta pelo %s" % [id, para, L.OPOSTO[lado]])
		var o: Vector2 = L.origem if id != "sitio" else Vector2.ZERO
		var s: Dictionary = L.saidas().filter(func(q): return q.lado == lado)[0]
		m.pl.x = o.x + s.chega[0]; m.pl.z = o.y + s.chega[1]
		_ok(m._livre(m.pl.x, m.pl.z), "%s: chegada pelo %s livre" % [id, lado])
		var passo: Vector2 = {"norte": Vector2.UP, "sul": Vector2.DOWN, "leste": Vector2.RIGHT, "oeste": Vector2.LEFT}[lado] * .1
		m.pl.mv = true
		m.acao_t = 0.0
		var h: float = m.clock_m
		var saiu := false
		for k in 90:   # 9 m em linha reta, só por chão livre
			if not m._livre(m.pl.x + passo.x, m.pl.z + passo.y):
				break
			m.pl.x += passo.x; m.pl.z += passo.y
			if L.saida_em(m.pl.x, m.pl.z) == lado:
				saiu = true
				break
		_ok(saiu, "%s: andando para o %s chega na saída" % [id, lado])
		L.viajar(para, true)
		var chegou_em: String = L.ativo if L.ativo != "" else "sitio"
		_ok(chegou_em == para and is_equal_approx(m.clock_m, h + L.MIN_TRECHO), "%s: %s leva a %s em %d min" % [id, lado, para, L.MIN_TRECHO])
		_ok(m._livre(m.pl.x, m.pl.z) and L.saida_em(m.pl.x, m.pl.z) == "", "%s: aparece em lugar livre, fora da saída" % para)
		var volta: Dictionary = L.saidas().filter(func(q): return q.lado == L.OPOSTO[lado])[0]
		var o2: Vector2 = L.origem if para != "sitio" else Vector2.ZERO
		_ok(Vector2(m.pl.x - o2.x, m.pl.z - o2.y).distance_to(Vector2(volta.chega[0], volta.chega[1])) < .01, "%s: chega pelo %s" % [para, L.OPOSTO[lado]])
		m.clock_m = h
		_ir(id)

func _estrada() -> void:
	_saidas("sitio")
	for s in L.SAIDAS_SITIO:
		_ok(m.clique.alvo_em(Vector2(s.marco[0], s.marco[1]), false).get("tipo", "") == "ponto", "sítio: clicar na saída %s" % s.lado)
		m.pl.x = s.marco[0]; m.pl.z = s.marco[1]
		_ok(L.PORTEIRAS.get(m.zona_em(m.pl.x, m.pl.z)[0], "") == s.lado, "sítio: o F na porteira %s passa por ela" % s.lado)
	var h: float = m.clock_m
	L.viajar("vila", true)
	_ok(L.ativo == "vila" and is_equal_approx(m.clock_m, h + L.minutos("", "vila")), "ir até a vila gasta %d minutos" % L.minutos("", "vila"))
	_ok(m._livre(m.pl.x, m.pl.z), "chega num lugar livre")
	_ok(not A.visitados.is_empty(), "a vila fica marcada como visitada")

func _todos_os_lugares() -> void:
	for id in L.INFO:
		if id == "sitio":
			continue
		m.clock_m = 11 * 60.0
		_ir(id)
		var c: Array = L.d.chegada
		_ok(m._livre(L.origem.x + c[0], L.origem.y + c[1]), "%s: chegada livre" % id)
		_saidas(id)
		var pontos: Array = []
		for p in L.d.portas:
			pontos.append([p.id, p.x, p.z, 1.2])
		for q in L.d.coisas:
			pontos.append([q.nome, q.x, q.z, float(q.raio)])
		for g in L.d.gente:
			pontos.append([g.nome, g.x, g.z, float(g.get("raio", 1.5)) + .3])
		for q in L.d.coleta:
			pontos.append([q.tipo, q.x, q.z, 1.1])
		for q in A.ESCONDERIJOS[id]:
			pontos.append(["achado", q[0], q[1], 1.1])
		var chega := _alcancados(c)
		var ruins: Array = []
		for p in pontos:
			var alvo := Vector2(p[1], p[2])
			if not chega.any(func(q): return q.distance_to(alvo) < p[3]):
				ruins.append("%s (%.1f, %.1f)" % [p[0], p[1], p[2]])
		_ok(ruins.is_empty(), "%s: dá para chegar em tudo (%d pontos) %s" % [id, pontos.size(), ruins])
		_ok(m.hit(L.origem.x + 1, L.origem.y + 1), "%s: a beirada do mapa segura o Juca" % id)
		for q in L.d.coisas:
			if q.acao != "" and q.acao != "pesca_funda":
				_ok(A.has_method("fazer") and L.perto(L.origem.x + q.x, L.origem.y + q.z).size() > 0, "%s: %s responde ao F" % [id, q.nome])
	# câmera dentro do mapa
	var a: Vector3 = L.alvo_camera(Vector3(L.origem.x, 0, L.origem.y), 13.0, 9.0)
	_ok(a.x > L.origem.x + 10 and a.z > L.origem.y + 8, "a câmera não sai do desenho do lugar")

func _salas() -> void:
	var it: Node = m.interiores
	for id in SalasLugares.SALAS:
		var q: Dictionary = SalasLugares.SALAS[id]
		_ir(q.lugar)
		m.clock_m = 11 * 60.0
		for p in L.d.portas:
			if p.id == id:
				_por(p.x, p.z)
		m.pl.f = PI / 2
		_ok(L.perto(m.pl.x, m.pl.z).get("tipo", "") == "porta" and A.fechado(id) == "", "%s: aberta às 11h" % id)
		it.entrar(id, true)
		_ok(it.dentro == id and m._livre(m.pl.x, m.pl.z), "%s: entra num lugar livre" % id)
		it.atualizar(.01)
		for c in q.coisas:
			var alcanca := false
			for j in 40:
				for i in 60:
					var p := Vector2(i * .2, j * .2)
					if p.x < q.w and p.y < q.d and p.distance_to(Vector2(c[1], c[2])) < c[3] - .1:
						var o: Vector2 = it.origem()
						alcanca = alcanca or (m._livre(o.x + p.x, o.y + p.y) and it._coisa_perto(o.x + p.x, o.y + p.y) == c)
			_ok(alcanca, "%s: alcança %s" % [id, c[0]])
		it.sair(true)
		_ok(it.dentro == "" and L.ativo == q.lugar and L.contem(m.pl.x), "%s: sai na porta" % id)
	m.clock_m = 5.5 * 60.0
	_ok(A.fechado("farmacia") != "" and A.fechado("hospital") == "", "de madrugada a farmácia fecha e o hospital não")
	m.clock_m = 11 * 60.0

func _lojas() -> void:
	_ir("vila")
	m.pilas = 5000
	for id in A.LOJAS:
		m.paineis.loja(id)
		_ok(m.hud.painel_aberto and m.hud.p_corpo.get_child_count() > 2, "loja %s abre" % id)
		for it in A.LOJAS[id].vende:
			_ok(Itens.ITENS[it].has("preco"), "%s vende %s com preço" % [id, it])
	m.paineis.loja("padaria", "comprar")
	var antes: int = m.pilas
	_ok(_botao("Comprar") and m.contar("pao") == 1 and m.pilas == antes - 20, "comprou pão por 20 pilas")
	m.guardar("milho", 4)
	m.paineis.loja("armazem", "vender")
	antes = m.pilas
	_ok(_botao("Tudo") and m.contar("milho") == 0 and m.pilas == antes + 33 * 4, "bolicho paga 10% a mais pelo milho")
	m.paineis.loja("pecuaria", "bichos")
	_ok(m.hud.p_corpo.get_child_count() > 5, "pecuária mostra os bichos")
	for id in ["machado", "picareta"]:
		m.niveis[id] = 1
	m.materiais["pedra"] = 50; m.materiais["lenha"] = 50
	m.paineis.ferreiro()
	_ok(_botao("Fazer") and m.nivel_ferr("machado") == 2, "o ferreiro fez o machado de aço")
	m.acao_t = 0.0
	m.guardar("trigo", 5)
	A.fazer("moer")
	_ok(_botao("Trocar") and m.contar("pao") == 3 and m.contar("trigo") == 1, "4 feixes de trigo viram 2 pães")

func _coisas_do_dia() -> void:
	m.energia = 20.0
	A.fazer("hospital", "", true)
	_ok(_botao("Consulta") and m.energia == m.ENERGIA_MAX, "consulta enche a energia")
	A.fazer("hospital", "", true)
	_ok(_botao("Vacina") and is_equal_approx(A.esforco(), .8), "vacina cansa menos")
	A.fazer("encomendas")
	_ok(A.encomendas.size() == 3, "três encomendas no mural")
	var e: Dictionary = A.encomendas[0]
	for i in m.VAGAS:
		if m.mochila[i] != null and Itens.ITENS[m.mochila[i].id].tipo in ["comida", "semente"]:
			m.mochila[i] = null
	m.guardar(e.item, int(e.n))
	var antes: int = m.pilas
	A.entregar(0)
	_ok(e.feita and m.pilas == antes + int(e.paga) and int(e.paga) > int(e.n) * int(Itens.ITENS[e.item].venda), "encomenda entregue paga mais que a caixa")
	A.fazer("escola")
	antes = m.pilas
	var certa: String = A.PERGUNTAS[m.dia % A.PERGUNTAS.size()][1][0]
	_ok(_botao(certa) and m.pilas == antes + 20, "resposta certa na escola")
	A.fazer("igreja"); A.fazer("chafariz"); A.fazer("coreto")
	_ok(A.hoje.has("igreja") and A.hoje.has("chafariz"), "igreja e chafariz")
	for g in L.gente:
		A.conversar(g.n)
		_ok(m.hud.painel_aberto, "conversa com %s" % g.n.nome)
	m.hud.fechar_painel()

func _delegado() -> void:
	A.fazer("delegado")
	_ok(_botao("Aceitar") and not A.caso.is_empty(), "caso aceito")
	_ir(A.caso.lugar)
	var c := {}
	for q in L.coletas:
		if q.k == A.caso.k:
			c = q
	_ok(not c.is_empty() and c.o.visible, "o objeto perdido aparece em %s" % A.caso.lugar)
	m.acao_t = 0.0
	A.colher(c)
	if m.acao_efeito.is_valid() and not A.caso.achou:
		m.acao_efeito.call()
	_ok(A.caso.achou, "achou o objeto")
	var antes: int = m.pilas
	A.fazer("delegado")
	_ok(m.pilas > antes and A.caso.is_empty(), "o delegado pagou a recompensa")

func _ctg() -> void:
	_ir("ctg")
	m.clock_m = 12 * 60.0
	m.energia = 10.0
	A.fazer("churrasco")
	_ok(_botao("Comer") and m.energia >= 90.0, "churrasco dá 80 de energia")
	var antes: int = m.pilas
	A.fazer("laco")
	_ok(_botao("Laçar") and m.pilas == antes - A.LACO_ENTRADA, "paga a entrada do laço")
	for k in 3:
		m.paineis._laco.t = float(m.paineis._laco.alvo) / float(m.paineis._laco.vel)
		m.acao_t = 0.0
		m.paineis._soltar()
		m.paineis._process(1.1)
	_ok(m.pilas == antes - A.LACO_ENTRADA + 120 and not m.hud.painel_aberto, "três armadas certas pagam 120 pilas")
	m.dia = 6
	m.clock_m = 21 * 60.0
	_ok(A.tem_baile(), "sábado de noite tem baile (%s)" % Calendario.semana(m.dia))
	m.acao_t = 0.0
	A.fazer("dancar")
	_ok(_botao("Dançar") and A.hoje.has("baile"), "dançou no baile")
	m.dia = 7
	_ok(not A.tem_baile(), "domingo não tem baile")

func _missoes_e_mata() -> void:
	m.clock_m = 11 * 60.0
	_ir("missoes")
	var n := 0
	for c in L.coletas:
		if c.c.tipo == "reliquia":
			m.acao_t = 0.0
			A.colher(c)
			m.acao_efeito.call()
			n += 1
	_ok(n == 5 and A.reliquias.size() == 5, "cinco relíquias nas ruínas")
	m.interiores.entrar("museu", true)
	var antes: int = m.pilas
	A.fazer("museu")
	_ok(m.pilas == antes + 5 * 60 + 400, "o museu paga as relíquias e o prêmio")
	_ok(m.interiores._salas.museu.get_node_or_null("Reliquia4") != null, "as relíquias vão para os pedestais")
	_ir("mata")
	_ok(m.interiores.dentro == "" or m.interiores.dentro == "museu", "viaja para a mata")
	for i in m.VAGAS:
		m.mochila[i] = null
	for c in L.coletas:
		if c.c.tipo != "achado":
			m.acao_t = 0.0
			A.colher(c)
			m.acao_efeito.call()
	_ok(m.contar("pinhao") > 0 and m.contar("marcela") > 0 and m.contar("erva") > 0, "mata dá pinhão, marcela e erva")
	_ok(not A.para_vender("ervas").is_empty(), "a Dona Iara compra a colheita da mata")
	_ok(A.peixes().size() == 3, "peixes da mata")
	_ir("lagoa")
	var ponta: Array = L.d.coisas.filter(func(c): return c.acao == "pesca_funda")
	_por(ponta[0].x, ponta[0].z)
	_ok(A.peixes().any(func(p): return p[0] == "dourado"), "dourado na ponta do trapiche")
	_ok(m._perto_da_agua(), "dá para pescar no trapiche")
	_ok(m.deck_y(m.pl.x, m.pl.z) > 0.0, "o Juca anda em cima do trapiche")
	var est: int = A.colhidos.size()
	A.nova_manha()
	_ok(est > 0 and A.colhidos.is_empty(), "a mata rebrota no outro dia")

## Save com posição absurda dentro de um lugar: o Juca chega pela entrada daquele lugar, em cada um deles.
func _posicao_absurda_nos_lugares() -> void:
	for id in ["vila", "ctg", "mata", "lagoa", "missoes", "acampamento"]:
		for ruim in [[99999.0, 5.0, 0.0], [5.0, -300.0, 0.0], [5.0, 5.0, 1e9]]:
			L.retomar([id, ruim[0], ruim[1], ruim[2]])
			var c: Array = L.d.chegada
			_ok(L.ativo == id and absf(m.pl.x - (L.origem.x + c[0])) < .01 and absf(m.pl.z - (L.origem.y + c[1])) < .01,
				"%s: posição absurda %s vai para a entrada" % [id, str(ruim)])
		L.retomar([id, 10.0, 10.0, 0.5])
		_ok(absf(m.pl.x - (L.origem.x + 10.0)) < .01, id + ": posição boa continua onde estava")
	L.voltar_para_casa()

func _salvar_e_dormir() -> void:
	m.hud.fechar_painel()
	m.dormindo = false
	A.hoje["laco"] = 2
	m.salvar()
	var d: Dictionary = Salvar.ler()
	_ok(d.lugar[0] == "lagoa" and float(d.jogador[0]) < 56.0, "salva na lagoa")
	var x: float = m.pl.x
	A.reliquias.clear(); A.hoje.clear(); A.vacina_ate = 0
	L.voltar_para_casa()
	Salvar.aplicar(m, d)
	L.retomar(d.lugar)
	_ok(L.ativo == "lagoa" and absf(m.pl.x - x) < .01, "volta na lagoa ao carregar")
	_ok(A.reliquias.size() == 5 and int(A.hoje.laco) == 2 and A.vacina_ate > 0, "atividades voltam do jogo salvo")
	# cai no sono dentro de uma loja da vila: acorda no sítio
	_ir("vila")
	m.interiores.entrar("armazem", true)
	m._virar_dia(true)
	m.dormindo = false
	_ok(L.ativo == "" and m.interiores.dentro == "" and Vector2(m.pl.x, m.pl.z).distance_to(m.PORTA_CASA) < 2.0, "desmaiou na vila e acordou na porta de casa")
	_ok(m._livre(m.pl.x, m.pl.z), "e o sítio continua com a colisão dele")
	m.hud.fechar_painel()
	m.liberar_tudo()
	_ok(A.visitados.size() == L.INFO.size(), "Liberar tudo marca os lugares")
	Salvar.apagar()
