extends SceneTree
## Capturas do andar clicando com o mouse: clique de verdade (Input.parse_input_event, passa pelo HUD
## como um clique do jogador), a marca no chão e o Juca contornando até lá. Com tela: xvfb-run + opengl3.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_clique.gd -- <pasta>
var m: Node
var n := 0
var saida := "/tmp/capt"
var alvo := Vector2(21.5, 15.5)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome, "  juca ", Vector2(m.pl.x, m.pl.z), " ativo ", m.clique.ativo)

func _process(_dt: float) -> bool:
	n += 1
	match n:
		2:
			root.size = Vector2i(1280, 720)
			m.clock_m = 10.0 * 60.0
			m.pl.x = 26.5; m.pl.z = 12.0
		40:
			print("clicar ligado por padrão: ", m.clique.ligado)
			var tela: Vector2 = m.cam.unproject_position(Vector3(alvo.x, m.deck_y(alvo.x, alvo.y), alvo.y))
			for p in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = p
				ev.position = tela; ev.global_position = tela
				Input.parse_input_event(ev)
			print("clique na tela ", tela)
		52:
			_salvar("clique_1_andando")
		110:
			_salvar("clique_2_meio")
		260:
			_salvar("clique_3_chegou")
			quit()
	return false
