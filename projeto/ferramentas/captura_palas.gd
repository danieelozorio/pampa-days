extends SceneTree
## Quem usa pala ou xale, de vários lados e em várias poses (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_palas.gd -- <arquivo.png>
const POSES := [["parado", Vector3(1, .1, 0)], ["parado", Vector3(0, .1, 1)], ["parado", Vector3(-1, .1, .2)], ["parado", Vector3(1, .75, .5)],
	["andar", Vector3(.7, .15, 1)], ["segurando", Vector3(1, .2, .5)], ["trabalhando", Vector3(.8, .2, .8)], ["sentado_cadeira", Vector3(1, .3, .7)], ["sentado_chao", Vector3(1, .3, .7)]]
const QUEM := ["peao", "patrao", "pecuarista", "pescador", "gaiteiro", "guia", "vovo", "dona_cida"]
const LADO := 220
var q := 0
var m: Node
var vps := []

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _process(_dt: float) -> bool:
	q += 1
	if q == 5:
		for id in QUEM:
			for p in POSES:
				var vp := SubViewport.new()
				vp.size = Vector2i(LADO, LADO)
				vp.own_world_3d = true
				vp.msaa_3d = Viewport.MSAA_4X
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
				root.add_child(vp)
				var o: Node3D = m.lugares.pessoa(id)
				vp.add_child(o)
				var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if an.has_animation(p[0]):
					an.play(p[0])
					an.seek(an.current_animation_length * .3, true)
					an.pause()
				var cam := Camera3D.new()
				cam.projection = Camera3D.PROJECTION_ORTHOGONAL
				cam.size = 2.0
				vp.add_child(cam)
				var c := Vector3(0, .95, 0)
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
		var folha := Image.create(LADO * POSES.size(), LADO * QUEM.size(), false, Image.FORMAT_RGBA8)
		for i in vps.size():
			var im := (vps[i] as SubViewport).get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			folha.blit_rect(im, Rect2i(0, 0, LADO, LADO), Vector2i(i % POSES.size() * LADO, i / POSES.size() * LADO))
		folha.save_png(OS.get_cmdline_user_args()[0])
		print("ok")
		quit()
	return false
