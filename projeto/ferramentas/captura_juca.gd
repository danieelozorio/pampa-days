extends SceneTree
## Tira quadros das animações do Juca de lado: godot --path projeto -s ferramentas/captura_juca.gd -- <pasta> anim1,anim2
var juca: Node3D
var ap: AnimationPlayer
var fila: Array = []
var out := ""
var espera := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var anims: PackedStringArray = a[1].split(",")
	var vista := a[2] if a.size() > 2 else "lado"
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
	juca = (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate()
	cena.add_child(juca)
	var cam := Camera3D.new()
	cena.add_child(cam)
	if vista == "lado":
		cam.look_at_from_position(Vector3(0, .8, 4.2), Vector3(0, .75, 0))
	else:
		cam.look_at_from_position(Vector3(0, 3.0, 2.6), Vector3(0, .7, 0))
	cam.fov = 30
	juca.rotation.y = 0.0 if vista == "lado" else -PI / 2
	ap = juca.find_child("AnimationPlayer", true, false)
	for n in anims:
		var L := ap.get_animation(n).length
		for i in 6:
			fila.append([n, L * i / 6.0, i])
func _process(_d: float) -> bool:
	if espera > 0:
		espera -= 1
		if espera == 0:
			var f: Array = fila.pop_front()
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, f[0], f[2]])
		return false
	if fila.is_empty():
		return true
	var f: Array = fila[0]
	ap.play(f[0]); ap.seek(f[1], true); ap.pause()
	espera = 3
	return false
