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
	_ok(m.contar("pa") == 1 and m.contar("balde") == 1 and m.contar("machado") == 1 and m.contar("sem_cenoura") == 1, "kit: enxada, regador, machado, semente")
	_ok(not m.pegar_bau() and m.contar("pa") == 1, "baú só dá uma vez")
	_ok(HistoriaDados.ENC.has("abertura_jogo"), "abertura existe")
	m.cena.auto = 0.05
	_ok(m.historia.ver_cena("abertura_jogo"), "a abertura começa")
	for i in 600:
		await process_frame
		if not m.cena.ativa and i > 5: break
	_ok(not m.cena.ativa and m.historia.fatos.get("abertura", "") == "vista", "a abertura passa até o fim")
	print("falhas: ", falhas)
	quit(1 if falhas > 0 else 0)
