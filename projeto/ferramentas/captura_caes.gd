extends SceneTree
## Capturas dos cachorros (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_caes.gd -- <pasta>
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

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			m.caes.nova_manha(3)
			m.pl.x = 32.2; m.pl.z = 11.4; m.pl.f = -PI / 2
			m.alvo = Vector3(32.2, 0, 10.6)
			m.clock_m = 10.0 * 60.0
			m.set_zoom(1.9)
			var cs: Array = m.caes.caes
			cs[0].x = 31.2; cs[0].z = 11.2; cs[1].x = 33.2; cs[1].z = 11.3
		40: _salvar("caes_filhote")
		41:
			var f: Dictionary = m.caes.pastor()
			f.amizade = 1000
			m.caes.nova_manha(4)
			f.x = 33.2; f.z = 11.3
		80: _salvar("caes_adulto")
		81: quit()
	return false
