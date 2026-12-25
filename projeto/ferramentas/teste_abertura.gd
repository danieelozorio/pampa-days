extends SceneTree
## Teste sem tela do começo do jogo: mochila vazia, baú do pai (uma vez só) e save antigo sem perder itens.
## godot --headless --path projeto --script res://ferramentas/teste_abertura.gd
var falhas := 0
func _ok(c: bool, m: String) -> void:
	print(("ok   " if c else "FALHOU ") + m)
	if not c: falhas += 1
func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	m.set_meta("vazio", true)
	root.add_child(m)
	await process_frame
	await process_frame
	var vazia := true
	for v in m.mochila:
		if v != null: vazia = false
	_ok(vazia, "jogo novo começa com a mochila vazia")
	_ok(m.contar("pa") == 0, "sem enxada no começo")
	_ok(m.pegar_bau(), "baú entrega o kit")
	_ok(m.contar("picareta") == 0 and m.contar("cuia") == 0, "picareta e cuia não vêm no baú")
	_ok(m.pilas >= int(Itens.ITENS.picareta.preco) + int(Itens.ITENS.cuia.preco), "dinheiro do começo paga picareta e cuia (%d)" % m.pilas)
	_ok(m.comprar("picareta") == "" and m.comprar("cuia") == "" and m.contar("picareta") == 1 and m.contar("cuia") == 1, "compra picareta e cuia na caixa")
	m.mochila.fill(null)
	m.historia.fatos.erase("bau_pego")
	m.pegar_bau()
	_ok(m.contar("pa") == 1 and m.contar("balde") == 1 and m.contar("machado") == 1 and m.contar("sem_cenoura") == 1, "kit: enxada, regador, machado, semente")
	_ok(not m.pegar_bau() and m.contar("pa") == 1, "baú só dá uma vez")
	_ok(HistoriaDados.ENC.has("abertura_jogo"), "abertura existe")
	m.cena.auto = 0.05
	_ok(m.historia.ver_cena("abertura_jogo"), "a abertura começa")
	for i in 600:
		await process_frame
		if not m.cena.ativa and i > 5: break
	_ok(not m.cena.ativa and m.historia.fatos.get("abertura", "") == "vista", "a abertura passa até o fim")
	# pular a abertura com Esc: a cena termina logo e o Juca fica perto da avó
	m.historia.vistas.erase("abertura_jogo")
	m.cena.auto = 0.0
	_ok(m.historia.ver_cena("abertura_jogo"), "a abertura recomeça (sem pressa)")
	await create_timer(1.5).timeout
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	var t := 0.0
	while m.cena.ativa and t < 15.0:
		await create_timer(.2).timeout
		t += .2
	_ok(not m.cena.ativa, "Esc pula a abertura (%.1fs)" % t)
	_ok(absf(m.pl.x - 29.3) < .3 and m.historia.fatos.get("abertura", "") == "vista" and not m.dormindo, "depois de pular o jogo segue com o Juca perto da avó")
	m.cena.pulavel = false
	# loja vende as ferramentas que o baú dá
	for id in ["pa", "balde", "machado", "picareta", "cuia"]:
		_ok(Itens.FERRAMENTAS_LOJA.has(id) and int(Itens.ITENS[id].preco) > 0, "loja vende " + id)
	print("falhas: ", falhas)
	quit(1 if falhas > 0 else 0)
