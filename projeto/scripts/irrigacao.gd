extends Node3D
## Irrigação do sítio, em três etapas (aba Obras da caixa de remessa). O balde continua sendo
## o começo do jogo: as obras só valem depois da ponte e regam de madrugada, sozinhas.
## 1) valas do arroio: a faixa perto da água; 2) roda d'água: metade da lavoura de cá e de lá;
## 3) cata-vento e canos: todas as lavouras, até o campo do sul.
## Quadrado afofado dentro do alcance amanhece molhado; terra afofada hoje no alcance já fica molhada.

const ARROIO_Z := 31.3   # linha do arroio (mapa.json "river"), para medir o alcance
const MAT_MADEIRA := Color("#8a6a45")
const MAT_AGUA := Color("#4f93b0")

const ETAPAS := [
	{"id": "valas", "nome": "Abrir as valas do arroio", "pilas": 1200, "custo": {"tabua": 20, "pedra": 15}, "alcance": 6.0,
		"texto": "Valas forradas de tábua levam a água do arroio até a beirada da lavoura.",
		"ganho": "Rega sozinho os quadrados até 6 m do arroio.",
		"feito": "Valas abertas! A água do arroio corre até a roça: os quadrados perto do arroio amanhecem molhados."},
	{"id": "roda", "nome": "Montar a roda d'água", "pilas": 2800, "custo": {"tabua": 40, "prego": 60, "corda": 4, "pedra": 20}, "alcance": 12.0,
		"texto": "Uma roda d'água no arroio sobe a água em canecas de madeira e alimenta valas mais compridas.",
		"ganho": "Rega sozinho os quadrados até 12 m do arroio.",
		"feito": "A roda d'água está girando! A água chega bem mais longe na lavoura."},
	{"id": "cata_vento", "nome": "Erguer o cata-vento e passar os canos", "pilas": 5500, "custo": {"tabua": 50, "prego": 100, "corda": 8, "pedra": 25}, "alcance": 999.0,
		"texto": "Um cata-vento de campanha puxa água do chão e os canos levam até todas as lavouras, até o campo do sul.",
		"ganho": "Rega sozinho toda a lavoura.",
		"feito": "O cata-vento gira e os canos levam água a todas as lavouras. O balde descansa."},
]

var jogo: Node
var nivel := 0   # etapas prontas (0 a 3)
var _rodas: Array = []     # nós que giram
var _pas: Array = []       # pás do cata-vento
var _raiz: Node3D
var _mats := {}

func iniciar(j: Node) -> void:
	jogo = j
	_raiz = Node3D.new()
	_raiz.name = "Irrigacao"
	jogo.mundo.add_child(_raiz)

func _process(dt: float) -> void:
	for r in _rodas:
		r.rotation.z -= dt * .45
	for p in _pas:
		p.rotation.z -= dt * 1.4

# ---------------------------------------------------------------- regras
func proxima() -> Dictionary:
	return ETAPAS[nivel] if nivel < ETAPAS.size() else {}

## Por que ainda não dá para fazer a próxima etapa (vazio se dá, sem contar material e pilas).
func bloqueio() -> String:
	if proxima().is_empty():
		return "Já está tudo pronto."
	if not jogo.obras.feitos.has("ponte"):
		return "Conserte a ponte primeiro."
	if nivel == 2 and not jogo.obras.campo_sul:
		return "Compre o campo do vizinho primeiro: os canos vão até lá."
	return ""

func alcance() -> float:
	return 0.0 if nivel == 0 else float(ETAPAS[nivel - 1].alcance)

## O quadrado q recebe água da irrigação?
func cobre(q: Vector2i) -> bool:
	if nivel == 0 or jogo.lavoura_em(q.x + .5, q.y + .5).is_empty():
		return false
	return absf(q.y + .5 - ARROIO_Z) <= alcance()

## Gasta pilas e material e sobe uma etapa. Devolve o texto para o jogador.
func fazer() -> String:
	var b := bloqueio()
	if b != "":
		return b
	var p: Dictionary = proxima()
	var f: String = jogo.obras.falta(p.custo, int(p.pilas))
	if f != "":
		return f
	jogo.obras.pagar(p.custo, int(p.pilas))
	subir(nivel + 1)
	jogo.hud.atualizar_barra()
	jogo.salvar()
	return p.feito

## Põe a irrigação na etapa n (sem cobrar): usado pela compra, pelo save e pelo "liberar tudo".
func subir(n: int) -> void:
	n = clampi(n, 0, ETAPAS.size())
	while nivel < n:
		nivel += 1
		_construir(nivel)
	_molhar_agora()

## Madrugada: o que está no alcance amanhece molhado. Devolve quantos quadrados.
func regar_manha() -> int:
	return _molhar_agora()

func _molhar_agora() -> int:
	var n := 0
	if nivel == 0:
		return 0
	for q in jogo.roca.arado:
		if cobre(q) and jogo.roca.regar(q):
			n += 1
	return n

# ---------------------------------------------------------------- visual
func _mat(c: Color, agua := false) -> StandardMaterial3D:
	var k := str(c) + str(agua)
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = .45 if agua else .9
		if agua:
			m.metallic = .1
		_mats[k] = m
	return _mats[k]

func _caixa(pai: Node3D, tam: Vector3, pos: Vector3, cor: Color, agua := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat(cor, agua)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if agua else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	return mi

func _cilindro(pai: Node3D, raio: float, alt: float, pos: Vector3, cor: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = raio; cm.bottom_radius = raio; cm.height = alt
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = _mat(cor)
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi

## Caminho de uma vala de a até b (x, z do mundo), com uma curva leve: pontos a cada meio metro.
## As pontas ficam retas (envelope), para as valas emendarem umas nas outras.
func _caminho(a: Vector2, b: Vector2) -> Array:
	var comp := a.distance_to(b)
	var n := maxi(int(comp / .5), 2)
	var dir := (b - a) / comp
	var perp := Vector2(-dir.y, dir.x)
	var fase := fmod(absf(a.x * 3.1 + a.y * 1.7 + b.x * .9), TAU)
	var pts: Array = []
	for i in n + 1:
		var t := float(i) / n
		var off := sin(t * PI) * (sin(t * comp * .45 + fase) * .16 + sin(t * comp * 1.1 + fase * 2.0) * .05)
		pts.append(a + dir * comp * t + perp * off)
	return pts

## Fita 3D ao longo de pts, com o perfil [[deslocamento, altura], ...]: UV.x vai de 0 a 1 de lado a lado e
## UV.y anda 0,25 por metro (como a malha do arroio, que o shader da água espera). Cor com leve variação.
func _fita(pts: Array, perfil: Array, mat: Material, variacao := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var acum := 0.0
	var x0: float = perfil[0][0]
	var larg: float = perfil[-1][0] - x0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var linhas: Array = []
	for i in pts.size():
		var p: Vector2 = pts[i]
		var d: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var perp := Vector2(-d.y, d.x)
		if i > 0:
			acum += (pts[i] as Vector2).distance_to(pts[i - 1])
		var linha: Array = []
		for pf in perfil:
			var q := p + perp * float(pf[0])
			linha.append([Vector3(q.x, float(pf[1]), q.y), Vector2((float(pf[0]) - x0) / larg, acum * .25)])
		linhas.append(linha)
	for i in linhas.size() - 1:
		for k in perfil.size() - 1:
			var v: Array = [linhas[i][k], linhas[i][k + 1], linhas[i + 1][k + 1], linhas[i + 1][k]]
			for idx in [0, 1, 2, 0, 2, 3]:
				var c := 1.0 - rng.randf() * variacao
				st.set_color(Color(c, c, c))
				st.set_uv(v[idx][1])
				st.add_vertex(v[idx][0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _mat_terra() -> StandardMaterial3D:
	if not _mats.has("terra"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#6b4d2f")
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		_mats["terra"] = m
	return _mats["terra"]

## A água das valas é a do arroio (agua.gdshader, a mesma correnteza e brilho), só que rasa e mais estreita.
func _mat_agua_vala() -> Material:
	if not _mats.has("agua_vala"):
		var base: ShaderMaterial = jogo.mat_arroio
		var m := base.duplicate() as ShaderMaterial
		m.set_shader_parameter("nivel", 0.0)
		m.set_shader_parameter("largura", .36)
		m.set_shader_parameter("velocidade", .45)
		m.set_shader_parameter("n_pedras", 0)
		m.set_shader_parameter("gelo", 0.0)
		m.set_shader_parameter("geada", 0.0)
		_mats["agua_vala"] = m
	return _mats["agua_vala"]

## Vala de a até b: leito de terra com barranco dos dois lados, água do arroio correndo, pedrinhas
## nas bordas e o capim abrindo espaço.
func _vala(pai: Node3D, a: Vector2, b: Vector2) -> void:
	var pts := _caminho(a, b)
	var perfil_terra := [[-.62, .004], [-.45, .09], [-.31, .115], [-.2, .03], [.2, .03], [.31, .115], [.45, .09], [.62, .004]]
	pai.add_child(_fita(pts, perfil_terra, _mat_terra(), .22))
	var agua := _fita(pts, [[-.17, .045], [.17, .045]], _mat_agua_vala())
	pai.add_child(agua)
	# pedrinhas nos barrancos
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 31 + a.y * 17 + b.x * 7)
	var comp := a.distance_to(b)
	var n := int(comp * 2.2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var esf := SphereMesh.new(); esf.radius = .05; esf.height = .07; esf.radial_segments = 6; esf.rings = 3
	mm.mesh = esf
	mm.instance_count = n
	for i in n:
		var t := rng.randf()
		var idx := clampi(int(t * (pts.size() - 1)), 0, pts.size() - 1)
		var d: Vector2 = (pts[mini(idx + 1, pts.size() - 1)] - pts[maxi(idx - 1, 0)]).normalized()
		var perp := Vector2(-d.y, d.x)
		var lado := 1.0 if rng.randf() < .5 else -1.0
		var q: Vector2 = pts[idx] + perp * lado * rng.randf_range(.26, .5)
		var esc := rng.randf_range(.6, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(esc, rng.randf_range(.6, 1.0), esc * rng.randf_range(.8, 1.3))), Vector3(q.x, .08, q.y)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#9a958a")
	pm.roughness = .95
	mmi.material_override = pm
	pai.add_child(mmi)
	# capim, flores e matinho abrem espaço
	var rets: Array = []
	for i in range(0, pts.size() - 1, 2):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		rets.append([minf(p0.x, p1.x) - .7, minf(p0.y, p1.y) - .7, maxf(p0.x, p1.x) + .7, maxf(p0.y, p1.y) + .7])
	jogo.obras.esconder_instancias(rets)

## Roda d'água no meio do arroio: dois aros, raios, 12 pás curvas, eixo até as duas margens
## sobre cavaletes de madeira, girando, com respingo onde as pás tocam a água.
func _roda_dagua(no: Node3D) -> void:
	var cx := 32.0; var cz := ARROIO_Z - .1
	var cy := .85; var raio := 1.25
	var madeira := MAT_MADEIRA
	var escura := Color("#5b4630")
	# eixo e cavaletes nas duas margens
	_cilindro(no, .1, 4.0, Vector3(cx, cy, cz), escura, Vector3(PI / 2, 0, 0))
	for lado in [-1.0, 1.0]:
		var zb: float = cz + lado * 1.95
		for dx in [-.45, .45]:
			var perna := _caixa(no, Vector3(.12, 1.7, .12), Vector3(cx + dx * .6, .8, zb), madeira)
			perna.rotation.z = -dx * .35
		_caixa(no, Vector3(1.0, .12, .18), Vector3(cx, 1.55, zb), madeira)
		_caixa(no, Vector3(.5, .14, .22), Vector3(cx, cy, zb), escura)
	var eixo := Node3D.new()
	eixo.position = Vector3(cx, cy, cz)
	no.add_child(eixo)
	var roda := Node3D.new()
	eixo.add_child(roda)
	_rodas.append(roda)
	for zl in [-.45, .45]:
		var aro := TorusMesh.new()
		aro.inner_radius = raio - .07; aro.outer_radius = raio + .05; aro.rings = 28; aro.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = aro
		mi.material_override = _mat(madeira)
		mi.position = Vector3(0, 0, zl)
		mi.rotation.x = PI / 2
		roda.add_child(mi)
		for k in 6:
			var raio_b := _caixa(roda, Vector3(raio * 2.0, .09, .07), Vector3(0, 0, zl), escura)
			raio_b.rotation.z = PI * k / 6.0
	_cilindro(roda, .2, 1.0, Vector3.ZERO, escura, Vector3(PI / 2, 0, 0))
	# pás curvas: três tábuas inclinadas formam o arco de cada uma
	for k in 12:
		var a := TAU * k / 12.0
		var base := Vector2(cos(a), sin(a)) * (raio - .05)
		var tang := Vector2(-sin(a), cos(a))
		for j in 3:
			var inc := -.5 + j * .5   # leque da curva
			var pos := base + tang * (j - 1) * .1 - Vector2(cos(a), sin(a)) * (.03 + j * .02 * 0.0)
			var pa := _caixa(roda, Vector3(.22, .05, .86), Vector3(pos.x, pos.y, 0), madeira)
			pa.rotation.z = a + PI / 2 + inc * .45
	# respingo: gotas que sobem onde as pás batem na água
	var resp := CPUParticles3D.new()
	resp.position = Vector3(cx, -.38, cz)
	resp.amount = 40
	resp.lifetime = .8
	resp.direction = Vector3(.5, 1, 0)
	resp.spread = 35.0
	resp.initial_velocity_min = 1.0
	resp.initial_velocity_max = 2.2
	resp.gravity = Vector3(0, -6, 0)
	resp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	resp.emission_box_extents = Vector3(.3, .02, .5)
	var gota := SphereMesh.new(); gota.radius = .035; gota.height = .07; gota.radial_segments = 6; gota.rings = 3
	resp.mesh = gota
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(.9, .96, 1.0, .8)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	resp.material_override = gm
	no.add_child(resp)


func _construir(n: int) -> void:
	var no := Node3D.new()
	no.name = "Etapa%d" % n
	_raiz.add_child(no)
	match n:
		1:
			# comporta no arroio, vala de alimentação entre as lavouras e uma vala em cada beirada
			_caixa(no, Vector3(.9, .5, .12), Vector3(26.5, .25, 30.75), MAT_MADEIRA)
			_vala(no, Vector2(26.5, 30.4), Vector2(26.5, 25.0))
			_vala(no, Vector2(25.2, 25.0), Vector2(7.0, 25.0))
			_vala(no, Vector2(27.8, 25.0), Vector2(49.0, 25.0))
			_vala(no, Vector2(26.5, 32.2), Vector2(26.5, 37.9))
			_vala(no, Vector2(25.2, 37.9), Vector2(7.0, 37.9))
			_vala(no, Vector2(27.8, 37.9), Vector2(49.0, 37.9))
		2:
			_roda_dagua(no)
			# calha que leva a água da roda para as valas
			_vala(no, Vector2(29.4, 29.5), Vector2(28.0, 29.5))
			_vala(no, Vector2(28.3, 29.0), Vector2(28.3, 19.2))
			_vala(no, Vector2(28.3, 19.2), Vector2(49.0, 19.2))
			_vala(no, Vector2(28.3, 19.2), Vector2(26.0, 19.2))
			_vala(no, Vector2(25.2, 19.2), Vector2(7.0, 19.2))
			_vala(no, Vector2(26.5, 37.9), Vector2(26.5, 43.6))
			_vala(no, Vector2(25.2, 43.6), Vector2(7.0, 43.6))
			_vala(no, Vector2(27.8, 43.6), Vector2(49.0, 43.6))
		3:
			# cata-vento de campanha à beira do arroio, a oeste, e canos enterrados pela lavoura
			var x := 5.0; var z := 28.4
			var torre := Node3D.new()
			torre.position = Vector3(x, 0, z)
			no.add_child(torre)
			for dx in [-.45, .45]:
				for dz in [-.45, .45]:
					var perna := _caixa(torre, Vector3(.1, 5.2, .1), Vector3(dx * .7, 2.55, dz * .7), Color("#9aa0a5"))
					perna.rotation = Vector3(-dz * .06, 0, dx * .06)
			for h in [1.2, 2.6, 4.0]:
				_caixa(torre, Vector3(.95 - h * .08, .05, .95 - h * .08), Vector3(0, h, 0), Color("#9aa0a5"))
			var rotor := Node3D.new()
			rotor.position = Vector3(0, 5.3, .5)
			torre.add_child(rotor)
			_caixa(torre, Vector3(.18, .22, 1.0), Vector3(0, 5.3, .1), Color("#c24a3a"))
			var pas := Node3D.new()
			rotor.add_child(pas)
			_pas.append(pas)
			for k in 12:
				var a := TAU * k / 12.0
				var pa := _caixa(pas, Vector3(.28, .9, .03), Vector3(-sin(a) * .85, cos(a) * .85, 0), Color("#d9d2c0"))
				pa.rotation.z = a
			_cilindro(torre, .16, 1.0, Vector3(0, .5, 1.1), Color("#5b6670"))   # cano de saída
			# cano principal e ramais (tubos meio enterrados)
			var cor_cano := Color("#6c7680")
			_cilindro(no, .09, 20.0, Vector3(15.0, .05, 29.6), cor_cano, Vector3(0, 0, PI / 2))
			_cilindro(no, .09, 20.0, Vector3(38.0, .05, 29.6), cor_cano, Vector3(0, 0, PI / 2))
			_cilindro(no, .09, 17.0, Vector3(27.1, .05, 20.0), cor_cano, Vector3(PI / 2, 0, 0))
			_cilindro(no, .09, 35.0, Vector3(27.1, .05, 49.0), cor_cano, Vector3(PI / 2, 0, 0))
			_cilindro(no, .09, 18.0, Vector3(16.0, .05, 66.0), cor_cano, Vector3(0, 0, PI / 2))
			for p in [Vector2(13, 29.6), Vector2(38, 29.6), Vector2(27.1, 20), Vector2(27.1, 49), Vector2(16, 66)]:
				_cilindro(no, .16, .22, Vector3(p.x, .1, p.y), Color("#4f5962"))   # torneira

# ---------------------------------------------------------------- save
func coletar() -> int:
	return nivel

func restaurar(n) -> void:
	subir(int(n))
