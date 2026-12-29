extends Node
## Oclusão de ambiente (cfg "oclusao", 0 a 3): escurece cantos, frestas e o encontro das coisas com o chão.
##
## Nos dois renderizadores, a partir do nível 1:
##   chão   em volta de cada construção, uma mancha que segue a planta dela, assada da malha
##          (ferramentas/assar_oclusao.gd -> chao.png + dados/oclusao.json). No nível 2 entram as peças
##          pequenas (postes, bancos, cercas, bancada). É UMA malha por mapa: uma chamada de desenho.
##   salas  piso junto às paredes, pé e quinas das paredes; no nível 2, o pé dos móveis. Uma malha por sala.
## Forward+ (Windows): SSAO do motor nos níveis 1 a 3 e, no 3, SSIL (rebote de cor da grama e do telhado).
## Navegador: no nível 3, oclusao_tela.gdshader lê a profundidade. O SSAO do motor existe no Compatibility,
## mas supõe perspectiva: na câmera ortogonal escurece o alto da tela e não acha os cantos.
##
## Com a oclusão ligada, as manchas ovais dos prédios (graficos.gd, SombraPredio*) somem: a daqui as substitui.

const ATLAS := "res://assets/texturas/oclusao/chao.png"
const DADOS := "res://dados/oclusao.json"
const NOME := "OclusaoChao"
const NOME_SALA := "OclusaoSala"
const ALTO := .035          # m acima do chão
const FORCA_CHAO := .62
const FORCA_SALA := .6
## No Forward+ o SSAO soma com as manchas.
const FORCA_FP := .8
const PEQUENA := 3.2        # m: peça menor que isso só entra no nível 2
## Forward+, por nível: [qualidade, meia resolução, raio, intensidade, força, luz direta]
const SSAO := [[], [RenderingServer.ENV_SSAO_QUALITY_LOW, true, .8, 3.0, 1.5, .3],
	[RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, .9, 3.6, 1.5, .35],
	[RenderingServer.ENV_SSAO_QUALITY_HIGH, false, .9, 3.6, 1.5, .35]]

var jogo: Node
var nivel := 0
var _completo := false
var _dados := {}
var _mat_chao: ShaderMaterial
var _mat_sala: ShaderMaterial
var _tela: MeshInstance3D
var _espera := -1          # quadros até refazer o chão do sítio (-1 = está em dia)
var _lugar := ""
var _mourao: Mesh

func iniciar(j: Node, _graficos: Node) -> void:
	jogo = j
	if jogo.mundo == null:
		return
	# obras.gd troca o "Modelo" de cada construção: refaz o chão quando entra um novo
	var obras: Node = jogo.mundo.get_node_or_null("Construcoes")
	if obras != null:
		for c in obras.get_children():
			c.child_entered_tree.connect(func(_n): _espera = 2)
	var cerca: Node = jogo.mundo.find_child("Mourao", true, false)
	if cerca is InstanciasFixas:
		_mourao = (cerca as InstanciasFixas).malha

func aplicar(cfg: Dictionary, completo: bool) -> void:
	var novo := int(cfg.get("oclusao", 0))
	_completo = completo
	_motor(novo)
	_pela_tela(novo >= 3 and not completo)
	if novo == nivel:
		return
	nivel = novo
	_apagar()
	if nivel == 0:
		return
	_materiais()
	_espera = 0

func atualizar(_dt: float) -> void:
	if nivel == 0 or jogo == null or jogo.mundo == null:
		return
	if _espera >= 0:
		_espera -= 1
		if _espera < 0:
			_sitio()
	var l: String = jogo.lugares.ativo if jogo.lugares != null else ""
	if l != _lugar:
		_lugar = l
		if l != "":
			_montar_lugar(l)
	if jogo.interiores != null and jogo.interiores.dentro != "":
		# interiores.gd refaz a sala (e leva a malha junto) quando a construção muda de nível
		var s: Node3D = jogo.interiores._salas.get(jogo.interiores.dentro)
		if s != null and not s.has_node(NOME_SALA):
			_sala(jogo.interiores.dentro, s)

# ---------------------------------------------------------------- motor
func _motor(n: int) -> void:
	var env: Environment = jogo.amb.environment if jogo.amb != null else null
	if env == null:
		return
	env.ssao_enabled = _completo and n > 0
	env.ssil_enabled = _completo and n >= 3
	if not env.ssao_enabled:
		return
	var q: Array = SSAO[n]
	env.ssao_radius = q[2]
	env.ssao_intensity = q[3]
	env.ssao_power = q[4]
	env.ssao_light_affect = q[5]
	env.ssao_ao_channel_affect = 0.0
	env.ssao_detail = .5
	env.ssao_horizon = .06
	env.ssao_sharpness = .98
	# a câmera fica a 40 m e sobe nas cenas: o padrão começa a sumir aos 50 m
	RenderingServer.environment_set_ssao_quality(q[0], q[1], .5, 2, 150.0, 300.0)
	if env.ssil_enabled:
		env.ssil_radius = 2.5
		env.ssil_intensity = .8
		env.ssil_sharpness = .98
		env.ssil_normal_rejection = 1.0
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, .5, 4, 150.0, 300.0)

func _pela_tela(liga: bool) -> void:
	if not liga:
		if _tela != null:
			_tela.queue_free()
			_tela = null
		return
	if _tela != null:
		return
	_tela = MeshInstance3D.new()
	_tela.name = "OclusaoTela"
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/oclusao_tela.gdshader")
	m.render_priority = -30   # antes de tudo que é transparente: só escurece o que é sólido
	q.material = m
	_tela.mesh = q
	_tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tela.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(_tela)

func _materiais() -> void:
	var f := FORCA_FP if _completo else 1.0
	if _mat_chao == null:
		_mat_chao = ShaderMaterial.new()
		_mat_chao.shader = load("res://assets/shaders/oclusao_chao.gdshader")
		_mat_chao.set_shader_parameter("atlas", load(ATLAS))
		_mat_chao.render_priority = -20
		_mat_sala = ShaderMaterial.new()
		_mat_sala.shader = load("res://assets/shaders/oclusao_sala.gdshader")
		_mat_sala.render_priority = -20
		_dados = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
	_mat_chao.set_shader_parameter("forca", FORCA_CHAO * f)
	_mat_sala.set_shader_parameter("forca", FORCA_SALA * f)

# ---------------------------------------------------------------- limpar
func _apagar() -> void:
	_espera = -1
	_lugar = ""
	if jogo.mundo != null:
		_tirar(jogo.mundo, NOME)
		_ovais(true)
	if jogo.lugares != null:
		for p in jogo.lugares._prontos.values():
			_tirar(p.no, NOME)
	if jogo.interiores != null:
		for s in jogo.interiores._salas.values():
			_tirar(s, NOME_SALA)

func _tirar(pai: Node, nome: String) -> void:
	var n := pai.get_node_or_null(nome)
	if n != null:
		pai.remove_child(n)
		n.queue_free()

func _ovais(mostra: bool) -> void:
	for c in jogo.mundo.get_children():
		if c is MeshInstance3D and String(c.name).contains("SombraPredio"):
			c.visible = mostra

# ---------------------------------------------------------------- chão
class Malha:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cor := PackedColorArray()
	var ind := PackedInt32Array()

	func fechar(pai: Node3D, nome: String, mat: Material) -> void:
		if v.is_empty():
			return
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		if not uv2.is_empty():
			a[Mesh.ARRAY_TEX_UV2] = uv2
			a[Mesh.ARRAY_COLOR] = cor
		a[Mesh.ARRAY_INDEX] = ind
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = nome
		mi.mesh = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(mi)

func _sitio() -> void:
	_tirar(jogo.mundo, NOME)
	var m := Malha.new()
	var obras: Node = jogo.mundo.get_node_or_null("Construcoes")
	var nos: Array = [jogo.mundo.get_node_or_null("Bancada")]
	if obras != null:
		for c in obras.get_children():
			nos.append(c.get_node_or_null("Modelo"))
	for n in nos:
		if n != null and not n.is_queued_for_deletion():
			_peca(m, (n.scene_file_path as String).get_file().get_basename(), n.global_transform, Vector2.ZERO)
	if nivel >= 2 and _mourao != null:
		for n in jogo.mundo.get_node("Cercas").find_children("*", "MultiMeshInstance3D", true, false):
			if not (n is InstanciasFixas) or n.malha != _mourao:
				continue
			var d: PackedFloat32Array = n.dados
			for i in range(0, d.size() - 11, 16 if n.usa_cor else 12):
				if d[i + 5] > .01:   # escala zero: escondido por uma ampliação
					_peca(m, "mourao", Transform3D(Vector3(d[i], d[i + 4], d[i + 8]), Vector3(d[i + 1], d[i + 5], d[i + 9]),
						Vector3(d[i + 2], d[i + 6], d[i + 10]), Vector3(d[i + 3], d[i + 7], d[i + 11])), Vector2.ZERO)
	m.fechar(jogo.mundo, NOME, _mat_chao)
	_ovais(false)

func _montar_lugar(id: String) -> void:
	var p: Dictionary = jogo.lugares._prontos.get(id, {})
	if p.is_empty() or p.no.has_node(NOME):
		return
	var m := Malha.new()
	var o := Vector2(p.no.position.x, p.no.position.z)
	for q in p.d.pecas:
		if absf(float(q.y) - jogo.altura_chao(o.x + q.x, o.y + q.z)) > .4:
			continue   # não está no chão
		var b := Basis(Vector3.UP, deg_to_rad(q.get("r", 0.0))).scaled(Vector3.ONE * float(q.get("e", 1.0)))
		_peca(m, q.n, Transform3D(b, Vector3(q.x, q.y, q.z)), o)
	m.fechar(p.no, NOME, _mat_chao)

## Põe a mancha de uma peça na malha, assentada no relevo. `o`: origem do lugar no mundo.
func _peca(m: Malha, nome: String, t: Transform3D, o: Vector2) -> void:
	var d: Array = _dados.get(nome, [])
	if d.is_empty():
		return
	var a := Vector2(d[4], d[5])
	var tam := Vector2(d[6], d[7]) - a
	if nivel < 2 and maxf(tam.x, tam.y) < PEQUENA + 1.4:
		return
	var nx := 1
	var nz := 1
	# relevo embaixo da peça: chão reto fica com um retângulo só
	var menor := INF
	var maior := -INF
	for j in 5:
		for i in 5:
			var p := t * Vector3(a.x + tam.x * i / 4.0, 0, a.y + tam.y * j / 4.0)
			var h: float = jogo.altura_chao(o.x + p.x, o.y + p.z)
			menor = minf(menor, h)
			maior = maxf(maior, h)
	if maior - menor > .02:
		nx = ceili(tam.x / .5)
		nz = ceili(tam.y / .5)
	var img := _tam_atlas()
	var base := m.v.size()
	for j in nz + 1:
		for i in nx + 1:
			var f := Vector2(float(i) / nx, float(j) / nz)
			var p := t * Vector3(a.x + tam.x * f.x, 0, a.y + tam.y * f.y)
			p.y = jogo.altura_chao(o.x + p.x, o.y + p.z) + ALTO
			m.v.append(p)
			m.uv.append((Vector2(d[0], d[1]) + Vector2(.5, .5) + f * Vector2(d[2] - 1.0, d[3] - 1.0)) / img)
	for j in nz:
		for i in nx:
			var k := base + j * (nx + 1) + i
			m.ind.append_array([k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1])

var _tam := Vector2.ZERO
func _tam_atlas() -> Vector2:
	if _tam == Vector2.ZERO:
		_tam = (load(ATLAS) as Texture2D).get_size()
	return _tam

# ---------------------------------------------------------------- salas
func _sala(id: String, s: Node3D) -> void:
	var q: Dictionary = jogo.interiores.sala(id)
	var m := Malha.new()
	var w := float(q.get("w", 0.0))
	var d := float(q.get("d", 0.0))
	if id != "mina" and w > 0.0:   # a mina tem luz e chão próprios
		var h := 2.6
		# piso (a parede da frente é baixinha: pesa menos) e as três paredes
		_ret(m, Vector3(w / 2, .014, d / 2), Vector3.RIGHT, Vector3.BACK, Vector2(w, d) / 2, Color(.75, .75, .75, .3))
		_ret(m, Vector3(w / 2, h / 2, .034), Vector3.RIGHT, Vector3.UP, Vector2(w, h) / 2, Color(.6, .6, .6, 0))
		_ret(m, Vector3(.034, h / 2, d / 2), Vector3.BACK, Vector3.UP, Vector2(d, h) / 2, Color(.6, 0, .6, 0))
		_ret(m, Vector3(w - .034, h / 2, d / 2), Vector3.BACK, Vector3.UP, Vector2(d, h) / 2, Color(.6, 0, .6, 0))
		if nivel >= 2:
			for c in s.get_children():
				_movel(m, c, w, d)
	if m.v.is_empty():
		var vazio := Node3D.new()   # marca que já passou por aqui
		vazio.name = NOME_SALA
		s.add_child(vazio)
		return
	m.fechar(s, NOME_SALA, _mat_sala)

func _movel(m: Malha, n: Node, w: float, d: float) -> void:
	if not n is Node3D or not n.visible or not n.find_children("*", "Skeleton3D", true, false).is_empty():
		return
	var caixa := AABB()
	var ja := false
	var ms: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		ms.append(n)
	var volta := (n.get_parent() as Node3D).global_transform.affine_inverse()
	for mi in ms:
		if mi.mesh == null:
			continue
		var a: AABB = volta * (mi as Node3D).global_transform * (mi as MeshInstance3D).get_aabb()
		caixa = a if not ja else caixa.merge(a)
		ja = true
	var c := caixa.get_center()
	var t := caixa.size
	# no chão, com altura de móvel, dentro da sala e que não seja parede, rodapé ou batente
	if not ja or caixa.position.y > .12 or caixa.end.y < .2 or minf(t.x, t.z) < .1 or maxf(t.x, t.z) > 4.5:
		return
	if c.x < .05 or c.x > w - .05 or c.z < .05 or c.z > d - .05:
		return
	var folga := .34
	_ret(m, Vector3(c.x, .016, c.z), Vector3.RIGHT, Vector3.BACK, Vector2(t.x, t.z) / 2, Color(0, 0, 0, 0), folga)

func _ret(m: Malha, c: Vector3, ex: Vector3, ey: Vector3, meio: Vector2, pesos: Color, folga := 0.0) -> void:
	var base := m.v.size()
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var u: Vector2 = q * (meio + Vector2(folga, folga))
		m.v.append(c + ex * u.x + ey * u.y)
		m.uv.append(u)
		m.uv2.append(meio)
		m.cor.append(pesos)
	m.ind.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
