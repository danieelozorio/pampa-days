extends Node3D
## Limpar o sítio: tocos, toras e pedras da lavoura viram lenha e pedra.
## Cada obstáculo ocupa o quadrado de 1 m onde está e bloqueia a passagem.
## Nível 1 (toco, pedra) sai com a ferramenta comum; nível 2 (toco grande, tora,
## pedregulho) só com a ferramenta de aço, melhorada na bancada do pai.

const RAIO := {1: .42, 2: .55}
## Peças do kit misto (grupo Natureza do Mundo.tscn) que são obstáculos.
const PECAS := ["Toco", "Tora", "Pedra1", "Pedra2", "Pedra4"]
## Obstáculos de nível 2 aparecem maiores e mais escuros (madeira dura, pedra
## de granito), para o jogador ver a diferença de longe.
const ESC_NIVEL2 := 1.3
const COR_NIVEL2 := {"machado": Color(.62, .5, .42), "picareta": Color(.6, .62, .7)}
var mats_n2 := {}

var jogo: Node
var lista: Array = []    # {tipo, x, z, q, golpes, mm, i, t}
var por_q := {}          # Vector2i -> Array de obstáculos
var total := 0           # quantos havia no começo (idx vai de 0 a total - 1, na ordem do mapa.json)
var lascas: CPUParticles3D

func iniciar(j: Node) -> void:
	jogo = j
	var copias := _copias_do_kit()
	for o in jogo.mapa.get("obstaculos", []):
		total += 1
		var x := float(o[1])
		var z := float(o[2])
		# acha a cópia desenhada no mesmo lugar (posição gravada com 2 casas)
		var melhor: Array = []
		var dm := .12
		for c in copias:
			var d := Vector2(c[2].origin.x - x, c[2].origin.z - z).length()
			if d < dm:
				dm = d
				melhor = c
		var tipo := _tipo(str(o[0]), melhor)
		var ob := {"tipo": tipo, "x": x, "z": z, "q": Vector2i(int(floor(x)), int(floor(z))), "golpes": 0, "idx": total - 1,
			"mm": null, "i": -1, "t": Transform3D(), "no": null}
		if not melhor.is_empty():
			copias.erase(melhor)
			ob.mm = melhor[0]; ob.i = melhor[1]
			ob.t = melhor[2]
			if nivel(ob) == 2:
				_destacar(ob, melhor[4])
		lista.append(ob)
		if not por_q.has(ob.q):
			por_q[ob.q] = []
		por_q[ob.q].append(ob)
	_criar_lascas()

## [MultiMesh, índice, transformação, nome da peça] de cada toco/pedra do kit misto.
func _copias_do_kit() -> Array:
	var r: Array = []
	var nat: Node = jogo.mundo.find_child("Natureza", true, false)
	if nat == null:
		return r
	for n in nat.get_children():
		var mmi := n as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null or not PECAS.has(String(n.name)):
			continue
		# lê do `dados` (InstanciasFixas): o MultiMesh não devolve a posição sem tela
		var d: PackedFloat32Array = n.get("dados") if n.get("dados") != null else PackedFloat32Array()
		var passo := 16 if n.get("usa_cor") else 12
		for i in mini(mmi.multimesh.instance_count, d.size() / passo):
			var k := i * passo
			var t := Transform3D(Basis(Vector3(d[k], d[k + 4], d[k + 8]), Vector3(d[k + 1], d[k + 5], d[k + 9]), Vector3(d[k + 2], d[k + 6], d[k + 10])),
				Vector3(d[k + 3], d[k + 7], d[k + 11]))
			r.append([mmi.multimesh, i, t, String(n.name), mmi])
	return r

## Tipo pelo modelo desenhado. Nível 2 são só as maiores toras e pedras grandes
## (Pedra2): 6 no mapa, 3 de cada lado do arroio, para não trancar o jogador
## enquanto o ferreiro não existe.
func _tipo(base: String, c: Array) -> String:
	if c.is_empty():
		return base
	var peca: String = c[3]
	var esc: float = (c[2] as Transform3D).basis.get_scale().x
	match peca:
		"Tora": return "tora" if esc >= 1.05 else "tronco"
		"Pedra2": return "pedregulho" if esc >= 1.085 else "pedra"
		"Toco": return "toco"
	return "pedra"

## Nível 2 sai do MultiMesh e vira uma peça própria, maior e de outra cor.
func _destacar(ob: Dictionary, mmi: MultiMeshInstance3D) -> void:
	(ob.mm as MultiMesh).set_instance_transform(ob.i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -5, 0)))
	var ferr: String = Itens.OBSTACULOS[ob.tipo].ferramenta
	if not mats_n2.has(ferr):
		var m := (mmi.material_override as BaseMaterial3D).duplicate() as BaseMaterial3D
		m.albedo_color = m.albedo_color * COR_NIVEL2[ferr]
		mats_n2[ferr] = m
	var mi := MeshInstance3D.new()
	mi.mesh = mmi.multimesh.mesh
	mi.material_override = mats_n2[ferr]
	mi.transform = Transform3D(ob.t.basis.scaled(Vector3.ONE * ESC_NIVEL2), ob.t.origin)
	add_child(mi)
	ob.no = mi
	ob.t = mi.transform

static func nivel(ob: Dictionary) -> int:
	return int(Itens.OBSTACULOS[ob.tipo].nivel)

# ---------------------------------------------------------------- consultas
func tem(q: Vector2i) -> bool:
	return por_q.has(q) and not por_q[q].is_empty()

func em(q: Vector2i) -> Dictionary:
	return por_q[q][0] if tem(q) else {}

## Obstáculo mais perto do ponto (até r metros), ou vazio.
func perto(x: float, z: float, r: float) -> Dictionary:
	var best := {}
	var bd := r
	var q0 := Vector2i(int(floor(x)), int(floor(z)))
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			for ob in por_q.get(q0 + Vector2i(dx, dz), []):
				var d := Vector2(ob.x - x, ob.z - z).length()
				if d < bd:
					bd = d
					best = ob
	return best

## Colisão: o ponto está dentro de algum toco ou pedra?
func bloqueia(x: float, z: float) -> bool:
	var q0 := Vector2i(int(floor(x)), int(floor(z)))
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			for ob in por_q.get(q0 + Vector2i(dx, dz), []):
				if Vector2(ob.x - x, ob.z - z).length() < RAIO[nivel(ob)]:
					return true
	return false

func restantes(lado_de_la: bool) -> int:
	var n := 0
	for ob in lista:
		if (ob.z > 31.5) == lado_de_la:
			n += 1
	return n

# ---------------------------------------------------------------- golpe
## Quantos golpes faltam com a ferramenta deste nível (aço tira 1 golpe).
func golpes_total(ob: Dictionary, nivel_ferr: int) -> int:
	var g: int = Itens.OBSTACULOS[ob.tipo].golpes
	return maxi(1, g - (nivel_ferr - nivel(ob)))

## Um golpe. Devolve true se quebrou.
func golpear(ob: Dictionary, nivel_ferr: int) -> bool:
	ob.golpes += 1
	_lascar(ob, false)
	if ob.golpes >= golpes_total(ob, nivel_ferr):
		_remover(ob)
		_lascar(ob, true)
		return true
	_encolher(ob)
	return false

## Encolhe um pouco a cada golpe (mostra que está saindo).
func _encolher(ob: Dictionary) -> void:
	if ob.no:
		(ob.no as Node3D).transform = Transform3D(ob.t.basis.scaled(Vector3(1.0, 1.0 - .12 * float(ob.golpes), 1.0)), ob.t.origin)
	elif ob.mm:
		var f: float = 1.0 - .12 * float(ob.golpes)
		(ob.mm as MultiMesh).set_instance_transform(ob.i, Transform3D(ob.t.basis.scaled(Vector3(1.0, f, 1.0)), ob.t.origin))

## Jogo salvo: tira os que já foram quebrados e devolve os golpes dados.
func restaurar(removidos: Array, golpes: Dictionary) -> void:
	var fora := {}
	for i in removidos:
		fora[int(i)] = true
	for ob in lista.duplicate():
		if fora.has(int(ob.idx)):
			_remover(ob)
		elif golpes.has(str(ob.idx)):
			ob.golpes = int(golpes[str(ob.idx)])
			_encolher(ob)

func _remover(ob: Dictionary) -> void:
	if ob.no:
		(ob.no as Node).queue_free()
		ob.no = null
	elif ob.mm:
		(ob.mm as MultiMesh).set_instance_transform(ob.i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -5, 0)))
	lista.erase(ob)
	por_q[ob.q].erase(ob)
	if por_q[ob.q].is_empty():
		por_q.erase(ob.q)

# ---------------------------------------------------------------- lascas (efeito)
func _criar_lascas() -> void:
	lascas = CPUParticles3D.new()
	lascas.one_shot = true
	lascas.emitting = false
	lascas.amount = 14
	lascas.lifetime = .7
	lascas.explosiveness = .95
	lascas.direction = Vector3.UP
	lascas.spread = 55.0
	lascas.initial_velocity_min = 1.6
	lascas.initial_velocity_max = 3.2
	lascas.gravity = Vector3(0, -9.0, 0)
	lascas.scale_amount_min = .6
	lascas.scale_amount_max = 1.2
	var bm := BoxMesh.new()
	bm.size = Vector3(.07, .05, .07)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	bm.material = m
	lascas.mesh = bm
	add_child(lascas)

func _lascar(ob: Dictionary, quebrou: bool) -> void:
	var madeira: bool = Itens.OBSTACULOS[ob.tipo].ferramenta == "machado"
	lascas.color = Color("#9a6a3e") if madeira else Color("#9a9984")
	lascas.amount = 22 if quebrou else 10
	lascas.position = Vector3(ob.x, .35, ob.z)
	lascas.restart()
