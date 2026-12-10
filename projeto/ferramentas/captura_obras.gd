extends SceneTree
## Capturas da etapa de limpar e consertar (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_obras.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
var cenas := []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _pos(x: float, z: float, zoom: float = 1.0) -> void:
	m.pl.x = x; m.pl.z = z; m.pl.f = -PI / 2
	m.alvo = Vector3(x, 0, z)
	m.clock_m = 10.0 * 60.0
	m.set_zoom(zoom)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		5: _pos(21.0, 10.4, 2.2)
		40: _salvar("bancada")
		41: _pos(38.5, 22.0, 1.3)
		80: _salvar("lavoura_niveis")
		81:
			m.hud.abrir_bancada()
		100: _salvar("painel_bancada")
		101:
			m.hud.fechar_painel()
			m.guardar("lenha", 14); m.guardar("pedra", 9); m.guardar("prego", 10)
			_pos(26.5, 28.4, 1.6)
			m.hud.abrir_conserto("ponte")
		130: _salvar("painel_ponte")
		131:
			m.hud.fechar_painel()
			m.guardar("tabua", 12); m.guardar("prego", 20); m.guardar("corda", 2)
			m.obras.consertar("ponte")
			for id in ["galinheiro", "chiqueiro", "celeiro", "estabulo"]:
				m.obras.consertar(id)
			_pos(26.5, 31.5, 1.6)
		170: _salvar("ponte_consertada")
		171: _pos(15.75, 11.5, 1.4)
		210: _salvar("galinheiro_chiqueiro_ok")
		211: _pos(43.0, 11.5, 1.2)
		250: _salvar("celeiro_estabulo_ok")
		251:
			quit()
	return false
