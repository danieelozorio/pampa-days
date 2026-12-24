extends Node3D
## Bichos do campo: quero-quero, capivara, tatu e ema. Ninguém é dono deles: aparecem sozinhos,
## cada um na sua hora e no seu lugar, e reagem ao Juca do seu jeito.
##  - quero-quero (6h às 19h, campo aberto): grita e voa em volta de quem chega perto do ninho, e dá rasante.
##  - capivara (5h às 9h e 17h às 21h, beira do açude, em bando): pasta calma; chegou gente, entra na água.
##  - tatu (20h às 5h, campo): fuça o chão; com gente perto vira bola, e se for pisado dá o pulo do tatu.
##  - ema (6h às 19h, campo do sul): olha de pescoço esticado e foge em zigue-zague, com os filhotes atrás.
## Só existem perto da câmera: nascem fora da tela (17 a 25 m do Juca), somem a mais de 34 m, no máximo 5
## ao mesmo tempo e nenhum quando o Juca está em construção ou em outro lugar. Modelos de formas simples
## montadas aqui mesmo (sem arquivo), com o contorno dos outros bichos. O primeiro de cada um que o Juca
## vê entra no álbum (metas.abrir_album mostra "Bichos do campo"). O som é por sinal: chamou(tipo, posição).

signal chamou(tipo: String, pos: Vector3)

const ESPECIES := {
	"quero_quero": {"nome": "Quero-quero", "max": 2, "dica": "Sentinela do campo: grita e voa em volta de quem chega perto do ninho.",
		"cor": Color("#8c8472"), "horas": [[6.0, 19.0]]},
	"capivara": {"nome": "Capivara", "max": 1, "dica": "Gosta da beira do açude, de manhã cedo e no fim da tarde. Foge para a água.",
		"cor": Color("#8a6a48"), "horas": [[5.0, 9.0], [17.0, 21.0]]},
	"tatu": {"nome": "Tatu", "max": 1, "dica": "Só sai de noite. Vira bola quando chega gente.",
		"cor": Color("#8d8579"), "horas": [[20.0, 24.0], [0.0, 5.0]]},
	"ema": {"nome": "Ema", "max": 1, "dica": "A maior ave do campo. Foge correndo, em zigue-zague, com os filhotes.",
		"cor": Color("#7d7467"), "horas": [[6.0, 19.0]]},
}
## Tamanho em relação ao natural (a câmera é alta: quero-quero e tatu pedem mais).
const ESCALA := {"quero_quero": 2.2, "capivara": 1.1, "tatu": 1.6, "ema": 1.0}
const MAX_TOTAL := 5
const NASCE_MIN := 17.0
const NASCE_MAX := 25.0
const SOME := 34.0
const ACUDE := Vector2(12.5, 59.5)         # centro do açude do campo do sul
const ACUDE_R := Vector2(7.5, 5.5)
const CAMPO_SUL := Rect2(1.5, 50.0, 53.0, 23.5)

var jogo: Node
var lista: Array = []                       # {tipo, no, x, z, y, face, estado, t, ...}
var avistados := {}                         # tipo -> quantos já viu
var rng := RandomNumberGenerator.new()
var _sorteio := 0.0

func iniciar(j: Node) -> void:
	jogo = j
	rng.seed = 777

# ---------------------------------------------------------------- hora, lugar e tempo
func hora() -> float:
	return fmod(jogo.clock_m / 60.0, 24.0)

func na_hora(tipo: String) -> bool:
	var h := hora()
	for faixa in ESPECIES[tipo].horas:
		if h >= faixa[0] and h < faixa[1]:
			return true
	return false

func _ativo() -> bool:
	return jogo.interiores.dentro == "" and jogo.lugares.ativo == "" and not jogo.dormindo

func quantos(tipo: String) -> int:
	var n := 0
	for a in lista:
		if a.tipo == tipo and a.estado != "indo":
			n += 1
	return n

## Ponto de nascimento para a espécie, fora da tela, ou Vector2.ZERO se não há.
func _ponto(tipo: String) -> Vector2:
	var jp := Vector2(jogo.pl.x, jogo.pl.z)
	for tentativa in 16:
		var ang := rng.randf() * TAU
		var p: Vector2
		if tipo == "capivara":
			# na beira do açude, de fora (a elipse um pouco maior)
			var q := rng.randf() * TAU
			p = ACUDE + Vector2(cos(q) * (ACUDE_R.x + 1.6), sin(q) * (ACUDE_R.y + 1.6))
		else:
			p = jp + Vector2(cos(ang), sin(ang)) * rng.randf_range(NASCE_MIN, NASCE_MAX)
		var d := p.distance_to(jp)
		if d < NASCE_MIN or d > NASCE_MAX + 6.0:
			continue
		if tipo == "ema" or tipo == "capivara":
			if not CAMPO_SUL.has_point(p) or not jogo.obras.campo_sul:
				continue
		elif p.x < 1.0 or p.y < 1.0:
			continue
		if jogo.hit(p.x, p.y) or jogo.hit(p.x + .5, p.y) or jogo.hit(p.x, p.y + .5):
			continue
		if tipo == "quero_quero" or tipo == "tatu":
			if not _campo(p):
				continue
		return p
	return Vector2.ZERO

## Campo aberto: nem perto de construção nem de lavoura (só gramado).
func _campo(p: Vector2) -> bool:
	for r in jogo.mapa.zones:
		if r.nome in ["Casa", "Galinheiro", "Chiqueiro", "Celeiro", "Estábulo", "Galpão", "Horta da mãe"]:
			var q: Array = r.ret
			if p.x > q[0] - 3.0 and p.x < q[0] + q[2] + 3.0 and p.y > q[1] - 3.0 and p.y < q[1] + q[3] + 3.0:
				return false
	return true

# ---------------------------------------------------------------- ciclo
func atualizar(dt: float, tm: float) -> void:
	if not _ativo():
		if not lista.is_empty():
			limpar()
		return
	var jp := Vector2(jogo.pl.x, jogo.pl.z)
	_sorteio -= dt
	if _sorteio <= 0.0:
		_sorteio = 2.0
		_tentar_nascer()
	var i := lista.size() - 1
	while i >= 0:
		var a: Dictionary = lista[i]
		var d := Vector2(a.x, a.z).distance_to(jp)
		var vai: bool = d > SOME or (not na_hora(a.tipo) and a.estado != "indo")
		if vai and a.estado != "indo":
			a.estado = "indo"   # sai andando para longe, sem sumir na frente do jogador
			a.t = 0.0
		_passo(a, dt, tm, d, jp)
		if a.get("fim", false) or (a.estado == "indo" and d > SOME):
			_tirar(i)
		i -= 1

func limpar() -> void:
	for i in range(lista.size() - 1, -1, -1):
		_tirar(i)

func _tirar(i: int) -> void:
	var a: Dictionary = lista[i]
	for f in a.get("filhotes", []):
		remove_child(f.no)
		(f.no as Node).queue_free()
	remove_child(a.no)
	(a.no as Node).queue_free()
	lista.remove_at(i)

func _tentar_nascer() -> void:
	if lista.size() >= MAX_TOTAL or jogo.chuva and rng.randf() < .7:
		return
	var tipos: Array = ESPECIES.keys()
	tipos.shuffle()
	for tipo in tipos:
		if not na_hora(tipo) or quantos(tipo) >= int(ESPECIES[tipo].max):
			continue
		if tipo == "capivara" and jogo.chuva:
			continue
		var p := _ponto(tipo)
		if p == Vector2.ZERO:
			continue
		nascer(tipo, p)
		return

func nascer(tipo: String, p: Vector2) -> Dictionary:
	var m: Dictionary = _modelo(tipo)
	var no: Node3D = m.no
	no.scale = Vector3.ONE * float(ESCALA[tipo])
	add_child(no)
	Contorno.aplicar(no, 1.0)
	var a := {"tipo": tipo, "no": no, "patas": m.patas, "x": p.x, "z": p.y, "y": 0.0, "alt": 0.0, "face": rng.randf() * TAU,
		"estado": "anda", "t": rng.randf_range(0.5, 3.0), "alvo": p, "fase": rng.randf() * 6.0, "visto": false, "m": m, "fim": false}
	lista.append(a)
	if tipo == "capivara":
		# o bando: a mãe e até dois filhotes
		a["filhotes"] = []
		for k in rng.randi_range(1, 2):
			var f: Dictionary = _modelo("capivara")
			(f.no as Node3D).scale = Vector3.ONE * .55 * float(ESCALA[tipo])
			add_child(f.no)
			Contorno.aplicar(f.no, 1.0)
			f["x"] = p.x + rng.randf_range(-1.2, 1.2)
			f["z"] = p.y + rng.randf_range(-1.2, 1.2)
			a.filhotes.append(f)
	elif tipo == "ema":
		a["filhotes"] = []
		for k in 3:
			var f: Dictionary = _modelo("ema")
			(f.no as Node3D).scale = Vector3.ONE * .38 * float(ESCALA[tipo])
			add_child(f.no)
			Contorno.aplicar(f.no, 1.0)
			f["x"] = p.x + rng.randf_range(-1.5, 1.5)
			f["z"] = p.y + rng.randf_range(-1.5, 1.5)
			a.filhotes.append(f)
	_pousar(a)
	return a

func _pousar(a: Dictionary) -> void:
	var no: Node3D = a.no
	no.position = Vector3(a.x, jogo.altura_chao(a.x, a.z) + a.alt, a.z)
	no.rotation.y = a.face
	for f in a.get("filhotes", []):
		(f.no as Node3D).position = Vector3(f.x, jogo.altura_chao(f.x, f.z), f.z)

# ---------------------------------------------------------------- movimento comum
## Anda até o alvo na velocidade v. Devolve false se bateu em algo (precisa de outro alvo).
## anfibio: pode entrar na água (capivara).
func _ir(a: Dictionary, alvo: Vector2, v: float, dt: float, anfibio := false) -> bool:
	var dx: float = alvo.x - a.x
	var dz: float = alvo.y - a.z
	var d := Vector2(dx, dz).length()
	if d < .1:
		return false
	var s := minf(d, v * dt)
	var nx: float = a.x + dx / d * s
	var nz: float = a.z + dz / d * s
	if not _livre(nx, nz, anfibio):
		return false
	a.x = nx; a.z = nz
	a.face = lerp_angle(a.face, atan2(dx, dz), minf(1.0, dt * 8.0))
	a.fase += s * 5.0
	return true

func _livre(x: float, z: float, anfibio: bool) -> bool:
	if x < 1.0 or z < 1.0:
		return false
	if anfibio and jogo.celula(x, z) == 2:
		return true
	return not jogo.hit(x, z)

func _pernas(a: Dictionary, amp: float, andando: bool) -> void:
	for i in a.patas.size():
		var p: Node3D = a.patas[i]
		p.rotation.x = sin(a.fase + (PI if i % 2 == 1 else 0.0)) * amp if andando else lerpf(p.rotation.x, 0.0, .3)

func _fugir_de(a: Dictionary, jp: Vector2, dist: float) -> Vector2:
	var dir := (Vector2(a.x, a.z) - jp).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(1, 0)
	return Vector2(a.x, a.z) + dir * dist

func _avistar(a: Dictionary, d: float) -> void:
	if a.visto or d > 11.0:
		return
	a.visto = true
	var t: String = a.tipo
	var novo := not avistados.has(t)
	avistados[t] = int(avistados.get(t, 0)) + 1
	if novo:
		jogo.hud.aviso("Novo no álbum: %s (%d de %d bichos do campo)" % [ESPECIES[t].nome, avistados.size(), ESPECIES.size()])

func _passo(a: Dictionary, dt: float, tm: float, d: float, jp: Vector2) -> void:
	_avistar(a, d)
	match a.tipo:
		"quero_quero": _quero(a, dt, tm, d, jp)
		"capivara": _capivara(a, dt, tm, d, jp)
		"tatu": _tatu(a, dt, tm, d, jp)
		"ema": _ema(a, dt, tm, d, jp)
	_pousar(a)

func _sortear_alvo(a: Dictionary, raio: float) -> void:
	for k in 8:
		var ang := rng.randf() * TAU
		var p := Vector2(a.x, a.z) + Vector2(cos(ang), sin(ang)) * rng.randf_range(raio * .4, raio)
		if _livre(p.x, p.y, false):
			a.alvo = p
			return
	a.alvo = Vector2(a.x, a.z)

# ---------------------------------------------------------------- quero-quero
func _quero(a: Dictionary, dt: float, tm: float, d: float, jp: Vector2) -> void:
	var asas: Array = a.m.asas
	a.t -= dt
	match a.estado:
		"anda":
			var anda := false
			if a.t > 0 and a.get("indo_alvo", true):
				anda = _ir(a, a.alvo, .9, dt)
			if a.t <= 0 or not anda:
				a.t = rng.randf_range(1.0, 3.5)   # para, olha, corre uns passos de novo
				_sortear_alvo(a, 3.0)
			_pernas(a, .7, anda)
			if d < 7.0:
				a.estado = "alarme"
				a.t = rng.randf_range(7.0, 10.0)
				a["ang"] = atan2(a.z - jp.y, a.x - jp.x)
				chamou.emit("quero_quero", a.no.global_position)
		"alarme":
			# voa em círculos em volta do Juca (raio 4 a 6 m), gritando; de vez em quando dá rasante
			a.alt = lerpf(a.alt, 1.2 + sin(tm * 3.0 + a.fase) * .25, minf(1.0, dt * 3.0))
			a["ang"] += dt * 1.1
			var raio := 3.2
			var rasante: bool = a.get("rasante", 0.0) > 0.0
			if rasante:
				a["rasante"] -= dt
				raio = lerpf(.8, 3.2, clampf(a.rasante / 1.2, 0.0, 1.0))
				a.alt = lerpf(a.alt, .5 + raio * .2, minf(1.0, dt * 5.0))
			var alvo := jp + Vector2(cos(a.ang), sin(a.ang)) * raio
			var dx: float = alvo.x - a.x
			var dz: float = alvo.y - a.z
			var dist := Vector2(dx, dz).length()
			var s := minf(dist, 5.0 * dt)
			if dist > .05:
				a.x += dx / dist * s
				a.z += dz / dist * s
				a.face = lerp_angle(a.face, atan2(dx, dz), minf(1.0, dt * 6.0))
			_asas(asas, tm, 22.0)
			if not rasante and rng.randf() < dt * .35:
				a["rasante"] = 1.2
				chamou.emit("quero_quero", a.no.global_position)
			if a.t <= 0 or d > 14.0:
				a.estado = "volta"
				a.t = 3.0
				_sortear_alvo(a, 8.0)
		"volta":
			a.alt = lerpf(a.alt, 0.0, minf(1.0, dt * 2.0))
			var dx2: float = a.alvo.x - a.x
			var dz2: float = a.alvo.y - a.z
			var dd := Vector2(dx2, dz2).length()
			if dd > .2:
				a.x += dx2 / dd * 3.0 * dt
				a.z += dz2 / dd * 3.0 * dt
				a.face = lerp_angle(a.face, atan2(dx2, dz2), minf(1.0, dt * 6.0))
			_asas(asas, tm, 16.0 if a.alt > .15 else 0.0)
			if a.alt < .05 and dd < .5:
				a.alt = 0.0
				a.estado = "anda"
				a.t = 2.0
		"indo":
			a.alt = lerpf(a.alt, 2.5, minf(1.0, dt * 2.0))
			var dir := Vector2(a.x, a.z) - jp
			dir = dir.normalized() if dir != Vector2.ZERO else Vector2(1, 0)
			a.x += dir.x * 5.0 * dt
			a.z += dir.y * 5.0 * dt
			a.face = atan2(dir.x, dir.y)
			_asas(asas, tm, 22.0)

func _asas(asas: Array, tm: float, vel: float) -> void:
	for i in asas.size():
		var w: Node3D = asas[i]
		var lado := 1.0 if i == 0 else -1.0
		w.rotation.z = lado * (sin(tm * vel) * .9 if vel > 0.0 else .1)

# ---------------------------------------------------------------- capivara
func _capivara(a: Dictionary, dt: float, tm: float, d: float, jp: Vector2) -> void:
	a.t -= dt
	match a.estado:
		"anda":
			var anda := false
			if a.t > 0:
				anda = _ir(a, a.alvo, .5, dt, true)
			if a.t <= 0 or not anda:
				a.t = rng.randf_range(4.0, 9.0)     # pasta um tempão, anda uns passos
				if rng.randf() < .5:
					_sortear_alvo(a, 3.0)
				else:
					a.alvo = Vector2(a.x, a.z)
			_pernas(a, .35, anda)
			a.m.cabeca.rotation.x = .6 if (not anda and a.t > 1.0) else 0.0   # cabeça baixa: pasta
			if d < 5.0:
				a.estado = "agua"
				a.t = 6.0
				a.alvo = _agua_mais_perto(Vector2(a.x, a.z))
		"agua":
			# vai devagar para o açude e se afunda: só o focinho aparece, depois some
			var anda2 := _ir(a, a.alvo, 1.6, dt, true)
			_pernas(a, .45, anda2)
			a.m.cabeca.rotation.x = 0.0
			if jogo.celula(a.x, a.z) == 2:
				a.alt = lerpf(a.alt, -.38, minf(1.0, dt * 1.5))
				a.estado = "nadando"
				a.t = rng.randf_range(10.0, 16.0)
			elif a.t <= 0:
				a.estado = "anda"
		"nadando":
			a.alt = lerpf(a.alt, -.38, minf(1.0, dt * 1.5))
			if a.t <= 0 and d > 7.0:
				a.alt = lerpf(a.alt, 0.0, minf(1.0, dt))
				if a.alt > -.05:
					a.estado = "anda"
					a.t = 2.0
			elif a.t <= 0:
				a.t = 3.0
		"indo":
			var anda3 := _ir(a, _fugir_de(a, jp, 6.0), .8, dt, true)
			_pernas(a, .35, anda3)
	for f in a.filhotes:
		var alvo := Vector2(a.x, a.z) + Vector2(sin(f.x * 3.0), cos(f.z * 3.0)) * 1.1
		var dx: float = alvo.x - f.x
		var dz: float = alvo.y - f.z
		var dist := Vector2(dx, dz).length()
		var andando := dist > .8
		if andando:
			var s := minf(dist, (1.2 if a.estado == "agua" else .55) * dt)
			f.x += dx / dist * s
			f.z += dz / dist * s
			f.no.rotation.y = lerp_angle(f.no.rotation.y, atan2(dx, dz), minf(1.0, dt * 6.0))
		f["fase"] = float(f.get("fase", 0.0)) + (dt * 5.0 if andando else 0.0)
		for i in f.patas.size():
			(f.patas[i] as Node3D).rotation.x = sin(f.fase * 2.0 + (PI if i % 2 == 1 else 0.0)) * .35 if andando else 0.0
		if jogo.celula(f.x, f.z) == 2:
			f.no.position.y = -.38
		# o filhote acompanha a altura da mãe
		f["alt"] = a.alt if a.estado == "nadando" else 0.0

func _agua_mais_perto(p: Vector2) -> Vector2:
	var dir := (ACUDE - p)
	var d := dir.length()
	if d < .5:
		return ACUDE
	# da posição para o centro do açude: o primeiro ponto dentro da água (célula 2)
	var passo := dir / d * .5
	var q := p
	for k in 40:
		q += passo
		if jogo.celula(q.x, q.y) == 2:
			return q + passo * 3.0
	return ACUDE

# ---------------------------------------------------------------- tatu
func _tatu(a: Dictionary, dt: float, tm: float, d: float, jp: Vector2) -> void:
	a.t -= dt
	var m: Dictionary = a.m
	match a.estado:
		"anda":
			var anda := false
			if a.t > 0 and not a.get("fuca", false):
				anda = _ir(a, a.alvo, .7, dt)
			if a.t <= 0 or (not anda and not a.get("fuca", false)):
				a["fuca"] = not a.get("fuca", false)   # anda um pouco, para e fuça o chão
				a.t = rng.randf_range(2.0, 5.0)
				if not a.fuca:
					_sortear_alvo(a, 4.0)
			_pernas(a, .6, anda)
			m.cabeca.rotation.x = (.55 + sin(tm * 9.0) * .18) if a.get("fuca", false) else 0.0
			if d < 3.5:
				a.estado = "bola"
				a.t = rng.randf_range(8.0, 12.0)
				chamou.emit("tatu", a.no.global_position)
		"bola":
			# enrolado: sem cabeça, cauda e patas; o casco vira uma bola
			m.bola.call(true)
			a.alt = lerpf(a.alt, 0.0, minf(1.0, dt * 8.0))
			if d < 1.1 and not a.get("pulou", false):
				a["pulou"] = true
				a["pulo"] = .45   # o pulo do tatu: sobe e cai no susto
			if a.get("pulo", 0.0) > 0.0:
				a["pulo"] -= dt
				a.alt = sin((1.0 - a.pulo / .45) * PI) * .7
			if a.t <= 0 and d > 5.0:
				m.bola.call(false)
				a["pulou"] = false
				a.estado = "anda"
				a.t = 1.0
			elif a.t <= 0:
				a.t = 2.0
		"indo":
			m.bola.call(false)
			var anda2 := _ir(a, _fugir_de(a, jp, 6.0), 1.2, dt)
			_pernas(a, .7, anda2)

# ---------------------------------------------------------------- ema
func _ema(a: Dictionary, dt: float, tm: float, d: float, jp: Vector2) -> void:
	a.t -= dt
	var m: Dictionary = a.m
	match a.estado:
		"anda":
			var anda := false
			if a.t > 0:
				anda = _ir(a, a.alvo, .9, dt)
			if a.t <= 0 or not anda:
				a.t = rng.randf_range(3.0, 8.0)
				_sortear_alvo(a, 6.0)
			_pernas(a, .5, anda)
			m.pescoco.rotation.x = lerpf(m.pescoco.rotation.x, .55, minf(1.0, dt * 4.0))
			if d < 10.0:
				a.estado = "alerta"
				a.t = rng.randf_range(1.5, 2.5)
				chamou.emit("ema", a.no.global_position)
		"alerta":
			# para, estica o pescoço e vira a cabeça para o Juca
			m.pescoco.rotation.x = lerpf(m.pescoco.rotation.x, .0, minf(1.0, dt * 5.0))
			a.face = lerp_angle(a.face, atan2(jp.x - a.x, jp.y - a.z), minf(1.0, dt * 4.0))
			_pernas(a, .5, false)
			if d < 6.5 or a.t <= 0:
				a.estado = "foge"
				a.t = rng.randf_range(5.0, 8.0)
				a["zig"] = 1.0
		"foge":
			# corre para longe do Juca em zigue-zague
			a["zig"] = float(a.get("zig", 1.0))
			if fmod(a.t, 1.2) < dt:
				a["zig"] = -a.zig
			var base := _fugir_de(a, jp, 10.0)
			var lado: Vector2 = (base - Vector2(a.x, a.z)).orthogonal().normalized() * float(a.zig) * 4.0
			var anda2 := _ir(a, base + lado, 6.5, dt)
			if not anda2:
				a["zig"] = -a.zig
				_ir(a, Vector2(a.x, a.z) + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), 6.5, dt)
			a.fase += dt * 12.0
			_pernas(a, .9, true)
			m.pescoco.rotation.x = lerpf(m.pescoco.rotation.x, .85, minf(1.0, dt * 4.0))
			for k in 2:
				(m.asas[k] as Node3D).rotation.z = (1.0 if k == 0 else -1.0) * (.6 + sin(tm * 14.0 + k) * .25)
			if a.t <= 0 and d > 14.0:
				a.estado = "anda"
				a.t = 3.0
				for k in 2:
					(m.asas[k] as Node3D).rotation.z = (.05 if k == 0 else -.05)
		"indo":
			var anda3 := _ir(a, _fugir_de(a, jp, 6.0), 1.4, dt)
			_pernas(a, .5, anda3)
	for f in a.filhotes:
		var vel := 6.0 if a.estado == "foge" else 1.0
		var dx: float = a.x - f.x
		var dz: float = a.z - f.z
		var dist := Vector2(dx, dz).length()
		var seguir := dist > 1.4
		if seguir:
			var s := minf(dist - 1.2, vel * 1.15 * dt)
			f.x += dx / dist * s
			f.z += dz / dist * s
			f.no.rotation.y = lerp_angle(f.no.rotation.y, atan2(dx, dz), minf(1.0, dt * 8.0))
		f["fase"] = float(f.get("fase", 0.0)) + (dt * 10.0 if seguir else 0.0)
		for i in f.patas.size():
			(f.patas[i] as Node3D).rotation.x = sin(f.fase + (PI if i % 2 == 1 else 0.0)) * .8 if seguir else 0.0

# ---------------------------------------------------------------- modelos
func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .95
	return m

func _parte(pai: Node3D, malha: Mesh, cor: Color, pos: Vector3, esc := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat(cor)
	mi.position = pos
	mi.scale = esc
	mi.rotation = rot
	pai.add_child(mi)
	return mi

func _esfera(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s

func _caixa(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _cilindro(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * .85
	c.height = h
	c.radial_segments = 8
	return c

## Pata: pivô no alto, o cilindro desce dele.
func _pata(pai: Node3D, pos: Vector3, r: float, h: float, cor: Color) -> Node3D:
	var pv := Node3D.new()
	pv.position = pos
	pai.add_child(pv)
	_parte(pv, _cilindro(r, h), cor, Vector3(0, -h / 2.0, 0))
	return pv

func _modelo(tipo: String) -> Dictionary:
	match tipo:
		"quero_quero": return _m_quero()
		"capivara": return _m_capivara()
		"tatu": return _m_tatu()
		_: return _m_ema()

func _m_quero() -> Dictionary:
	var r := Node3D.new()
	_parte(r, _esfera(.12), Color("#8c8472"), Vector3(0, .3, 0), Vector3(.9, .85, 1.5))
	_parte(r, _esfera(.1), Color("#f1ece0"), Vector3(0, .26, .03), Vector3(.9, .75, 1.4))
	_parte(r, _esfera(.07), Color("#2b2723"), Vector3(0, .35, .1), Vector3(.9, .8, .7))   # peito preto
	_parte(r, _esfera(.055), Color("#8c8472"), Vector3(0, .43, .17))
	_parte(r, _caixa(.012, .09, .02), Color("#2b2723"), Vector3(0, .5, .12), Vector3.ONE, Vector3(-.5, 0, 0))   # topete
	_parte(r, _caixa(.025, .02, .06), Color("#3a3228"), Vector3(0, .42, .23))   # bico
	_parte(r, _caixa(.1, .02, .16), Color("#2b2723"), Vector3(0, .3, -.22), Vector3.ONE, Vector3(.2, 0, 0))   # cauda
	var patas := [_pata(r, Vector3(.045, .2, 0), .009, .2, Color("#c55a4a")), _pata(r, Vector3(-.045, .2, 0), .009, .2, Color("#c55a4a"))]
	var asas := []
	for lado in [1.0, -1.0]:
		var pv := Node3D.new()
		pv.position = Vector3(lado * .1, .33, 0)
		r.add_child(pv)
		_parte(pv, _caixa(.2, .015, .14), Color("#7a7260"), Vector3(lado * .1, 0, 0))
		asas.append(pv)
	return {"no": r, "patas": patas, "asas": asas}

func _m_capivara() -> Dictionary:
	var r := Node3D.new()
	_parte(r, _esfera(.3), Color("#8a6a48"), Vector3(0, .4, 0), Vector3(.95, .8, 1.7))
	var cab := Node3D.new()
	cab.position = Vector3(0, .5, .38)
	r.add_child(cab)
	_parte(cab, _caixa(.24, .22, .34), Color("#7e603f"), Vector3(0, -.03, .17))
	_parte(cab, _caixa(.2, .12, .12), Color("#9a7b57"), Vector3(0, -.06, .36))   # focinho
	_parte(cab, _caixa(.1, .06, .04), Color("#2d2118"), Vector3(0, -.03, .43))   # nariz
	for lado in [1.0, -1.0]:
		_parte(cab, _esfera(.03), Color("#6d5236"), Vector3(lado * .11, .1, .06))
	var patas := []
	for pos in [Vector3(.16, .26, .3), Vector3(-.16, .26, .3), Vector3(.16, .26, -.3), Vector3(-.16, .26, -.3)]:
		patas.append(_pata(r, pos, .05, .26, Color("#6d5236")))
	return {"no": r, "patas": patas, "cabeca": cab}

func _m_tatu() -> Dictionary:
	var r := Node3D.new()
	var casco := Node3D.new()
	casco.position = Vector3(0, .2, 0)
	r.add_child(casco)
	_parte(casco, _esfera(.2), Color("#8d8579"), Vector3.ZERO, Vector3(.95, .7, 1.5))
	for z in [-.1, 0.0, .1]:
		_parte(casco, _caixa(.3, .035, .03), Color("#6f685d"), Vector3(0, .13 - absf(z) * .3, z))   # cintas
	var cab := Node3D.new()
	cab.position = Vector3(0, .17, .3)
	r.add_child(cab)
	_parte(cab, _esfera(.07), Color("#b9a998"), Vector3(0, 0, .02), Vector3(.9, .9, 1.2))
	_parte(cab, _caixa(.04, .04, .1), Color("#c9b9a8"), Vector3(0, -.02, .12))   # focinho
	for lado in [1.0, -1.0]:
		_parte(cab, _caixa(.03, .07, .02), Color("#a99a88"), Vector3(lado * .05, .08, 0))   # orelhas
	var cauda := _parte(r, _cilindro(.025, .3), Color("#a99a88"), Vector3(0, .15, -.4), Vector3.ONE, Vector3(1.3, 0, 0))
	var patas := []
	for pos in [Vector3(.1, .12, .17), Vector3(-.1, .12, .17), Vector3(.1, .12, -.17), Vector3(-.1, .12, -.17)]:
		patas.append(_pata(r, pos, .025, .12, Color("#b9a998")))
	var bola := func(on: bool) -> void:
		cab.visible = not on
		cauda.visible = not on
		for p in patas:
			(p as Node3D).visible = not on
		casco.scale = Vector3(1.1, 1.5, .9) if on else Vector3.ONE
		casco.position.y = .27 if on else .2
	return {"no": r, "patas": patas, "cabeca": cab, "bola": bola}

func _m_ema() -> Dictionary:
	var r := Node3D.new()
	var corpo := Color("#5e5547")      # corpo escuro
	var pena := Color("#8a7d68")       # penas soltas, mais claras
	var pescoco_cor := Color("#d2c2a0") # pescoço e pernas claros: contrastam com o corpo
	_parte(r, _esfera(.36), corpo, Vector3(0, .9, 0), Vector3(.95, .95, 1.5))
	_parte(r, _esfera(.26), pena, Vector3(0, 1.0, -.12), Vector3(1.05, .8, 1.1))   # dorso fofo
	# rabo de penas soltas: leque de tábuas finas atrás
	for k in 7:
		var ang := (k - 3) * .22
		_parte(r, _caixa(.05, .03, .42), pena if k % 2 == 0 else corpo, Vector3(sin(ang) * .3, .95 - absf(k - 3) * .02, -.55 - cos(ang) * .12), Vector3.ONE, Vector3(.35, ang, 0))
	# pescoço longo, inclinado para a frente (visível de cima); a cabeça vai junto
	var pesc := Node3D.new()
	pesc.position = Vector3(0, 1.08, .38)
	r.add_child(pesc)
	_parte(pesc, _cilindro(.05, .95), pescoco_cor, Vector3(0, .47, 0))
	_parte(pesc, _esfera(.075), pescoco_cor, Vector3(0, .98, .03), Vector3(.9, .9, 1.25))
	_parte(pesc, _caixa(.04, .035, .1), Color("#3d3328"), Vector3(0, .97, .15))   # bico
	for lado in [1.0, -1.0]:
		_parte(pesc, _esfera(.016), Color("#16110c"), Vector3(lado * .055, 1.0, .06))   # olhos
	# pernas compridas, claras, com joelho
	var patas := []
	for lado in [1.0, -1.0]:
		var pv := _pata(r, Vector3(lado * .15, .8, -.02), .034, .8, pescoco_cor)
		_parte(pv, _esfera(.05), pescoco_cor, Vector3(0, -.42, .02))
		_parte(pv, _caixa(.1, .03, .16), Color("#b8a880"), Vector3(0, -.8, .05))   # pé
		patas.append(pv)
	# asas com penas marcadas: cinco penas em leque de cada lado
	var asas := []
	for lado in [1.0, -1.0]:
		var pv := Node3D.new()
		pv.position = Vector3(lado * .32, 1.05, .05)
		r.add_child(pv)
		for k in 5:
			var rot := Vector3(0, 0, lado * (.05 + k * .05))
			_parte(pv, _caixa(.05, .03, .42 - k * .03), pena if k % 2 == 0 else Color("#a89a82"), Vector3(lado * (.03 + k * .035), -.12 - k * .04, -.12 - k * .04), Vector3.ONE, rot)
		asas.append(pv)
	return {"no": r, "patas": patas, "pescoco": pesc, "asas": asas}

# ---------------------------------------------------------------- álbum e save
## Cartões dos bichos do campo para o álbum (metas.abrir_album).
func cartoes(hud: Node) -> void:
	hud._texto("Bichos do campo (%d de %d): quem aparece não é de ninguém; é só olhar de longe." % [avistados.size(), ESPECIES.size()], 15)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	hud.p_corpo.add_child(g)
	for t in ESPECIES:
		var tem := avistados.has(t)
		var p := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#3a2416") if tem else Color("#22150d")
		st.border_color = ESPECIES[t].cor if tem else Color("#4a3322")
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(6)
		p.add_theme_stylebox_override("panel", st)
		p.custom_minimum_size = Vector2(150, 90)
		g.add_child(p)
		var vb := VBoxContainer.new()
		p.add_child(vb)
		var l: Label = hud._lbl(ESPECIES[t].nome if tem else "?", 14, tem)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		var q: Label = hud._lbl(("visto %d vez%s" % [avistados[t], "" if int(avistados[t]) == 1 else "es"]) if tem else "Ainda não visto", 11)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(q)
		if tem:
			var dc: Label = hud._lbl(ESPECIES[t].dica, 10)
			dc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dc.custom_minimum_size.x = 140
			vb.add_child(dc)

func coletar() -> Dictionary:
	return {"avistados": avistados.duplicate()}

func restaurar(d: Dictionary) -> void:
	avistados = {}
	var av: Dictionary = d.get("avistados", {}) if d.get("avistados") is Dictionary else {}
	for k in av:
		if ESPECIES.has(str(k)):
			avistados[str(k)] = int(av[k])
