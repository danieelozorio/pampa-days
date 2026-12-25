extends SceneTree
## Teste sem tela da foice, da vara de pesca e do balde novo:
## godot --headless --path projeto --script res://ferramentas/teste_pesca.gd
var m: Node
var quadros := 0
var falhas := 0
var passo := 0
var antes := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _quadrados() -> Array:
	var r: Array = []
	for x in range(0, 90):
		for z in range(0, 90):
			r.append(Vector2i(x, z))
	return r

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5:
		return false
	if passo == 0:
		_ok(m.contar("foice") == 0 and m.contar("vara") == 0, "jogo novo começa sem foice e sem vara")
		m.pilas = 1000
		_ok(m.comprar("foice") == "" and m.comprar("vara") == "" and m.pilas == 1000 - 600, "compra a foice e a vara")
		_ok(m.comprar("vara") != "" and m.contar("vara") == 1, "não compra uma segunda vara")
		_ok(m.mao_ferr.has("Foice") and m.mao_ferr.has("Vara") and m.mao_ferr.has("Balde") and m.mao_ferr.has("Regador") and m.mao_ferr.has("Enxada"), "foice, vara, balde, regador e enxada vão na mão")
		_ok(m.mao_ferr["Balde"].get_parent().get_child_count() > 0 and m.mao_ferr.keys().count("Balde") == 1, "um balde só (o do Gabriel)")
		# sorteio da pesca
		_ok(m.sortear_peixe(0.1, 10.0) == "lambari" and m.sortear_peixe(0.5, 10.0) == "jundia" and m.sortear_peixe(0.70, 10.0) == "traira", "sorteio dos peixes")
		_ok(m.sortear_peixe(0.99, 10.0) == "" and m.sortear_peixe(0.99, 17.0) == "", "às vezes só belisca")
		_ok(m.sortear_peixe(0.8, 10.0) == "" and m.sortear_peixe(0.8, 17.0) != "", "no fim da tarde morde mais")
		# foice: 3 × 3 de cenouras prontas
		var q := Vector2i(-1, -1)
		for t in _quadrados():
			var ok := true
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var v: Vector2i = t + Vector2i(dx, dz)
					if m.roca.erro_arar(v) != "":
						ok = false
			if ok:
				q = t
				break
		_ok(q.x >= 0, "achou 3 × 3 de lavoura livre")
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				m.roca.arar(q + Vector2i(dx, dz))
		m.roca.plantar_saco(q, "cenoura")
		for v in m.roca.plantas:
			m.roca.plantas[v].dias = Itens.CULTURAS.cenoura.dias
			m.roca.plantas[v].estagio = 2
		antes = m.contar("cenoura")
		_ok(m.roca.pronta(q), "cenouras prontas")
		m.ceifar(q)
		passo = 1
		return false
	if passo == 1:
		if m.acao_t > 0:
			return false
		_ok(m.contar("cenoura") == antes + 9, "a foice colhe os 9 pés de uma vez (%d)" % (m.contar("cenoura") - antes))
		# pesca: na beira da água
		m.energia = 50.0
		m.pescar()
		passo = 2
		return false
	if passo == 2:
		if m.acao_t > 0:
			return false
		_ok(m.energia < 50.0, "pescar gasta energia")
		# Liberar tudo dá as duas, sem repetir
		for i in m.VAGAS:
			if m.mochila[i] != null and m.mochila[i].id in ["foice", "vara"]:
				m.mochila[i] = null
		_ok(m.dar("foice") and m.dar("vara") and not m.dar("vara"), "Liberar tudo dá foice e vara, uma de cada")
		print("FALHAS: %d" % falhas)
		Salvar.apagar()
		quit(1 if falhas > 0 else 0)
	return false
