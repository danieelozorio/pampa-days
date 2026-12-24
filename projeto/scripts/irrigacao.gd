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
		r.rotation.z -= dt * .5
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

## Vala: faixa de água com bordas de tábua. de/ate em x ou z (eixo "x": corre em x, na linha z = fixo).
func _vala(pai: Node3D, eixo: String, fixo: float, a: float, b: float) -> void:
	var ini := minf(a, b); var comp := absf(b - a); var meio := ini + comp * .5
	var tam_agua := Vector3(comp, .02, .32) if eixo == "x" else Vector3(.32, .02, comp)
	var tam_borda := Vector3(comp, .09, .07) if eixo == "x" else Vector3(.07, .09, comp)
	var c := Vector3(meio, 0, fixo) if eixo == "x" else Vector3(fixo, 0, meio)
	var lado := Vector3(0, 0, .19) if eixo == "x" else Vector3(.19, 0, 0)
	_caixa(pai, tam_agua, c + Vector3(0, .035, 0), MAT_AGUA, true)
	_caixa(pai, tam_borda, c + lado + Vector3(0, .05, 0), MAT_MADEIRA)
	_caixa(pai, tam_borda, c - lado + Vector3(0, .05, 0), MAT_MADEIRA)

func _construir(n: int) -> void:
	var no := Node3D.new()
	no.name = "Etapa%d" % n
	_raiz.add_child(no)
	match n:
		1:
			# comporta no arroio, vala de alimentação entre as lavouras e uma vala em cada beirada
			_caixa(no, Vector3(.9, .5, .12), Vector3(26.5, .25, 30.75), MAT_MADEIRA)
			_vala(no, "z", 26.5, 25.2, 30.5)
			_vala(no, "x", 25.0, 7.0, 25.0)
			_vala(no, "x", 25.0, 28.0, 49.0)
			_vala(no, "z", 26.5, 32.2, 37.9)
			_vala(no, "x", 37.9, 7.0, 25.0)
			_vala(no, "x", 37.9, 28.0, 49.0)
		2:
			# roda d'água na margem leste da ponte, com caneca de madeira nas pás
			var eixo := Node3D.new()
			eixo.position = Vector3(32.0, 1.15, ARROIO_Z - .1)
			no.add_child(eixo)
			var roda := Node3D.new()
			eixo.add_child(roda)
			_rodas.append(roda)
			for k in 4:
				var raio_p := _caixa(roda, Vector3(.1, 2.2, .12), Vector3.ZERO, MAT_MADEIRA)
				raio_p.rotation.z = PI * k / 4.0
				for lado in [-.3, .3]:
					var aro := _caixa(roda, Vector3(.08, 2.0, .06), Vector3(0, 0, lado), MAT_MADEIRA)
					aro.rotation.z = PI * k / 4.0
			for k in 8:
				var a := TAU * k / 8.0
				var caneca := _caixa(roda, Vector3(.22, .12, .6), Vector3(cos(a + PI / 2) * -1.1, sin(a + PI / 2) * -1.1, 0), MAT_MADEIRA)
				caneca.rotation.z = a
			_cilindro(roda, .14, .8, Vector3.ZERO, Color("#5b4630"), Vector3(PI / 2, 0, 0))
			for dz in [-.5, .5]:
				_caixa(no, Vector3(.18, 2.0, .16), Vector3(32.0, 1.0, ARROIO_Z - .1 + dz * 1.3), MAT_MADEIRA)
			# calha que leva a água da roda para as valas
			_vala(no, "x", 29.3, 28.3, 32.0)
			_vala(no, "z", 28.3, 19.2, 25.0)
			_vala(no, "x", 19.2, 7.0, 25.0)
			_vala(no, "x", 19.2, 28.0, 49.0)
			_vala(no, "z", 26.5, 37.9, 43.6)
			_vala(no, "x", 43.6, 7.0, 25.0)
			_vala(no, "x", 43.6, 28.0, 49.0)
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
