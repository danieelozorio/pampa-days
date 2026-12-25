extends Node3D
## Abelhas e mel. Compra-se a colmeia na caixa de remessa (aba Bichos, até 3, 500 pilas cada); ela
## aparece num dos lugares do apiário (APIARIO_*), perto de onde há mais flores. Cada manhã a colmeia
## faz mel conforme a estação e as flores num raio de 14 m (verão 3, primavera 2,5, outono 1,5, inverno
## nenhum; chuva ontem rende a metade). F na colmeia pega os potes de mel (item "mel").
## De dia, sem chuva, as abelhas voam da colmeia até as flores e voltam: 6 por colmeia no verão, 5 na
## primavera, 3 no outono, nenhuma no inverno. Quem corre perto da colmeia (a menos de 3 m) as deixa
## zangadas: elas giram rápido em volta da caixa. Só são simuladas com o Juca a menos de 28 m.

const PRECO := 500
const MAX := 3
const POTES_MAX := 5
const RAIO_FLORES := 14.0
const POR_ESTACAO := [3.0, 1.5, 0.0, 2.5]   # mel por dia: verão, outono, inverno, primavera
const ABELHAS := [6, 3, 0, 5]                # abelhas voando por colmeia
const LONGE := 28.0

var jogo: Node
var colmeias: Array = []      # {no, x, z, pronto, acum, abelhas: [{no, estado, t, alvo, fase}], zangada}
var comprados := 0
var _lugares: Array[Vector2] = []
var rng := RandomNumberGenerator.new()

func iniciar(j: Node) -> void:
	jogo = j
	rng.seed = 99

# ---------------------------------------------------------------- lugares do apiário
## Até MAX pontos livres, perto de aglomerados de flores, longe uns dos outros (10 m) e da casa.
func lugares() -> Array[Vector2]:
	if not _lugares.is_empty():
		return _lugares
	var flores: Array = jogo.borboletas.flores
	var pontuados: Array = []
	for f in flores:
		var n := 0
		for g in flores:
			if f.distance_to(g) < 6.0:
				n += 1
		pontuados.append([n, f])
	pontuados.sort_custom(func(a, b): return a[0] > b[0])
	for p in pontuados:
		var f: Vector2 = p[1]
		for desl in [Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]:
			var q: Vector2 = f + desl
			if _livre(q) and not _lugares.any(func(o): return o.distance_to(q) < 10.0):
				_lugares.append(q)
				break
		if _lugares.size() >= MAX:
			break
	while _lugares.size() < MAX:
		_lugares.append(Vector2(21.7 + 6.0 * _lugares.size(), 14.0))   # sem flores no mapa: perto da casa
	return _lugares

## Fora de lavoura, horta e canteiro (as flores do mapa incluem tomate e repolho da horta).
func _fora_da_roca(q: Vector2) -> bool:
	for l in jogo.mapa.lavouras:
		var r: Array = l.r
		if q.x > r[0] - 1.5 and q.x < r[0] + r[2] + 1.5 and q.y > r[1] - 1.5 and q.y < r[1] + r[3] + 1.5:
			return false
	for z in jogo.mapa.zones:
		if z.nome in ["Horta da mãe", "Casa", "Galinheiro", "Chiqueiro", "Celeiro", "Estábulo", "Galpão"]:
			var r2: Array = z.ret
			if q.x > r2[0] - 1.0 and q.x < r2[0] + r2[2] + 1.0 and q.y > r2[1] - 1.0 and q.y < r2[1] + r2[3] + 1.0:
				return false
	return true

func _livre(q: Vector2) -> bool:
	if not _fora_da_roca(q):
		return false
	for dx in [-.6, 0.0, .6]:
		for dz in [-.6, 0.0, .6]:
			if jogo.hit(q.x + dx, q.y + dz):
				return false
	return q.x > 2.0 and q.y > 2.0

# ---------------------------------------------------------------- compra e colmeias
func pode_comprar() -> String:
	if comprados >= MAX:
		return "O apiário já tem %d colmeias." % MAX
	if jogo.pilas < PRECO:
		return "Faltam %d pilas." % (PRECO - jogo.pilas)
	return ""

func comprar() -> String:
	var erro := pode_comprar()
	if erro != "":
		return erro
	jogo.pilas -= PRECO
	_nova()
	jogo.salvar()
	var p: Vector2 = lugares()[comprados - 1]
	return "A colmeia %d está no apiário, perto das flores (%s). Dá mel todo dia, menos no inverno." % [comprados, _onde(p)]

func _onde(p: Vector2) -> String:
	var z: Array = jogo.zona_em(p.x, p.y)
	return String(z[0]).to_lower() if not z.is_empty() else "no sítio"

func _nova(pronto := 0, acum := 0.0) -> Dictionary:
	var p: Vector2 = lugares()[comprados]
	comprados += 1
	var no := _modelo()
	no.position = Vector3(p.x, jogo.altura_chao(p.x, p.y), p.y)
	no.rotation.y = rng.randf_range(-.4, .4)
	add_child(no)
	Contorno.aplicar(no, 1.0)
	var sinal := _sinal()
	sinal.position = Vector3(p.x, jogo.altura_chao(p.x, p.y) + 1.9, p.y)
	sinal.visible = false
	add_child(sinal)
	var c := {"no": no, "sinal": sinal, "x": p.x, "z": p.y, "pronto": pronto, "acum": acum, "abelhas": [], "zangada": 0.0}
	for k in 6:
		var b := _abelha()
		b.visible = false
		add_child(b)
		c.abelhas.append({"no": b, "estado": "dentro", "t": rng.randf_range(0.0, 4.0), "alvo": Vector2(p.x, p.y), "fase": rng.randf() * 6.0, "pos": Vector3(p.x, 0, p.y)})
	colmeias.append(c)
	return c

func colmeia_perto(x: float, z: float) -> Dictionary:
	for c in colmeias:
		if Vector2(c.x - x, c.z - z).length() < 1.5:
			return c
	return {}

## F na colmeia: pega o mel pronto. Devolve true se o F foi usado aqui.
func usar() -> bool:
	var fx := cos(float(jogo.pl.f)) * .45
	var fz := -sin(float(jogo.pl.f)) * .45
	var c := colmeia_perto(jogo.pl.x + fx, jogo.pl.z + fz)
	if c.is_empty():
		return false
	if int(c.pronto) <= 0:
		var est: int = Calendario.estacao_idx(jogo.dia)
		jogo.hud.aviso("Sem mel pronto. " + ("No inverno as abelhas ficam quietas na colmeia." if est == 2 else "Elas fazem um pouco por dia, conforme as flores."))
		return true
	var n := int(c.pronto)
	if jogo.guardar("mel", n):
		c.pronto = 0
		jogo.hud.aviso("Você pegou %d pote%s de mel." % [n, "" if n == 1 else "s"])
		jogo.salvar()
	else:
		jogo.hud.aviso("A mochila está cheia: abra uma vaga para pegar o mel.")
	return true

# ---------------------------------------------------------------- dia a dia
func flores_perto(c: Dictionary) -> int:
	var n := 0
	for f in jogo.borboletas.flores:
		if Vector2(c.x, c.z).distance_to(f) <= RAIO_FLORES:
			n += 1
	return n

## De manhã: cada colmeia soma o mel do dia. Devolve linhas para o resumo da manhã.
func nova_manha() -> Array:
	var linhas: Array = []
	var est: int = Calendario.estacao_idx(jogo.dia)
	for c in colmeias:
		var base: float = POR_ESTACAO[est]
		var fator := clampf(float(flores_perto(c)) / 12.0, .3, 1.5)
		c.acum += base * fator * (.5 if jogo.choveu_ontem else 1.0)
		var inteiro := int(c.acum)
		c.acum -= inteiro
		c.pronto = mini(POTES_MAX, int(c.pronto) + inteiro)
	var prontos := 0
	for c in colmeias:
		prontos += int(c.pronto)
	if prontos > 0:
		linhas.append("Mel pronto nas colmeias: %d pote%s." % [prontos, "" if prontos == 1 else "s"])
	return linhas

func _voando() -> bool:
	if jogo.chuva or jogo.interiores.dentro != "" or jogo.lugares.ativo != "":
		return false
	var h: float = fmod(jogo.clock_m / 60.0, 24.0)
	var np: Vector2 = Calendario.nascer_por(jogo.dia)
	return h > np.x + 1.0 and h < np.y - 1.0

func atualizar(dt: float, tm: float) -> void:
	if colmeias.is_empty():
		return
	var jp := Vector2(jogo.pl.x, jogo.pl.z)
	var quer: int = ABELHAS[Calendario.estacao_idx(jogo.dia)] if _voando() else 0
	for c in colmeias:
		var perto := Vector2(c.x, c.z).distance_to(jp) < LONGE
		var fora_: bool = jogo.interiores.dentro == "" and jogo.lugares.ativo == ""
		(c.no as Node3D).visible = fora_
		var sn: Node3D = c.sinal
		sn.visible = fora_ and int(c.pronto) > 0
		sn.position.y = jogo.altura_chao(c.x, c.z) + 1.9 + sin(tm * 2.2 + c.x) * .1
		sn.rotation.y = tm * 1.2
		var corre: bool = jogo.correndo and Vector2(c.x, c.z).distance_to(jp) < 3.0
		c.zangada = 3.0 if corre else maxf(0.0, float(c.zangada) - dt)
		for i in c.abelhas.size():
			var b: Dictionary = c.abelhas[i]
			var no: Node3D = b.no
			if not perto or i >= quer:
				no.visible = false
				b.estado = "dentro"
				continue
			_abelha_passo(c, b, dt, tm)

func _abelha_passo(c: Dictionary, b: Dictionary, dt: float, tm: float) -> void:
	var no: Node3D = b.no
	var base := Vector3(c.x, jogo.altura_chao(c.x, c.z) + .55, c.z)
	b.t -= dt
	if c.zangada > 0.0:
		# zangadas: giram rápido em volta da colmeia
		b.estado = "zangada"
		var a: float = tm * 6.0 + b.fase
		no.visible = true
		no.position = base + Vector3(cos(a) * .9, .6 + sin(a * 2.0) * .25, sin(a) * .9)
		return
	match b.estado:
		"dentro", "zangada":
			if b.t <= 0.0:
				b.estado = "ida"
				b.t = 0.0
				b.alvo = _flor_para(c)
				b["pos"] = base
				no.visible = true
		"ida":
			var alvo3 := Vector3(b.alvo.x, jogo.altura_chao(b.alvo.x, b.alvo.y) + .45, b.alvo.y)
			var dir: Vector3 = alvo3 - b.pos
			var d := dir.length()
			if d < .15:
				b.estado = "flor"
				b.t = rng.randf_range(1.0, 2.5)
			else:
				b.pos += dir / d * 2.2 * dt
		"flor":
			if b.t <= 0.0:
				b.estado = "volta"
		"volta":
			var dir2: Vector3 = base - b.pos
			var d2 := dir2.length()
			if d2 < .2:
				b.estado = "dentro"
				b.t = rng.randf_range(2.0, 7.0)
				no.visible = false
				return
			b.pos += dir2 / d2 * 2.2 * dt
	_bater(no, tm, b.fase)
	no.position = b.pos + Vector3(sin(tm * 9.0 + b.fase) * .05, sin(tm * 14.0 + b.fase) * .04, cos(tm * 8.0 + b.fase) * .05)

func _bater(no: Node3D, tm: float, fase: float) -> void:
	var f := sin(tm * 60.0 + fase) * .5
	var ae := no.get_node_or_null("AsaE") as Node3D
	var ad := no.get_node_or_null("AsaD") as Node3D
	if ae:
		ae.rotation.x = .5 + f
	if ad:
		ad.rotation.x = -.5 - f

func _flor_para(c: Dictionary) -> Vector2:
	var perto: Array = []
	for f in jogo.borboletas.flores:
		if Vector2(c.x, c.z).distance_to(f) <= RAIO_FLORES:
			perto.append(f)
	if perto.is_empty():
		return Vector2(c.x + rng.randf_range(-3, 3), c.z + rng.randf_range(-3, 3))
	return perto[rng.randi() % perto.size()]

# ---------------------------------------------------------------- modelos
func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .9
	return m

func _caixa(pai: Node3D, tam: Vector3, cor: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = _mat(cor)
	mi.position = pos
	pai.add_child(mi)
	return mi

## Colmeia de caixas empilhadas (estilo Langstroth), em cima de quatro pés: caixas pintadas em
## cores diferentes, frestas entre elas, entrada com prancha de pouso, telhado de duas águas e pedra em cima.
func _modelo() -> Node3D:
	var r := Node3D.new()
	for dx in [-.28, .28]:
		for dz in [-.22, .22]:
			_caixa(r, Vector3(.08, .3, .08), Color("#6b4a2b"), Vector3(dx, .15, dz))
	_caixa(r, Vector3(.78, .06, .66), Color("#7a5a38"), Vector3(0, .33, 0))      # base
	_caixa(r, Vector3(.7, .3, .54), Color("#f2e6bd"), Vector3(0, .51, 0))        # ninho (creme)
	_caixa(r, Vector3(.72, .025, .56), Color("#4a3a28"), Vector3(0, .665, 0))    # fresta
	_caixa(r, Vector3(.7, .26, .54), Color("#e0a93c"), Vector3(0, .81, 0))       # melgueira (amarela)
	_caixa(r, Vector3(.72, .025, .56), Color("#4a3a28"), Vector3(0, .955, 0))
	_caixa(r, Vector3(.7, .2, .54), Color("#4f86b8"), Vector3(0, 1.07, 0))       # segunda melgueira (azul)
	for k in 2:   # alças nas laterais
		for lado in [-1.0, 1.0]:
			_caixa(r, Vector3(.2, .03, .03), Color("#3a2a1c"), Vector3(0, .5 + k * .56, lado * .285))
	for lado in [-1.0, 1.0]:   # telhado de duas águas
		var t := _caixa(r, Vector3(.78, .04, .38), Color("#9a948a"), Vector3(0, 1.26, lado * .15))
		t.rotation.x = -lado * .35
	_caixa(r, Vector3(.8, .04, .06), Color("#7d786f"), Vector3(0, 1.33, 0))      # cumeeira
	_caixa(r, Vector3(.16, .08, .12), Color("#8a8a86"), Vector3(0, 1.38, 0))     # pedra em cima
	_caixa(r, Vector3(.42, .05, .03), Color("#1e1610"), Vector3(0, .43, .275))   # entrada escura
	_caixa(r, Vector3(.52, .03, .18), Color("#8a6a42"), Vector3(0, .37, .38))    # prancha de pouso
	_caixa(r, Vector3(.14, .06, .02), Color("#c9a24a"), Vector3(.22, .56, .275)) # plaquinha
	return r

## Potinho de mel que boia em cima da colmeia quando há mel para colher.
func _sinal() -> Node3D:
	var r := Node3D.new()
	var pote := CylinderMesh.new()
	pote.top_radius = .17; pote.bottom_radius = .17; pote.height = .3
	var mi := MeshInstance3D.new()
	mi.mesh = pote
	var m := _mat(Color("#e8a21e"))
	m.emission_enabled = true
	m.emission = Color("#f0b030")
	m.emission_energy_multiplier = .5
	mi.material_override = m
	mi.position.y = .15
	r.add_child(mi)
	var tampa := CylinderMesh.new()
	tampa.top_radius = .18; tampa.bottom_radius = .18; tampa.height = .07
	var mt := MeshInstance3D.new()
	mt.mesh = tampa
	mt.material_override = _mat(Color("#7a5a38"))
	mt.position.y = .33
	r.add_child(mt)
	var rot := CylinderMesh.new()
	rot.top_radius = .172; rot.bottom_radius = .172; rot.height = .13
	var mr := MeshInstance3D.new()
	mr.mesh = rot
	mr.material_override = _mat(Color("#f6ecc8"))
	mr.position.y = .15
	r.add_child(mr)
	return r

func _abelha() -> Node3D:
	var r := Node3D.new()
	var corpo := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = .05
	e.height = .1
	e.radial_segments = 10
	e.rings = 6
	corpo.mesh = e
	corpo.material_override = _mat(Color("#f0b81c"))
	corpo.scale = Vector3(1.4, 1.0, 1.0)
	r.add_child(corpo)
	for dx in [-.03, .015]:   # listras pretas
		var lista := MeshInstance3D.new()
		var f := CylinderMesh.new()
		f.top_radius = .049; f.bottom_radius = .049; f.height = .014
		lista.mesh = f
		lista.material_override = _mat(Color("#2b2118"))
		lista.rotation.z = PI / 2
		lista.position = Vector3(dx, 0, 0)
		lista.scale = Vector3(1.0, 1.0, 1.0)
		r.add_child(lista)
	var cab := MeshInstance3D.new()
	var h := SphereMesh.new()
	h.radius = .034; h.height = .068
	cab.mesh = h
	cab.material_override = _mat(Color("#2b2118"))
	cab.position = Vector3(.08, 0, 0)
	r.add_child(cab)
	for lado in [1.0, -1.0]:
		var asa := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(.075, .006, .05)
		asa.mesh = q
		var ma := StandardMaterial3D.new()
		ma.albedo_color = Color(.95, .98, 1.0, .75)
		ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ma.cull_mode = BaseMaterial3D.CULL_DISABLED
		asa.material_override = ma
		asa.position = Vector3(-.01, .055, lado * .07)
		asa.rotation.x = lado * .5
		asa.name = "Asa" + ("E" if lado > 0 else "D")
		r.add_child(asa)
	r.scale = Vector3.ONE * 2.7   # exagerada: a câmera é alta
	return r

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	var l: Array = []
	for c in colmeias:
		l.append({"pronto": int(c.pronto), "acum": snappedf(float(c.acum), .01)})
	return {"colmeias": l}

func restaurar(d: Dictionary) -> void:
	for c in colmeias:
		(c.no as Node).queue_free()
		(c.sinal as Node).queue_free()
		for b in c.abelhas:
			(b.no as Node).queue_free()
	colmeias = []
	comprados = 0
	var l: Array = d.get("colmeias", []) if d.get("colmeias") is Array else []
	for x in l:
		if comprados >= MAX:
			break
		_nova(int(x.get("pronto", 0)), float(x.get("acum", 0.0)))
