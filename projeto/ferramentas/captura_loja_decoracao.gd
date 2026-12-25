extends SceneTree
## Captura da aba Decoração da caixa de remessa (com tela):
## xvfb-run godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_loja_decoracao.gd -- <pasta>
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

func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			for c in root.find_children("*", "", true, false):   # sai da tela inicial
				if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
					c._entrar()
		10:
			m.pilas = 900
			m.hud.abrir_loja("decoracao")
		50: _foto("loja_1")
		51:
			var rol: ScrollContainer = m.hud.p_rolagem
			rol.scroll_vertical = 520
		90: _foto("loja_2")
		91:
			m.hud.p_rolagem.scroll_vertical = 1100
		130:
			_foto("loja_3")
			quit()
	return false
