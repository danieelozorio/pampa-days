extends SceneTree
## Juca ao lado de um homem, uma mulher e uma criança: godot --path projeto -s ferramentas/captura_escala.gd -- <arquivo.png>
var m: Node
var n := 0
func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	n += 1
	if n == 5:
		var cena := Node3D.new()
		root.add_child(cena)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("#e9e4d6")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color.WHITE
		env.environment.ambient_light_energy = .6
		cena.add_child(env)
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = Vector3(-50, 30, 0)
		cena.add_child(sol)
		var lista := [["juca", ""], ["peao", ""], ["erveira", "Anita"], ["guri", ""]]
		var x := -2.4
		for p in lista:
			var o: Node3D = (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate() if p[0] == "juca" else m.lugares.pessoa(p[0], p[1])
			if p[0] == "juca":
				Contorno.tamanho(o, 1.3)      # como no mapa (main.gd)
			o.position = Vector3(x, 0, 0)
			o.rotation.y = 0.0
			cena.add_child(o)
			x += 1.6
		var porta := MeshInstance3D.new()      # batente de 2,0 m (porta típica do kit da Vila)
		var bm := BoxMesh.new()
		bm.size = Vector3(.12, 2.0, 1.0)
		porta.mesh = bm
		porta.position = Vector3(4.2, 1.0, -.5)
		cena.add_child(porta)
		var cam := Camera3D.new()
		cam.current = true
		cena.add_child(cam)
		cam.position = Vector3(1.0, 1.1, 8.0)
		cam.look_at(Vector3(0, 1.0, 0))
		cam.fov = 35
		m.queue_free()
	if n == 12:
		root.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
