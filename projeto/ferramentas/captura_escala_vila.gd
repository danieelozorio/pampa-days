extends SceneTree
## Juca ao lado de moradores na Vila, com a câmera do jogo (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_escala_vila.gd -- <arquivo.png>
var m: Node
var passo := 0
func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_dt: float) -> bool:
	passo += 1
	if passo >= 140 and passo < 640 and passo % 12 == 0:
		for k in [KEY_ESCAPE, KEY_F, KEY_2, KEY_F, KEY_F]:
			for pr in [true, false]:
				var e := InputEventKey.new()
				e.keycode = k; e.physical_keycode = k; e.pressed = pr
				Input.parse_input_event(e)
	match passo:
		90:
			for c in m.hud.find_children("*", "", true, false):
				if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
					c._entrar()
		400: m.lugares.viajar("vila", true)
		650: m.pl.x = 400.0 + 17.6 + 1.5; m.pl.z = 20.6 + 2.5
		655:
			var ids := [["peao", ""], ["padeira", ""], ["erveira", "Anita"], ["guri", ""], ["guarda", ""], ["vovo", ""]]
			for i in ids.size():
				var p: Node3D = m.lugares.pessoa(ids[i][0], ids[i][1])
				m.lugares.add_child(p)
				p.position = Vector3(400.0 + 17.6 + 1.5 - 4.2 + (i + (1 if i > 2 else 0)) * 1.0, m.lugares.altura(417.6 + i, 23.1), 23.6 + 1.6)
				p.rotation.y = -PI / 2
				p.find_child("AnimationPlayer", true, false).play("parado")
		760:
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
			quit()
	return false
