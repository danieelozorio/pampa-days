extends Node
## Luzes práticas: vela, lampião, fogueira, fogão, poste e lâmpada, dentro e fora das casas.
##
## Todo mundo cria luz pontual por LUZES.criar(tipo, posição, ...). O tipo dá a temperatura de cor, a
## energia, o alcance e o tremor; a queda é a do inverso do quadrado (omni_attenuation 2), cortada no alcance.
## Este módulo cuida do resto, num lugar só:
##   - acende conforme a noite e faz a chama tremer (três ruídos somados, um ritmo para cada luz);
##   - orçamento: só as N luzes mais perto da câmera ficam ligadas (N pela "Distância de renderização"),
##     entrando e saindo aos poucos; o poste que sobra vira uma poça de luz pintada no chão;
##   - sombra de luz pontual só nas 1 ou 2 chamas mais perto, no Forward+ com sombras altas;
##   - janelas acesas com brilho diferente em cada uma e o clarão delas no chão (um MultiMesh por lugar);
##   - o clima das salas à noite: a lua quase não entra e a sombra fica quente.

const SOMBRA := preload("res://assets/shaders/poca_luz.gdshader")

## tipo: [temperatura (K), energia a 1 m, alcance (m), tremor (0..1), ritmo, balanço da chama (m), energia de dia (fração)]
const TIPOS := {
	"vela":      [1900.0, .8, 4.0, .20, 1.5, .012, .15],
	"lampiao":   [2200.0, 2.6, 7.0, .07, .8, .006, 0.0],
	"fogueira":  [2000.0, 7.0, 8.5, .26, 1.25, .07, .30],
	"fogao":     [2000.0, 1.6, 4.5, .20, 1.0, .03, .35],
	"poste":     [2350.0, 12.6, 8.5, .035, .5, 0.0, 0.0],
	"lampada":   [2700.0, 1.6, 6.0, 0.0, 0.0, 0.0, 0.0],
	"propria":   [2700.0, 1.0, 6.0, .05, .8, 0.0, 1.0],     # cor e energia de quem pediu (mina, salas da Vila)
}
const CHAMAS := ["vela", "lampiao", "fogueira", "fogao"]      # as que podem fazer sombra
## Quantas luzes ao mesmo tempo, pela opção "Distância de renderização".
const ORCAMENTO := [4, 6, 10, 16]
const ENTRA := 2.5            # quanto do brilho a luz ganha ou perde por segundo ao entrar e sair do orçamento
const TROCA := 1.5            # vantagem (m) de quem já está aceso, para não ficar trocando na divisa
const COR_JANELA := Color("#ff9e42")
const ENERGIA_JANELA := 1.55
const POCA_JANELA := Color(1.0, .55, .22)

## {l, dia, noite, tremor, ritmo, balanco, fase, pos, brilho (0..1 do orçamento), quer, chama, poca: [MultiMesh, i, cor]}
static var _todas: Array = []
static var _brasas: Array = []        # materiais de brasa: pulsam dia e noite
static var _vidros: Array = []        # vidro de lampião e lâmpada: [material, energia de noite, energia de dia]
static var _sorte := 0
static var _tex_janela: Texture2D

var jogo: Node
var graficos: Node
var maximo := 10
var sombras := 0
var acesas := 0               # quantas ficaram ligadas na última escolha (medição e testes)
var _t := 0.0
var _escolha := 0.0
var _foco := Vector3.INF
var _noite_janela := -1.0
var _n_janelas := -1
var _pocas := {}              # "" (sítio) ou id do lugar -> {no: MultiMeshInstance3D, mat}
var _lampioes := {}           # nome -> nó do lampião do sítio
var _obras_mudou := true
var _casa_vista := false

# ---------------------------------------------------------------- criar (usado por todos)
## Cor de um corpo negro na temperatura dada (aproximação de T. Helland), puxada para o branco: de noite o
## olho se acostuma com a luz quente e a vela não parece laranja puro.
static func cor_de(kelvin: float, adapta := .28) -> Color:
	var t := kelvin / 100.0
	var g := clampf((99.4708 * log(t) - 161.1196) / 255.0, 0.0, 1.0)
	var b := clampf((138.5177 * log(maxf(t - 10.0, 1.0)) - 305.0448) / 255.0, 0.0, 1.0)
	return Color(1.0, g, b).lerp(Color.WHITE, adapta)

## Cria a luz (falta só pôr na cena com add_child). op: energia, dia (fração da energia ou, com "noite", energia),
## noite, alcance, cor, queda, sombra (se pode ser uma das que fazem sombra).
static func criar(tipo: String, pos: Vector3, op := {}) -> OmniLight3D:
	var q: Array = TIPOS[tipo]
	var l := OmniLight3D.new()
	l.light_color = op.get("cor", cor_de(q[0]))
	l.omni_range = op.get("alcance", q[2])
	l.omni_attenuation = op.get("queda", 2.0)
	l.light_energy = 0.0
	l.light_specular = .4
	l.shadow_enabled = false
	l.shadow_bias = .06
	l.shadow_normal_bias = 1.5
	l.shadow_blur = 2.0
	l.visible = false
	l.position = pos
	var e: float = op.get("noite", op.get("energia", q[1]))
	_sorte += 1
	_todas.append({"l": l, "noite": e, "dia": float(op.dia) if op.has("dia") else e * float(q[6]), "tremor": q[3], "ritmo": q[4],
		"balanco": q[5], "fase": fmod(_sorte * 37.719, 100.0), "pos": pos, "brilho": 0.0, "quer": 0.0, "chama": bool(op.get("sombra", tipo in CHAMAS)), "poca": []})
	return l

## Material de vidro ou chama que brilha com a noite (dia: quanto brilha de dia).
static func vidro(noite := 1.25, dia := .15, kelvin := 2100.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#8a6236")
	m.metallic_specular = .1
	m.roughness = .3
	m.emission_enabled = true
	m.emission = cor_de(kelvin, .12)
	acender(m, noite, dia)
	return m

## O brilho do material acompanha a noite (cúpula de abajur, vidro).
static func acender(m: StandardMaterial3D, noite: float, dia := 0.0) -> void:
	m.emission_energy_multiplier = dia
	_vidros.append([weakref(m), noite, dia])

## Brasa: pulsa devagar, dia e noite.
static func brasa(m: StandardMaterial3D, energia := 1.6) -> void:
	m.emission_texture = null
	m.emission_energy_multiplier = energia
	_brasas.append([weakref(m), energia, _brasas.size() * 2.1])

## Janela que acende de noite: a textura em coordenada do mundo deixa cada uma com um brilho e um tom.
static func janela(m: StandardMaterial3D) -> void:
	m.emission_enabled = true
	m.emission = COR_JANELA
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 0.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 24.0
	if _tex_janela == null:
		_tex_janela = _pintar_janela()
	m.emission_texture = _tex_janela

## Ruído macio de 16 x 16 manchas (1,5 m cada): do quase apagado ao amarelo claro.
static func _pintar_janela() -> Texture2D:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var v: Array = []
	for i in 256:
		v.append(r.randf())
	var im := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var i := x / 4
			var j := y / 4
			var fx := smoothstep(0.0, 1.0, (x % 4) / 4.0)
			var fy := smoothstep(0.0, 1.0, (y % 4) / 4.0)
			var a := lerpf(lerpf(v[j * 16 + i], v[j * 16 + (i + 1) % 16], fx), lerpf(v[(j + 1) % 16 * 16 + i], v[(j + 1) % 16 * 16 + (i + 1) % 16], fx), fy)
			a = smoothstep(.1, .9, a)
			im.set_pixel(x, y, Color(lerpf(.62, 1.0, a), lerpf(.46, 1.0, a), lerpf(.28, 1.0, a)))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

## Lampião de querosene pendurado num gancho: base, vidro aceso, tampa e alça. A luz sai do vidro.
static func lampiao(pai: Node3D, pos: Vector3, op := {}, tam := 1.0) -> Node3D:
	var no := Node3D.new()
	no.name = "Lampiao"
	no.position = pos
	no.scale = Vector3.ONE * tam
	pai.add_child(no)
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color("#33302e")
	ferro.roughness = .6
	for p in [[-.17, .09, .11, .07, ferro], [-.02, .075, .06, .22, vidro()], [.13, .1, .05, .06, ferro], [.2, .012, .012, .16, ferro]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = p[1]; cm.top_radius = p[2]; cm.height = p[3]
		cm.radial_segments = 8; cm.rings = 1
		cm.material = p[4]
		mi.mesh = cm
		mi.position.y = p[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi)
	no.add_child(criar("lampiao", op.get("fora", Vector3(0, 0, .12)), op))
	return no

# ---------------------------------------------------------------- contrato do módulo
func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	get_tree().node_added.connect(func(n: Node): if n.name == "Modelo": _obras_mudou = true)

func aplicar(cfg: Dictionary, completo: bool) -> void:
	maximo = ORCAMENTO[clampi(int(cfg.get("distancia", 2)), 0, 3)]
	if not completo:
		# o navegador só soma algumas luzes por objeto, e o chão é um objeto só: uma vaga fica para as cenas
		maximo = mini(maximo, int(ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 8)) - 1)
	sombras = clampi(int(cfg.get("sombras", 0)) - 2, 0, 2) if completo else 0
	_foco = Vector3.INF

func atualizar(dt: float) -> void:
	_t += dt
	var c: Dictionary = graficos.contexto()
	var noite: float = c.noite
	_janelas(noite)
	if _obras_mudou and jogo.lugares != null and jogo.lugares.jogo != null:
		_obras_mudou = false
		_sitio()
	_poca(String(c.lugar), noite, c.dentro or c.mina)
	_escolha -= dt
	var foco := Vector3(jogo.alvo.x, 0, jogo.alvo.z)
	var salto := foco.distance_to(_foco) > 12.0     # viajou, entrou numa sala ou acabou de carregar
	if salto or _escolha <= 0.0:
		_escolha = .2
		_foco = foco
		_escolher(noite, c.mina, salto)
	_tremer(dt, noite)
	if c.dentro and not c.mina:
		_clima_da_sala(noite)

# ---------------------------------------------------------------- orçamento e chama
func _escolher(noite: float, mina: bool, salto: bool) -> void:
	_todas = _todas.filter(func(e): return is_instance_valid(e.l))
	var perto: Array = []
	var raio: float = Vector2(jogo._meia_largura(), jogo._meia_altura() / sin(jogo.pitch)).length()
	for e in _todas:
		e.quer = 0.0
		var l: OmniLight3D = e.l
		if not l.is_inside_tree() or not (l.get_parent() as Node3D).is_visible_in_tree() or lerpf(e.dia, e.noite, noite) < .01:
			continue
		if not l.get_meta("acesa", true):   # forno sem fogo (ervateira)
			continue
		if l.get_viewport() != jogo.get_viewport():
			e.quer = 1.0       # retrato ou cena à parte: fora do orçamento
			continue
		var d := Vector2(l.global_position.x - _foco.x, l.global_position.z - _foco.z).length()
		if d - l.omni_range * .7 > raio:
			continue
		perto.append([d - (TROCA if e.brilho > 0.0 else 0.0) - (2.0 if e.chama else 0.0), e])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	var n := maxi(maximo, 7) if mina else maximo      # a mina é escura de verdade: não apaga lampião perto
	acesas = mini(n, perto.size())
	var faz := sombras
	for k in perto.size():
		var e: Dictionary = perto[k][1]
		e.quer = 1.0 if k < n else 0.0
		var s: bool = faz > 0 and e.chama and k < n
		if (e.l as OmniLight3D).shadow_enabled != s:
			(e.l as OmniLight3D).shadow_enabled = s
		if s:
			faz -= 1
	if salto:
		for e in _todas:
			e.brilho = e.quer

## Ruído suave de uma dimensão, de -1 a 1.
static func _ruido(x: float) -> float:
	var i := floorf(x)
	var f := x - i
	return lerpf(_h(i), _h(i + 1.0), f * f * (3.0 - 2.0 * f))

static func _h(i: float) -> float:
	var s := sin(i * 127.1) * 43758.5453
	return (s - floorf(s)) * 2.0 - 1.0

func _tremer(dt: float, noite: float) -> void:
	for e in _todas:
		if not is_instance_valid(e.l):
			continue
		var l: OmniLight3D = e.l
		if e.brilho != e.quer:
			e.brilho = move_toward(e.brilho, e.quer, dt * ENTRA)
		var en: float = lerpf(e.dia, e.noite, noite) * e.brilho
		if not (e.poca as Array).is_empty():
			_poca_do_poste(e)
		l.visible = en > .004
		if not l.visible:
			continue
		if e.tremor > 0.0:
			# respiração lenta da chama, dança e um tremido rápido
			var x: float = (_t + e.fase) * e.ritmo
			var r := _ruido(x * 1.3) * .5 + _ruido(x * 4.1 + 17.0) * .33 + _ruido(x * 10.7 + 51.0) * .17
			en *= 1.0 + r * float(e.tremor) * 1.6
			if e.balanco > 0.0:
				l.position = e.pos + Vector3(_ruido(x * 3.1 + 7.0), _ruido(x * 2.3 + 29.0) * .7 + r * .5, _ruido(x * 2.7 + 71.0)) * float(e.balanco)
		l.light_energy = en
	for b in _brasas:
		var m := (b[0] as WeakRef).get_ref() as StandardMaterial3D
		if m != null:
			m.emission_energy_multiplier = b[1] * (1.0 + _ruido(_t * .9 + b[2]) * .22 + _ruido(_t * 3.3 + b[2]) * .10)

# ---------------------------------------------------------------- janelas e vidros
func _janelas(noite: float) -> void:
	var js: Array = jogo.mats_janela
	var n := js.size() + _vidros.size()
	if n == _n_janelas and is_equal_approx(noite, _noite_janela):
		return
	_n_janelas = n
	_noite_janela = noite
	for i in js.size():
		# cada casa acende na sua hora (entre o começo e o fim do anoitecer) e com a sua força
		var s := fmod(i * .618034, 1.0)
		js[i].emission_energy_multiplier = ENERGIA_JANELA * lerpf(.8, 1.1, s) * smoothstep(s * .6, s * .6 + .4, noite)
	for i in range(_vidros.size() - 1, -1, -1):
		var m := (_vidros[i][0] as WeakRef).get_ref() as StandardMaterial3D
		if m == null:
			_vidros.remove_at(i)
		else:
			m.emission_energy_multiplier = lerpf(_vidros[i][2], _vidros[i][1], noite)
	_n_janelas = js.size() + _vidros.size()

# ---------------------------------------------------------------- lampiões do sítio
## Onde há lampião no sítio: [construção (id das obras), posição do gancho]. O da casa fica no poste da varanda;
## os outros só depois do conserto.
const LAMPIOES := [
	["casa", Vector3(27.2, 2.0, 11.62)],
	["celeiro", Vector3(37.0, 2.1, 9.8)],
	["estabulo", Vector3(50.5, 1.85, 9.2)],
	["galinheiro", Vector3(16.9, 1.7, 8.75)],
]

func _sitio() -> void:
	# a casa do nível 1 nasce com os materiais crus do .glb (main registra o prédio antes de obras.gd marcar
	# "estilo_vila"): sem isto as janelas dela não acendem
	if not _casa_vista:
		_casa_vista = true
		var casa: Node = jogo.mundo.get_node_or_null("Construcoes/Casa/Modelo")
		if casa != null and casa.has_meta("estilo_vila") and casa.has_meta("predio") \
				and not jogo.predios[int(casa.get_meta("predio"))].mats.any(func(m): return m.get_meta("janela", false)):
			jogo.registrar_predio(casa)
	for q in LAMPIOES:
		var tem: bool = q[0] == "casa" or jogo.obras.feitos.has(q[0]) or jogo.obras.nivel(q[0]) > 1 or jogo.obras.previa > 0
		if tem and not _lampioes.has(q[0]):
			# a luz sai um pouco abaixo e para dentro do vidro: assim o beiral não deixa ela subir no telhado
			_lampioes[q[0]] = lampiao(jogo.mundo, q[1], {"energia": 4.2, "alcance": 8.0, "fora": Vector3(0, -.45, -.2)}, 1.25)
		elif not tem and _lampioes.has(q[0]):
			_lampioes[q[0]].queue_free()
			_lampioes.erase(q[0])
	if _pocas.has(""):
		_pocas[""].no.queue_free()
		_pocas.erase("")

# ---------------------------------------------------------------- poças de luz no chão
func _poca(lugar: String, noite: float, coberto: bool) -> void:
	for k in _pocas:
		var no: MultiMeshInstance3D = _pocas[k].no
		no.visible = k == lugar and noite > .02 and not coberto
		if no.visible:
			(_pocas[k].mat as ShaderMaterial).set_shader_parameter("forca", noite)
	if noite > .02 and not coberto and not _pocas.has(lugar):
		_montar_pocas(lugar)

func _montar_pocas(lugar: String) -> void:
	var raiz: Node3D = jogo.mundo if lugar == "" else jogo.lugares._prontos[lugar].no
	var trans: Array = []
	var cores: Array = []
	var predios: Array = raiz.get_node("Construcoes").find_children("*", "MeshInstance3D", true, false) if lugar == "" else raiz.get_children()
	for mi in predios:
		if not (mi is MeshInstance3D) or mi.mesh == null or mi.get_aabb().size.y < 2.0:
			continue
		var gt: Transform3D = mi.global_transform
		for v in _vidracas(mi.mesh):
			var normal: Vector3 = (gt.basis * v[1]).normalized()
			var meio: Vector3 = gt * v[0]
			var chao: float = jogo.altura_chao(meio.x + normal.x, meio.z + normal.z)
			var alto := meio.y - chao
			if alto > 3.0:
				continue
			var larg: float = v[2] * 1.5 + .9
			var fundo := 1.5 + alto * .8
			var lado := Vector3.UP.cross(normal)
			var o := Vector3(meio.x, chao + .05, meio.z) + normal * (fundo * .5 + .02)
			trans.append(Transform3D(Basis(lado * larg, Vector3.UP, normal * fundo), o))
			var f := clampf(float(v[2]) * float(v[3]) * .5, .16, .42) * (1.6 / maxf(alto, 1.0))
			cores.append(Color(POCA_JANELA.r * f, POCA_JANELA.g * f, POCA_JANELA.b * f, 0.0))
	var postes: Array = []
	if lugar != "":
		for e in _todas:
			if is_instance_valid(e.l) and jogo.lugares._prontos[lugar].lampadas.has(e.l):
				var p: Vector3 = e.l.global_position
				var chao: float = jogo.altura_chao(p.x, p.z)
				if p.y - chao > 4.0:
					continue
				postes.append([e, trans.size()])
				trans.append(Transform3D(Basis.from_scale(Vector3(9.0, 1.0, 9.0)), Vector3(p.x, chao + .05, p.z)))
				cores.append(Color(0, 0, 0, 1))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = SOMBRA
	pm.material = mat
	mm.mesh = pm
	mm.instance_count = trans.size()
	for i in trans.size():
		mm.set_instance_transform(i, trans[i])
		mm.set_instance_color(i, cores[i])
	for q in postes:
		q[0].poca = [mm, q[1], -1.0]
	var no := MultiMeshInstance3D.new()
	no.name = "PocasDeLuz"
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)      # posições do mundo: fica aqui, fora do nó (deslocado) do lugar
	_pocas[lugar] = {"no": no, "mat": mat}

## O poste fora do orçamento deixa a poça pintada no lugar da luz (e a luz que entra apaga a poça).
func _poca_do_poste(e: Dictionary) -> void:
	var p: Array = e.poca
	var f: float = snappedf(1.0 - e.brilho, .02)
	if p[2] == f:
		return
	p[2] = f
	var c := cor_de(2350.0, .1) * (.42 * f)
	(p[0] as MultiMesh).set_instance_color(p[1], Color(c.r, c.g, c.b, 1.0))

static var _cache := {}
## Vidraças de uma malha: [meio, normal para fora, largura, altura], juntando os triângulos da superfície "janela".
static func _vidracas(malha: Mesh) -> Array:
	if _cache.has(malha):
		return _cache[malha]
	var r: Array = []
	var centro := malha.get_aabb().get_center()
	for s in malha.get_surface_count():
		var mt := malha.surface_get_material(s)
		if mt == null or mt.resource_name != "janela":
			continue
		var a := malha.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for i in range(0, ix.size() - 2, 3):
			var p0 := v[ix[i]]
			var p1 := v[ix[i + 1]]
			var p2 := v[ix[i + 2]]
			var n := (p2 - p0).cross(p1 - p0)       # frente no sentido horário
			if n.length() < .04:
				continue
			n = n.normalized()
			if absf(n.y) > .3 or n.dot(p0 - centro) < 0.0:
				continue
			var cx := AABB(p0, Vector3.ZERO).expand(p1).expand(p2)
			var junto := false
			for q in r:
				if n.dot(q[1]) > .95 and (q[0] as AABB).grow(.12).intersects(cx):
					q[0] = (q[0] as AABB).merge(cx)
					junto = true
					break
			if not junto:
				r.append([cx, n])
	var saida: Array = []
	for q in r:
		var cx: AABB = q[0]
		var larg := Vector2(cx.size.x, cx.size.z).length()
		if larg > .3 and cx.size.y > .3:
			saida.append([cx.get_center(), q[1], minf(larg, 3.0), cx.size.y])
	_cache[malha] = saida
	return saida

# ---------------------------------------------------------------- salas
## De noite a lua não atravessa o telhado: sobra um fio frio, e a sombra puxa para o marrom do lampião.
func _clima_da_sala(noite: float) -> void:
	var s: Node = jogo.sol
	s.luz.light_energy *= lerpf(1.0, .30, noite)
	s.env.ambient_light_color = s.env.ambient_light_color.lerp(Color("#6e4c3c"), noite * .8)
	s.env.ambient_light_energy *= lerpf(1.0, .95, noite)
