extends SceneTree
## Fila de moradores de verdade (malha própria + roupas e rosto do Acessorios), de frente. Não mexe no save.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_roupas.gd -- [ids separados por vírgula]
var ids := ["peao", "ferreiro", "pescador", "vovo", "professora", "guria", "padeira", "patrao", "bolicheiro", "assador", "padre", "medica"]
var n := 0
var saida := ""
var anims := ["parado"]

func _pessoa(id: String, modelar := true) -> Node3D:
	var o := (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate() as Node3D
	var corpo := o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var src := (load("res://assets/modelos/pessoas/%s.glb" % ("erveira" if id == "dona_cida" else id)) as PackedScene).instantiate()
	var m := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	corpo.mesh = Rostos.modelar(m.mesh, m.skin, id) if modelar else m.mesh
	corpo.skin = m.skin
	for i in corpo.mesh.get_surface_count():
		var mt := corpo.mesh.surface_get_material(i) as StandardMaterial3D
		mt.roughness = .85
		if id == "dona_cida":
			mt = mt.duplicate()
			mt.albedo_texture = load("res://assets/modelos/pessoas/dona_cida.jpg")
			corpo.mesh.surface_set_material(i, mt)
		if mt.albedo_texture == null:
			mt.vertex_color_use_as_albedo = true
			mt.vertex_color_is_srgb = true
	src.free()
	return o

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	saida = a[1] if a.size() > 1 else "x"
	if a.size() > 2:
		anims = Array(a[2].split(","))
	if a.size() > 0:
		ids = Array(a[0].split(","))
	for i in ids.size():
		var o := _pessoa(ids[i], not (a.size() > 1 and a[1] == "antes"))
		root.add_child(o)
		var cp: Array = ((load("res://scripts/lugares.gd") as GDScript).CORPO.get(ids[i], [1.45, 1.0, 1.2]) as Array).duplicate()
		if a.size() > 3:
			cp[2] = float(a[3])
		Vida.instalar(o, false, cp[2], (load("res://scripts/lugares.gd") as GDScript).BARRIGA.get(ids[i], 1.0))
		Acessorios.vestir(o, ids[i])
		Acessorios.rosto(o, ids[i])
		Contorno.tamanho(o, cp[0], cp[1])
		Contorno.aplicar(o, 1.1)
		o.position = Vector3((i - (ids.size() - 1) * .5) * 1.0, 0, 0)
		o.rotation.y = -PI / 2
		var ap := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var an: String = anims[i % anims.size()]
		for lp in ["andar", "parado", "trabalhando", "segurando", "acenar", "comemorar", "cavando"]:
			if ap.has_animation(lp):
				ap.get_animation(lp).loop_mode = Animation.LOOP_LINEAR
		ap.play(an)
		ap.seek(.2 + .13 * i, true)
	var c := Camera3D.new()
	root.add_child(c)
	c.fov = 28
	var alta := saida.contains("alta")
	var perto := a.size() > 1 and not alta
	c.look_at_from_position(Vector3(0, 7.5, 6.5) if alta else (Vector3(0, .95, 5.2) if perto else Vector3(0, 1.9, 7.5)), Vector3(0, 0.6 if alta else (.95 if perto else 1.1), 0.4))
	c.fov = 32 if alta else 28
	var l := DirectionalLight3D.new()
	root.add_child(l)
	l.rotation_degrees = Vector3(-40, 20, 0)

func _process(_dt: float) -> bool:
	n += 1
	if n == 30:
		root.get_texture().get_image().save_png("D:/Pama days/personagens/capturas/vida/roupas_" + saida + ".png")
		quit()
	return false
