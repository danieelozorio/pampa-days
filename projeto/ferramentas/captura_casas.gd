extends SceneTree
## Capturas da casa nos 3 níveis (modelos do Hunyuan3D). Com tela: xvfb-run + opengl3.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_casas.gd -- <pasta>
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
		3: _pos(26.5, 10.5, 1.0)
		30: _salvar("casa_n1")
		31:
			m.obras.ampliar("casa")
			_pos(26.0, 10.5, 1.0)
		60: _salvar("casa_n2")
		61:
			m.obras.ampliar("casa")
			_pos(26.0, 10.5, 1.0)
		90: _salvar("casa_n3")
		91: _pos(26.0, 2.6, 1.4)
		120: _salvar("casa_n3_atras")
		121: _pos(26.0, 12.0, 0.8)
		150:
			_salvar("casa_n3_longe")
			quit()
	return false
