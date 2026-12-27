extends SceneTree
## O pescoço de todo mundo de perto: frente, lado, costas, câmera do jogo e conversa (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_pescocos.gd -- <pasta> [id,id...]
const Rostos_ := preload("res://ferramentas/captura_rostos.gd")
const POSES := [["parado", Vector3(1, .1, 0)], ["parado", Vector3(0, .1, 1)], ["parado", Vector3(-1, .1, .2)], ["parado", Vector3(1, .75, .5)], ["andar", Vector3(.7, .15, 1)]]
const LADO := 260
const POR_FOLHA := 8
var q := 0
var m: Node
var vps := []
var quem := []

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _boneco(g: Array) -> Node3D:
	if g[0] != "juca":
		return m.lugares.pessoa(g[0], g[1])
	var o: Node3D = m._cena("Jogador")      # igual a main._criar_personagens
	Vida.instalar(o, false, m.lugares.CABECA)
	Rostos.aplicar(o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D, "juca")
	Contorno.aplicar(o, 1.2, Color(.22, .15, .11), true)
	return o

func _process(_dt: float) -> bool:
	q += 1
	if q == 5:
		var a := OS.get_cmdline_user_args()
		for g in Rostos_.GENTE:
			if a.size() < 2 or g[0] in a[1].split(","):
				quem.append(g)
		for g in quem:
			for p in POSES:
				var vp := SubViewport.new()
				vp.size = Vector2i(LADO, LADO)
				vp.own_world_3d = true
				vp.msaa_3d = Viewport.MSAA_4X
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
				root.add_child(vp)
				var o := _boneco(g)
				vp.add_child(o)
				var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if an.has_animation(p[0]):
					an.play(p[0])
					an.seek(an.current_animation_length * .3, true)
					an.pause()
				var cam := Camera3D.new()
				cam.projection = Camera3D.PROJECTION_ORTHOGONAL
				cam.size = m.lugares._altura_osso(o) * .8
				vp.add_child(cam)
				var c := Vector3(0, m.lugares._altura_osso(o) * 1.08, 0)
				cam.look_at_from_position(c + (p[1] as Vector3).normalized() * 6.0, c)
				var sol := DirectionalLight3D.new()
				vp.add_child(sol)
				sol.look_at_from_position((p[1] as Vector3) + Vector3(.2, 1.2, .3), Vector3.ZERO)
				var amb := WorldEnvironment.new()
				amb.environment = Environment.new()
				amb.environment.background_mode = Environment.BG_COLOR
				amb.environment.background_color = Color("#8fae7a")
				amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
				amb.environment.ambient_light_color = Color("#fff4e2")
				amb.environment.ambient_light_energy = .6
				vp.add_child(amb)
				vps.append(vp)
	if q == 14:
		for v in vps:
			(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if q == 17:
		var n := POSES.size()
		for f in ceili(float(quem.size()) / POR_FOLHA):
			var linhas := mini(POR_FOLHA, quem.size() - f * POR_FOLHA)
			var folha := Image.create(LADO * n, LADO * linhas, false, Image.FORMAT_RGBA8)
			for i in linhas * n:
				var im := (vps[f * POR_FOLHA * n + i] as SubViewport).get_texture().get_image()
				im.convert(Image.FORMAT_RGBA8)
				folha.blit_rect(im, Rect2i(0, 0, LADO, LADO), Vector2i(i % n * LADO, i / n * LADO))
			folha.save_png("%s/pescoco_%d.png" % [OS.get_cmdline_user_args()[0], f])
		print("ok")
		quit()
	return false
