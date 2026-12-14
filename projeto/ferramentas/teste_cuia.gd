extends SceneTree
## Teste sem tela da cuia de chimarrão (Itens.MATE):
## godot --headless --path projeto --script res://ferramentas/teste_cuia.gd
var m: Node
var quadros := 0
var falhas := 0
var passo := 0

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
	if quadros < 5:
		return false
	if passo == 0:
		_ok(m.contar("cuia") == 1, "jogo novo começa com a cuia")
		_ok(m.mao_ferr.has("Cuia"), "a cuia vai na mão do Juca")
		_ok(not m.dar_cuia() and m.contar("cuia") == 1, "não dá uma segunda cuia")
		m.energia = 20.0
		m.sel = m.mochila.find(m.mochila.filter(func(v): return v != null and v.id == "cuia")[0])
		m.usar()
		passo = 1
		return false
	if passo == 1:
		if m.acao_t > 0:
			return false
		_ok(is_equal_approx(m.energia, 20.0 + Itens.MATE.energia) and m.mates == 1, "um mate: +%d de energia (%.0f)" % [Itens.MATE.energia, m.energia])
		m.mates = Itens.MATE.por_dia
		m.usar()
		_ok(m.acao_t <= 0 and m.mates == Itens.MATE.por_dia, "erva lavada: não toma mais hoje")
		var d := Salvar.coletar(m)
		_ok(int(d.mates) == Itens.MATE.por_dia, "os mates do dia vão no save")
		# jogo salvo de antes da cuia: ela entra na mochila ao carregar
		for i in m.VAGAS:
			if m.mochila[i] != null and m.mochila[i].id == "cuia":
				m.mochila[i] = null
		_ok(m.dar_cuia() and m.contar("cuia") == 1, "save antigo ganha a cuia")
		m._virar_dia(false)
		_ok(m.mates == 0, "ao acordar a erva é nova")
		print("FALHAS: %d" % falhas)
		Salvar.apagar()
		quit(1 if falhas > 0 else 0)
	return false
