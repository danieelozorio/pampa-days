extends SceneTree
## Teste sem tela do "Liberar tudo" (menu Jogo):
## godot --headless --path projeto --script res://ferramentas/teste_liberar.gd
var m: Node
var quadros := 0
var falhas := 0
var n_bichos := 0
var recarregou := -1

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	quadros += 1
	if recarregou >= 0:
		if quadros < recarregou + 5:
			return false
		_ok(m.obras.campo_sul and Itens.CONSERTOS.keys().all(func(c): return m.obras.feitos.has(c)) and m.ervateira.nivel() == 3, "obras voltaram do save")
		_ok(m.bichos.lista.size() == n_bichos, "bichos voltaram do save (%d)" % m.bichos.lista.size())
		_ok(m.nivel_ferr("machado") == 2 and not m.caes.pastor().is_empty(), "aço e filhote voltaram do save")
		print("FALHAS: %d" % falhas)
		Salvar.apagar()
		quit(1 if falhas > 0 else 0)
		return false
	if quadros < 5:
		return false
	# as casas novas são mais rasas que a antiga: atrás delas é livre, dentro é sólido
	_ok(m._livre(26.5, 4.6) and m._livre(24.0, 5.2), "atrás da casa nova é livre")
	_ok(not m._livre(26.5, 7.5) and not m._livre(24.0, 6.5), "dentro da casa nova é sólido")
	print(m.liberar_tudo())
	_ok(m._livre(26.5, 4.6) and not m._livre(26.5, 7.5), "sobrado: atrás livre, dentro sólido")
	_ok(m.celula(30.0, 7.0) == 1 and m.celula(30.7, 7.0) == 0, "puxado sólido, leste dele livre")
	for cid in Itens.CONSERTOS:
		_ok(m.obras.feitos.has(cid), "consertado: " + cid)
	_ok(not m.mapa.bridges[0].quebrada, "ponte inteira")
	for id in Itens.AMPLIACOES:
		_ok(m.obras.proxima(id).is_empty(), "reformado até o fim: %s (nível %d)" % [id, m.obras.nivel(id)])
	_ok(m.obras.campo_sul, "campo do sul aberto")
	for f in Itens.MELHORIA:
		_ok(m.nivel_ferr(f) == (3 if Itens.MELHORIA_3.has(f) else 2), "ferramenta de aço: " + f)
	for t in Itens.BICHOS_LOJA:
		_ok(m.bichos.quantos(t) == m.bichos.cota(t) and m.bichos.quantos(t) > 0 and m.bichos.pode_comprar(t).begins_with("Não cabe"), "%s: %d (%d vagas)" % [t, m.bichos.quantos(t), m.bichos.vagas(t)])
	_ok(not m.caes.pastor().is_empty(), "filhote de pastor no sítio")
	_ok(m.liberar_tudo() == "Já estava tudo liberado.", "segunda vez não faz nada")
	# ver outro nível (menu Jogo) troca também a colisão, e volta igual
	m.bichos._process(0.0)   # cochos das construções consertadas
	var real: PackedByteArray = m.colisao.duplicate()
	_ok(m.obras.colisao_nos_niveis(m.obras.niveis) == real, "colisão refeita a partir do nível 1 bate com a de verdade")
	m.obras.mostrar_nivel(1)
	_ok(m.celula(30.0, 7.0) == 0, "ver nível 1: sem o puxado da casa")
	_ok(m.celula(3.5, 6.0) == 0 and m.celula(14.0, 4.0) == 0, "ver nível 1: chiqueiro e galinheiro sem a parte nova")
	_ok(m.celula(6.5, 6.0) == 1 and not m._livre(26.5, 7.5), "ver nível 1: chiqueiro e casa velhos continuam sólidos")
	m.obras.mostrar_nivel(2)
	_ok(m.celula(30.0, 7.0) == 1 and m.celula(3.5, 6.0) == 1, "ver nível 2: puxado e chiqueiro ampliado sólidos")
	m.obras.mostrar_nivel(0)
	_ok(m.colisao == real, "voltou à colisão de verdade")
	# monta o jogo de novo do zero: tem que voltar tudo do save
	n_bichos = m.bichos.lista.size()
	root.remove_child(m)
	m.free()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	recarregou = quadros
	return false
