extends SceneTree
## Captura de neve e arroio congelado (xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_neve.gd -- <pasta>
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

func _cena(x: float, z: float, nc: float, nevando: bool) -> void:
	m.dia = 66
	m.neve = nevando
	m.neve_chao = nc
	m.aplicar_estacao()
	m.neve_fx.emitting = nevando
	m.pl.x = x; m.pl.z = z; m.pl.f = -PI / 2
	m.alvo = Vector3(x, 0, z)
	m.clock_m = 10.5 * 60.0
	m.set_zoom(0.9)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3: _cena(22.0, 19.0, 1.0, true)
		12: root.get_texture().get_image().save_png(saida + "/neve_sitio.png")
		13: _cena(14.0, 29.0, 1.0, false)
		22: root.get_texture().get_image().save_png(saida + "/neve_arroio.png")
		23: _cena(14.0, 29.0, 0.32, false)
		32:
			root.get_texture().get_image().save_png(saida + "/neve_derretendo.png")
			Salvar.apagar()
			quit()
	return false
