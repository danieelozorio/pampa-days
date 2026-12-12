extends SceneTree
## Capturas da reforma/ampliação e do campo do sul (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_ampliacao.gd -- <pasta>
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
		3:
			for id in Itens.CONSERTOS:
				m.obras.consertar(id)
			_pos(26.5, 12.5, 1.0)
		30: _salvar("a_antes_oeste")
		31: _pos(43.0, 12.5, 1.0)
		60: _salvar("a_antes_leste")
		61:
			for id in ["galinheiro", "chiqueiro", "celeiro", "estabulo", "casa"]:
				m.obras.ampliar(id)
			_pos(16.0, 12.5, 1.0)
		90: _salvar("b_n2_oeste")
		91: _pos(43.0, 12.5, 1.0)
		120: _salvar("b_n2_leste")
		121:
			m.obras.ampliar("casa")
			_pos(24.0, 12.5, 1.3)
		150: _salvar("c_casa_sobrado")
		151:
			m.obras.abrir_campo_sul()
			_pos(26.5, 60.0, 1.0)
		180: _salvar("d_campo_sul")
		181:
			m.pilas = 20000
			m.hud.abrir_loja("obras")
		200: _salvar("e_aba_obras")
		201:
			m.hud.fechar_painel()
			quit()
	return false
