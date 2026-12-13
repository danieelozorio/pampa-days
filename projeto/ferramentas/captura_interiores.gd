extends SceneTree
## Capturas dos interiores (scripts/interiores.gd), de dia e de noite. Com tela: xvfb-run + opengl3.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_interiores.gd -- <pasta>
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

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			m.clock_m = 10.0 * 60.0
			m.interiores.entrar("casa", true)
			m.pl.x = m.interiores.ORIGEM.x + 3.0; m.pl.z = m.interiores.ORIGEM.y + 2.2
		40: _salvar("casa_dentro_dia")
		41: m.clock_m = 21.5 * 60.0
		80:
			_salvar("casa_dentro_noite")
			quit()
	return false
