extends SceneTree
## As seis moças com quem o Juca poderá casar, lado a lado (rostos, cabelo, silhueta e roupa de trabalho).
## godot --rendering-driver opengl3 --path projeto --resolution 1400x560 --script res://ferramentas/captura_mocas.gd -- [saida]
const MOCAS := [["medica", "Dra. Helena"], ["prenda_azul", "Anita"], ["farmaceutica", "Dona Lúcia"],
	["guia", "Jandira"], ["professora", "Arqueóloga Lígia"], ["prenda_azul", "Cabo Isadora"]]
func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	root.add_child(m)
	await create_timer(.3).timeout
	var a := OS.get_cmdline_user_args()
	var perto: bool = a.size() > 0 and a[0] == "perto"
	for i in MOCAS.size():
		var o: Node3D = m.lugares.pessoa(MOCAS[i][0], MOCAS[i][1])
		m.add_child(o)
		o.position = Vector3((i - 2.5) * 1.1, 300, 0)
		o.rotation.y = -PI / 2
		var ap := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ap.play("parado")
	var c := Camera3D.new()
	m.add_child(c)
	c.fov = 28
	if perto:
		c.look_at_from_position(Vector3(0, 301.3, 4.6), Vector3(0, 301.0, 0))
		c.fov = 24
	else:
		c.look_at_from_position(Vector3(0, 306.5, 6.0), Vector3(0, 300.6, 0.2))
	c.current = true
	var l := DirectionalLight3D.new()
	m.add_child(l)
	l.rotation_degrees = Vector3(-40, 20, 0)
	for i in 40:
		await process_frame
	m.hud.visible = false
	for i in 5:
		await process_frame
	DirAccess.make_dir_recursive_absolute("D:/Pama days/personagens/capturas/mocas")
	root.get_texture().get_image().save_png("D:/Pama days/personagens/capturas/mocas/mocas%s.png" % ("_perto" if perto else ""))
	print("ok mocas")
	quit()
