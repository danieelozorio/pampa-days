extends SceneTree
## Juca com a cuia ou a tesoura na mão, em alguns quadros de cada gesto (para acertar o encaixe):
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_mao.gd -- <pasta> usar_item,interagir [cuia|tesoura]
var ap: AnimationPlayer
var fila: Array = []
var out := ""
var qual := "cuia"
var espera := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var anims: PackedStringArray = (a[1] if a.size() > 1 else "usar_item,segurando").split(",")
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
	var juca: Node3D = (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate()
	cena.add_child(juca)
	qual = a[2] if a.size() > 2 else "cuia"
	# o item no osso da mão, do mesmo jeito que main._preparar_ferramentas
	var esq: Skeleton3D = juca.find_children("*", "Skeleton3D", true, false)[0]
	var mao := BoneAttachment3D.new()
	mao.bone_name = "handslot.r"
	esq.add_child(mao)
	var MAIN = load("res://scripts/main.gd")
	var kit: String = MAIN.CUIA_GLB if qual == "cuia" else MAIN.TESOURA_GLB
	var c := (load(kit) as PackedScene).instantiate()
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = (mi as Node3D).transform
		mi.get_parent().remove_child(mi)
		mao.add_child(mi)
		(mi as Node3D).transform = t if qual == "cuia" else Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO) * t
	c.free()
	var cam := Camera3D.new()
	cena.add_child(cam)
	cam.look_at_from_position(Vector3(1.6, 1.3, 2.4), Vector3(0, .8, 0))
	cam.fov = 26
	juca.rotation.y = .3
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
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, qual, f[0], f[2]])
		return false
	if fila.is_empty():
		return true
	var f: Array = fila[0]
	ap.play(f[0])
	ap.seek(f[1], true)
	ap.pause()
	espera = 3
	return false
