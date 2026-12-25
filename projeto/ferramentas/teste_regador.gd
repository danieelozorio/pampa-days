extends SceneTree
## Teste sem tela dos níveis do regador (1, 3 e 9 quadrados regados, água cresce) (1, 3 e 9 quadrados), da melhoria e do save:
## godot --headless --path projeto --script res://ferramentas/teste_regador.gd
var m: Node
var passo := 0

func _initialize() -> void:
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _livre(q: Vector2i) -> bool:
	return m.roca.erro_arar(q) == "" and not m.roca.tem_planta(q)

func _centro() -> Vector2i:
	for z in range(10, 60):
		for x in range(5, 60):
			var ok := true
			for dz in range(-5, 6):
				for dx in [-1, 0, 1]:
					if not _livre(Vector2i(x + dx, z + dz)):
						ok = false
			if ok:
				return Vector2i(x, z)
	return Vector2i(-1, -1)

func _rega(q: Vector2i) -> int:
	m.acao_t = 0.0
	m.pl.x = q.x + .5; m.pl.z = q.y - 0.5; m.pl.f = -PI / 2
	m._atualizar_cursor()
	# afofa os 3 × 3 em volta para ter o que regar
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			m.roca.arar(q + Vector2i(dx, dz))
	m.balde_agua = m.agua_max()
	var antes: int = m.roca.molhado.size()
	m.escolher(m._vaga_de("balde"))
	m.usar()
	if m.acao_t > 0 and m.acao_efeito.is_valid():
		m.acao_efeito.call()
	m.acao_t = 0.0
	return m.roca.molhado.size() - antes

func _process(_dt: float) -> bool:
	passo += 1
	if passo < 3:
		return false
	var falhas := 0
	var c := _centro()
	print("centro livre: ", c)
	var n1 := _rega(c)
	print("nível 1: ", n1, " (esperado 1), água máx ", m.agua_max())
	if n1 != 1 or m.agua_max() != 12: falhas += 1
	m.guardar("tabua", 10); m.guardar("pedra", 30); m.guardar("ferro", 20); m.guardar("carvao", 20); m.pilas = 5000
	print("melhorar 2: '", m.melhorar_ferramenta("balde"), "'")
	var n2 := _rega(c + Vector2i(0, 4))
	print("nível 2: ", n2, " (esperado 3), água máx ", m.agua_max())
	if n2 != 3 or m.nivel_ferr("balde") != 2 or m.agua_max() != 36: falhas += 1
	print("melhorar 3: '", m.melhorar_ferramenta("balde"), "'")
	var n3 := _rega(c + Vector2i(0, -4))
	print("nível 3: ", n3, " (esperado 9), água máx ", m.agua_max())
	if n3 != 9 or m.nivel_ferr("balde") != 3 or m.agua_max() != 72: falhas += 1
	Salvar.gravar(m)
	m.niveis["balde"] = 1
	Salvar.aplicar(m, Salvar.ler())
	Salvar.apagar()
	print("depois de salvar e carregar: nível=", m.nivel_ferr("balde"))
	if m.nivel_ferr("balde") != 3: falhas += 1
	print("FALHAS: ", falhas)
	quit(falhas)
	return true
