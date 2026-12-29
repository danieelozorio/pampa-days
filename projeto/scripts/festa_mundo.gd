extends Node
## Cenário 3D pequeno dos minijogos das festas (festas.gd): um SubViewport com mundo próprio,
## câmera, sol, céu, chão e os modelos do jogo (Juca, moradores, bichos, peças da Vila e do CTG).
## festas.gd só move os objetos; as regras e a nota continuam lá.

var jogo: Node
var vp: SubViewport
var raiz: Node3D
var cam: Camera3D
var sol: DirectionalLight3D

## Monta o viewport (tamanho em pixels) dentro de pai. O céu, a luz e o ambiente são cópia dos do mapa
## (mesma hora do dia, sol.gd); chao_cor e chao_tex vestem o chão.
var chao: MeshInstance3D
var we: WorldEnvironment
var nuvens: Node3D

func montar(j: Node, pai: Control, tam: Vector2, chao_cor: Color, chao_tex := "", chao_y := 0.0) -> void:
	jogo = j
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(cont)
	# acompanha o tamanho da tela de jogo
	var ajustar := func(): cont.size = pai.size if pai.size.x > 10.0 else tam
	ajustar.call()
	pai.resized.connect(ajustar)
	vp = SubViewport.new()
	vp.size = Vector2i(tam)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.handle_input_locally = false
	cont.add_child(vp)
	raiz = Node3D.new()
	vp.add_child(raiz)
	we = WorldEnvironment.new()
	we.environment = jogo.amb.environment.duplicate(true)
	raiz.add_child(we)
	# céu próprio com as cores do céu do mapa (na hora do jogo) e horizonte que se funde com o chão
	var o_ceu := jogo.ceu as ProceduralSkyMaterial
	if o_ceu != null:
		var pmat := ProceduralSkyMaterial.new()
		# de dia o céu do mapa é quase branco aqui: puxa para o azul sem perder a hora (entardecer/noite)
		var luz := clampf(o_ceu.sky_top_color.v * 1.6, 0.0, 1.0)
		pmat.sky_top_color = o_ceu.sky_top_color.lerp(Color("#2f78d0"), .55 * luz)
		pmat.sky_horizon_color = o_ceu.sky_horizon_color.lerp(Color("#a9d0ee"), .5 * luz)
		pmat.ground_horizon_color = pmat.sky_horizon_color
		pmat.ground_bottom_color = pmat.sky_horizon_color.darkened(.1)
		pmat.sky_curve = .18
		var sk := Sky.new()
		sk.sky_material = pmat
		we.environment.sky = sk
		we.environment.background_mode = Environment.BG_SKY
	sol = jogo.sol_luz.duplicate() as DirectionalLight3D
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	raiz.add_child(sol)
	sol.look_at_from_position(Vector3(-5, 9, 6), Vector3(0, 0, 0))
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.far = 200.0
	raiz.add_child(cam)
	var mt: Material
	if chao_tex != "":
		var liso := StandardMaterial3D.new()
		liso.albedo_texture = load(chao_tex)
		liso.albedo_color = Color(chao_cor.r * .72, chao_cor.g * .72, chao_cor.b * .72)
		liso.uv1_scale = Vector3(30, 30, 1)
		liso.roughness = 1.0
		liso.metallic_specular = 0.0
		liso.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mt = liso
	else:
		var sm_chao := ShaderMaterial.new()
		sm_chao.shader = load("res://assets/shaders/festa_chao.gdshader")
		# o sol do mapa é forte: a cor precisa ser mais escura
		sm_chao.set_shader_parameter("cor", Vector3(chao_cor.r, chao_cor.g, chao_cor.b) * .72)
		# quem chama já misturou campo e terra na cor (festas._cor_chao): mais vermelho que verde é terra
		sm_chao.set_shader_parameter("terra", 1.0 - smoothstep(-.10, .04, chao_cor.g - chao_cor.r))
		for k in ["ruido", "grama_det", "terra_det"]:
			sm_chao.set_shader_parameter(k, _do_mapa(k))
		mt = sm_chao
	# nuvens: cada uma é um monte de bolas macias de tamanhos diferentes
	nuvens = Node3D.new()
	raiz.add_child(nuvens)
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color(1, 1, 1, .62)
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	var sm := SphereMesh.new()
	sm.material = nm
	for i in 7:
		var cx := -100.0 + i * 34.0 + rn.randf_range(-8, 8)
		var cy := 34.0 + rn.randf_range(0, 14)
		for k in 6:
			var nv := MeshInstance3D.new()
			nv.mesh = sm
			var r := rn.randf_range(5.0, 11.0)
			nv.scale = Vector3(r * 1.6, r * .7, r)
			nv.position = Vector3(cx + rn.randf_range(-12, 12), cy + rn.randf_range(-2, 3), -115.0 + rn.randf_range(-6, 6))
			nuvens.add_child(nv)
	_cenario_longe()
	chao = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	chao.mesh = pm
	chao.material_override = mt
	chao.position.y = chao_y
	raiz.add_child(chao)

## Textura do chão do mapa (ruído, detalhe do capim e da terra).
func _do_mapa(nome: String) -> Texture2D:
	return (load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial).get_shader_parameter(nome)

## Câmera que acompanha a prova (corridas): guarda o enquadramento relativo e anda junto com x.
var _de_rel := Vector3.ZERO
var _para_rel := Vector3.ZERO
var _cx := 0.0
var _segue := false

func camera_seguindo(de: Vector3, para: Vector3, fov: float, x_ini: float) -> void:
	_de_rel = de - Vector3(de.x, 0, 0)
	_para_rel = para - Vector3(para.x, 0, 0)
	_cx = x_ini
	_segue = true
	camera(Vector3(_cx, de.y, de.z), Vector3(_cx, para.y, para.z), fov)

func seguir(x: float, dt: float) -> void:
	if not _segue:
		return
	_cx = lerpf(_cx, x, minf(1.0, dt * 2.5))
	cam.look_at_from_position(Vector3(_cx, 0, 0) + _de_rel, Vector3(_cx, 0, 0) + _para_rel)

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
	if nome == "chafariz":
		mi.add_child(jogo.lugares.CHAFARIZ.agua())
	raiz.add_child(mi)
	return mi

static var _tex_cache := {}
## Textura de fibra (palha ou estopa): cor base com listras e, se `trama`, fios cruzados.
static func tex_fibra(base: Color, trama: bool) -> ImageTexture:
	var chave := "%s_%s" % [base.to_html(), trama]
	if _tex_cache.has(chave):
		return _tex_cache[chave]
	var im := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var linhas: Array = []
	for y in 128:
		linhas.append(r.randf_range(.8, 1.12))
	for y in 128:
		for x in 128:
			var f: float = float(linhas[y]) * r.randf_range(.9, 1.06)
			if trama:
				f *= .93 if (x % 4 == 0 or y % 4 == 0) else 1.0
			elif x % 23 == 0:
				f *= .82
			im.set_pixel(x, y, Color(base.r * f, base.g * f, base.b * f))
	var t := ImageTexture.create_from_image(im)
	_tex_cache[chave] = t
	return t

## Saco de estopa de verdade: pano fechado em volta das pernas e do quadril, uns 25% mais largo que o corpo, até
## a cintura, franzido onde as mãos seguram, com a barra amassada no chão. Sem borda grossa.
func saco_estopa() -> Node3D:
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := 16
	var seg := 40
	var alto := .78
	var pts: Array = []
	for k in aneis + 1:
		var t := float(k) / aneis
		var linha: Array = []
		for q in seg + 1:
			var ang := TAU * q / seg
			var raio := lerpf(.34, .25, pow(t, .8))      # largo no chão, justo na cintura
			raio *= 1.0 + .05 * sin(ang * 5.0 + t * 3.0) + .035 * sin(ang * 9.0 - t * 5.0)      # dobras do pano
			raio += .06 * (1.0 - smoothstep(0.0, .22, t)) * (.5 + .5 * sin(ang * 7.0))       # barra amassada no chão
			raio += .045 * smoothstep(.7, 1.0, t) * sin(ang * 16.0)                                # franzido onde as mãos seguram
			var y := t * alto + .03 * sin(ang * 4.0) * smoothstep(.75, 1.0, t)
			linha.append(Vector3(cos(ang) * raio, y, sin(ang) * raio))
		pts.append(linha)
	for k in aneis:
		for q in seg:
			var a: Vector3 = pts[k][q]
			var b: Vector3 = pts[k][q + 1]
			var c: Vector3 = pts[k + 1][q]
			var d: Vector3 = pts[k + 1][q + 1]
			var ua := Vector2(float(q) / seg * 2.0, float(k) / aneis)
			var ub := Vector2(float(q + 1) / seg * 2.0, float(k) / aneis)
			var uc := Vector2(float(q) / seg * 2.0, float(k + 1) / aneis)
			var ud := Vector2(float(q + 1) / seg * 2.0, float(k + 1) / aneis)
			for tri in [[a, c, b, ua, uc, ub], [b, c, d, ub, uc, ud]]:
				for m in 3:
					st.set_uv(tri[3 + m])
					st.add_vertex(tri[m])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = tex_fibra(Color("#b59a68"), true)
	mt.roughness = 1.0
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mt
	n.add_child(mi)
	return n

## Fardo de palha (retângulo com duas cordas) para abrigo.
func fardo(pos: Vector3, rot_y := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(.86, .62, .5)
	mi.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = tex_fibra(Color("#d6b45a"), false)
	mt.uv1_scale = Vector3(2, 1, 1)
	mt.roughness = 1.0
	mi.material_override = mt
	mi.position.y = .31
	n.add_child(mi)
	for x in [-.22, .22]:
		var co := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(.03, .64, .52)
		co.mesh = cb
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color("#6e5a36")
		co.material_override = cm
		co.position = Vector3(x, .31, 0)
		n.add_child(co)
	raiz.add_child(n)
	return n

## Caixote de tábuas.
func caixote(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	for k in 4:
		var tb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(.8, .2, .66)
		tb.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("#8a6236").lerp(Color("#6e4a28"), (k % 2) * .5)
		mt.roughness = .95
		tb.material_override = mt
		tb.position.y = .11 + k * .235
		n.add_child(tb)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var pe := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = Vector3(.07, .98, .07)
			pe.mesh = pb
			var pm := StandardMaterial3D.new()
			pm.albedo_color = Color("#5a3b22")
			pe.material_override = pm
			pe.position = Vector3(.37 * sx, .49, .3 * sz)
			n.add_child(pe)
	raiz.add_child(n)
	return n

## Barril de madeira com aros de ferro (abrigo da guerra de tomate): raio 0,30 m, 1,15 m de altura.
func barril(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	var cm := CylinderMesh.new()
	cm.top_radius = .34
	cm.bottom_radius = .34
	cm.height = 1.25
	var tampo := StandardMaterial3D.new()
	tampo.albedo_color = Color("#9a6a36")
	tampo.roughness = .9
	var corpo := MeshInstance3D.new()
	corpo.mesh = cm
	corpo.material_override = tampo
	corpo.position.y = .625
	corpo.scale = Vector3(1.0, 1.0, 1.0)
	n.add_child(corpo)
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color("#2d2a28")
	ferro.metallic = .6
	ferro.roughness = .5
	for y in [.2, .625, 1.05]:
		var to := TorusMesh.new()
		to.inner_radius = .34
		to.outer_radius = .375
		to.rings = 20
		to.ring_segments = 6
		var a := MeshInstance3D.new()
		a.mesh = to
		a.material_override = ferro
		a.position.y = y
		n.add_child(a)
	var topo := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = .32
	dm.bottom_radius = .32
	dm.height = .03
	topo.mesh = dm
	var mt2 := StandardMaterial3D.new()
	mt2.albedo_color = Color("#b98a52")
	topo.material_override = mt2
	topo.position.y = 1.25
	n.add_child(topo)
	for k in 14:      # tábuas do barril
		var ta := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(.012, 1.2, .02)
		ta.mesh = bx
		ta.material_override = ferro
		var ang := k * TAU / 14.0
		ta.position = Vector3(cos(ang) * .345, .625, sin(ang) * .345)
		ta.rotation.y = -ang
		n.add_child(ta)
	raiz.add_child(n)
	return n

func juca() -> Node3D:
	var o: Node3D = jogo._cena("Jogador")
	Acessorios.equipar_juca(o)
	Rostos.aplicar(o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D, "juca")
	raiz.add_child(o)
	_ciclos(o)
	return o

## Homens adultos: nos minijogos o Juca é medido sem o 1,3 do mapa, então eles ficam um pouco acima dele (1,05).
const HOMENS := ["peao", "patrao", "ferreiro", "padre", "guarda", "delegado", "pecuarista", "assador", "bolicheiro", "gaiteiro", "pescador"]

func morador(id: String, nome := "") -> Node3D:
	var o: Node3D = jogo.lugares.pessoa(id, nome)
	# tamanho medido pelo Juca do próprio minijogo (escala 1,0): todos os modelos têm o mesmo esqueleto,
	# então a altura é a escala. Vale com ou sem o fator do mapa dentro de lugares.pessoa.
	var corpo := o.get_node_or_null("Juca") as Node3D
	if corpo != null and corpo.scale.y > .01:
		var alvo := float(jogo.lugares.ALVO.get(jogo.lugares.VARIANTES.get(nome, {}).get("malha", id), 1.0))
		if id in HOMENS:
			alvo = maxf(alvo, 1.05)
		corpo.scale *= alvo / corpo.scale.y
	raiz.add_child(o)
	return o

func bicho(nome: String, pelagem := "") -> Node3D:
	var o: Node3D = jogo._cena(nome)
	raiz.add_child(o)
	if pelagem != "":
		jogo.BICHOS.pintar(o, nome.to_lower(), pelagem)
	return o

## Pelagem do cavalo: multiplica a cor do modelo (baio, alazão, tordilho, preto...).
func pintar_cavalo(cavalo: Node3D, tom: Color) -> void:
	for mi in cavalo.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "SombraContato":
			continue
		var base := (mi as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		if base == null:
			continue
		var m := base.duplicate() as StandardMaterial3D
		m.albedo_color = tom
		(mi as MeshInstance3D).material_override = m

## Sela de verdade no cavalo: pelego, assento de couro com arção e cantil, barrigueira e estribos.
## Fica presa ao osso "corpo" (o eixo da frente do cavalo é +Z do esqueleto), então balança com ele.
func selar(cavalo: Node3D, cor_pelego := Color("#efe3c8")) -> void:
	var esq := cavalo.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null or esq.find_bone("corpo") < 0 or esq.get_node_or_null("Ac_corpo") != null:
		return
	var couro := Acessorios._mat(Color("#6a3a1c"), .55)
	var couro_claro := Acessorios._mat(Color("#8a5428"), .55)
	var metal := Acessorios._mat(Color(.78, .78, .82), .3, .9)
	var la := Acessorios._mat(cor_pelego, 1.0)
	var z0 := -.12
	Acessorios._prender(esq, "corpo", Acessorios._caixa(.46, .05, .74), la, Vector3(0, .9, z0))                 # pelego
	Acessorios._prender(esq, "corpo", Acessorios._caixa(.5, .03, .78), Acessorios._mat(cor_pelego.darkened(.12), 1.0), Vector3(0, .88, z0))
	Acessorios._prender(esq, "corpo", Acessorios._caixa(.3, .07, .5), couro, Vector3(0, .96, z0))             # assento
	Acessorios._prender(esq, "corpo", Acessorios._caixa(.22, .12, .07), couro_claro, Vector3(0, 1.0, z0 + .26))  # arção
	Acessorios._prender(esq, "corpo", Acessorios._caixa(.28, .15, .07), couro_claro, Vector3(0, 1.02, z0 - .26))  # cantil
	Acessorios._prender(esq, "corpo", Acessorios._bola(.04), metal, Vector3(0, 1.08, z0 + .26))                   # botão do arção
	Acessorios._prender(esq, "corpo", Acessorios._caixa(.6, .08, .06), couro, Vector3(0, .5, z0))                # barrigueira
	for lado in [-1, 1]:
		Acessorios._prender(esq, "corpo", Acessorios._caixa(.035, .2, .08), couro, Vector3(.26 * lado, .78, z0))   # correia do estribo
		var to := TorusMesh.new()
		to.inner_radius = .045
		to.outer_radius = .075
		to.rings = 14
		to.ring_segments = 6
		Acessorios._prender(esq, "corpo", to, metal, Vector3(.27 * lado, .66, z0), Basis(Vector3.UP, PI / 2))   # estribo
	var marca := Node3D.new()
	marca.name = "Ac_corpo"
	esq.add_child(marca)

## Põe o Juca (ou outro) montado: quadril no assento da sela, coxas abertas para os lados, canelas penduradas,
## mãos na rédea e o tronco inclinado conforme a velocidade (incl, em radianos). Os ossos são ajustados osso a
## osso, então a animação do cavaleiro avança aqui mesmo (modo manual), para a pose valer no mesmo quadro.
## `braco_alto`: o braço direito vai para cima (laço girando).
func sentar(c: Node3D, cavalo: Node3D, dt := 1.0 / 60.0, incl := 0.0, braco_alto := false, lancando := false) -> void:
	var sh := cavalo.find_child("Skeleton3D", true, false) as Skeleton3D
	var sj := c.find_child("Skeleton3D", true, false) as Skeleton3D
	c.rotation.y = cavalo.rotation.y
	var ap := c.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if ap.current_animation != "sentado_cadeira":
			ap.play("sentado_cadeira", .2)
		ap.advance(dt)
	if sh == null or sj == null:
		c.position = cavalo.position + Vector3(0, 1.0, 0)
		return
	var osso_c := sh.find_bone("corpo")
	var osso_q := sj.find_bone("hips")
	var alvo: Vector3 = (sh.global_transform * sh.get_bone_global_pose(osso_c)).origin
	var fr: Vector3 = cavalo.global_transform.basis.x.normalized()
	alvo += Vector3.UP * .24 + fr * .22
	var quadril: Vector3 = (sj.global_transform * sj.get_bone_global_pose(osso_q)).origin
	c.global_position += alvo - quadril
	var lado: Vector3 = cavalo.global_transform.basis.z.normalized()
	var cav = jogo.cavalgada
	cav._apontar(sj, "spine", "chest", Vector3.UP * cos(incl) + fr * sin(incl))
	var h0 := (sj.global_transform * sj.get_bone_global_pose(osso_q)).origin
	for l in ["l", "r"]:
		var ul := sj.find_bone("upperleg." + l)
		var pos := (sj.global_transform * sj.get_bone_global_pose(ul)).origin
		var sg: Vector3 = lado * signf((pos - h0).dot(lado))
		if sg == Vector3.ZERO:
			sg = lado
		cav._apontar(sj, "upperleg." + l, "lowerleg." + l, fr * .3 + sg * .85 - Vector3.UP * .45)
		cav._apontar(sj, "lowerleg." + l, "foot." + l, -Vector3.UP + sg * .1 - fr * .1)
		if lancando and l == "r":
			cav._apontar(sj, "upperarm.r", "lowerarm.r", fr * .9 + Vector3.UP * .45 + sg * .1)
			cav._apontar(sj, "lowerarm.r", "hand.r", fr * 1.0 + Vector3.UP * .3)
		elif braco_alto and l == "r":
			cav._apontar(sj, "upperarm.r", "lowerarm.r", Vector3.UP * .85 + sg * .45 + fr * .15)
			cav._apontar(sj, "lowerarm.r", "hand.r", Vector3.UP * .9 + fr * .25)
		else:
			cav._apontar(sj, "upperarm." + l, "lowerarm." + l, fr * .35 - Vector3.UP * .9 + sg * .12)
			cav._apontar(sj, "lowerarm." + l, "hand." + l, fr * .85 - Vector3.UP * .35 - sg * .1)

## Quem pula de saco: as duas mãos seguram a boca do saco na frente da barriga (nada de braço aberto) e o
## corpo se inclina para a frente no pulo. `incl` em radianos. A animação avança aqui, em modo manual.
func pose_saco(o: Node3D, dt: float, incl: float, bracos_soltos := false) -> void:
	var ap := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.advance(dt)
	if bracos_soltos:
		return
	var sj := o.find_child("Skeleton3D", true, false) as Skeleton3D
	if sj == null:
		return
	var fr: Vector3 = o.global_transform.basis.x.normalized()
	var lado: Vector3 = o.global_transform.basis.z.normalized()
	var h0 := (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("hips"))).origin
	jogo.cavalgada._apontar(sj, "spine", "chest", Vector3.UP * cos(incl) + fr * sin(incl))
	for l in ["l", "r"]:
		var pos := (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("upperarm." + l))).origin
		var sg: Vector3 = lado * signf((pos - h0).dot(lado))
		jogo.cavalgada._apontar(sj, "upperarm." + l, "lowerarm." + l, -Vector3.UP * .95 + sg * .12 + fr * .2)
		jogo.cavalgada._apontar(sj, "lowerarm." + l, "hand." + l, -Vector3.UP * .75 + fr * .5 - sg * .12)

## Posição da mão direita de alguém (para prender o laço).
func mao_direita(o: Node3D) -> Vector3:
	var sj := o.find_child("Skeleton3D", true, false) as Skeleton3D
	if sj == null:
		return o.global_position + Vector3(0, 1.8, 0)
	return (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("hand.r"))).origin

## Os dois braços para o alto (segurando algo acima da cabeça). A animação avança aqui, em modo manual.
func erguer_bracos(o: Node3D, dt: float) -> void:
	var ap := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.advance(dt)
	var sj := o.find_child("Skeleton3D", true, false) as Skeleton3D
	if sj == null:
		return
	var lado: Vector3 = o.global_transform.basis.z.normalized()
	var h0 := (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("hips"))).origin
	for l in ["l", "r"]:
		var pos := (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("upperarm." + l))).origin
		var sg: Vector3 = lado * signf((pos - h0).dot(lado))
		jogo.cavalgada._apontar(sj, "upperarm." + l, "lowerarm." + l, Vector3.UP + sg * .42)
		jogo.cavalgada._apontar(sj, "lowerarm." + l, "hand." + l, Vector3.UP + sg * .12)

## Quem fica olhando: pessoas em fila, cada uma no seu ritmo de acenar ou torcer.
func plateia(ids: Array, de: Vector3, ate: Vector3, olha_para: float, anim := "acenar") -> Array:
	var r: Array = []
	for i in ids.size():
		var o := morador(String(ids[i]))
		o.position = de.lerp(ate, (i + .5) / ids.size())
		o.rotation.y = olha_para
		tocar(o, anim, .8 + .15 * (i % 4))
		var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if an != null and an.current_animation != "":
			an.seek(float(i) * .37, true)
		r.append(o)
	return r

func _sumir(n: Node, seg: float) -> void:
	get_tree().create_timer(seg).timeout.connect(func(): if is_instance_valid(n): n.queue_free())

## Sopro de poeira (ou outro efeito, com outra cor) que some sozinho.
func poeira(pos: Vector3, cor := Color(.85, .78, .6, .8), n := 12, forca := 1.2, vida := .6) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = n
	p.lifetime = vida
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = forca * .5
	p.initial_velocity_max = forca
	p.gravity = Vector3(0, -2.0, 0)
	var sm := SphereMesh.new()
	sm.radius = .06; sm.height = .12
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.position = pos
	raiz.add_child(p)
	_sumir(p, vida + .4)

## Fogo de artifício no céu: raios que abrem e caem.
func fogos(pos: Vector3, cor: Color, tam := .08) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 90
	p.lifetime = 1.6
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -2.2, 0)
	var sm := SphereMesh.new()
	sm.radius = tam; sm.height = tam * 2.0
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, .1))
	p.scale_amount_curve = cv
	p.position = pos
	raiz.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = 3.0
	l.omni_range = 14.0
	l.position = pos
	raiz.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 1.2)
	_sumir(p, 2.2)
	_sumir(l, 2.2)

## Chama de fogueira: partículas laranjas que sobem.
func chama(pos: Vector3, tam := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = int(30 * tam)
	p.lifetime = .8
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = .8 * tam
	p.initial_velocity_max = 1.6 * tam
	p.gravity = Vector3(0, 1.2, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = .22 * tam
	var sm := SphereMesh.new()
	sm.radius = .1 * tam; sm.height = .2 * tam
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#ff9a2a")
	m.emission_enabled = true
	m.emission = Color("#ff6a1c")
	m.emission_energy_multiplier = 2.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.position = pos
	raiz.add_child(p)
	return p

## Água com transparência.
func agua(centro: Vector3, tam: Vector2, cor := Color(.25, .52, .72, .82)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = tam
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/festa_agua.gdshader")
	m.set_shader_parameter("cor", Vector4(cor.r, cor.g, cor.b, cor.a))
	m.set_shader_parameter("ruido", _do_mapa("ruido"))
	mi.material_override = m
	mi.position = centro
	raiz.add_child(mi)
	return mi

func esfera(pos: Vector3, raio: float, cor: Color, brilho := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = raio; sm.height = raio * 2.0
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .7
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = brilho
	mi.material_override = m
	mi.position = pos
	raiz.add_child(mi)
	return mi

func cone(pos: Vector3, raio: float, alto: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0; cm.bottom_radius = raio; cm.height = alto
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .9
	mi.material_override = m
	mi.position = pos
	raiz.add_child(mi)
	return mi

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

## Noite de céu escuro e lua fria (virada do ano), seja qual for a hora do jogo.
func noite() -> void:
	var env := we.environment
	nuvens.visible = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b1233")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#4a5c9a")
	env.ambient_light_energy = 1.1
	env.fog_enabled = false
	sol.light_color = Color("#9db4ff")
	sol.light_energy = .55
	sol.look_at_from_position(Vector3(4, 8, 5), Vector3(0, 0, 0))

## Morros, mata e casinhas ao longe, para a pista não parecer um palco vazio.
func _cenario_longe() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 11
	var verdes := [Color("#4f7a34"), Color("#5f8a3c"), Color("#456d2f"), Color("#6a9444")]
	for i in 14:
		var a := i * TAU / 14.0 + rn.randf_range(-.1, .1)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = (verdes[i % 4] as Color).lerp(Color("#9fb7c8"), .35)   # neblina de longe
		m.roughness = 1.0
		mi.material_override = m
		mi.scale = Vector3(rn.randf_range(30, 50), rn.randf_range(7, 15), rn.randf_range(22, 34))
		mi.position = Vector3(cos(a) * 125.0, -2.0, sin(a) * 125.0 - 20.0)
		raiz.add_child(mi)
	var casas := ["casa_amarela", "casa_azul", "casa_rosa", "casa_enxaimel", "cabana"]
	for i in 7:
		peca(casas[i % casas.size()], Vector3(-70.0 + i * 24.0 + rn.randf_range(-5, 5), 0, -62.0 + rn.randf_range(-8, 6)), rn.randf_range(-20, 20), 1.3)
	for i in 26:
		peca("araucaria_a" if i % 2 == 0 else "araucaria_b", Vector3(-90.0 + i * 7.2 + rn.randf_range(-3, 3), 0, -34.0 - rn.randf_range(0, 22)), rn.randf_range(0, 360), rn.randf_range(1.2, 1.9))
	# moitas, flores e pinheiros atrás da torcida
	var mod: Node = jogo.graficos.modulos.modelos
	for i in 44:
		var nome: String = ["arbusto1", "arbustoflor", "arbusto2", "pedra1_1", "arbustofrutas", "arbustoflor", "hortensia_1"][i % 7]
		mod.planta(raiz, nome, Vector3(-46.0 + i * 2.5 + rn.randf_range(-1, 1), 0, -10.5 - rn.randf_range(0, 14)), rn.randf_range(1.0, 1.7), rn.randf() * TAU)
	for i in 9:
		var pos := Vector3(-70.0 + i * 17.0 + rn.randf_range(-4, 4), 0, -27.0 - rn.randf_range(0, 18))
		var esc := rn.randf_range(1.1, 1.6)
		mod.planta(raiz, "pinheiro_tronco", pos, esc, i * 1.3)
		mod.planta(raiz, ["pinheiro_a1", "pinheiro_b1", "pinheiro_a2"][i % 3], pos, esc, i * 1.3)
