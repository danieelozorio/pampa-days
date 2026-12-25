extends SceneTree
## Teste sem tela do gato e dos patos:
## godot --headless --path projeto --script res://ferramentas/teste_gato_patos.gd
## Compra, ratos à noite (com e sem gato), cafuné, ovos de pato por estação, F no ninho, salvar.
var m: Node
var g: Node
var passo := 0
var falhas := 0
var tm := 0.0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _sim(seg: float) -> void:
	var t := 0.0
	while t < seg:
		tm += .1
		m.clock_m += .1 / 60.0 * 0.0
		g.atualizar(.1, tm)
		t += .1

func _zerar_rato() -> void:
	if not g.rato.is_empty():
		(g.rato.no as Node).queue_free()
	g.rato = {}

func _process(_dt: float) -> bool:
	passo += 1
	if passo != 3:
		return false
	g = m.gato_patos
	m.pilas = 100
	ok(g.pode_comprar_gato().begins_with("Faltam"), "sem pilas não compra o gato")
	ok(g.pode_comprar_pato().begins_with("Os patos precisam"), "pato precisa do campo do sul")
	m.pilas = 5000
	ok(g.comprar_gato().begins_with("O gato chegou"), "compra o gato")
	ok(m.pilas == 5000 - g.PRECO_GATO, "gato custa %d" % g.PRECO_GATO)
	ok(g.pode_comprar_gato() != "", "só um gato")
	ok(not m.hit(g.gato.x, g.gato.z), "o gato nasce em chão livre")
	m.obras.abrir_campo_sul()
	for i in 4:
		ok(g.comprar_pato().begins_with("Um pato novo"), "compra o pato %d" % (i + 1))
	ok(g.pode_comprar_pato().begins_with("O açude já tem"), "no máximo 4 patos")
	ok(g.ninho != null and not m.hit(g.ninho_pos.x, g.ninho_pos.y), "ninho em chão livre (%.1f, %.1f)" % [g.ninho_pos.x, g.ninho_pos.y])
	# de dia os patos nadam dentro do açude
	m.clock_m = 12.0 * 60.0
	_sim(30.0)
	var dentro := 0
	for p in g.patos:
		var e := Vector2((p.x - g.ACUDE.x) / g.ACUDE_R.x, (p.z - g.ACUDE.y) / g.ACUDE_R.y).length()
		if e < 1.05:
			dentro += 1
	ok(dentro == 4, "de dia os 4 patos nadam no açude (%d)" % dentro)
	# de noite dormem na beira, fora da água
	m.clock_m = 23.0 * 60.0
	_sim(60.0)
	var fora := 0
	for p in g.patos:
		if Vector2(p.x, p.z).distance_to(g.ninho_pos) < 4.0:
			fora += 1
	ok(fora == 4, "de noite os patos dormem perto do ninho (%d)" % fora)
	# ovos: verão 4 por dia, inverno 2 por dia, cabem 6
	m.dia = 5
	g.ovos = 0
	g.acum_ovos = 0.0
	g.nova_manha()
	ok(g.ovos == 4, "verão: 4 ovos (%d)" % g.ovos)
	g.nova_manha()
	ok(g.ovos == 6, "o ninho guarda no máximo 6 (%d)" % g.ovos)
	m.dia = 1 + 2 * 28
	g.ovos = 0
	g.nova_manha()
	ok(g.ovos == 2, "inverno: 2 ovos (%d)" % g.ovos)
	# F no ninho
	m.pl.x = g.ninho_pos.x - .5
	m.pl.z = g.ninho_pos.y
	m.pl.f = 0.0
	var antes: int = m.contar("ovo_pato")
	ok(g.usar(), "F no ninho é usado")
	ok(m.contar("ovo_pato") == antes + 2 and g.ovos == 0, "pegou os 2 ovos de pato")
	ok(Itens.ITENS.has("ovo_pato"), "item ovo de pato existe")
	# ratos de noite: com gato o gato pega o rato
	m.clock_m = 23.0 * 60.0
	m.dia = 5
	_zerar_rato()
	g.gato.estado = "cochila"
	g.gato.t = 1.0
	g.gato.x = g.DEPOSITO.x + 1.3
	g.gato.z = g.DEPOSITO.y + 1.0
	var viu_rato := false
	var pegou := false
	for i in 400:
		tm += .1
		g.atualizar(.1, tm)
		if not g.rato.is_empty() and bool(g.rato.vivo):
			viu_rato = true
		if viu_rato and g.gato.estado == "pulo":
			pegou = true
			break
	ok(viu_rato, "de noite aparece um rato no depósito")
	ok(pegou, "o gato corre atrás e pega o rato")
	# de dia não há rato
	m.clock_m = 12.0 * 60.0
	_zerar_rato()
	_sim(40.0)
	ok(g.rato.is_empty() or not bool(g.rato.vivo), "de dia não há rato")
	# cafuné
	m.energia = 10.0
	m.pl.x = g.gato.x - .5
	m.pl.z = g.gato.z
	m.pl.f = 0.0
	g.cafuneado = false
	ok(g.usar() and m.energia == 15.0, "cafuné dá +5 de energia")
	ok(g.usar() and m.energia == 15.0, "segundo cafuné no mesmo dia não dá mais")
	g.nova_manha()
	ok(not g.cafuneado, "no outro dia pode de novo")
	# sem gato os ratos podem comer trato
	var g2 := g
	var gato_antigo: Dictionary = g.gato
	(gato_antigo.no as Node).queue_free()
	g.gato = {}
	m.materiais["trato"] = 20
	var comeu := 0
	for d in 40:
		m.dia = 10 + d
		var antes_t: int = m.contar("trato")
		g.nova_manha()
		if m.contar("trato") < antes_t:
			comeu += 1
	ok(comeu > 5 and comeu < 30, "sem gato os ratos comem trato às vezes (%d de 40 dias)" % comeu)
	m.materiais["trato"] = 20
	g._criar_gato()
	var t0: int = m.contar("trato")
	for d in 40:
		m.dia = 60 + d
		g.nova_manha()
	ok(m.contar("trato") == t0, "com gato os ratos não comem nada")
	# salvar e abrir
	g.ovos = 3
	m.salvar()
	var dados: Dictionary = g.coletar()
	ok(int(dados.patos) == 4 and int(dados.ovos) == 3 and dados.has("gato"), "salva gato, 4 patos e ovos")
	g.restaurar({})
	ok(g.gato.is_empty() and g.patos.is_empty() and g.ninho == null, "restaurar vazio limpa tudo (save antigo)")
	g.restaurar(dados)
	ok(g.patos.size() == 4 and not g.gato.is_empty() and g.ovos == 3, "restaura gato, patos e ovos")
	var n_nos := 0
	for c in g.get_children():
		if not c.is_queued_for_deletion():
			n_nos += 1
	ok(n_nos <= 8, "sem nós sobrando (%d)" % n_nos)
	print("FIM falhas=%d" % falhas)
	quit()
	return true
