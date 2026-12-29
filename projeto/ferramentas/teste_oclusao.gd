extends SceneTree
## Teste sem tela da oclusão de ambiente: toda construção e peça tem mancha assada, a malha do chão acompanha
## as obras, os lugares e as salas, e o nível 0 volta tudo ao que era.
## godot --headless --path projeto --script res://ferramentas/teste_oclusao.gd
const FORA := ["trapiche", "pinguela", "barco_a", "barco_b", "bandeirinhas", "cancha_osso"]
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _nivel(v: int) -> void:
	m.graficos.cfg.oclusao = v
	m.graficos.modulos.oclusao.aplicar(m.graficos.cfg, false)
	_quadros()

func _quadros() -> void:
	for i in 4:
		m.graficos.modulos.oclusao.atualizar(.016)

func _ovais() -> Array:
	return m.mundo.get_children().filter(func(c): return c is MeshInstance3D and String(c.name).contains("SombraPredio"))

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/oclusao.json"))
	for id in m.obras.NOS:
		for g in [m.obras.modelo_real(id), m.obras.modelo_glb(id, 1), m.obras.modelo_glb(id, 2)]:
			_ok(dados.has((g as String).get_file().get_basename()), "%s tem mancha assada" % g.get_file())
	for l in ["vila", "ctg", "mata", "lagoa", "missoes", "acampamento"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/lugar_%s.json" % l))
		var faltam := {}
		for q in d.pecas:
			if not dados.has(q.n) and not q.n in FORA:
				faltam[q.n] = true
		_ok(faltam.is_empty(), "%s: todas as peças têm mancha %s (senão rode assar_oclusao.gd)" % [l, faltam.keys()])
	_nivel(0)
	_ok(not m.mundo.has_node("OclusaoChao") and _ovais().all(func(c): return c.visible), "nível 0: nada criado")
	_nivel(1)
	var a1: int = m.mundo.get_node("OclusaoChao").mesh.get_faces().size()
	_ok(_ovais().all(func(c): return not c.visible), "nível 1: as ovais dos prédios somem")
	_nivel(2)
	var chao: Node = m.mundo.get_node("OclusaoChao")
	_ok(chao.mesh.get_faces().size() > a1, "nível 2: entram as peças pequenas e as cercas")
	m.obras.mostrar_nivel(2)
	_quadros()
	_ok(m.mundo.get_node("OclusaoChao") != chao, "a obra troca o modelo e o chão é refeito")
	_ok(m.mundo.find_children("OclusaoChao*", "", false, false).size() == 1, "uma malha só no sítio")
	m.lugares.viajar("vila", true)
	_quadros()
	_ok(m.lugares._prontos.vila.no.has_node("OclusaoChao"), "a Vila ganha a malha ao chegar")
	m.lugares.voltar_para_casa()
	_quadros()
	m.interiores.entrar("casa", true)
	_quadros()
	_ok(m.interiores._salas.casa.has_node("OclusaoSala"), "a sala da casa ganha a malha")
	_nivel(0)
	_ok(not m.mundo.has_node("OclusaoChao") and not m.lugares._prontos.vila.no.has_node("OclusaoChao")
		and not m.interiores._salas.casa.has_node("OclusaoSala"), "desligar limpa tudo")
	_ok(_ovais().all(func(c): return c.visible), "desligar devolve as ovais")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
