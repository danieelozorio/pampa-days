class_name Mina
extends RefCounted
## A mina ao lado das Ruínas das Missões. Cada andar é uma sala de interiores.gd (id "mina"),
## sorteada de novo a cada dia: pedras, veios de argila e de cobre para quebrar com a picareta,
## a escada para o andar de baixo e, no fim, o elevador. Quanto mais fundo, mais cobre.
## Por enquanto vai até o andar MAX_ANDAR; o plano dos 20 andares está em projeto/LEIAME.md.
## O que fica salvo: o andar mais fundo, onde o Juca está e as rochas já quebradas hoje (atividades.gd).
## Teste: ferramentas/teste_mina.gd.

const W := 18.0
const D := 11.0
const MAX_ANDAR := 5
const ELEVADOR_A := 5            # andar com elevador (de 5 em 5)
const PORTA := [7.8, 10.2]       # vão da parede sul, só no andar 1
const ESCADA_CIMA := Vector2(2.6, 1.7)
const ESCADA_BAIXO := Vector2(15.2, 2.0)
const ELEVADOR := Vector2(15.4, 8.7)
const CHEGADA := Vector2(3.4, 3.5)       # onde o Juca aparece ao descer
const SAIDA_BAIXO := Vector2(14.2, 3.6)  # onde aparece ao subir
## A porta no mapa das Missões (lugares.gd e atividades.gd usam).
const PORTA_FORA := Vector2(59.0, 53.4)
const CENTRO_FORA := Vector2(59.0, 50.6)
const INFO := {"nome": "Mina do Pampa", "descricao": "Uma boca de pedra na encosta, com escora de madeira e um lampião aceso.",
	"no_jogo": "Quebrar pedra, argila e cobre. Quanto mais fundo, melhor o achado"}
## Chance de cada rocha por andar: [pedra, argila, cobre].
const SORTE := [[80, 20, 0], [60, 30, 10], [45, 25, 30], [35, 20, 45], [30, 15, 55]]
const FAIXAS := ["Pedreira", "Pedreira", "Pedreira", "Pedreira", "Pedreira"]
const TIPOS := {
	"pedra": {"nome": "Pedra da mina", "golpes": 2, "item": "pedra", "n": [2, 3], "texto": "Rocha dura. Dá pedra para as obras."},
	"argila": {"nome": "Veio de argila", "golpes": 2, "item": "argila", "n": [2, 3], "texto": "Terra vermelha e macia, boa para tijolo."},
	"cobre": {"nome": "Veio de cobre", "golpes": 3, "item": "cobre", "n": [1, 2], "texto": "Pontinhos verdes e alaranjados na pedra: é cobre."},
}

var jogo: Node
var andar := 0            # 0 = fora da mina
var fundo := 0            # o andar mais fundo a que o Juca já chegou
var quebradas := {}       # "andar:i" -> true (hoje)
var golpes := {}          # "andar:i" -> golpes dados (hoje)
var pos_salva: Array = []  # [x, z, ângulo] dentro da sala, do jogo salvo
var _cache := {}

# ---------------------------------------------------------------- estado
func nova_manha() -> void:
	quebradas.clear()
	golpes.clear()
	_cache.clear()

func coletar() -> Dictionary:
	var pos := []
	if andar > 0 and jogo.interiores.dentro == "mina":
		var o: Vector2 = jogo.interiores.origem("mina")
		pos = [snappedf(jogo.pl.x - o.x, .01), snappedf(jogo.pl.z - o.y, .01), snappedf(jogo.pl.f, .01)]
	return {"fundo": fundo, "andar": andar if jogo.interiores.dentro == "mina" else 0, "pos": pos,
		"quebradas": quebradas.keys(), "golpes": golpes}

func restaurar(d: Dictionary) -> void:
	fundo = clampi(int(d.get("fundo", 0)), 0, MAX_ANDAR)
	quebradas.clear()
	for k in d.get("quebradas", []):
		quebradas[str(k)] = true
	golpes = {}
	for k in d.get("golpes", {}):
		golpes[str(k)] = int(d.golpes[k])
	andar = clampi(int(d.get("andar", 0)), 0, MAX_ANDAR)
	pos_salva = d.get("pos", [])
	_cache.clear()

## Depois de carregar: volta para dentro da mina, no mesmo andar e no mesmo lugar do andar.
func retomar() -> void:
	var pos := pos_salva
	if andar < 1 or jogo.lugares.ativo != "missoes":
		andar = 0
		return
	var a := andar
	jogo.interiores.entrar("mina", true)
	if a > 1:
		andar = a
		jogo.interiores._montar("mina")
	var o: Vector2 = jogo.interiores.origem("mina")
	if pos.size() >= 3 and float(pos[0]) > .6 and float(pos[0]) < W - .6 and float(pos[1]) > .6 and float(pos[1]) < D - .4 and absf(float(pos[2])) < 1000.0:
		var x := float(pos[0]); var z := float(pos[1])
		if not jogo.interiores.hit(o.x + x, o.y + z):
			jogo.pl.x = o.x + x; jogo.pl.z = o.y + z; jogo.pl.f = float(pos[2])
			jogo.interiores._parar_juca()

# ---------------------------------------------------------------- o andar
## A sala do andar atual (mesmo formato de interiores.SALAS).
func dados() -> Dictionary:
	var a := maxi(andar, 1)
	var chave := "%d:%d" % [a, jogo.dia]
	if not _cache.has(chave):
		_cache[chave] = _gerar(a)
	return _cache[chave]

func _gerar(a: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = a * 7919 + int(jogo.dia) * 104729
	var fixos: Array = [CHEGADA, ESCADA_CIMA, ESCADA_BAIXO, ELEVADOR, Vector2((PORTA[0] + PORTA[1]) / 2.0, D - 1.2)]
	var rochas: Array = []
	var alvo := 9 + a
	var tent := 0
	while rochas.size() < alvo and tent < 300:
		tent += 1
		var p := Vector2(rng.randf_range(1.5, W - 1.5), rng.randf_range(1.5, D - 2.2))
		var ok := true
		for f in fixos:
			if p.distance_to(f) < 2.3:
				ok = false
		for r in rochas:
			if p.distance_to(Vector2(r.x, r.z)) < 1.5:
				ok = false
		if not ok:
			continue
		rochas.append({"x": p.x, "z": p.y})
		if not _alcanca(rochas, fixos, a):
			rochas.pop_back()
	var sorte: Array = SORTE[clampi(a - 1, 0, SORTE.size() - 1)]
	var solido: Array = []
	var coisas: Array = []
	var acoes := {}
	for i in rochas.size():
		var r: Dictionary = rochas[i]
		var sorteio := rng.randi_range(0, 99)
		r["tipo"] = "pedra" if sorteio < sorte[0] else ("argila" if sorteio < sorte[0] + sorte[1] else "cobre")
		r["giro"] = rng.randf() * TAU
		r["e"] = rng.randf_range(.8, 1.05)
		r["v"] = rng.randi_range(0, 1)
		var q: Dictionary = TIPOS[r.tipo]
		var k := "%d:%d" % [a, i]
		r["quebrada"] = quebradas.has(k)
		r["i"] = i
		if r.quebrada:
			solido.append([0.0, 0.0, 0.0, 0.0])
			coisas.append([q.nome, r.x, r.z, -1.0, q.texto, "", [0, 0, 0, 0], ""])
		else:
			solido.append([r.x - .55, r.z - .5, r.x + .55, r.z + .5])
			coisas.append([q.nome, r.x, r.z, 1.0, q.texto, "Quebrar (picareta)", [r.x - .95, r.z - .9, r.x + .95, r.z + .9], "mina:rocha:%d" % i])
	if a == 1:
		coisas.append(["Porta", (PORTA[0] + PORTA[1]) / 2.0, D - .2, .9, "A saída da mina: a luz do dia lá fora.", "Sair"])
	else:
		coisas.append(["Escada para cima", ESCADA_CIMA.x, ESCADA_CIMA.y, 1.5, "Uma escada de madeira até o andar de cima.", "Subir (F)"])
		acoes["Escada para cima"] = "mina:subir"
	if a < MAX_ANDAR:
		coisas.append(["Escada para baixo", ESCADA_BAIXO.x, ESCADA_BAIXO.y, 1.5, "Um buraco com escada de mão: dá no andar de baixo.", "Descer (F)"])
		acoes["Escada para baixo"] = "mina:descer"
	else:
		coisas.append(["Escada entulhada", ESCADA_BAIXO.x, ESCADA_BAIXO.y, 1.5, "Desmoronou. Mais fundo, só depois que a escada for reforçada.", "Só olhar"])
	if a == 1 and fundo >= ELEVADOR_A:
		coisas.append(["Elevador", ELEVADOR.x, ELEVADOR.y, 1.5, "O elevador de escora e corda desce direto ao andar %d." % ELEVADOR_A, "Descer ao andar %d (F)" % ELEVADOR_A])
		acoes["Elevador"] = "mina:elevador"
	elif a == ELEVADOR_A:
		coisas.append(["Elevador", ELEVADOR.x, ELEVADOR.y, 1.5, "Sobe direto à entrada. Já fica aberto para as próximas descidas.", "Subir à entrada (F)"])
		acoes["Elevador"] = "mina:elevador"
	return {"nome": "Mina do Pampa, andar %d" % a, "lugar": "missoes", "w": W, "d": D,
		"porta": PORTA if a == 1 else [0.0, 0.0], "zoom": 1.12, "solido": solido,
		"gente": [], "coisas": coisas, "acoes": acoes, "rochas": rochas, "andar": a,
		"descricao": "%s, andar %d. Escuro, fresco e cheio de pedra." % [FAIXAS[a - 1], a],
		"no_jogo": "Quebrar pedra, argila e cobre com a picareta"}

## Dá para ir da chegada até a escada, o elevador e a porta passando entre as rochas?
func _alcanca(rochas: Array, fixos: Array, a: int) -> bool:
	var nx := int(W * 2)
	var nz := int(D * 2)
	var bloq := PackedByteArray()
	bloq.resize(nx * nz)
	for j in nz:
		for i in nx:
			var c := Vector2((i + .5) * .5, (j + .5) * .5)
			for r in rochas:
				if absf(c.x - r.x) < .9 and absf(c.y - r.z) < .85:
					bloq[j * nx + i] = 1
					break
	var origem := Vector2i(int(CHEGADA.x * 2), int(CHEGADA.y * 2))
	var visto := PackedByteArray()
	visto.resize(nx * nz)
	var fila: Array = [origem]
	visto[origem.y * nx + origem.x] = 1
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dd
			if n.x < 1 or n.y < 1 or n.x >= nx - 1 or n.y >= nz - 1 or visto[n.y * nx + n.x] == 1 or bloq[n.y * nx + n.x] == 1:
				continue
			visto[n.y * nx + n.x] = 1
			fila.append(n)
	for f in [ESCADA_BAIXO, ELEVADOR, ESCADA_CIMA, Vector2((PORTA[0] + PORTA[1]) / 2.0, D - 1.0)]:
		if visto[int(f.y * 2) * nx + int(f.x * 2)] == 0:
			return false
	return true

# ---------------------------------------------------------------- o que o F faz
## "rocha:3", "descer", "subir" ou "elevador". Devolve true se usou.
func agir(codigo: String) -> bool:
	var p := codigo.split(":")
	match p[0]:
		"rocha":
			_golpear(int(p[1]))
		"descer":
			if andar < MAX_ANDAR:
				ir_para(andar + 1, true)
		"subir":
			if andar > 1:
				ir_para(andar - 1, false)
		"elevador":
			ir_para(ELEVADOR_A if andar == 1 else 1, true)
		_:
			return false
	return true

func _golpear(i: int) -> void:
	var d := dados()
	var r: Dictionary = d.rochas[i]
	var k := "%d:%d" % [andar, i]
	if r.quebrada:
		return
	var q: Dictionary = TIPOS[r.tipo]
	var it = jogo.mochila[jogo.sel]
	if it == null or it.id != "picareta":
		var vaga: int = jogo._vaga_de("picareta")
		jogo.hud.aviso("Para quebrar %s use a picareta%s." % [q.nome.to_lower(), (" (tecla %d)" % ((vaga + 1) % 10)) if vaga >= 0 else ""])
		return
	if not jogo.cabe(q.item):
		jogo.hud.aviso("A mochila está cheia.")
		return
	var total := maxi(1, int(q.golpes) - (jogo.nivel_ferr("picareta") - 1))
	jogo._acao("golpe", "Picareta", func():
		golpes[k] = int(golpes.get(k, 0)) + 1
		if int(golpes[k]) >= total:
			_quebrou(i, q)
		else:
			_encolher(i, 1.0 - .13 * float(golpes[k]))
			var f: int = total - int(golpes[k])
			jogo.hud.aviso("%s: mais %d golpe%s." % [q.nome, f, "" if f == 1 else "s"])
		jogo.cansar("golpe"))

func _quebrou(i: int, q: Dictionary) -> void:
	var d := dados()
	var r: Dictionary = d.rochas[i]
	r.quebrada = true
	quebradas["%d:%d" % [andar, i]] = true
	d.solido[i] = [0.0, 0.0, 0.0, 0.0]
	d.coisas[i][3] = -1.0
	d.coisas[i][7] = ""
	var no: Node3D = _no_da_rocha(i)
	if no != null:
		no.visible = false
	var n: int = rng_n(q.n)
	jogo.guardar(q.item, n)
	jogo.hud.aviso("+%s" % Itens.plural(q.item, n))
	if q.item != "pedra" and randf() < .35 and jogo.cabe("pedra"):
		jogo.guardar("pedra", 1)

func rng_n(faixa: Array) -> int:
	return randi_range(int(faixa[0]), int(faixa[1]))

func _no_da_rocha(i: int) -> Node3D:
	var sala: Node3D = jogo.interiores._salas.get("mina")
	if sala == null:
		return null
	var m: Dictionary = sala.get_meta("rochas", {})
	return m.get(i)

func _encolher(i: int, f: float) -> void:
	var no := _no_da_rocha(i)
	if no != null:
		no.scale = Vector3(1.0, maxf(.35, f), 1.0)

## Troca de andar atrás da cortina. descendo: aparece na chegada; subindo: ao lado do buraco.
func ir_para(n: int, descendo: bool, imediato := false) -> void:
	var it: Node = jogo.interiores
	it._trocar(func():
		andar = n
		if n > fundo:
			fundo = n
			_cache.clear()   # o elevador aparece no andar 1
		it._montar("mina")
		var o: Vector2 = it.origem("mina")
		var p := CHEGADA if descendo else SAIDA_BAIXO
		if n == 1 and not descendo:
			p = SAIDA_BAIXO
		jogo.pl.x = o.x + p.x; jogo.pl.z = o.y + p.y; jogo.pl.f = PI / 2
		it._parar_juca()
		if descendo and n > 1:
			jogo.cansar("descer")
			jogo.hud.aviso("Andar %d" % n)
		jogo.salvar_logo(), imediato)

# ---------------------------------------------------------------- montar a sala
const ROCHA_COR := {"pedra": "#7b746c", "argila": "#b46f4c", "cobre": "#d9803f"}

static func montar(it: Node, s: Node3D) -> void:
	var m: Mina = it.jogo.atividades.mina
	var d: Dictionary = m.dados()
	var porta: Array = d.porta
	it._paredes(s, W, D, porta, "#3b332d", "#241e1a")
	_piso(it, s)
	_paredes_de_pedra(it, s)
	# escoras de madeira e lampiões
	for x in [2.0, 6.0, 12.0, 16.0]:
		it._caixa(s, x - .16, 0, .05, x + .16, 2.5, .4, "#5e3d24")
	for x in [4.0, 14.0]:
		it._caixa(s, x - 2.1, 2.25, .05, x + 2.1, 2.5, .4, "#6b4a2e")
	for x in [4.0, 9.0, 14.0]:
		_lampiao(it, s, Vector3(x, 1.7, .55))
	it._luz(s, Vector3(W * .5, 2.2, D * .55), "#ffcf9a", 11.0, 1.4, 1.4)
	# a chegada
	if d.andar > 1:
		_escada_de_mao(it, s, ESCADA_CIMA)
	if d.andar < MAX_ANDAR:
		_buraco(it, s, ESCADA_BAIXO, false)
	else:
		_buraco(it, s, ESCADA_BAIXO, true)
	for c in d.coisas:
		if c[0] == "Elevador":
			_elevador(it, s, ELEVADOR)
	if d.andar == 1:
		it._caixa(s, PORTA[0] - .35, 0, D - .02, PORTA[0] - .1, 2.1, D + .22, "#6b4a2e")
		it._caixa(s, PORTA[1] + .1, 0, D - .02, PORTA[1] + .35, 2.1, D + .22, "#6b4a2e")
	# as rochas
	var nos := {}
	for r in d.rochas:
		var no := _rocha(it, s, r)
		no.visible = not r.quebrada
		if not r.quebrada and int(m.golpes.get("%d:%d" % [d.andar, r.i], 0)) > 0:
			no.scale = Vector3(1.0, maxf(.35, 1.0 - .13 * float(m.golpes["%d:%d" % [d.andar, r.i]])), 1.0)
		nos[r.i] = no
	s.set_meta("rochas", nos)
	_enfeites(it, s, d)

static func _piso(it: Node, s: Node3D) -> void:
	var rr := FastNoiseLite.new()
	rr.seed = 7
	rr.frequency = .09
	rr.fractal_octaves = 4
	var img := rr.get_image(128, 128)
	img.adjust_bcs(.9, .4, .5)   # chão liso de pedra, sem camuflar as rochas
	img.generate_mipmaps()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = ImageTexture.create_from_image(img)
	mt.albedo_color = Color("#5c4f45")
	mt.roughness = 1.0
	mt.uv1_scale = Vector3(W / 6.0, D / 6.0, 1.0)
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, D)
	pm.material = mt
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(W / 2.0, .012, D / 2.0)
	s.add_child(mi)

## Blocos de basalto no fundo e nas laterais: a parede parece rocha de verdade.
static func _paredes_de_pedra(it: Node, s: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var L: Node = it.jogo.lugares
	var pos: Array = []
	var x := .4
	while x < W:
		pos.append(Vector3(x, 0, .15))
		x += rng.randf_range(1.0, 1.5)
	var z := 1.2
	while z < D - 1.0:
		pos.append(Vector3(.2, 0, z))
		pos.append(Vector3(W - .2, 0, z))
		z += rng.randf_range(1.0, 1.5)
	for p in pos:
		var mi := MeshInstance3D.new()
		mi.mesh = L._malha_glb("basalto_a" if rng.randi() % 2 == 0 else "basalto_b")
		mi.position = p
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3(1.0, rng.randf_range(1.2, 2.0), 1.0) * rng.randf_range(.9, 1.4) * .32
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(mi)

static func _lampiao(it: Node, s: Node3D, p: Vector3) -> void:
	it._caixa(s, p.x - .03, p.y + .12, p.z - .03, p.x + .03, p.y + .4, p.z + .03, "#2a231f")
	var luz := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .1; sm.height = .22
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffb347")
	mat.emission_enabled = true
	mat.emission = Color("#ff9a3a")
	mat.emission_energy_multiplier = 2.2
	sm.material = mat
	luz.mesh = sm
	luz.position = p
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(luz)
	it._luz(s, p + Vector3(0, .1, .5), "#ff9a45", 6.0, 2.2, 2.2)

static func _escada_de_mao(it: Node, s: Node3D, p: Vector2) -> void:
	for dx in [-.28, .28]:
		it._caixa(s, p.x + dx - .04, 0, .35, p.x + dx + .04, 2.6, .43, "#7a5433")
	for k in 7:
		it._caixa(s, p.x - .28, .25 + k * .33, .33, p.x + .28, .31 + k * .33, .41, "#8f6e4c")
	var c := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .55; cm.bottom_radius = .55; cm.height = .02
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#d8c7a0")
	mat.emission_enabled = true
	mat.emission = Color("#e8d9b0")
	mat.emission_energy_multiplier = .7
	cm.material = mat
	c.mesh = cm
	c.position = Vector3(p.x, 2.55, .6)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(c)

static func _buraco(it: Node, s: Node3D, p: Vector2, entulhado: bool) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = .85; cm.bottom_radius = .85; cm.height = .02
	cm.material = it._mat("#0c0a09", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = Vector3(p.x, .03, p.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(mi)
	for q in [[-.95, 0, .12, 1.0], [.95, 0, .12, 1.0], [0, -.95, 1.0, .12], [0, .95, 1.0, .12]]:
		it._caixa(s, p.x + q[0] - q[2] * .5, 0, p.y + q[1] - q[3] * .5, p.x + q[0] + q[2] * .5, .18, p.y + q[1] + q[3] * .5, "#6b4a2e")
	if entulhado:
		for k in 7:
			var r := MeshInstance3D.new()
			r.mesh = it.jogo.lugares._malha_glb("basalto_a" if k % 2 == 0 else "basalto_b")
			r.position = Vector3(p.x + cos(k * 2.1) * .5, .05, p.y + sin(k * 2.1) * .4)
			r.rotation.y = k * 1.3
			r.scale = Vector3.ONE * (.11 + .02 * (k % 3))
			s.add_child(r)
	else:
		for k in 4:
			it._caixa(s, p.x - .28, .02, p.y - .55 + k * .3, p.x + .28, .07, p.y - .47 + k * .3, "#8f6e4c")

static func _elevador(it: Node, s: Node3D, p: Vector2) -> void:
	it._caixa(s, p.x - 1.0, 0, p.y - .8, p.x + 1.0, .12, p.y + .8, "#8f6e4c")
	for dx in [-1.0, 1.0]:
		for dz in [-.8, .8]:
			it._caixa(s, p.x + dx - .06, .12, p.y + dz - .06, p.x + dx + .06, 1.9, p.y + dz + .06, "#5e3d24")
	it._caixa(s, p.x - 1.06, 1.85, p.y - .86, p.x + 1.06, 1.95, p.y + .86, "#6b4a2e")
	it._caixa(s, p.x - .02, 1.95, p.y - .02, p.x + .02, 2.6, p.y + .02, "#c9b48c")

static func _rocha(it: Node, s: Node3D, r: Dictionary) -> Node3D:
	var no := Node3D.new()
	no.position = Vector3(r.x, 0, r.z)
	no.rotation.y = r.giro
	var L: Node = it.jogo.lugares
	var base := MeshInstance3D.new()
	base.mesh = L._malha_glb("basalto_a" if r.v == 0 else "basalto_b")
	base.scale = Vector3.ONE * r.e * (.5 if r.tipo == "pedra" else .42)
	no.add_child(base)
	match r.tipo:
		"argila":
			var sm := SphereMesh.new()
			sm.radius = .5; sm.height = 1.0
			sm.material = it._mat("#b46f4c", 1.0)
			for k in 3:
				var mi := MeshInstance3D.new()
				mi.mesh = sm
				mi.position = Vector3(cos(k * 2.3) * .22, .16 + .05 * k, sin(k * 2.3) * .2)
				mi.scale = Vector3(.55, .32, .5) * (1.0 - .12 * k)
				no.add_child(mi)
		"cobre":
			for k in 4:
				var cr := BoxMesh.new()
				cr.size = Vector3(.1, .34 + .08 * (k % 2), .1)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color("#d9803f") if k % 2 == 0 else Color("#4fb596")
				mat.emission_enabled = true
				mat.emission = mat.albedo_color
				mat.emission_energy_multiplier = .5
				mat.roughness = .4
				cr.material = mat
				var mi := MeshInstance3D.new()
				mi.mesh = cr
				mi.position = Vector3(cos(k * 1.7) * .26, .5, sin(k * 1.7) * .22)
				mi.rotation = Vector3(.3 * sin(k), k, .35 * cos(k * 2))
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				no.add_child(mi)
	s.add_child(no)
	return no

## Pedrinhas de enfeite (não atrapalham o caminho).
static func _enfeites(it: Node, s: Node3D, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + int(d.andar)
	var L: Node = it.jogo.lugares
	for k in 14:
		var p := Vector2(rng.randf_range(.7, W - .7), rng.randf_range(.8, D - .6))
		var ok := true
		for r in d.rochas:
			if p.distance_to(Vector2(r.x, r.z)) < 1.0:
				ok = false
		if p.distance_to(Vector2((PORTA[0] + PORTA[1]) / 2.0, D - .6)) < 1.4 or p.distance_to(ESCADA_BAIXO) < 1.3 or p.distance_to(CHEGADA) < 1.0:
			ok = false
		if not ok:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = L._malha_glb("basalto_a" if k % 2 == 0 else "basalto_b")
		mi.position = Vector3(p.x, 0, p.y)
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3.ONE * rng.randf_range(.03, .06)
		s.add_child(mi)

# ---------------------------------------------------------------- entrada, no mapa das Missões
## As células de meio metro que a boca da mina ocupa em lugares.cel (largura W do lugar em metros).
static func bloquear_entrada(cel: PackedByteArray, largura: int) -> void:
	var n := largura * 2
	for j in range(int((CENTRO_FORA.y - 1.3) * 2), int((CENTRO_FORA.y + 1.5) * 2)):
		for i in range(int((CENTRO_FORA.x - 2.5) * 2), int((CENTRO_FORA.x + 2.5) * 2)):
			cel[j * n + i] = 1

## Tira as plantas que ficariam em cima ou na frente da boca da mina (lista x, z, giro, escala).
static func limpar_plantas(plantas: Dictionary) -> void:
	for nome in plantas:
		var l: Array = plantas[nome]
		var nova: Array = []
		for i in range(0, l.size(), 4):
			if absf(float(l[i]) - CENTRO_FORA.x) < 4.8 and float(l[i + 1]) > CENTRO_FORA.y - 3.0 and float(l[i + 1]) < CENTRO_FORA.y + 6.5:
				continue
			nova.append_array(l.slice(i, i + 4))
		plantas[nome] = nova

## A boca da mina: morrote de basalto, escora de madeira, lampião e a placa.
static func montar_entrada(it: Node, no: Node3D, p: Dictionary) -> void:
	var L: Node = it
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var c := CENTRO_FORA
	var blocos := [[-2.2, -.4, 1.5], [-1.2, -.9, 2.1], [0.0, -1.0, 2.5], [1.3, -.9, 2.0], [2.3, -.3, 1.5], [-2.4, .6, 1.1], [2.5, .7, 1.1],
		[-1.0, -.3, 1.8], [1.0, -.4, 1.8], [0.0, -.2, 1.6]]
	for k in blocos.size():
		var b: Array = blocos[k]
		var mi := MeshInstance3D.new()
		mi.mesh = L._malha_glb("basalto_a" if k % 2 == 0 else "basalto_b")
		mi.position = Vector3(c.x + b[0], 0, c.y + b[1])
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3(1.0, rng.randf_range(.9, 1.25), 1.0) * (float(b[2]) * .22)
		no.add_child(mi)
	var mad := _mat_simples("#6b4a2e")
	var esc := _mat_simples("#5e3d24")
	for dx in [-1.1, 1.1]:
		_caixa_simples(no, Vector3(c.x + dx, 1.1, c.y + 1.35), Vector3(.28, 2.2, .28), esc)
	_caixa_simples(no, Vector3(c.x, 2.3, c.y + 1.35), Vector3(2.7, .26, .34), mad)
	_caixa_simples(no, Vector3(c.x, 1.0, c.y + 1.2), Vector3(1.95, 2.0, .3), _mat_simples("#0b0907"))
	var placa := _caixa_simples(no, Vector3(c.x, 2.78, c.y + 1.4), Vector3(1.5, .46, .1), mad)
	var rot := Label3D.new()
	rot.text = "MINA"
	rot.font_size = 64
	rot.pixel_size = .0075
	rot.modulate = Color("#e8d6a8")
	rot.outline_size = 6
	rot.outline_modulate = Color("#2a1a0e")
	rot.position = Vector3(0, 0, .06)
	placa.add_child(rot)
	# lampião aceso ao lado da boca
	_caixa_simples(no, Vector3(c.x - 1.55, .6, c.y + 1.4), Vector3(.08, 1.2, .08), esc)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .13; sm.height = .26
	var em := StandardMaterial3D.new()
	em.albedo_color = Color("#ffb347")
	em.emission_enabled = true
	em.emission = Color("#ff9a3a")
	em.emission_energy_multiplier = 2.4
	sm.material = em
	lamp.mesh = sm
	lamp.position = Vector3(c.x - 1.55, 1.3, c.y + 1.4)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(lamp)
	var om := OmniLight3D.new()
	om.light_color = Color("#ffc877"); om.omni_range = 6.0; om.omni_attenuation = 1.2; om.light_energy = 0.0
	om.position = Vector3(c.x - 1.55, 1.5, c.y + 1.8)
	no.add_child(om)
	p.lampadas.append(om)
	# carrinho de mão e uns montes de pedra na frente
	for k in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = L._malha_glb("basalto_a" if k % 2 == 0 else "basalto_b")
		mi.position = Vector3(c.x + 2.0 + .35 * k, 0, c.y + 1.9 + .2 * (k % 2))
		mi.rotation.y = k * 1.1
		mi.scale = Vector3.ONE * (.08 + .015 * k)
		no.add_child(mi)

static func _mat_simples(cor: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor)
	m.roughness = 1.0
	return m

static func _caixa_simples(no: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = pos
	no.add_child(mi)
	return mi
