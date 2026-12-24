extends SceneTree
## Capturas do painel de presente e da página do caderno (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_amizade.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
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
		5:
			m.amizade.pontos["helena"] = 640
			m.amizade.descobertos["helena"] = {"cha": "adora", "traira": "odeia", "pao": "gosta"}
			m.guardar("cha", 2); m.guardar("pao", 1); m.guardar("ovo", 3)
			m.paineis.presente({"nome": "Dra. Helena", "id": "medica"})
		40: _salvar("presente")
		41: m.paineis.pagina(m.amizade.pessoa("Dra. Helena"))
		80: _salvar("caderno_helena")
		81: quit()
	return false
