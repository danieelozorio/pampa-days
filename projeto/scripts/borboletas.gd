extends Node3D
## Borboletas-monarca voando entre as flores do sítio.
## Modelo: "borboleta de prato 3d modelo.glb" do Tripo, refeito leve no Blender
## (blender/scripts/borboleta.py): corpo simples + duas asas planas com a pintura
## do modelo original. O bater de asas é feito aqui, girando as asas no eixo do corpo.
##
## Quantas aparecem depende da estação: muitas na primavera e no verão, poucas no
## outono, nenhuma no inverno. Só de dia e sem chuva; no fim da tarde vão embora.
## São poucas e ficam sempre perto do Juca: quem fica longe some e reaparece
## numa flor perto dele (fora da tela, ou crescendo devagar).

const POR_ESTACAO := [7, 3, 0, 8]   # Verão, Outono, Inverno, Primavera
const ESCALA := 1.7                 # envergadura ~0,6 m (exagerada para aparecer na câmera do jogo) (o Juca tem 1,5 m)
const LONGE := 16.0                 # passou disso do Juca, volta para perto
const PERTO_MIN := 3.0              # onde reaparece: entre PERTO_MIN e PERTO_MAX do Juca
const PERTO_MAX := 11.0
const VEL := 1.6                    # m/s voando
const ALTO_POUSO := .5              # altura da flor

var jogo: Node
var flores: Array[Vector2] = []
var lista: Array = []               # {no, e, d, x, z, y, alvo, estado, t, o, vel, s}
var rng := RandomNumberGenerator.new()
var mat_asa: Material
var mat_corpo: Material
var querem := 0                     # quantas devem estar voando agora

func iniciar(main: Node) -> void:
	jogo = main
	rng.seed = 4242
	mat_asa = load("res://assets/materiais/mat_borboleta_asa.tres")
	mat_corpo = load("res://assets/materiais/mat_borboleta_corpo.tres")
	_juntar_flores()
	for i in POR_ESTACAO.max():
		var b := (load("res://cenas/personagens/Borboleta.tscn") as PackedScene).instantiate() as Node3D
		var e := b.find_child("AsaE", true, false) as MeshInstance3D
		var d := b.find_child("AsaD", true, false) as MeshInstance3D
		var c := b.find_child("Corpo", true, false) as MeshInstance3D
		for m in [e, d]:
			m.material_override = mat_asa
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.material_override = mat_corpo
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		add_child(b)
		lista.append({"no": b, "e": e, "d": d, "x": 0.0, "z": 0.0, "y": 0.0, "alvo": Vector2.ZERO,
			"estado": "fora", "t": 0.0, "o": rng.randf() * TAU, "vel": Vector2.ZERO, "s": 0.0, "ang": 0.0, "dura": 4.0})

## Flores do cenário (grupos de flores, arbustos floridos), a horta da mãe e os
## pontos antigos de borboleta do mapa.json.
func _juntar_flores() -> void:
	var vistos := {}
	var pilha: Array = [jogo.mundo]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if not (n is InstanciasFixas):
			continue
		var nome := String(n.name)
		if not (nome.begins_with("Flower_") or nome.begins_with("Bush_Common_Flowers") or nome.begins_with("ArbustoFlor") \
				or nome.begins_with("tomato") or nome.begins_with("cabbage")):
			continue
		var inst := n as InstanciasFixas
		var passo := 16 if inst.usa_cor else 12
		var dd := inst.dados
		for i in range(0, dd.size() - passo + 1, passo):
			var p := Vector2(dd[i + 3] + inst.global_position.x, dd[i + 11] + inst.global_position.z)
			var k := Vector2i(int(p.x * 2), int(p.y * 2))
			if vistos.has(k) or jogo.celula(p.x, p.y) == 1:   # flor dentro de construção ou cerca
				continue
			vistos[k] = true
			flores.append(p)
	for f in jogo.mapa.get("flies", []):
		flores.append(Vector2(f.x, f.z))
	if flores.is_empty():
		flores.append(Vector2(21.7, 12.0))

## Quantas borboletas a hora, a estação e o tempo pedem.
func _quantas() -> int:
	if jogo.chuva:
		return 0
	var n: int = POR_ESTACAO[Calendario.estacao_idx(jogo.dia)]
	var h: float = fmod(jogo.clock_m / 60.0, 24.0)
	var np: Vector2 = Calendario.nascer_por(jogo.dia)
	if h < np.x + 1.0 or h > np.y - .7:
		return 0
	if h > np.y - 2.0:   # fim de tarde: vão sumindo
		n = int(ceil(n * .4))
	return n

func atualizar(dt: float, tm: float) -> void:
	querem = _quantas()
	var ativas := 0
	for b in lista:
		if b.estado != "fora" and b.estado != "vai":
			ativas += 1
	var jx: float = jogo.pl.x
	var jz: float = jogo.pl.z
	for b in lista:
		if b.estado == "fora":
			if ativas < querem:
				_aparecer(b, jx, jz)
				ativas += 1
			continue
		if b.estado != "vai" and ativas > querem:
			b.estado = "vai"
			b.t = 0.0
			ativas -= 1
		_mover(b, dt, tm, jx, jz)

func _flor_perto(x: float, z: float, rmin: float, rmax: float) -> Vector2:
	for tentativa in 24:
		var f: Vector2 = flores[rng.randi() % flores.size()]
		var dist := f.distance_to(Vector2(x, z))
		if dist >= rmin and dist <= rmax:
			return f
	var a := rng.randf() * TAU
	return Vector2(x, z) + Vector2(cos(a), sin(a)) * rng.randf_range(rmin, rmax)

func _aparecer(b: Dictionary, jx: float, jz: float) -> void:
	var f := _flor_perto(jx, jz, PERTO_MIN, PERTO_MAX)
	b.x = f.x + rng.randf_range(-1.5, 1.5)
	b.z = f.y + rng.randf_range(-1.5, 1.5)
	b.y = 1.2
	b.alvo = _flor_perto(b.x, b.z, 0.0, 5.0)
	b.estado = "voa"
	b.t = 0.0
	b.s = 0.0
	b.vel = Vector2.ZERO
	b.no.visible = true

func _mover(b: Dictionary, dt: float, tm: float, jx: float, jz: float) -> void:
	b.t += dt
	var no: Node3D = b.no
	var chao: float = jogo.altura_chao(b.x, b.z)
	var bater := 0.0   # 0 = asas abertas na horizontal, 1 = fechadas para cima
	match b.estado:
		"voa":
			var para: Vector2 = b.alvo - Vector2(b.x, b.z)
			var d := para.length()
			# zigue-zague de borboleta: rumo à flor com desvios que mudam devagar
			var desvio := Vector2(sin(tm * 1.3 + b.o), cos(tm * 1.7 + b.o * 2.0)) * .9
			var quer: Vector2 = (para / maxf(d, .01)) * VEL + desvio
			b.vel = (b.vel as Vector2).lerp(quer, minf(1.0, dt * 2.5))
			b.x += b.vel.x * dt
			b.z += b.vel.y * dt
			var alto := .7 + sin(tm * 2.3 + b.o) * .25 + minf(d, 3.0) * .12
			if d < 1.2:
				alto = lerpf(ALTO_POUSO, alto, d / 1.2)
			b.y = lerpf(b.y, alto, minf(1.0, dt * 3.0))
			bater = .5 + .5 * sin(tm * 20.0 + b.o)
			if d < .15 and rng.randf() > .5:
				b.alvo = _flor_perto(b.x, b.z, 1.0, 6.0)   # passa reto por esta flor
			elif d < .15:
				b.estado = "pousa"
				b.t = 0.0
				b.dura = rng.randf_range(1.5, 5.0)
			elif b.t > 12.0:
				b.alvo = _flor_perto(b.x, b.z, 0.0, 6.0)
				b.t = 0.0
		"pousa":
			b.y = lerpf(b.y, ALTO_POUSO, minf(1.0, dt * 6.0))
			# pousada: asas abrindo e fechando devagar, tomando sol
			bater = .45 + .35 * sin(tm * 1.6 + b.o)
			var perto_juca := Vector2(b.x - jx, b.z - jz).length() < 1.6
			if b.t > b.dura or perto_juca:
				b.estado = "voa"
				b.t = 0.0
				b.alvo = _flor_perto(b.x, b.z, 2.0, 7.0)
				b.vel = Vector2(cos(b.ang), -sin(b.ang)) * .5
		"vai":
			# vai embora subindo; some quando fica pequena
			b.y += dt * 1.2
			b.x += cos(b.ang) * dt * 1.5
			b.z -= sin(b.ang) * dt * 1.5
			bater = .5 + .5 * sin(tm * 20.0 + b.o)
			if b.t > 2.5:
				b.estado = "fora"
				no.visible = false
				return
	# longe do Juca: some e reaparece perto
	if b.estado != "vai" and Vector2(b.x - jx, b.z - jz).length() > LONGE:
		_aparecer(b, jx, jz)
	var s_alvo := 0.0 if (b.estado == "vai" and b.t > 1.5) else 1.0
	b.s = move_toward(b.s, s_alvo, dt * 1.2)
	no.scale = Vector3.ONE * ESCALA * maxf(b.s, .001)
	no.position = Vector3(b.x, chao + b.y, b.z)
	if b.estado != "pousa" and (b.vel as Vector2).length() > .05:
		var alvo_ang := atan2(-b.vel.y, b.vel.x)
		b.ang = lerp_angle(b.ang, alvo_ang, minf(1.0, dt * 5.0))
	no.rotation = Vector3(0.0, b.ang, sin(tm * 3.0 + b.o) * .12 if b.estado != "pousa" else 0.0)
	# asa esquerda (lado -Z do modelo) sobe com ângulo positivo; a direita, negativo
	var a := lerpf(-.35, 1.35, bater)
	b.e.rotation.x = a
	b.d.rotation.x = -a
