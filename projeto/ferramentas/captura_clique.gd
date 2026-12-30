extends SceneTree
## Capturas do andar clicando com o mouse: clique de verdade (Input.parse_input_event, passa pelo HUD
## como um clique do jogador), a marca no chão e o Juca contornando até lá. Com tela: xvfb-run + opengl3 e --fixed-fps 60.
## godot --fixed-fps 60 --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_clique.gd -- <pasta> [hora, padrão 10]
const FOTOS := [50, 80, 110, 260]
var m: Node
var n := 0
var saida := "/tmp/capt"
var hora := 10.0
var alvo := Vector2(21.5, 15.5)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		hora = float(a[1])
	Salvar.apagar()
	load("res://scripts/tela_inicial.gd").vista = true   # direto no sítio, sem o menu inicial na frente
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome, "  juca ", Vector2(m.pl.x, m.pl.z), " ativo ", m.clique.ativo)

func _process(_dt: float) -> bool:
	n += 1
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# só desenha os quadros perto de cada foto (precisa de --fixed-fps; tirar se o jogo usar GPUParticles)
		RenderingServer.render_loop_enabled = n < 4 or FOTOS.any(func(f): return n > f - 6 and n <= f)
	match n:
		2:
			root.size = Vector2i(960, 540)
			m.clock_m = hora * 60.0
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
		50:
			_salvar("clique_0_onda")
		80:
			_salvar("clique_1_andando")
		110:
			_salvar("clique_2_meio")
		260:
			_salvar("clique_3_chegou")
			quit()
	return false
