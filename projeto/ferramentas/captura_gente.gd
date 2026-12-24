extends SceneTree
## Captura do Juca no sítio, na Vila e no CTG (com tela).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_gente.gd -- <pasta>
var m: Node
var passo := 0
var saida := "D:/Pama days/personagens/capturas/gente"

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	DirAccess.make_dir_recursive_absolute(saida)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		90: _salvar("sitio")
		100: m.lugares.viajar("vila", true)
		160: m.pl.x = 400.0 + 17.6 + 1.5; m.pl.z = 20.6 + 2.5
		220: _salvar("vila")
		230: m.lugares.viajar("ctg", true)
		350: _salvar("ctg")
		360: quit()
	return false
