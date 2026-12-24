extends Node
## Cenário 3D pequeno dos minijogos das festas (festas.gd): um SubViewport com mundo próprio,
## câmera, sol, céu, chão e os modelos do jogo (Juca, moradores, bichos, peças da Vila e do CTG).
## festas.gd só move os objetos; as regras e a nota continuam lá.

var jogo: Node
var vp: SubViewport
var raiz: Node3D
var cam: Camera3D
var sol: DirectionalLight3D

## Monta o viewport (tamanho em pixels) dentro de pai. chao: cor do chão; ceu: cor do horizonte.
func montar(j: Node, pai: Control, tam: Vector2, chao: Color, ceu := Color("#a9d2ea")) -> void:
	jogo = j
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.custom_minimum_size = tam
	cont.size = tam
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(cont)
	vp = SubViewport.new()
	vp.size = Vector2i(tam)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.handle_input_locally = false
	cont.add_child(vp)
	raiz = Node3D.new()
	vp.add_child(raiz)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = ceu.darkened(.18)
	sm.sky_horizon_color = ceu.lightened(.35)
	sm.ground_horizon_color = ceu.lightened(.35)
	sm.ground_bottom_color = chao.darkened(.3)
	var sky := Sky.new()
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .42
	env.tonemap_exposure = .7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = ceu.lightened(.35)
	env.fog_density = .006
	var we := WorldEnvironment.new()
	we.environment = env
	raiz.add_child(we)
	sol = DirectionalLight3D.new()
	sol.light_energy = .75
	sol.light_color = Color("#fff1d6")
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 30.0
	raiz.add_child(sol)
	sol.look_at_from_position(Vector3(-5, 9, 6), Vector3(0, 0, 0))
	cam = Camera3D.new()
	cam.fov = 42.0
	raiz.add_child(cam)
	# chão com manchas de capim (ou de areia) em volta de tudo
	var ruido := FastNoiseLite.new()
	ruido.frequency = .03
	var tex := NoiseTexture2D.new()
	tex.noise = ruido
	tex.seamless = true
	tex.width = 256; tex.height = 256
	var gr := Gradient.new()
	gr.set_color(0, chao.darkened(.28)); gr.set_color(1, chao.darkened(.05))
	tex.color_ramp = gr
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = tex
	mt.uv1_scale = Vector3(7, 7, 1)
	mt.roughness = 1.0
	var pl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 70)
	pl.mesh = pm
	pl.material_override = mt
	raiz.add_child(pl)

func camera(de: Vector3, para: Vector3, fov := 42.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(de, para)

## Peça da Vila/CTG pelo nome do .glb (mesmos materiais do mapa).
func peca(nome: String, pos: Vector3, rot_y := 0.0, esc := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = jogo.lugares._malha_glb(nome)
	mi.position = pos
	mi.rotation.y = deg_to_rad(rot_y)
	mi.scale = Vector3.ONE * esc
	raiz.add_child(mi)
	return mi

func juca() -> Node3D:
	var o: Node3D = jogo._cena("Jogador")
	Acessorios.equipar_juca(o)
	Rostos.aplicar(o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D, "juca")
	raiz.add_child(o)
	_ciclos(o)
	return o

func morador(id: String, nome := "") -> Node3D:
	var o: Node3D = jogo.lugares.pessoa(id, nome)
	raiz.add_child(o)
	return o

func bicho(nome: String) -> Node3D:
	var o: Node3D = jogo._cena(nome)
	raiz.add_child(o)
	return o

func _ciclos(o: Node3D) -> void:
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an == null:
		return
	for a in ["parado", "andar", "correr", "pular", "comemorar"]:
		if an.has_animation(a):
			an.get_animation(a).loop_mode = Animation.LOOP_LINEAR

## Toca a animação (se mudou) com a velocidade pedida.
static func tocar(o: Node3D, nome: String, vel := 1.0) -> void:
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an == null or not an.has_animation(nome):
		return
	if an.current_animation != nome:
		an.play(nome, .15)
	an.speed_scale = vel

## Uma vez só (jogar o laço, comemorar), depois volta para "parado".
static func uma_vez(o: Node3D, nome: String) -> void:
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an == null or not an.has_animation(nome):
		return
	an.get_animation(nome).loop_mode = Animation.LOOP_NONE
	an.speed_scale = 1.0
	an.play(nome, .1)
	await an.animation_finished
	if is_instance_valid(an) and an.has_animation("parado"):
		an.play("parado", .2)

## Disco achatado no chão (zona do laço, linha de largada).
func disco(pos: Vector3, raio: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raio; cm.bottom_radius = raio; cm.height = .03
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = pos
	raiz.add_child(mi)
	return mi

func caixa(pos: Vector3, tam: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .9
	mi.material_override = m
	mi.position = pos
	raiz.add_child(mi)
	return mi
