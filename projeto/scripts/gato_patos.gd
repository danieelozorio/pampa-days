extends Node3D
## Gato do paiol e patos do açude.
## Gato (150 pilas, caixa de remessa, aba Bichos): vive perto do depósito de trato. De dia passeia e cochila;
## de noite dorme enrolado ao lado do depósito. Os ratos aparecem de noite (21h às 5h) no depósito: o gato
## acorda, corre atrás e pega. Sem gato, de manhã há 40% de chance de os ratos terem comido 1 trato do
## depósito. F no gato faz cafuné: +5 de energia, uma vez por dia.
## Patos (250 pilas cada, até 4, só depois de comprar o campo do sul): nadam no açude de dia e dormem na
## beira de noite. Cada pato bota 1 ovo por dia (no inverno, 1 a cada 2 dias) no ninho de palha da beira
## do açude; cabem 6. F no ninho pega os ovos (item "ovo_pato").
## Sinais para o som: miou(), grasnou() (quem cuida do som liga neles).

signal miou
signal grasnou

const PRECO_GATO := 150
const PRECO_PATO := 250
const MAX_PATOS := 4
const NINHO_MAX := 6
const DEPOSITO := Vector2(20.4, 6.2)
const ACUDE := Vector2(12.5, 59.5)
const ACUDE_R := Vector2(7.5, 5.5)
const PERDA_RATOS := .4

var jogo: Node
var gato: Dictionary = {}       # {no, x, z, f, estado, t, alvo}; vazio = sem gato
var rato: Dictionary = {}       # {no, x, z, vivo, t}
var patos: Array = []           # {no, x, z, f, fase, alvo, t, nadando}
var ovos := 0
var acum_ovos := 0.0
var cafuneado := false          # já fez cafuné hoje
var ratos_comeram := false      # o resumo da manhã conta uma vez
var ninho: Node3D
var ninho_pos := Vector2.ZERO
var agua_y := 0.0
var rng := RandomNumberGenerator.new()
var _ovos_nos: Array = []

func iniciar(j: Node) -> void:
	jogo = j
	rng.seed = 7
	var a := jogo.mundo.find_child("Acude", true, false) as Node3D if jogo.get("mundo") != null else null
	agua_y = a.global_position.y if a else -.25

# ---------------------------------------------------------------- compra
func pode_comprar_gato() -> String:
	if not gato.is_empty():
		return "O gato já mora no paiol."
	if jogo.pilas < PRECO_GATO:
		return "Faltam %d pilas." % (PRECO_GATO - jogo.pilas)
	return ""

func comprar_gato() -> String:
	var e := pode_comprar_gato()
	if e != "":
		return e
	jogo.pilas -= PRECO_GATO
	_criar_gato()
	jogo.salvar()
	return "O gato chegou e foi direto para o depósito de trato. Agora os ratos têm quem os espante."

func pode_comprar_pato() -> String:
	if not jogo.obras.campo_sul:
		return "Os patos precisam do açude: compre o campo do sul."
	if patos.size() >= MAX_PATOS:
		return "O açude já tem %d patos." % MAX_PATOS
	if jogo.pilas < PRECO_PATO:
		return "Faltam %d pilas." % (PRECO_PATO - jogo.pilas)
	return ""

func comprar_pato() -> String:
	var e := pode_comprar_pato()
	if e != "":
		return e
	jogo.pilas -= PRECO_PATO
	_criar_pato()
	jogo.salvar()
	return "Um pato novo nada no açude. Os ovos aparecem no ninho de palha da beira, um por dia."

func _criar_gato(x := -1.0, z := -1.0) -> void:
	var p := Vector2(x, z) if x >= 0.0 else _ponto_livre(DEPOSITO, 1.5, 3.0)
	var no := _modelo_gato()
	no.position = Vector3(p.x, jogo.altura_chao(p.x, p.y), p.y)
	add_child(no)
	Contorno.aplicar(no, 0.5, Color(0.22, 0.15, 0.11))
	gato = {"no": no, "x": p.x, "z": p.y, "f": 0.0, "estado": "cochila", "t": 3.0, "alvo": p}

func _criar_pato() -> void:
	var no := _modelo_pato()
	var p := _ponto_agua(.7)
	no.position = Vector3(p.x, agua_y, p.y)
	add_child(no)
	Contorno.aplicar(no, 0.5, Color(0.22, 0.15, 0.11))
	patos.append({"no": no, "x": p.x, "z": p.y, "f": rng.randf() * 6.28, "fase": rng.randf() * 6.0, "alvo": p, "t": 1.0, "nadando": true})
	_garantir_ninho()

## Ponto livre perto de c (distância entre mín e máx).
func _ponto_livre(c: Vector2, mini: float, maxi: float) -> Vector2:
	for t in 40:
		var a := rng.randf() * TAU
		var d := rng.randf_range(mini, maxi)
		var q := c + Vector2(cos(a), sin(a)) * d
		if not jogo.hit(q.x, q.y):
			return q
	return c + Vector2(0, 2.0)

func _ponto_agua(fator: float) -> Vector2:
	var a := rng.randf() * TAU
	var r := sqrt(rng.randf()) * fator
	return ACUDE + Vector2(cos(a) * ACUDE_R.x * r, sin(a) * ACUDE_R.y * r)

func _garantir_ninho() -> void:
	if ninho != null:
		return
	# beira do açude, do lado norte (de frente para o portão), em chão livre
	var melhor := Vector2(ACUDE.x, ACUDE.y - ACUDE_R.y * 1.25)
	var achou := false
	for ang in [-90.0, -60.0, -120.0, -30.0, -150.0, 0.0, 180.0]:
		for f in [1.2, 1.35, 1.5]:
			var q := ACUDE + Vector2(cos(deg_to_rad(ang)) * ACUDE_R.x * f, sin(deg_to_rad(ang)) * ACUDE_R.y * f)
			if not jogo.hit(q.x, q.y) and not jogo.hit(q.x + .6, q.y) and not jogo.hit(q.x - .6, q.y):
				melhor = q
				achou = true
				break
		if achou:
			break
	ninho_pos = melhor
	ninho = _modelo_ninho()
	ninho.position = Vector3(melhor.x, jogo.altura_chao(melhor.x, melhor.y), melhor.y)
	add_child(ninho)
	Contorno.aplicar(ninho, 0.5, Color(0.22, 0.15, 0.11))
	_mostrar_ovos()

func _mostrar_ovos() -> void:
	if ninho == null:
		return
	for i in _ovos_nos.size():
		(_ovos_nos[i] as Node3D).visible = i < ovos

# ---------------------------------------------------------------- F
func usar() -> bool:
	var fx := cos(float(jogo.pl.f)) * .5
	var fz := -sin(float(jogo.pl.f)) * .5
	var p := Vector2(jogo.pl.x + fx, jogo.pl.z + fz)
	if ninho != null and p.distance_to(ninho_pos) < 1.6:
		if ovos <= 0:
			jogo.hud.aviso("O ninho está vazio. Cada pato bota um ovo por dia (no inverno, um a cada dois dias).")
			return true
		if jogo.guardar("ovo_pato", ovos):
			var n := ovos
			ovos = 0
			_mostrar_ovos()
			jogo.hud.aviso("Você pegou %d ovo%s de pato." % [n, "" if n == 1 else "s"])
			jogo.salvar()
		else:
			jogo.hud.aviso("A mochila está cheia: abra uma vaga para pegar os ovos.")
		return true
	if not gato.is_empty() and p.distance_to(Vector2(gato.x, gato.z)) < 1.4:
		miou.emit()
		if cafuneado:
			jogo.hud.aviso("O gato já ganhou carinho hoje. Ele ronrona e fecha os olhos.")
		else:
			cafuneado = true
			jogo.energia = minf(float(jogo.ENERGIA_MAX), float(jogo.energia) + 5.0)
			jogo.hud.aviso("Você fez cafuné no gato. Ele ronrona, e o Juca ganha um pouco de ânimo.")
		return true
	return false

# ---------------------------------------------------------------- dia a dia
func nova_manha() -> Array:
	var linhas: Array = []
	cafuneado = false
	if gato.is_empty():
		# sem gato, os ratos podem ter comido trato do depósito
		if jogo.dia > 3 and jogo.contar("trato") > 0 and rng.randf() < PERDA_RATOS:
			jogo.gastar("trato", 1)
			linhas.append("Os ratos comeram 1 trato do depósito. Um gato resolveria isso.")
	if not patos.is_empty():
		var est: int = Calendario.estacao_idx(jogo.dia)
		acum_ovos += float(patos.size()) * (.5 if est == 2 else 1.0)
		var n := int(acum_ovos)
		acum_ovos -= n
		ovos = mini(NINHO_MAX, ovos + n)
		_mostrar_ovos()
		if ovos > 0:
			linhas.append("Ovos de pato no ninho do açude: %d." % ovos)
	return linhas

func _hora() -> float:
	return fmod(jogo.clock_m / 60.0, 24.0)

func _noite() -> bool:
	var h := _hora()
	return h >= 20.0 or h < 6.0

func _escondido() -> bool:
	return jogo.interiores.dentro != "" or jogo.lugares.ativo != ""

func atualizar(dt: float, tm: float) -> void:
	var oculto := _escondido()
	if not gato.is_empty():
		(gato.no as Node3D).visible = not oculto
		_gato_passo(dt, tm)
	if ninho != null:
		ninho.visible = not oculto
	for p in patos:
		(p.no as Node3D).visible = not oculto
		_pato_passo(p, dt, tm)
	_rato_passo(dt, tm)

func _mover(d: Dictionary, alvo: Vector2, vel: float, dt: float, livre := false) -> float:
	var dir := alvo - Vector2(d.x, d.z)
	var dist := dir.length()
	if dist < .05:
		return 0.0
	var passo := minf(dist, vel * dt)
	var nx: float = d.x + dir.x / dist * passo
	var nz: float = d.z + dir.y / dist * passo
	if not livre and jogo.hit(nx, nz):
		return -1.0
	d.x = nx
	d.z = nz
	d.f = lerp_angle(float(d.f), atan2(-dir.y, dir.x), clampf(dt * 10.0, 0.0, 1.0))
	return dist - passo

func _gato_passo(dt: float, tm: float) -> void:
	var g := gato
	var no: Node3D = g.no
	g.t -= dt
	var noite := _noite()
	var ratinho := not rato.is_empty() and bool(rato.vivo)
	match g.estado:
		"cochila":
			if ratinho:
				g.estado = "caca"
			elif not noite and g.t <= 0.0:
				g.estado = "passeia"
				g.alvo = _ponto_livre(DEPOSITO, 2.0, 7.0)
				g.t = 8.0
			elif noite and Vector2(g.x, g.z).distance_to(DEPOSITO + Vector2(1.3, 1.0)) > 1.0 and g.t <= 0.0:
				g.estado = "passeia"
				g.alvo = DEPOSITO + Vector2(1.3, 1.0)
				g.t = 12.0
		"passeia":
			if ratinho:
				g.estado = "caca"
			else:
				var r := _mover(g, g.alvo, 1.1, dt)
				if r <= .05 or g.t <= 0.0:
					g.estado = "cochila"
					g.t = rng.randf_range(6.0, 14.0)
		"caca":
			if not ratinho:
				g.estado = "passeia"
				g.alvo = DEPOSITO + Vector2(1.3, 1.0)
				g.t = 12.0
			else:
				var r2 := _mover(g, Vector2(rato.x, rato.z), 5.0, dt, true)
				if Vector2(g.x, g.z).distance_to(Vector2(rato.x, rato.z)) < .35:
					rato.vivo = false
					(rato.no as Node3D).visible = false
					miou.emit()
					g.estado = "pulo"
					g.t = .5
				elif r2 < 0.0:
					rato.vivo = false
					(rato.no as Node3D).visible = false
		"pulo":
			if g.t <= 0.0:
				g.estado = "passeia"
				g.alvo = DEPOSITO + Vector2(1.3, 1.0)
				g.t = 12.0
	var y: float = jogo.altura_chao(g.x, g.z)
	no.position = Vector3(g.x, y, g.z)
	no.rotation.y = float(g.f)
	var corpo := no.get_node("Corpo") as Node3D
	var cauda := no.get_node("Corpo/Cauda") as Node3D
	var enrolado: bool = g.estado == "cochila"
	corpo.scale = Vector3(1.0, .72, 1.05) if enrolado else Vector3.ONE
	corpo.position.y = 0.0 if enrolado else .0
	(no.get_node("Corpo/Cabeca") as Node3D).position.y = .22 if enrolado else .3
	cauda.rotation.z = (.4 + sin(tm * 2.0) * .15) if enrolado else (.9 + sin(tm * 4.0) * .1)
	if g.estado == "caca" or g.estado == "passeia":
		corpo.position.y = absf(sin(tm * (14.0 if g.estado == "caca" else 7.0))) * .05
	if g.estado == "pulo":
		corpo.position.y = sin(clampf(1.0 - float(g.t) / .5, 0.0, 1.0) * PI) * .25

# ---------------------------------------------------------------- rato
func _rato_passo(dt: float, tm: float) -> void:
	var h := _hora()
	var madrugada := h >= 21.0 or h < 5.0
	if rato.is_empty():
		var no := _modelo_rato()
		no.visible = false
		add_child(no)
		rato = {"no": no, "x": DEPOSITO.x, "z": DEPOSITO.y, "vivo": false, "t": 6.0}
	rato.t -= dt
	var no2: Node3D = rato.no
	if not bool(rato.vivo):
		no2.visible = false
		if madrugada and rato.t <= 0.0 and not _escondido():
			var p := _ponto_livre(DEPOSITO, 3.5, 5.5)
			rato.x = p.x
			rato.z = p.y
			rato.vivo = true
			rato.f = 0.0
			rato.t = 14.0
			rato["alvo"] = DEPOSITO + Vector2(.9, 0)
			no2.visible = true
		elif rato.t <= 0.0:
			rato.t = 5.0
		return
	# o rato corre para o depósito; sem gato some lá dentro (e rói o trato)
	var r := _mover(rato, rato.alvo, 1.8, dt, true)
	if r <= .05 or r < 0.0 or rato.t <= 0.0:
		rato.vivo = false
		rato.t = rng.randf_range(20.0, 40.0)
		no2.visible = false
		return
	no2.position = Vector3(rato.x, jogo.altura_chao(rato.x, rato.z) + .03, rato.z)
	no2.rotation.y = float(rato.f)
	no2.visible = not _escondido()

# ---------------------------------------------------------------- patos
func _pato_passo(p: Dictionary, dt: float, tm: float) -> void:
	var no: Node3D = p.no
	p.t -= dt
	var noite := _noite()
	if noite:
		# dorme na beira, perto do ninho (se ainda não há ninho, na beira norte)
		var dorme: Vector2 = ninho_pos + Vector2(.9 + fposmod(float(p.fase), 3.0) * .45, .8)
		p.nadando = false
		var r := _mover(p, dorme, 1.0, dt, true)
		var y: float = jogo.altura_chao(p.x, p.z)
		no.position = Vector3(p.x, y, p.z)
		no.rotation.y = float(p.f)
		(no.get_node("Pescoco") as Node3D).rotation.x = .9
		return
	(no.get_node("Pescoco") as Node3D).rotation.x = 0.0
	if not bool(p.nadando):
		# de manhã volta para a água
		var entra := _ponto_agua(.5)
		p.alvo = entra
		p.nadando = true
	if p.t <= 0.0:
		p.alvo = _ponto_agua(.75)
		p.t = rng.randf_range(4.0, 10.0)
		if rng.randf() < .25:
			grasnou.emit()
	var r2 := _mover(p, p.alvo, .5, dt, true)
	var andando := r2 > .05
	var yy: float = jogo.altura_chao(p.x, p.z)
	# na água o pato boia na superfície; fora dela, no chão
	var na_agua := Vector2((p.x - ACUDE.x) / ACUDE_R.x, (p.z - ACUDE.y) / ACUDE_R.y).length() < 1.0
	no.position = Vector3(p.x, agua_y - .07 + sin(tm * 2.0 + p.fase) * .01 if na_agua else yy, p.z)
	no.rotation.y = float(p.f)
	no.rotation.z = sin(tm * 3.0 + p.fase) * .03 if andando else 0.0

# ---------------------------------------------------------------- modelos
func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .9
	return m

func _esf(pai: Node3D, raio: float, cor: Color, pos: Vector3, esc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = 12
	e.rings = 6
	mi.mesh = e
	mi.material_override = _mat(cor)
	mi.position = pos
	mi.scale = esc
	pai.add_child(mi)
	return mi

func _cx(pai: Node3D, tam: Vector3, cor: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = _mat(cor)
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi

## Gato malhado laranja de peito branco: corpo comprido, cabeça com orelhas, cauda erguida.
func _modelo_gato() -> Node3D:
	var r := Node3D.new()
	var corpo := Node3D.new()
	corpo.name = "Corpo"
	r.add_child(corpo)
	var lar := Color("#d98a3d")
	_esf(corpo, .17, lar, Vector3(0, .24, 0), Vector3(1.0, .85, 1.7))
	_esf(corpo, .12, Color("#f3ead8"), Vector3(.2, .2, 0), Vector3(.8, .9, .8))   # peito
	var cab := Node3D.new()
	cab.name = "Cabeca"
	cab.position = Vector3(.3, .3, 0)
	corpo.add_child(cab)
	_esf(cab, .12, lar, Vector3.ZERO)
	_esf(cab, .05, Color("#f3ead8"), Vector3(.09, -.03, 0), Vector3(1.0, .8, 1.2))   # focinho
	for lado in [1.0, -1.0]:
		_cx(cab, Vector3(.05, .09, .04), lar, Vector3(-.01, .12, lado * .08), Vector3(lado * .25, 0, 0))
		_esf(cab, .018, Color("#2b2118"), Vector3(.1, .03, lado * .05))
	for lx in [.14, -.16]:
		for lz in [.07, -.07]:
			_cx(corpo, Vector3(.06, .2, .06), lar, Vector3(lx, .1, lz))
	var cauda := Node3D.new()
	cauda.name = "Cauda"
	cauda.position = Vector3(-.28, .27, 0)
	corpo.add_child(cauda)
	_cx(cauda, Vector3(.05, .34, .05), Color("#b9722f"), Vector3(-.02, .16, 0), Vector3(0, 0, .25))
	r.scale = Vector3.ONE * 1.5
	return r

func _modelo_rato() -> Node3D:
	var r := Node3D.new()
	_esf(r, .06, Color("#6e6a66"), Vector3(0, .06, 0), Vector3(1.6, 1.0, 1.0))
	_esf(r, .035, Color("#6e6a66"), Vector3(.1, .06, 0))
	_cx(r, Vector3(.14, .012, .012), Color("#c99a98"), Vector3(-.16, .05, 0))
	r.scale = Vector3.ONE * 1.6
	return r

## Pato: corpo marrom-claro, cabeça verde com bico laranja, pescoço que se curva.
func _modelo_pato() -> Node3D:
	var r := Node3D.new()
	_esf(r, .2, Color("#a98c64"), Vector3(0, .18, 0), Vector3(1.4, .85, 1.0))
	_esf(r, .1, Color("#8f7650"), Vector3(-.2, .26, 0), Vector3(1.3, .5, 1.1))   # cauda
	for lado in [1.0, -1.0]:
		_esf(r, .13, Color("#8f7650"), Vector3(-.03, .24, lado * .15), Vector3(1.3, .5, .35))   # asa
	var pesc := Node3D.new()
	pesc.name = "Pescoco"
	pesc.position = Vector3(.22, .25, 0)
	r.add_child(pesc)
	_cx(pesc, Vector3(.07, .2, .07), Color("#f3ead8"), Vector3(.02, .1, 0))
	_esf(pesc, .075, Color("#2f6e4a"), Vector3(.04, .24, 0))
	_cx(pesc, Vector3(.1, .03, .06), Color("#e8903a"), Vector3(.14, .22, 0))
	_esf(pesc, .014, Color("#1a1a1a"), Vector3(.09, .27, .05))
	_esf(pesc, .014, Color("#1a1a1a"), Vector3(.09, .27, -.05))
	r.scale = Vector3.ONE * 1.6
	return r

func _modelo_ninho() -> Node3D:
	var r := Node3D.new()
	var anel := TorusMesh.new()
	anel.inner_radius = .26
	anel.outer_radius = .46
	var mi := MeshInstance3D.new()
	mi.mesh = anel
	mi.material_override = _mat(Color("#cdb06a"))
	mi.position.y = .06
	mi.scale = Vector3(1, .5, 1)
	r.add_child(mi)
	_cx(r, Vector3(.7, .04, .7), Color("#d9c283"), Vector3(0, .03, 0))
	_ovos_nos = []
	for i in NINHO_MAX:
		var a := float(i) / NINHO_MAX * TAU
		var o := _esf(r, .07, Color("#e7efe3"), Vector3(cos(a) * .17, .1, sin(a) * .17), Vector3(.8, 1.0, .8))
		_ovos_nos.append(o)
	return r

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	var d := {"ovos": ovos, "acum": snappedf(acum_ovos, .01), "patos": patos.size(), "cafune": cafuneado}
	if not gato.is_empty():
		d["gato"] = {"x": snappedf(float(gato.x), .01), "z": snappedf(float(gato.z), .01)}
	return d

func restaurar(d: Dictionary) -> void:
	if not gato.is_empty():
		(gato.no as Node).queue_free()
	for p in patos:
		(p.no as Node).queue_free()
	if ninho != null:
		ninho.queue_free()
		ninho = null
	gato = {}
	patos = []
	_ovos_nos = []
	ovos = int(d.get("ovos", 0))
	acum_ovos = float(d.get("acum", 0.0))
	cafuneado = bool(d.get("cafune", false))
	if d.get("gato") is Dictionary:
		var g: Dictionary = d.gato
		_criar_gato(float(g.get("x", DEPOSITO.x + 1.5)), float(g.get("z", DEPOSITO.y + 1.0)))
	for i in mini(int(d.get("patos", 0)), MAX_PATOS):
		_criar_pato()
	_mostrar_ovos()
