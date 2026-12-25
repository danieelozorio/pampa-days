extends Node
## Cachorros do sítio. O Pingo é o cachorro da família, já velhinho: segue o Juca
## perto de casa. O pastor alemão chega filhote no começo do jogo e vira adulto
## quando a amizade chega a 5 corações (carinho todo dia por mais de um ano).
## Modelos do Tripo com esqueleto (blender/scripts/caes); a textura vai por cima.

const TEX := {"Pingo": "cao_pingo", "PastorFilhote": "cao_filhote", "PastorAdulto": "cao_pastor"}
## Carinho por dia. 5 corações = 1000 de amizade: 125 dias de carinho, mais que
## um ano do jogo (4 estações de 28 dias = 112 dias).
const CARINHO := 8
const CORACAO := 200
const CRESCE := 1000
## Manhã do dia em que o filhote aparece no sítio.
const DIA_CHEGADA := 3
## O jogador dá o nome do filhote no primeiro carinho (vazio = ainda sem nome).
const SEM_NOME := "Filhote"
## Modelos: Pingo 0,5 m, filhote 0,45 m, adulto 0,8 m; um pouco maiores no jogo,
## para aparecer perto do Juca (1,5 m). O filhote cresce até quase o tamanho do adulto.
const ESCALA := {"Pingo": 1.15, "PastorFilhote": 1.3, "PastorAdulto": 1.1}
const CASA_PINGO := Vector2(31.8, 7.0)
const CASA_PASTOR := Vector2(33.6, 9.2)

var jogo: Node
var caes: Array = []   # {id, nome, cena, o, anim, x, z, f, amizade, carinho, casa, ph, w, tx, tz}
static var _mats := {}

func iniciar(j: Node) -> void:
	jogo = j
	_criar("pingo", "Pingo", "Pingo", {"x": 32.6, "z": 7.4})

## O Pingo nos últimos dias do ano 1: anda devagar, sem galope (historia.gd).
func _velho() -> bool:
	return jogo.historia.fatos.has("pingo_velho")

## O cão parte (a despedida do Pingo): some do sítio e não volta ao carregar o save.
func despedir(id: String) -> void:
	for c in caes:
		if c.id == id:
			if c.o != null:
				c.o.queue_free()
			caes.erase(c)
			return

func _material(cena: String) -> StandardMaterial3D:
	if not _mats.has(cena):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/modelos/animais/%s.png" % TEX[cena])
		m.roughness = .92
		_mats[cena] = m
	return _mats[cena]

func _vestir(c: Dictionary) -> void:
	if c.o != null:
		c.o.queue_free()
	var o: Node3D = jogo._cena(c.cena)
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "SombraContato":
			continue
		(mi as MeshInstance3D).material_override = _material(c.cena)
	jogo.add_child(o)
	c.o = o
	c.anim = o.find_child("AnimationPlayer", true, false)
	_tamanho(c)

## O filhote vai crescendo aos poucos até virar adulto.
func _tamanho(c: Dictionary) -> void:
	if c.cena == "PastorFilhote":
		c.o.scale = Vector3.ONE * (ESCALA.PastorFilhote + .35 * float(c.amizade) / CRESCE)
	else:
		c.o.scale = Vector3.ONE * float(ESCALA[c.cena])

func _criar(id: String, nome: String, cena: String, d: Dictionary) -> Dictionary:
	var casa: Vector2 = CASA_PINGO if id == "pingo" else CASA_PASTOR
	var c := {"id": id, "nome": nome, "cena": cena, "o": null, "anim": null,
		"x": float(d.get("x", casa.x + 1)), "z": float(d.get("z", casa.y + .6)), "f": float(d.get("f", 0.0)),
		"amizade": int(d.get("amizade", 0)), "carinho": bool(d.get("carinho", false)),
		"casa": casa, "ph": randf() * 6, "w": 0.0, "tx": casa.x, "tz": casa.y, "ot": 0.0, "preso": 0.0, "janela": 0.0, "marco": Vector2.ZERO,
		"fica": bool(d.get("fica", false)), "pediu_nome": bool(d.get("pediu_nome", false))}
	caes.append(c)
	_vestir(c)
	return c

func pastor() -> Dictionary:
	for c in caes:
		if c.id == "pastor":
			return c
	return {}

# ---------------------------------------------------------------- andar
func atualizar(dt: float) -> void:
	if jogo.cena.ativa:
		return   # numa cena o cão fica onde a cena pôs
	for c in caes:
		_andar(c, dt)

func _andar(c: Dictionary, dt: float) -> void:
	var pl: Dictionary = jogo.pl
	var casa: Vector2 = c.casa
	var filhote: bool = c.cena == "PastorFilhote"
	var dp := Vector2(pl.x - casa.x, pl.z - casa.y).length()
	var dd := Vector2(pl.x - c.x, pl.z - c.z).length()
	# o Pingo fica perto de casa; o pastor vai mais longe atrás do Juca
	var alcance := 7.0 if c.id == "pingo" else 14.0
	var lado := -1.0 if c.id == "pingo" else 1.0
	var tem := false
	var tx := 0.0
	var tz := 0.0
	if c.fica:
		# mandado ficar: volta para perto da casinha e dá voltinhas por ali
		c.w -= dt
		if c.w <= 0:
			c.w = randf_range(3, 7)
			c.tx = casa.x + 1 + randf_range(-1.2, 1.2); c.tz = casa.y + .6 + randf_range(-.4, 1.2)
		tx = c.tx; tz = c.tz; tem = true
	elif dp < alcance and dd > 1.3:
		tx = pl.x + lado; tz = pl.z + .4; tem = true
	elif dp >= alcance:
		tx = casa.x + 1; tz = casa.y + .6; tem = true
	elif filhote:
		# filhote não para quieto: dá voltinhas perto do Juca
		c.w -= dt
		if c.w <= 0:
			c.w = randf_range(2, 5)
			c.tx = pl.x + randf_range(-1.6, 1.6); c.tz = pl.z + randf_range(-1.2, 1.4)
		tx = c.tx; tz = c.tz; tem = true
	var mv := false
	var corre := false
	if tem:
		var dx: float = tx - c.x
		var dz: float = tz - c.z
		var d := Vector2(dx, dz).length()
		if d > .15:
			corre = d > 3.0 and c.id != "pingo"
			var vel := (2.2 if _velho() else 4.0) if c.id == "pingo" else (5.5 if corre else 2.6)
			var s := minf(d, vel * dt)
			# reto para o alvo; se bater em cerca ou parede, tenta de lado (contorna)
			var base := atan2(dz, dx)
			for desvio in DESVIOS:
				var a: float = base + desvio
				var nx: float = c.x + cos(a) * s
				var nz: float = c.z + sin(a) * s
				if _cabe(nx, nz, a) and not jogo.esbarra_no_juca("cao", c.o.scale.x, c.o.rotation.y, c.x, c.z, nx, nz):
					c.x = nx; c.z = nz
					c.f = atan2(-sin(a), cos(a))
					mv = true
					break
			# quase não saiu do lugar num tempo (preso atrás de prédio ou cerca, indo e
			# voltando no canto): aparece perto do alvo
			c.janela += dt
			if c.janela >= JANELA:
				var andou := Vector2(c.x, c.z).distance_to(c.marco)
				c.preso = c.preso + c.janela if andou < .6 else 0.0
				c.janela = 0.0
				c.marco = Vector2(c.x, c.z)
				if c.preso >= PRESO_MAX:
					_reaparecer(c, tx, tz)
	var o: Node3D = c.o
	o.position = Vector3(c.x, jogo.deck_y(c.x, c.z), c.z)
	o.rotation.y += jogo._ang(c.f - o.rotation.y) * minf(1, dt * 8)
	if c.anim == null:
		return
	var nome := "parado"
	if mv:
		nome = "galope" if corre or (c.id == "pingo" and not _velho()) else "andar"
	elif sin(jogo.tm * .3 + c.ph) > .4:
		nome = "pastar"   # fareja o chão
	if c.ot > 0:
		c.ot -= dt
		if not mv:
			nome = "olhar"
	elif nome == "parado" and randf() < dt * .1 and c.anim.has_animation("olhar"):
		c.ot = c.anim.get_animation("olhar").length
		nome = "olhar"
	if c.anim.current_animation != nome:
		c.anim.play(nome, .25)

## Desvios (rad) tentados em ordem quando o caminho reto está fechado.
const DESVIOS := [0.0, 0.6, -0.6, 1.2, -1.2, 1.75, -1.75]
## A cada JANELA segundos confere se o cão andou; PRESO_MAX segundos parado querendo
## andar e ele aparece perto do alvo.
const JANELA := 1.0
const PRESO_MAX := 2.0

## O cão cabe ali (o ponto e um pouco à frente livres)?
func _cabe(x: float, z: float, a: float) -> bool:
	return not jogo.hit(x, z) and not jogo.hit(x + cos(a) * .25, z + sin(a) * .25)

## Lugar livre mais perto do alvo (em volta dele), para o cão que ficou preso.
func _reaparecer(c: Dictionary, tx: float, tz: float) -> void:
	c.preso = 0.0
	for raio in range(0, 10):
		for k in 12:
			var a := TAU * k / 12.0
			var x := tx + cos(a) * raio * .4
			var z := tz + sin(a) * raio * .4
			if _cabe(x, z, a) and jogo.dist_corpo("cao", c.o.scale.x, 0.0, x, z, jogo.pl.x, jogo.pl.z) > jogo.R_JUCA + .1:
				c.x = x; c.z = z
				return

# ---------------------------------------------------------------- carinho
func cao_perto(x: float, z: float) -> Dictionary:
	var melhor := {}
	var dm := 1.1
	for c in caes:
		var d := Vector2(c.x - x, c.z - z).length()
		if d < dm:
			dm = d; melhor = c
	return melhor

func coracoes(c: Dictionary) -> int:
	return int(c.amizade) / CORACAO

func nome_de(c: Dictionary) -> String:
	return SEM_NOME if str(c.nome) == "" else str(c.nome)

func carinho(c: Dictionary) -> void:
	# o nome é pedido uma vez só: com "Depois", o F volta a ser carinho e fica/vem
	if str(c.nome) == "" and not c.pediu_nome:
		c.pediu_nome = true
		jogo.hud.pedir_nome("Nome do filhote", "O filhote de pastor alemão ficou no sítio. Como ele vai se chamar?", func(n: String):
			c.nome = n
			jogo.hud.aviso("Agora ele se chama %s." % n)
			jogo.hud.atualizar(jogo.zona_em(jogo.pl.x, jogo.pl.z)))
		return
	if c.carinho:
		# depois do carinho do dia, o F manda ficar em casa ou chama para seguir
		seguir(c, c.fica)
		return
	jogo._acao("interagir", "", func():
		c.carinho = true
		c.amizade = mini(CRESCE, int(c.amizade) + CARINHO)
		_tamanho(c)
		jogo.bichos._soltar_coracao(c.o.position)
		jogo.hud.aviso("%s abanou o rabo." % nome_de(c)))

func ficha(c: Dictionary) -> Array:
	var txt := ""
	match c.cena:
		"Pingo":
			txt = "O Pingo, cachorro da família, já velhinho. Vai atrás do Juca por perto da casa."
		"PastorFilhote":
			if str(c.nome) == "" and not c.pediu_nome:
				return [SEM_NOME, "Filhote de pastor alemão, ainda sem nome. Cresce com carinho: vira adulto com 5 corações.", "Dar um nome (F)"]
			txt = "%s, filhote de pastor alemão. Cresce com carinho: vira adulto com 5 corações." % nome_de(c)
		_:
			txt = "%s, pastor alemão adulto. Cuida do sítio e vai atrás do Juca." % nome_de(c)
	txt += " Amizade: %d de 5 corações. %s" % [coracoes(c), "Já ganhou carinho hoje." if c.carinho else "Ainda não ganhou carinho hoje."]
	if c.fica:
		txt += " Está ficando em casa."
	var acao := "Fazer carinho (F)"
	if c.carinho:
		acao = "Chamar para seguir (F)" if c.fica else "Mandar ficar em casa (F)"
	return [nome_de(c), txt, acao]

## Manda o cão seguir o Juca (true) ou ficar em casa (false).
func seguir(c: Dictionary, sim: bool) -> void:
	c.fica = not sim
	c.w = 0.0
	jogo.hud.aviso(("%s, vem! Ele vai atrás do Juca de novo." if sim else "%s, fica! Ele volta para a casinha e espera lá.") % nome_de(c))
	jogo.hud.atualizar(jogo.zona_em(jogo.pl.x, jogo.pl.z))

## Todos os cães seguem (true) ou ficam em casa (false). Menu Jogo.
func todos_seguem(sim: bool) -> String:
	for c in caes:
		c.fica = not sim
		c.w = 0.0
	return "Os cachorros vão atrás do Juca." if sim else "Os cachorros ficam em casa (perto da casinha)."

func seguem() -> bool:
	for c in caes:
		if c.fica:
			return false
	return true

# ---------------------------------------------------------------- dia
## Virada do dia (dia já é o novo): carinho zera, o filhote chega e cresce.
func nova_manha(dia: int) -> Array:
	var linhas: Array = []
	for c in caes:
		c.carinho = false
	var p := pastor()
	if p.is_empty() and dia >= DIA_CHEGADA:
		_criar("pastor", "", "PastorFilhote", {})
		linhas.append("Um filhote de pastor alemão apareceu no sítio e não quis mais ir embora. A avó deixou ficar: chegue perto e aperte F para dar um nome a ele.")
	elif not p.is_empty() and p.cena == "PastorFilhote" and int(p.amizade) >= CRESCE:
		p.cena = "PastorAdulto"
		_vestir(p)
		linhas.append("O %s cresceu: virou um pastor alemão adulto!" % nome_de(p))
	return linhas

# ---------------------------------------------------------------- salvar
func coletar() -> Array:
	var r: Array = []
	for c in caes:
		r.append({"id": c.id, "nome": c.nome, "cena": c.cena, "x": c.x, "z": c.z, "f": c.f,
			"amizade": c.amizade, "carinho": c.carinho, "fica": c.fica, "pediu_nome": c.pediu_nome})
	return r

func restaurar(lista: Array) -> void:
	for c in caes:
		if c.o != null:
			c.o.queue_free()
	caes.clear()
	for d in lista:
		if TEX.has(str(d.get("cena", ""))):
			_criar(str(d.id), str(d.nome), str(d.cena), d)
	if (caes.is_empty() or caes[0].id != "pingo") and not jogo.historia.fatos.has("pingo"):
		var p := _criar("pingo", "Pingo", "Pingo", {"x": 32.6, "z": 7.4})
		caes.erase(p); caes.push_front(p)
