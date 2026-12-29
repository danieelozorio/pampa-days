extends Node
## Luz volumétrica: feixes de sol entre as copas e as casas, sol pela janela nas salas e halo em volta das chamas.
##
## 1. NÉVOA DE VERDADE (Forward+, níveis 2 e 3). env.volumetric_fog com densidade geral ZERO: o ar mora num FogVolume
##    (ar_volume.gdshader) que acompanha a câmera e cobre só do chão a TETO metros. Sem isso os 30 m vazios entre a
##    câmera e as copas somavam luz sem sombra nenhuma e lavavam a tela. A sombra das copas e dos telhados recorta os
##    feixes; como o campo é aberto e quase tudo está ao sol, só a sombra não bastava (medido: virava um véu por
##    igual, com menos contraste), então a densidade é riscada na direção do sol e bem baixa. A fatia útil da câmera ortogonal vai de ~30 a ~50 m: `length` acompanha cam.far e detail_spread .5 junta
##    as fatias no fundo (~.4 m cada na altura do chão, contra .8 m com 1.0).
##    O sol só acende o ar quando está baixo; de noite quem acende são os lampiões e as fogueiras (com fumaça).
## 2. FEIXES EM CARTÃO (nos dois renderizadores): dão o desenho do feixe, que a malha grossa da névoa (~.5 m) não dá.
##    No Forward+ entram mais fracos, porque a névoa já soma. Um MultiMesh por mapa, uma chamada de
##    desenho: feixe_sol.gdshader estica cada cartão na direção do sol, a partir das copas e dos cantos das casas.
## 3. HALOS (ao ar livre só onde não há névoa de verdade; nas salas e na mina, sempre): halo_luz.gdshader, um MultiMesh só.
## 4. SALAS: sol_janela.gdshader desenha o feixe da janela e a mancha no piso, na direção do sol e com a cor da hora;
##    de noite um luar fraco. Uma malha por janela (nenhuma sala tem mais de duas). Some com chuva.
##
## A neblina e o véu do atmosfera.gd respondem à mesma opção: aqui a densidade baixa quando ele já tem neblina.
## Raios de tela não são usados (veja pos_raios.gdshaderinc). Opção "volumetrica": 0 desliga tudo, sem nenhum nó.

const TETO := 9.0              # m do chão ao topo da caixa de ar
const DENS_DIA := .006         # densidade do ar com o sol baixo
const DENS_NOITE := .011
const SOL_AR := 5.0            # quanto o sol baixo acende o ar (light_volumetric_fog_energy)
const LUZ_AR := 4.0            # idem para lampião, poste e fogueira
const FEIXE := .6             # força dos cartões de sol
const HALO := .8
const MAX_HALOS := 20
const CASA_AR := .62           # feixe da janela
const CASA_PISO := .5         # mancha no piso
const LUAR := .22              # do que o sol faz

const COR_LUAR := Color("#b4c4e4")   # na madeira quente, o azul puro da lua somava e virava roxo

var jogo: Node
var graficos: Node
var nivel := 0
var completo := false
var nevoa := false             # a névoa de verdade está em uso (Forward+, níveis 2 e 3)
var _t := 0.0
var _feixes: MultiMeshInstance3D
var _mat_feixe: ShaderMaterial
var _halos: MultiMeshInstance3D
var _ar: FogVolume
var _mat_ar: ShaderMaterial
var _chave_mapa := []
var _janelas: Array = []       # {no, mat}
var _vidros: Array = []        # vidros e chamas da sala: [nó, material, raio]
var _chave_sala := []
var _escolha := 0.0
var _onde := ""
var _perto: Array = []         # luzes ao ar livre com halo: entradas de luzes.gd

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g

func aplicar(cfg: Dictionary, fp: bool) -> void:
	nivel = int(cfg.get("volumetrica", 0))
	completo = fp
	nevoa = fp and nivel >= 2
	_limpar()
	if nivel > 0:
		_montar_halos()
		_montar_ar()

## Volta ao estado de antes: sem nós, sem névoa volumétrica e com as luzes como nasceram.
func _limpar() -> void:
	for n in get_children():
		remove_child(n)
		n.queue_free()
	_feixes = null
	_halos = null
	_ar = null
	_janelas.clear()
	_vidros.clear()
	_perto.clear()
	_chave_mapa = []
	_chave_sala = []
	_escolha = 0.0
	if completo:
		jogo.amb.environment.volumetric_fog_enabled = false
		jogo.sol_luz.light_volumetric_fog_energy = 1.0

# ---------------------------------------------------------------- todo quadro
func atualizar(dt: float) -> void:
	if nivel == 0 or jogo.sol == null or jogo.sol.env == null:
		return
	_t = fmod(_t + dt, 20000.0)
	var x: Dictionary = graficos.contexto()
	var coberto: bool = x.dentro or x.mina
	var limpo: bool = not jogo.amb.environment.fog_enabled   # o desenho do mapa desliga a névoa: nada disto aparece
	_sala(x, coberto and not limpo)
	_sol_entre_copas(x, not coberto and not limpo)
	_halo(dt, x, coberto, limpo)
	if nevoa:
		_nevoa(x, not coberto and not limpo)

## 0 com o sol alto, 1 com ele baixo; some no nascer e no pôr (troca pela lua), de noite e na chuva.
func sol_baixo(x: Dictionary) -> float:
	if x.chuva or x.noite > .5:
		return 0.0
	var s: Node = jogo.sol
	return (1.0 - smoothstep(.48, .80, s.direcao.y)) * clampf(s.energia / 1.2, 0.0, 1.0) * (1.0 - x.noite * 2.0)

func _cor_feixe() -> Color:
	var ar: Dictionary = graficos.modulos.atmosfera.ar if graficos.modulos.has("atmosfera") else {}
	return (jogo.sol.cor_sol as Color).lerp(ar.get("halo", jogo.sol.cor_sol), .35)

func _neblina() -> float:
	return graficos.modulos.atmosfera.ar.get("neblina", 0.0) if graficos.modulos.has("atmosfera") else 0.0

# ---------------------------------------------------------------- feixes em cartão
func _sol_entre_copas(x: Dictionary, liga: bool) -> void:
	var f := sol_baixo(x) if liga else 0.0
	if f < .01:
		if _feixes != null:
			_feixes.visible = false
		return
	var chave := [x.lugar, jogo.predios.size(), jogo.MH]
	if chave != _chave_mapa:
		_chave_mapa = chave
		_montar_feixes(x.lugar)
	_feixes.visible = true
	_mat_feixe.set_shader_parameter("forca", FEIXE * (.75 if nevoa else 1.0) * f * (1.0 + .35 * _neblina()))
	_mat_feixe.set_shader_parameter("cor", _cor_feixe())
	_mat_feixe.set_shader_parameter("sol", jogo.sol.direcao)
	_mat_feixe.set_shader_parameter("juca", jogo.jogador.global_position + Vector3(0, .8, 0))
	_mat_feixe.set_shader_parameter("tempo", _t)

## [posição do pé, altura da copa, raio da copa] de cada árvore grande do mapa.
func _arvores(lugar: String) -> Array:
	var r: Array = []
	if lugar == "":
		var no: Node = jogo.mundo.get_node_or_null("Arvores")
		var vistos := {}
		for n in (no.get_children() if no != null else []):
			if not ("dados" in n) or n.malha == null:
				continue
			var d: PackedFloat32Array = n.dados
			var cx: AABB = n.malha.get_aabb()
			for i in range(0, d.size() - 11, 12):
				var k := Vector2i(roundi(d[i + 3] * 4.0), roundi(d[i + 11] * 4.0))
				var alto := Vector3(d[i + 1], d[i + 5], d[i + 9]).length() * cx.end.y
				if alto < 1.5 or (vistos.has(k) and vistos[k][1] >= alto):
					continue
				vistos[k] = [Vector3(d[i + 3], d[i + 7], d[i + 11]), alto, alto * .28]
		return vistos.values()
	var l: Node = jogo.lugares
	var plantas: Dictionary = l.d.get("plantas", {})
	for nome in plantas:
		if not (nome.begins_with("arv") or nome.begins_with("ara") or nome.begins_with("pin") or nome == "umbu"):
			continue
		var malha: Mesh = l._malha_glb(l.PLANTAS_GLB[nome]) if l.PLANTAS_GLB.has(nome) else load("res://assets/malhas/malha_%s.res" % l.PLANTAS[nome][0][-1][0])
		if malha == null:
			continue
		var alto: float = malha.get_aabb().end.y
		var fora: Rect2 = l.CLAREIRAS.get(lugar, Rect2())
		var p: Array = plantas[nome]
		for i in range(0, p.size() - 3, 4):
			if fora.has_point(Vector2(p[i], p[i + 1])):
				continue
			var g := Vector2(l.origem.x + p[i], l.origem.y + p[i + 1])
			r.append([Vector3(g.x, jogo.altura_chao(g.x, g.y), g.y), alto * p[i + 3], alto * p[i + 3] * .28])
	return r

func _montar_feixes(lugar: String) -> void:
	if _feixes == null:
		_mat_feixe = ShaderMaterial.new()
		_mat_feixe.shader = load("res://assets/shaders/feixe_sol.gdshader")
		_mat_feixe.render_priority = 6     # por cima do véu de ar
		_feixes = _varias(_cartao(Vector2(-1, 0), Vector2(1, 1), _mat_feixe), false)
		_feixes.name = "FeixesDeSol"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1414
	var l: Array = []      # [origem, altura até o chão, meia largura, desvio, sorte]
	var por_copa := 2 if nivel == 1 else 3
	for a in _arvores(lugar):
		var topo: float = clampf(a[1] * .8, 1.5, 7.0)
		var raio: float = clampf(a[2], .5, 2.2)
		for k in por_copa:
			var lado := (float(k) + .5) / por_copa * 2.0 - 1.0
			l.append([a[0] + Vector3(0, topo * rng.randf_range(.8, 1.0), 0), topo, raio * rng.randf_range(.4, .85),
				raio * (lado + rng.randf_range(-.2, .2)), rng.randf()])
	for b in jogo.predios:
		if float(b.h) < 1.6:
			continue
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var p := Vector2(b.x + b.w * c.x, b.z + b.d * c.y)
			var alto: float = minf(b.h, 5.0) * rng.randf_range(.75, .95)
			l.append([Vector3(p.x, jogo.altura_chao(p.x, p.y) + alto, p.y), alto, rng.randf_range(.7, 1.3), rng.randf_range(-.3, .3), rng.randf()])
	var mm := _feixes.multimesh
	mm.instance_count = l.size()
	var caixa := AABB(Vector3(jogo.alvo.x, 0, jogo.alvo.z), Vector3.ZERO)
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, l[i][0]))
		mm.set_instance_custom_data(i, Color(l[i][1], l[i][2], l[i][3], l[i][4]))
		caixa = caixa.expand(l[i][0])
	_feixes.custom_aabb = caixa.grow(16.0)

# ---------------------------------------------------------------- halos
func _montar_halos() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/halo_luz.gdshader")
	mat.render_priority = 6
	_halos = _varias(_cartao(Vector2(-1, -1), Vector2(1, 1), mat), true)
	_halos.name = "Halos"
	_halos.multimesh.instance_count = MAX_HALOS
	_halos.multimesh.visible_instance_count = 0
	_halos.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(3000, 100, 3000))

func _halo(dt: float, x: Dictionary, coberto: bool, limpo: bool) -> void:
	_escolha -= dt
	var onde := "%s/%s" % [x.lugar, x.dentro]
	if onde != _onde:        # viajou ou entrou numa sala: as luzes do lugar já são outras
		_onde = onde
		_escolha = 0.0
	if _escolha <= 0.0:
		_escolha = .25
		_escolher(coberto)
	var mm := _halos.multimesh
	var n := 0
	if not limpo:
		for v in _vidros:
			if n < MAX_HALOS and coberto and is_instance_valid(v[0]):
				var m: StandardMaterial3D = v[1]
				n += _por_halo(n, v[0].global_position, m.emission, clampf(m.emission_energy_multiplier / 1.25, 0.0, 1.0) * .8, v[2], 0.0)
		# umidade no ar: na chuva o halo cresce
		var molhado := 1.25 if x.chuva and not coberto else 1.0
		for e in _perto:
			if n >= MAX_HALOS or not is_instance_valid(e.l) or not e.l.visible:
				continue
			var l: OmniLight3D = e.l
			var p := l.global_position
			if l.get_parent().name.begins_with("Lampiao"):
				p = (l.get_parent() as Node3D).global_position    # a luz sai um pouco fora do vidro
			var fogo: bool = e.balanco >= .03
			var f: float = clampf(l.light_energy / maxf(maxf(e.noite, e.dia), .01), 0.0, 1.3)
			if fogo and not coberto:
				f *= lerpf(.25, 1.0, x.noite)
			var raio: float = clampf(l.omni_range * (.30 if fogo else .24), .9, 2.8) * molhado
			n += _por_halo(n, p, l.light_color, f * (.75 if fogo else 1.0) * (.6 if coberto else 1.0), raio, .7 if fogo else 0.0)
	mm.visible_instance_count = n
	_halos.visible = n > 0

func _por_halo(i: int, p: Vector3, cor: Color, f: float, raio: float, sobe: float) -> int:
	if f < .02:
		return 0
	var c := cor * (f * HALO)
	_halos.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	_halos.multimesh.set_instance_color(i, Color(c.r, c.g, c.b, 1.0))
	_halos.multimesh.set_instance_custom_data(i, Color(raio, sobe, 0, 0))
	return 1

## As luzes que merecem halo, das mais perto para as mais longe. "propria" é luz de enchimento, sem lampião nenhum.
func _escolher(coberto: bool) -> void:
	_perto.clear()
	if not graficos.modulos.has("luzes"):
		return
	var foco := Vector3(jogo.alvo.x, 0, jogo.alvo.z)
	var alcance: float = Vector2(jogo._meia_largura(), jogo._meia_altura() / sin(jogo.pitch)).length() + 3.0
	var l: Array = []
	for e in graficos.modulos.luzes._todas:
		if not is_instance_valid(e.l) or not e.l.is_inside_tree() or e.l.get_viewport() != jogo.get_viewport():
			continue
		var fogo: bool = e.balanco >= .03
		if nevoa and not coberto:
			# a névoa de verdade acende sozinha: só diz quanto cada luz pesa nela
			(e.l as OmniLight3D).light_volumetric_fog_energy = LUZ_AR * (.6 if fogo else 1.0)
			continue
		if not e.l.visible or (coberto and not fogo):   # nas salas o halo sai do vidro aceso (_achar_vidros)
			continue
		var d := foco.distance_to(Vector3(e.l.global_position.x, 0, e.l.global_position.z))
		if d < alcance:
			l.append([d, e])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for q in l.slice(0, MAX_HALOS):
		_perto.append(q[1])

# ---------------------------------------------------------------- salas
func _sala(x: Dictionary, liga: bool) -> void:
	if not liga:
		for j in _janelas:
			j.no.visible = false
		return
	var it: Node = jogo.interiores
	var id: String = it.dentro
	var no: Node3D = it._salas.get(id)
	if no == null:
		return
	var chave := [id, no.get_child_count(), no.get_child(0).get_instance_id() if no.get_child_count() > 0 else 0]
	if chave != _chave_sala:
		_chave_sala = chave
		_achar_janelas(it, no)
		_achar_vidros(no)
	if _janelas.is_empty():
		return
	var s: Node = jogo.sol
	var noite: float = x.noite
	# no nascer e no pôr sol.energia passa por zero: a luz troca de astro sem pular
	var f: float = clampf(s.energia / (.62 if noite > .5 else 1.6), 0.0, 1.0) * lerpf(1.0, LUAR, smoothstep(.3, .7, noite))
	if x.chuva:
		f = 0.0
	var rumo := rumo_na_sala(s.direcao)
	var ang := 1.0 - .35 * smoothstep(.55, .95, s.direcao.y)    # sol alto: entra menos
	for j in _janelas:
		j.no.visible = f > .01
		if not j.no.visible:
			continue
		var m: ShaderMaterial = j.mat
		m.set_shader_parameter("rumo", rumo)
		m.set_shader_parameter("cor", (s.cor_sol as Color).lerp(_cor_feixe(), .3 * (1.0 - noite)).lerp(COR_LUAR, noite))
		m.set_shader_parameter("forca_ar", CASA_AR * f * ang)
		m.set_shader_parameter("forca_piso", CASA_PISO * f * ang)
		m.set_shader_parameter("tempo", _t)

## Para onde a luz vai dentro da sala. As janelas são todas na parede do fundo, que é a do norte (o lado do sol daqui).
## De verdade ao nascer a luz passaria rente à parede e ao meio-dia cairia no rodapé: fica entre 30° e 50° de altura e
## nunca mais aberta que 50° para o lado, para a mancha cair sempre onde a câmera vê.
static func rumo_na_sala(sol: Vector3) -> Vector3:
	var el := lerpf(30.0, 50.0, clampf((sol.y - .34) / .59, 0.0, 1.0))
	var lado := clampf(rad_to_deg(atan2(-sol.x, maxf(-sol.z, .001))), -50.0, 50.0)
	var a := deg_to_rad(lado)
	var e := deg_to_rad(el)
	return Vector3(sin(a) * cos(e), -sin(e), cos(a) * cos(e))

## As janelas da sala são as vidraças que interiores._janela guardou em _vidros.
func _achar_janelas(it: Node, sala: Node3D) -> void:
	for j in _janelas:
		remove_child(j.no)
		j.no.queue_free()
	_janelas.clear()
	var q: Dictionary = it.sala()
	var o := sala.global_position
	for n in sala.get_children():
		if not (n is MeshInstance3D and n.mesh is BoxMesh and it._vidros.has(n.mesh.material)):
			continue
		var tam: Vector3 = n.mesh.size
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/sol_janela.gdshader")
		mat.render_priority = 5
		mat.set_shader_parameter("canto", Vector3(n.global_position.x - tam.x * .5, n.global_position.y - tam.y * .5, o.z + .09))
		mat.set_shader_parameter("vidraca", Vector2(tam.x, tam.y))
		mat.set_shader_parameter("sala", Vector4(o.x, o.z, o.x + float(q.w), o.z + float(q.d)))
		mat.set_shader_parameter("piso", o.y)
		var mi := MeshInstance3D.new()
		mi.name = "SolDaJanela"
		mi.mesh = _prisma(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(o.x - 2.0, o.y - 1.0, o.z - 1.0), Vector3(float(q.w) + 4.0, 5.0, float(q.d) + 3.0))
		add_child(mi)
		_janelas.append({"no": mi, "mat": mat})

## Vidros de lampião, chamas e cúpulas: peças redondas que brilham.
func _achar_vidros(sala: Node3D) -> void:
	_vidros.clear()
	for n in sala.find_children("*", "MeshInstance3D", true, false):
		if not (n.mesh is CylinderMesh or n.mesh is SphereMesh):
			continue
		var m := n.mesh.material as StandardMaterial3D
		if m == null or not m.emission_enabled:
			continue
		var tam: float = n.mesh.get_aabb().size.y
		_vidros.append([n, m, clampf(.55 + tam * 1.2, .5, .85)])

# ---------------------------------------------------------------- névoa volumétrica (Forward+)
func _montar_ar() -> void:
	if not nevoa:
		return
	var env: Environment = jogo.amb.environment
	env.volumetric_fog_density = 0.0            # o ar é o do FogVolume
	env.volumetric_fog_albedo = Color.WHITE
	env.volumetric_fog_emission_energy = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_ambient_inject = 0.0     # só luz direta: o ar na sombra não clareia nada
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_anisotropy = .25
	env.volumetric_fog_detail_spread = .5
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = .9
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if nivel == 2 else 112, 64)
	RenderingServer.environment_set_volumetric_fog_filter_active(true)
	_mat_ar = ShaderMaterial.new()
	_mat_ar.shader = load("res://assets/shaders/ar_volume.gdshader")
	_mat_ar.set_shader_parameter("ruido", load("res://assets/texturas/terreno_ruido.png"))
	_ar = FogVolume.new()
	_ar.name = "ArDoChao"
	_ar.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_ar.material = _mat_ar
	add_child(_ar)

func _nevoa(x: Dictionary, liga: bool) -> void:
	var env: Environment = jogo.amb.environment
	var f := sol_baixo(x) if liga else 0.0
	var noite: float = x.noite if liga else 0.0
	var dens := maxf(DENS_DIA * smoothstep(0.0, .25, f), DENS_NOITE * noite * (1.3 if x.chuva else 1.0))
	dens *= 1.0 - .45 * _neblina()              # o véu do atmosfera.gd já faz a sua parte
	env.volumetric_fog_enabled = dens > .0005
	_ar.visible = env.volumetric_fog_enabled
	var luz: DirectionalLight3D = jogo.sol_luz
	luz.light_volumetric_fog_energy = SOL_AR * f
	if not _ar.visible:
		return
	env.volumetric_fog_length = jogo.cam.far
	var juca: Vector3 = jogo.jogador.global_position
	var r: float = Vector2(jogo._meia_largura(), jogo._meia_altura() / sin(jogo.pitch)).length() + TETO
	_ar.size = Vector3(r * 2.0, TETO + 3.0, r * 2.0)
	_ar.global_position = Vector3(jogo.alvo.x, juca.y + TETO * .5 - 1.5, jogo.alvo.z)
	_mat_ar.set_shader_parameter("sol", jogo.sol.direcao)
	_mat_ar.set_shader_parameter("riscas", 1.0 if f > 0.0 else 0.0)
	_mat_ar.set_shader_parameter("densidade", dens)
	_mat_ar.set_shader_parameter("piso", juca.y)
	_mat_ar.set_shader_parameter("juca", juca + Vector3(0, .8, 0))
	_mat_ar.set_shader_parameter("tempo", _t)
	var fogos := PackedVector4Array()
	for e in graficos.modulos.luzes._todas:
		if fogos.size() < 4 and is_instance_valid(e.l) and e.l.visible and e.balanco >= .05 and e.brilho > 0.0:
			var p: Vector3 = e.l.global_position
			fogos.append(Vector4(p.x, p.y - .4, p.z, .035 * e.brilho * noite))
	while fogos.size() < 4:
		fogos.append(Vector4(0, -100, 0, 0))
	_mat_ar.set_shader_parameter("fogos", fogos)

# ---------------------------------------------------------------- malhas
func _varias(malha: Mesh, cores: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cores
	mm.use_custom_data = true
	mm.mesh = malha
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _malha(v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array, mat: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	return m

## Cartão: as coordenadas vão na UV (de a até b) e o shader põe cada vértice no lugar.
func _cartao(a: Vector2, b: Vector2, mat: Material) -> ArrayMesh:
	var uv := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var v := PackedVector3Array()
	for q in uv:
		v.append(Vector3(q.x, q.y, 0))
	return _malha(v, uv, PackedVector2Array(), PackedInt32Array([0, 1, 2, 0, 2, 3]), mat)

## O cubo de 0 a 1 (feixe) e o quadrado do piso, para sol_janela.gdshader.
func _prisma(mat: Material) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for q in [[Vector3(0, 0, 1), Vector3.RIGHT, Vector3.UP], [Vector3(1, 0, 0), Vector3.LEFT, Vector3.UP],
			[Vector3(1, 0, 1), Vector3.FORWARD, Vector3.UP], [Vector3(0, 0, 0), Vector3.BACK, Vector3.UP],
			[Vector3(0, 1, 1), Vector3.RIGHT, Vector3.FORWARD], [Vector3(0, 0, 0), Vector3.RIGHT, Vector3.BACK],
			[Vector3(0, 0, 0), Vector3.RIGHT, Vector3.UP]]:
		var piso := v.size() == 24
		var b := v.size()
		v.append_array([q[0], q[0] + q[1], q[0] + q[1] + q[2], q[0] + q[2]])
		for k in 4:
			uv2.append(Vector2(1.0 if piso else 0.0, 0))
		# frente no sentido horário; deitada no piso, a vidraça ficaria do avesso
		ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3] if piso else [b, b + 2, b + 1, b, b + 3, b + 2])
	return _malha(v, PackedVector2Array(), uv2, ix, mat)
