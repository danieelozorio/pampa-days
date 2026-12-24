extends SceneTree
## Captura da irrigação (com tela): xvfb-run godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_irrigacao.gd -- <pasta>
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

func _pos(x: float, z: float, zoom: float) -> void:
	m.pl.x = x; m.pl.z = z; m.pl.f = -PI / 2
	m.alvo = Vector3(x, 0, z)
	m.clock_m = 10.0 * 60.0
	m.set_zoom(zoom)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			m.obras.consertar("ponte")
			m.obras.abrir_campo_sul()
			m.irrigacao.subir(3)
			_pos(22.0, 26.0, 1.0)
		50:
			root.get_texture().get_image().save_png(saida + "/irrigacao_geral.png")
			_pos(31.0, 28.5, 1.8)
		90:
			root.get_texture().get_image().save_png(saida + "/irrigacao_roda.png")
			quit()
	return false
