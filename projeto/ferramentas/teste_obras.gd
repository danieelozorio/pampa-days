extends SceneTree
## Teste sem tela da reforma/ampliação e do campo do sul:
## godot --headless --path projeto --script res://ferramentas/teste_obras.gd
var m: Node
var passo := 0
var antes := {}
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _fim_acao() -> void:
	if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
		m.acao_meio = -1.0
		m.acao_efeito.call()
	m.acao_t = 0.0

func _ok(cond: bool, txt: String) -> void:
	print(("ok   " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _material(n: int) -> void:
	for id in ["tabua", "prego", "corda", "pedra"]:
		m.materiais[id] = n
	m.pilas = 100000

func _resumo(j: Node) -> Dictionary:
	var d := Salvar.coletar(j)
	d.erase("salvo_em")
	d.erase("bichos")
	return d

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		_ok(m.MH == 76, "mapa com 76 m de fundo")
		_ok(m.obras.obra_da_zona("Galinheiro") == "", "galinheiro sem conserto não amplia")
		_ok(m.obras.obra_da_zona("Casa") == "casa", "casa amplia desde o começo")
		_ok(m.obras.bloqueio_campo() != "", "campo bloqueado sem os consertos: " + m.obras.bloqueio_campo())
		_ok(m.celula(26.5, 48.5) == 1, "porteira sul fechada")
		# ver os níveis (menu Jogo): só troca o modelo
		var modelo := func(no: String) -> String:
			return m.mundo.find_child("Construcoes", true, false).get_node(no + "/Modelo").scene_file_path
		var real: PackedByteArray = m.colisao.duplicate()
		m.obras.mostrar_nivel(3)
		_ok(m.celula(30.0, 7.0) == 1 and m.celula(3.5, 6.0) == 1, "ver nível 3: colisão do puxado e do chiqueiro ampliado")
		_ok(modelo.call("Casa").ends_with("casa_n3.glb") and modelo.call("Galinheiro").ends_with("galinheiro_n2.glb"), "ver nível 3: sobrado e galinheiro ampliado")
		m.obras.mostrar_nivel(2)
		_ok(modelo.call("Casa").ends_with("casa_n2.glb") and modelo.call("Celeiro").ends_with("celeiro_n2.glb"), "ver nível 2")
		m.obras.mostrar_nivel(1)
		_ok(modelo.call("Casa").ends_with("casa.glb") and modelo.call("Estabulo").ends_with("estabulo_ok.glb"), "ver nível 1: consertado")
		_ok(m.obras.nivel("casa") == 1 and m.obras.feitos.is_empty(), "ver os níveis não muda o jogo")
		m.obras.mostrar_nivel(0)
		_ok(m.colisao == real, "colisão voltou à de verdade (nível 1)")
		_ok(modelo.call("Casa").ends_with("casa.glb") and modelo.call("Chiqueiro").ends_with("chiqueiro.glb"), "voltou ao que é de verdade")
		m.hud.abrir_menu_jogo()
		_ok(m.hud.painel_aberto, "menu Jogo abre com os botões de nível")
		m.hud.fechar_painel()
		m.hud.abrir_obra("casa")
		_ok(m.hud.painel_aberto, "painel da reforma da casa abre")
		m.hud.fechar_painel()
		m.hud.abrir_loja("obras")
		m.hud.fechar_painel()
		_material(500)
		for cid in Itens.CONSERTOS:
			m.fazer_conserto(cid); _fim_acao()
		_ok(m.obras.feitos.size() == 5, "5 consertos")
		for id in Itens.OBRAS_LOJA:
			if id == "ervateira":   # abre por missão e tem teste próprio (teste_ervateira.gd)
				continue
			var n := 0
			while m.obras.obra_da_zona({"casa": "Casa", "galinheiro": "Galinheiro", "chiqueiro": "Chiqueiro", "celeiro": "Celeiro", "estabulo": "Estábulo"}[id]) != "":
				_material(500)
				m.fazer_obra(id); _fim_acao()
				n += 1
			_ok(n == Itens.AMPLIACOES[id].size(), "%s ampliou %d vez(es), nível %d" % [id, n, m.obras.nivel(id)])
		_ok(m.ENERGIA_MAX == 140.0, "energia máxima 140 com o sobrado")
		_ok(m.bichos.vagas("galinha") == 10 and m.bichos.vagas("porco") == 10 and m.bichos.vagas("vaca") == 20 and m.bichos.vagas("ovelha") == 20 and m.bichos.capacidade("estabulo") == 3, "vagas 10/10/20 (celeiro dividido)/3 cavalos")
		# por dentro também cresce: sala maior e um lugar no cocho para cada bicho que cabe
		var it = m.interiores
		for id in ["galinheiro", "chiqueiro", "celeiro", "estabulo"]:
			it.entrar(id, true)
			var q: Dictionary = it.sala(id)
			var lug: int = it._montes[id].size() if it._montes.has(id) else int(q.baias)
			_ok(float(q.w) * float(q.d) > float(it.SALAS[id].w) * float(it.SALAS[id].d) and lug == m.bichos.capacidade(id), "%s por dentro: %.1f × %.1f m, %d lugares" % [id, q.w, q.d, lug])
			it.sair(true)
		_ok(m.celula(30.0, 6.5) == 1 and m.celula(30.0, 8.2) == 1 and m.celula(30.7, 6.5) == 0, "puxado da casa é sólido (e o leste dele livre)")
		_ok(m.celula(15.6, 9.25) == 0 and m.celula(14.5, 10.85) == 1, "galinheiro: tela velha saiu, nova entrou")
		_ok(m.celula(5.0, 8.5) == 0 and m.celula(2.4, 8.5) == 1, "chiqueiro: muro velho saiu, novo entrou")
		_ok(m.celula(43.0, 11.0) == 0 and m.celula(45.2, 11.0) == 1, "mangueira maior")
		_ok(m.celula(52.0, 10.5) == 0 and m.celula(54.8, 10.5) == 1, "piquete maior")
		_ok(m.celula(26.5, 11.2) == 0 and m.celula(26.5, 14.5) == 0, "trilha e frente da casa livres")
		# bichos nos cercados maiores
		for i in 8:
			m.pilas = 100000
			m.bichos.comprar("galinha")
		_ok(m.bichos.quantos("galinha") == 8, "8 galinhas")
		m.bichos.comprar("vaca"); m.bichos.comprar("ovelha")
		_ok(m.comprar_campo().begins_with("O campo"), "comprou o campo do sul")
		_ok(m.celula(26.5, 48.5) == 0, "porteira sul aberta")
		_ok(not m.lavoura_em(10.5, 68.5).is_empty(), "lavoura do sul aberta")
		_ok(m.celula(12.5, 59.5) == 2, "açude é água")
		var zn: Array = m.zona_em(40, 60)
		_ok(zn.size() > 0 and zn[0] == "Potreiro", "zona potreiro: %s" % [zn])
		m.dia = 1; m.clock_m = 5.0 * 60
	elif passo == 5:
		m.clock_m = 7.0 * 60
	elif passo == 7:
		var no_pasto := 0
		for b in m.bichos.lista:
			if b.a.get("pasto", false):
				no_pasto += 1
				_ok(b.a.z > 50 and b.a.z < 74 and m.chao_de_bicho(b.a.x, b.a.z), "%s solto no campo do sul (z %.1f)" % [b.nome, b.a.z])
		_ok(no_pasto == 2, "vaca e ovelha no potreiro de dia")
		var l: Array = m.bichos.nova_manha()
		var comeu := 0
		for b in m.bichos.lista:
			if b.tipo in ["vaca", "ovelha"] and int(b.amizade) > 0:
				comeu += 1
		_ok(comeu == 2, "pastaram sem trato")
		m.salvar()
		antes = _resumo(m)
		m.queue_free()
	elif passo == 9:
		m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
		root.add_child(m)
	elif passo == 12:
		var depois := _resumo(m)
		_ok(depois.obras == antes.obras, "obras voltaram do save: %s" % [depois.obras])
		_ok(m.ENERGIA_MAX == 140.0 and m.celula(26.5, 48.5) == 0 and m.celula(30.0, 6.5) == 1 and m.celula(30.7, 6.5) == 0, "energia, porteira e puxado depois de carregar")
		_ok(m.bichos.quantos("galinha") == 8, "8 galinhas depois de carregar")
		_ok(m.limpeza.total == m.mapa.obstaculos.size(), "obstáculos: %d" % m.limpeza.total)
		print("FALHAS: ", falhas)
		Salvar.apagar()
		quit(1 if falhas > 0 else 0)
	return false
