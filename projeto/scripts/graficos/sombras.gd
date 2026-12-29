extends Node
## Sombras do sol e da lua: tamanho do mapa, maciez, penumbra, viés e as manchas de contato.
##
## ALCANCE. Com câmera ortogonal o Godot 4.8 monta a caixa da sombra com o `far` da câmera e não com o
## directional_shadow_max_distance: com far = 300 cada ponto do mapa valia 13 cm no chão (o chapéu do Juca virava
## uma mancha redonda e a sombra das cercas sumia). Aqui o far acompanha o que a câmera vê (zoom, cenas,
## cavalgada) e o ponto cai para ~2 cm, com o mesmo mapa. Vale também com as sombras desligadas (não custa nada).
## CASCATAS. Em câmera ortogonal todo o chão está na mesma escala; dividir em 2 ou 4 não dá mais nitidez onde
## se olha e gasta mais passadas de desenho. Fica sempre uma caixa só (SHADOW_ORTHOGONAL).
## MACIEZ. PCF em todos os níveis, com a borda medida em metros (igual em qualquer zoom). No Forward+, Alta e
## Ultra usam PCSS (light_angular_distance): a borda é firme no pé e abre com a distância, mais ao entardecer.
## VIÉS. shadow_normal_bias é em pontos do mapa (o motor multiplica pelo tamanho do ponto) e cobre o raio do
## filtro, para não riscar (acne); como o ponto é pequeno, a sombra não descola do pé (peter panning).
## CONTATO. No Forward+, Alta e Ultra ligam a sombra de contato do motor (tela): o capim e as pedrinhas, que não entram
## no mapa de sombra, ganham sombra no pé. Depende de rendering/lights_and_shadows/contact_shadow no project.godot.
## MANCHAS. sombra_contato.gdshader: presas ao pé, puxadas para o lado oposto ao sol e fracas quando a sombra de
## verdade aparece; fortes com sombra desligada, chuva, noite ou dentro das salas.

## nível: [mapa no navegador, mapa no Forward+, filtro no navegador, filtro no Forward+, borda em metros, PCSS]
const NIVEIS := [
	[256, 256, RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_HARD, 0.0, false],
	[1024, 2048, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, .05, false],
	[2048, 2048, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, .05, false],
	[2048, 4096, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, .05, true],
	[4096, 4096, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA, .05, true],
]
const FOLGA_LONGE := 6.0        # metros além do chão mais distante (barranco, fundo do arroio)
## No Compatibility a luz com sombra é somada numa passada à parte (já em sRGB) e sai mais clara que a mesma luz sem
## sombra: sem este ganho, desligar as sombras escurecia o sítio inteiro (medido: 106 contra 134 no capim ao sol).
const GANHO_SEM_SOMBRA := 1.8
const FAR_MAX := 300.0
const BEIRA := 0.9              # metros do halo em volta dos prédios (igual a sombra_contato.gdshader)
const ANGULO_DIA := 0.9         # graus: abertura da penumbra com o sol alto
const ANGULO_TARDE := 1.4       # com o sol baixo (luz filtrada pelo ar da tarde)

var jogo: Node
var luz: DirectionalLight3D
var nivel := -1
var mapa := 2048
var ponto := 0.02               # tamanho de um ponto do mapa de sombra no mundo, em metros
var _pcss := false
var _completo := false
var _borda := .05
var _ssao := false
var _mats: Array = []
var _halo: MultiMesh
var _miudos: Array = []         # poço, casinha e caixa: [x, z, largura, fundo]
var _plantas := PackedFloat32Array()
var _n_predios := 0
var _t := 0.0

func iniciar(j: Node, graficos: Node) -> void:
	jogo = j
	luz = j.sol_luz
	_mats = graficos.materiais_sombra()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	pm.material = _mats[1]
	_halo = MultiMesh.new()
	_halo.transform_format = MultiMesh.TRANSFORM_3D
	_halo.mesh = pm
	var mi := MultiMeshInstance3D.new()
	mi.name = "SombrasPredios"
	mi.multimesh = _halo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if j.mundo != null:
		for nome in ["Poco", "CasinhaPingo", "CaixaRemessa"]:
			_miudo(j.mundo.get_node_or_null("Construcoes/%s/Modelo" % nome))
	_por_halos()
	for n in j.find_children("SombraUnida*", "MultiMeshInstance3D", true, false):
		_copa(n)
	get_tree().node_added.connect(_copa)

## A sombra unida das árvores (vegetacao.gd) perdia as folhas no nível de detalhe baixo e sobravam os galhos, um
## risco no chão que só o mapa borrado escondia. Pede um nível melhor (medido: +3 a 10 mil triângulos por cena).
func _copa(n: Node) -> void:
	if n is InstanciasFixas and String(n.name).begins_with("SombraUnida"):
		(n as InstanciasFixas).lod_bias = 4.0

func aplicar(cfg: Dictionary, completo: bool) -> void:
	_ssao = int(cfg.get("oclusao", 0)) > 0
	get_node("SombrasPredios").visible = not _ssao   # oclusao.gd põe a mancha assada no lugar
	var n := clampi(int(cfg.get("sombras", 2)), 0, 4)
	if n == nivel:
		return
	nivel = n
	var c: Array = NIVEIS[n]
	mapa = c[1 if completo else 0]
	RenderingServer.directional_shadow_atlas_set_size(mapa, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(c[3 if completo else 2])
	_borda = c[4]
	_pcss = c[5] and completo
	_completo = completo
	if luz != null:
		luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		luz.directional_shadow_blend_splits = false
		luz.directional_shadow_fade_start = 1.0
		luz.shadow_contact_shadows_allow = n >= 3   # só existe no Forward+ (contact_shadow no project.godot)
		if not _pcss:
			luz.light_angular_distance = 0.0

func atualizar(dt: float) -> void:
	if luz == null:
		return
	_t += dt
	if _t > 1.0 or jogo.predios.size() != _n_predios:
		_t = 0.0
		_por_halos()
	_alcance()
	if nivel == 0:
		luz.shadow_enabled = false
		if not _completo and not jogo.sol.abafado:
			luz.light_energy *= lerpf(GANHO_SEM_SOMBRA, 1.0, jogo.sol.noite)
	elif luz.shadow_enabled:
		_maciez()
	_manchas()

## A caixa da sombra vai só até o chão mais distante que a câmera vê.
func _alcance() -> void:
	var cam: Camera3D = jogo.cam
	var prof: float = jogo._meia_altura() / tan(jogo.pitch)
	var longe := minf(jogo.DIST * jogo.dist_montado + prof + FOLGA_LONGE, FAR_MAX)
	if absf(cam.far - longe) > .001:
		cam.far = longe
		luz.directional_shadow_max_distance = longe
	# o motor usa a esfera em volta do que a câmera vê: diâmetro dividido pelos pontos do mapa
	var meia := Vector3(jogo._meia_largura(), jogo._meia_altura(), (longe - cam.near) * .5)
	ponto = 2.0 * meia.length() / mapa

func _maciez() -> void:
	var vies := 1.0
	if _pcss:
		var baixo := 1.0 - smoothstep(.35, .8, _altura_sol())
		luz.light_angular_distance = lerpf(ANGULO_DIA, ANGULO_TARDE, baixo)
		luz.shadow_blur = 1.0
		vies = 1.6
	else:
		var b := clampf(_borda / ponto, 1.0, 2.5)
		luz.shadow_blur = b
		vies = .6 + .5 * b
	luz.shadow_bias = .04
	luz.shadow_normal_bias = vies

## Seno da altura do sol (ou da lua) no céu.
func _altura_sol() -> float:
	return clampf(luz.global_basis.z.y, 0.0, 1.0)

func _manchas() -> void:
	var d := luz.global_basis.z              # do chão para a luz
	var lado := Vector2(-d.x, -d.z)
	var s := clampf(d.y, .05, 1.0)
	lado = lado.normalized() * clampf(lado.length() / s, 0.0, 1.6)
	var real := luz.shadow_opacity if luz.visible and luz.shadow_enabled else 0.0
	var sol_aberto: bool = luz.visible and not jogo.sol.abafado and not jogo.sol.subterraneo
	var forca := lerpf(.62, .34, clampf(real, 0.0, 1.0))
	if _ssao:
		forca *= .85
	if not sol_aberto:
		lado = Vector2.ZERO
	# com sombra de verdade a mancha só marca o pé; sem ela, estica e faz o papel da sombra
	var estica := .55 if nivel == 0 else .18
	var raio := 1.2 if nivel == 0 else lerpf(1.0, .8, clampf(real, 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("forca", forca)
		m.set_shader_parameter("lado", lado * estica)
		m.set_shader_parameter("raio", raio)
	_mats[1].set_shader_parameter("forca", forca * .8)

func _miudo(modelo: Node3D) -> void:
	if modelo == null:
		return
	var l: Array = modelo.find_children("*", "MeshInstance3D", true, false)
	if modelo is MeshInstance3D:
		l.append(modelo)
	var caixa := AABB()
	for n in l:
		var a: AABB = n.global_transform * n.get_aabb()
		caixa = a if caixa.size == Vector3.ZERO else caixa.merge(a)
	if caixa.size.x > .3:
		_miudos.append([caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z])

## Halo macio em volta de cada construção, do sítio e dos lugares, numa chamada de desenho só.
## As plantas vêm de main.predios (as paredes, sem o cercado) e mudam nas obras e ao viajar: confere uma vez por segundo.
func _por_halos() -> void:
	_n_predios = jogo.predios.size()
	var p := PackedFloat32Array()
	for b in jogo.predios:
		p.append_array([b.x, b.z, b.w, b.d])
	for b in _miudos:
		p.append_array(b)
	if p == _plantas:
		return
	_plantas = p
	_halo.instance_count = p.size() / 4
	for i in range(0, p.size(), 4):
		var x := p[i] + p[i + 2] * .5
		var z := p[i + 1] + p[i + 3] * .5
		var esc := Vector3(p[i + 2] * .5 + BEIRA, 1.0, p[i + 3] * .5 + BEIRA)
		_halo.set_instance_transform(i / 4, Transform3D(Basis.from_scale(esc), Vector3(x, jogo.altura_chao(x, z) + .04, z)))
