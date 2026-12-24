extends Node
## Qualidade dos gráficos: "alto" (padrão) ou "leve" (para PC fraco).
##
## Leve: sem MSAA (o que mais pesa; o renderer Compatibility não tem FXAA), cena 3D
## desenhada em 75% da resolução e esticada (o esticar disfarça o serrilhado),
## mapa de sombra de 1024, sombra sem suavização extra, metade do capim e das flores
## (InstanciasFixas.rarear) e sem o filtro anisotrópico (Nitidez).
## A escolha fica em user://graficos.cfg (no navegador, IndexedDB).
## Sem escolha salva, o jogo mede os primeiros segundos: se ficar abaixo de
## 40 quadros por segundo, liga o modo leve sozinho e avisa. Depois continua medindo
## em janelas de 6 s: se o jogo cair abaixo de 25 (casa nova, muitos bichos), liga também.

const ARQ := "user://graficos.cfg"
const FPS_MIN := 40.0
const FPS_RUIM := 25.0   # durante o jogo, depois da primeira medição
const JANELA := 6.0
var modo := "alto"
var escolhido := false
var _t := 0.0
var _quadros := 0
var _medindo := true
var _primeira := true
var jogo: Node

func iniciar(j: Node) -> void:
	jogo = j
	if j.mundo != null:
		sombras_sitio(j.mundo)
	var cfg := ConfigFile.new()
	if cfg.load(ARQ) == OK:
		modo = String(cfg.get_value("graficos", "modo", "alto"))
		escolhido = true
		_medindo = false
	aplicar(modo)

## Windows (Forward+, gráfico completo): no modo alto, MSAA 4x, oclusão de ambiente
## (SSAO: sombra de contato no pé do capim, das cercas e das casas) e sombra de 4096.
func completo() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

func aplicar(m: String) -> void:
	modo = m
	if jogo and jogo.amb:
		_nevoa(jogo.amb.environment, m == "leve")
	var vp := get_viewport()
	var leve := m == "leve"
	if completo():
		vp.msaa_3d = Viewport.MSAA_2X if leve else Viewport.MSAA_4X
		vp.scaling_3d_scale = 1.0
		RenderingServer.directional_shadow_atlas_set_size(2048 if leve else 4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if leve else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		if jogo and jogo.amb:
			var e: Environment = jogo.amb.environment
			e.ssao_enabled = not leve
			e.ssao_radius = 0.6
			e.ssao_intensity = 1.2
			e.ssao_power = 1.4
			e.ssao_light_affect = 0.15
		return
	_capim(leve)
	var nit := get_node_or_null("/root/Nitidez")
	if nit:
		nit.ligar(not leve)
	vp.msaa_3d = Viewport.MSAA_DISABLED if leve else Viewport.MSAA_2X
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.75 if leve else 1.0
	RenderingServer.directional_shadow_atlas_set_size(1024 if leve else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if leve else RenderingServer.SHADOW_QUALITY_SOFT_LOW)

## Metade do capim e das flores no modo leve (só no navegador/Compatibility).
func _capim(leve: bool) -> void:
	if jogo == null or jogo.mundo == null:
		return
	var veg: Node = jogo.mundo.find_child("Vegetacao", true, false)
	if veg == null:
		return
	for n in veg.get_children():
		if n is InstanciasFixas:
			(n as InstanciasFixas).rarear(leve)
	if jogo.lugares != null:
		jogo.lugares.rarear(leve)

## Escolha do jogador (menu Jogo): fica salva e desliga a medição automática.
func escolher(m: String) -> void:
	escolhido = true
	_medindo = false
	aplicar(m)
	var cfg := ConfigFile.new()
	cfg.set_value("graficos", "modo", m)
	cfg.save(ARQ)

var _capim_mat: ShaderMaterial

func _process(dt: float) -> void:
	_pisar_capim()
	if not _medindo or escolhido or modo == "leve":
		return
	if dt > 0.5:
		# aba escondida, carregando uma sala ou o jogo parado: recomeça a janela
		_t = 0.0 if _primeira else 3.0
		_quadros = 0
		return
	_t += dt
	if _t < 3.0:          # carregando e esquentando: não conta
		return
	_quadros += 1
	if _t >= 3.0 + (5.0 if _primeira else JANELA):
		var fps := _quadros / (_t - 3.0)
		var limite := FPS_MIN if _primeira else FPS_RUIM
		_primeira = false
		_t = 3.0
		_quadros = 0
		if fps < limite:
			_medindo = false
			aplicar("leve")
			if jogo and jogo.hud:
				jogo.hud.aviso("O jogo estava pesado neste computador: liguei os gráficos leves. Dá para trocar em Jogo.")

## Acabamento de cinema (só Forward+/Windows): brilho suave nas luzes fortes (bloom),
## luz indireta de tela (SSIL, a cor da grama e do telhado respinga nas paredes),
## tonemap com ombro filmico (luz estourada não vira branco chapado) e contraste de cor.
func _cinema(e: Environment, leve: bool) -> void:
	e.glow_enabled = not leve
	e.glow_intensity = 0.55
	e.glow_strength = 0.9
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.05
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.ssil_enabled = not leve
	e.ssil_radius = 4.0
	e.ssil_intensity = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES if not leve else Environment.TONE_MAPPER_LINEAR
	e.tonemap_white = 6.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06

## Camada de vinheta e correção de cor por cima do 3D e por baixo da interface.
func _acabamento() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 0   # 3D < esta camada < HUD (camada 1)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/acabamento.gdshader")
	r.material = m
	cl.add_child(r)
	add_child(cl)

## Névoa leve de profundidade: o fundo do mapa esmaece para a cor do céu (a cor vem de main._luz_do_dia).
func _nevoa(e: Environment, leve: bool) -> void:
	e.fog_enabled = not leve
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL if false else Environment.FOG_MODE_DEPTH
	e.fog_depth_begin = 32.0
	e.fog_depth_end = 125.0
	e.fog_depth_curve = 1.6
	e.fog_density = 0.7

## O capim se deita de leve onde o Juca pisa (uma só linha de uniform por quadro; sem custo por tufo).
func _pisar_capim() -> void:
	if jogo == null or not ("pl" in jogo):
		return
	if _capim_mat == null:
		_capim_mat = load("res://assets/materiais/mat_capim_vento.tres") as ShaderMaterial
		if _capim_mat == null:
			return
	_capim_mat.set_shader_parameter("pe", Vector3(jogo.pl.x, jogo.pl.z, 0.0 if modo == "leve" else 1.5))

## Sombra de contato: mancha escura e macia no chão sob o Juca, para ele não flutuar (um quadrilátero, sem custo de luz).
static var _mat_sombra: ShaderMaterial

static func sombra_contato(no: Node3D, raio: float, forca := 0.5) -> void:
	var q := MeshInstance3D.new()
	q.name = "SombraContato"
	var pm := PlaneMesh.new()
	pm.size = Vector2(raio * 2.0, raio * 2.0)
	if _mat_sombra == null:
		_mat_sombra = ShaderMaterial.new()
		_mat_sombra.shader = load("res://assets/shaders/sombra_contato.gdshader")
		_mat_sombra.set_shader_parameter("forca", 0.55)
	pm.material = _mat_sombra
	q.mesh = pm
	q.position = Vector3(0, 0.03, 0)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(q)

## Sombra de contato do sítio: árvores (um MultiMesh só, uma chamada de desenho) e um halo macio sob cada construção.
static func sombras_sitio(mundo: Node3D) -> void:
	var arv := mundo.get_node_or_null("Arvores")
	if arv != null:
		var vistos := {}
		var trans: Array = []
		for n in arv.get_children():
			if not ("dados" in n):
				continue
			var d: PackedFloat32Array = n.dados
			for i in range(0, d.size() - 11, 12):
				var chave := Vector2i(roundi(d[i + 3] * 4.0), roundi(d[i + 11] * 4.0))
				if vistos.has(chave):
					continue
				vistos[chave] = true
				var e := Vector3(d[i], d[i + 4], d[i + 8]).length()
				var r := 1.6 * maxf(e, 0.5)
				trans.append(Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Vector3(d[i + 3], 0.035, d[i + 11])))
		if not trans.is_empty():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var pm := PlaneMesh.new()
			pm.size = Vector2(2.0, 2.0)
			pm.material = _material_sombra()
			mm.mesh = pm
			mm.instance_count = trans.size()
			for k in trans.size():
				mm.set_instance_transform(k, trans[k])
			var mi := MultiMeshInstance3D.new()
			mi.name = "SombrasArvores"
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 20, 600))
			mundo.add_child(mi)
	var obras := mundo.get_node_or_null("Construcoes")
	if obras != null:
		for c in obras.get_children():
			var modelo := c.get_node_or_null("Modelo") as Node3D
			if modelo == null:
				continue
			var caixa := AABB()
			var primeiro := true
			for mi2 in modelo.find_children("*", "MeshInstance3D", true, false):
				var a: AABB = (mi2 as MeshInstance3D).global_transform * (mi2 as MeshInstance3D).get_aabb()
				caixa = a if primeiro else caixa.merge(a)
				primeiro = false
			if primeiro or caixa.size.x < 0.5:
				continue
			var q := MeshInstance3D.new()
			q.name = "SombraPredio"
			var p2 := PlaneMesh.new()
			p2.size = Vector2(caixa.size.x * 1.5, caixa.size.z * 1.5)
			p2.material = _material_sombra()
			q.mesh = p2
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mundo.add_child(q)
			q.global_position = Vector3(caixa.get_center().x, 0.03, caixa.get_center().z)

static func _material_sombra() -> ShaderMaterial:
	if _mat_sombra == null:
		_mat_sombra = ShaderMaterial.new()
		_mat_sombra.shader = load("res://assets/shaders/sombra_contato.gdshader")
		_mat_sombra.set_shader_parameter("forca", 0.55)
	return _mat_sombra
