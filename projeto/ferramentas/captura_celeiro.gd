extends SceneTree
## Celeiro (largado, consertado, ampliado) e um prédio da Vila, para comparar o estilo.
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_celeiro.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _pos(x: float, z: float, zoom: float) -> void:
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
		3: _pos(39.0, 9.0, 0.9)
		30: _salvar("celeiro_largado")
		31:
			m.obras.consertar("celeiro")
			_pos(39.0, 9.0, 0.9)
		60: _salvar("celeiro_ok")
		61:
			m.obras.ampliar("celeiro")
			_pos(40.0, 9.0, 0.9)
		90: _salvar("celeiro_n2")
		91:
			m.lugares.viajar("vila", true)
		100: _pos(400.0 + 24.0, 22.0, 0.9)
		130:
			_salvar("vila")
			quit()
	return false
