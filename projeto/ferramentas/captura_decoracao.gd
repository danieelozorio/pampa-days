extends SceneTree
## Capturas da decoração (com tela): xvfb-run godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_decoracao.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _poe(id: String, lugar: String, x: float, z: float, giro := 0.0) -> void:
	var q := {"id": id, "lugar": lugar, "x": x, "z": z, "giro": giro, "no": null}
	m.decoracao.postos.append(q)
	m.decoracao._criar_no(q)

func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			m.clock_m = 10.0 * 60.0
			m.decoracao.dar_amostra()
			m.interiores.entrar("casa", true)
		8:
			_poe("tapete_grande", "casa", 2.1, 3.1)
			_poe("poltrona", "casa", 1.9, 3.1, 90.0)
			_poe("mesinha", "casa", 3.2, 2.2)
			_poe("abajur", "casa", 1.4, 4.4)
			_poe("vaso", "casa", 6.4, 3.6)
			_poe("estante", "casa", 3.9, 0.35)
			_poe("quadro", "casa", 6.3, 0.0)
			_poe("retrato", "casa", 0.0, 3.2, 90.0)
			_poe("banquinho", "casa", 2.8, 3.4)
			var o: Vector2 = m.interiores.origem("casa")
			m.pl.x = o.x + 4.5; m.pl.z = o.y + 3.8; m.pl.f = PI / 2
			m.alvo = Vector3(m.pl.x, 0, m.pl.z)
			m.decoracao.alternar()
		40: _foto("casa")
		41:
			m.decoracao.alternar()
			m.interiores.sair(true)
			_poe("banco", "fora", 22.0, 13.2)
			_poe("barril", "fora", 24.2, 13.0)
			_poe("roda_carroca", "fora", 25.3, 12.8, 20.0)
			_poe("lampiao", "fora", 20.0, 12.6)
			_poe("canteiro", "fora", 22.6, 14.4)
			_poe("vaso", "fora", 19.4, 14.0)
			m.pl.x = 22.5; m.pl.z = 15.5; m.pl.f = -PI / 2
			m.alvo = Vector3(22.5, 0, 15.5)
			m.set_zoom(1.6)
			m.decoracao.alternar()
		80: _foto("patio")
		81:
			m.decoracao.alternar()
			m.pilas = 500
			m.hud.abrir_loja("decoracao")
		120:
			_foto("loja")
			quit()
	return false
