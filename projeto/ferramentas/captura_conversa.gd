extends SceneTree
## Câmera de conversa: antes (normal), durante (perto) e depois (volta ao normal). Save separado de teste.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_conversa.gd
var m: Node
var passo := 0
const SAIDA := "D:/Pama days/personagens/capturas/conversa"

func _initialize() -> void:
	Salvar.apagar()
	DirAccess.make_dir_recursive_absolute(SAIDA)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(SAIDA + "/" + nome + ".png")
	print("ok ", nome, " zoom_conversa ", m.zoom_conversa)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		5: m.lugares.viajar("vila", true)
		40:
			m.pl.x = 400.0 + 17.6 + 1.6
			m.pl.z = 20.6 + 1.6
		120: _salvar("1_antes")
		125: m.paineis.conversa("professora", "Professora Marlene", "Bom dia, Juca! Todo dia tenho uma pergunta nova sobre o Rio Grande.", [["Tchau", func(): pass]])
		220: _salvar("2_durante")
		225: m.hud.fechar_painel()
		330: _salvar("3_depois")
		335: quit()
	return false
