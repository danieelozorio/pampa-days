extends SceneTree
## Dona Cida: corpo de frente ao lado do retrato da conversa (devem ser iguais). Salva capturas/mae/cida_frente_retrato.png
func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	root.add_child(m)
	await create_timer(.3).timeout
	var o: Node3D = m.lugares.pessoa("mae")
	m.add_child(o)
	o.position = Vector3(0, 300, 0)
	o.rotation.y = -PI / 2
	(o.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("parado")
	var c := Camera3D.new()
	m.add_child(c)
	c.fov = 20
	c.look_at_from_position(Vector3(0, 300.9, 6.0), Vector3(0, 300.75, 0))
	c.current = true
	var l := DirectionalLight3D.new()
	m.add_child(l)
	l.rotation_degrees = Vector3(-40, 20, 0)
	var tex: Texture2D = m.paineis.retrato("mae")
	for i in 60:
		await process_frame
	m.hud.visible = false
	await process_frame
	var corpo := root.get_texture().get_image()
	var ret := tex.get_image()
	ret.resize(corpo.get_height(), corpo.get_height())
	ret.convert(Image.FORMAT_RGBA8)
	var saida := Image.create(corpo.get_width() + ret.get_width(), corpo.get_height(), false, Image.FORMAT_RGBA8)
	saida.fill(Color("#a9c58a"))
	saida.blit_rect(corpo, Rect2i(Vector2i.ZERO, corpo.get_size()), Vector2i.ZERO)
	saida.blend_rect(ret, Rect2i(Vector2i.ZERO, ret.get_size()), Vector2i(corpo.get_width(), 0))
	DirAccess.make_dir_recursive_absolute("D:/Pama days/personagens/capturas/mae")
	saida.save_png("D:/Pama days/personagens/capturas/mae/cida_frente_retrato.png")
	print("ok cida")
	quit()
