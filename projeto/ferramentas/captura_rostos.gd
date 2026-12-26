extends SceneTree
## Folha com o rosto de todos os moradores, de frente e na altura da câmera do jogo (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_rostos.gd -- <pasta> [prefixo]
const GENTE := [["juca", ""], ["peao", ""], ["patrao", ""], ["pecuarista", ""], ["pescador", ""], ["gaiteiro", ""], ["guarda", ""], ["guarda", "Seu Aparício"],
	["delegado", ""], ["padre", ""], ["ferreiro", ""], ["bolicheiro", ""], ["assador", ""], ["vovo", ""], ["guri", ""], ["guria", ""],
	["padeira", ""], ["enfermeira", ""], ["medica", ""], ["farmaceutica", ""], ["professora", ""], ["erveira", ""], ["dona_cida", ""], ["guia", ""],
	["prenda_azul", ""], ["prenda_rosa", ""], ["medica", "Dra. Helena"], ["prenda_azul", "Anita"], ["farmaceutica", "Dona Lúcia"], ["guia", "Jandira"], ["guia", "Arqueóloga Lígia"], ["guarda", "Cabo Isadora"]]
const LADO := 300
var q := 0
var m: Node
var vps := []

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _boneco(g: Array) -> Node3D:
	if g[0] != "juca":
		return m.lugares.pessoa(g[0], g[1])
	var o: Node3D = m._cena("Jogador")
	Rostos.aplicar(o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D, "juca")
	return o

func _montar(g: Array, dir: Vector3) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(LADO, LADO)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var o := _boneco(g)
	vp.add_child(o)
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	an.play("parado")
	an.advance(.2)
	var c := Vector3(0, m.lugares._altura_osso(o) * 1.33, 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = c.y * .56
	vp.add_child(cam)
	cam.look_at_from_position(c + dir.normalized() * 6.0, c)
	var sol := DirectionalLight3D.new()
	vp.add_child(sol)
	sol.look_at_from_position(c + Vector3(1.2, 1.3, 1.0), c)
	sol.light_energy = .8
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8fae7a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff4e2")
	env.ambient_light_energy = .6
	amb.environment = env
	vp.add_child(amb)
	return vp

func _process(_dt: float) -> bool:
	q += 1
	if q == 5:
		for g in GENTE:
			vps.append([_montar(g, Vector3(1, .06, .12)), _montar(g, Vector3(1, .75, .5))])
	if q == 12:
		for par in vps:
			for v in par:
				(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if q == 15:
		var a := OS.get_cmdline_user_args()
		var pref: String = a[1] if a.size() > 1 else "rostos"
		for k in 2:
			var folha := Image.create(LADO * 8, LADO * 4, false, Image.FORMAT_RGBA8)
			for i in vps.size():
				var im := (vps[i][k] as SubViewport).get_texture().get_image()
				im.convert(Image.FORMAT_RGBA8)
				folha.blit_rect(im, Rect2i(0, 0, LADO, LADO), Vector2i(i % 8 * LADO, i / 8 * LADO))
			folha.save_png("%s/%s_%s.png" % [a[0], pref, ["frente", "jogo"][k]])
		print("ok")
		quit()
	return false
