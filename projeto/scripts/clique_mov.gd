extends Node
## Andar clicando com o mouse (opção do menu Jogo, estilo jogo de ação visto de cima).
##
## Ligado: clique esquerdo no chão leva o Juca até lá, desviando de cercas, casas,
## tocos e da água pelo caminho mais curto (A* numa grade de meio metro, a mesma
## conta de colisão do teclado: main._livre). Segurando o botão, o Juca segue o
## cursor. Clique esquerdo num bicho, num cão, na porta, na caixa de remessa ou no
## depósito de trato: anda até lá e faz o mesmo que o F. Clique direito em qualquer
## lugar: anda até lá e usa o que está na mão (num quadrado da lavoura, para do lado
## dele, virado para ele). Shift corre. O teclado continua valendo e cancela o clique.
## Ligado por padrão. Desligado: arrastar o mouse na tela é o joystick de antes (main.joy).
## A escolha fica em user://controles.cfg (no navegador, IndexedDB).

const ARQ := "user://controles.cfg"
const CEL := 0.5          # lado da célula da grade do caminho (m), a mesma da colisão
const MARGEM := 4.0       # dentro: a grade cobre o Juca e o destino com essa folga (m)
const POR_QUADRO := 200   # lá fora: células da grade do mapa conferidas por quadro
const SEGURAR := 0.2      # segundos segurando o botão até o Juca seguir o cursor
const REFAZER := 0.25     # intervalo mínimo para refazer o caminho (cursor, bicho andando)
const OLHAR := 6          # quantos pontos do caminho tenta pular por quadro (atalho em linha reta)

var ligado := true   # padrão: clicar para andar (estilo Diablo); o joystick de arrastar é a outra opção
var jogo: Node
var ativo := false
var destino := Vector2.ZERO
var raio := 0.12          # chegou quando está a essa distância do destino
var alvo := {}            # {"tipo": chao|ponto|bicho|cao|quadrado, ...}; usar: chegar e apertar F
var caminho := PackedVector2Array()
var i_cam := 0
var segurando := false
var _t_seg := 0.0
var _t_ref := 0.0
var _grade: AStarGrid2D
var _reg := Rect2i()      # região da grade, em células
var _dentro := ""
## Lá fora a grade é do mapa todo e fica guardada; vai sendo preenchida aos poucos
## (POR_QUADRO por quadro) e recomeça quando a colisão muda (toco limpo, obra pronta).
var _mapa: AStarGrid2D
var _mapa_n := 0          # células já conferidas
var _mapa_chave := 0
var _chave_t := 0.0
var _preso_t := 0.0
var _preso_pos := Vector2.ZERO
var _preso_n := 0
var marca: MeshInstance3D
var _marca_mat: ShaderMaterial
var _marca_t := 0.0
var _marca_f := 0.0       # força da marca (0 a 1): acende no clique, apaga ao chegar
var _marca_onde := ""     # sala e lugar do clique: trocou de mapa, a marca some

func iniciar(j: Node) -> void:
	jogo = j
	var cfg := ConfigFile.new()
	if cfg.load(ARQ) == OK:
		ligado = bool(cfg.get_value("mouse", "clicar_andar", true))
	marca = MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.5, 1.5)
	marca.mesh = pl
	_marca_mat = ShaderMaterial.new()
	_marca_mat.shader = preload("res://assets/shaders/marca_clique.gdshader")   # sem teste de profundidade: o capim não esconde
	_marca_mat.render_priority = 1
	marca.material_override = _marca_mat
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.visible = false
	jogo.add_child(marca)

func escolher(on: bool) -> String:
	ligado = on
	cancelar()
	var cfg := ConfigFile.new()
	cfg.set_value("mouse", "clicar_andar", on)
	cfg.save(ARQ)
	return "Clique no chão para andar; segure para seguir o cursor; clique direito usa o que está na mão." if on \
		else "Andar com o teclado; arrastar o mouse na tela funciona como joystick."

func cancelar() -> void:
	ativo = false
	alvo = {}
	caminho = PackedVector2Array()
	segurando = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

## Eventos do mouse (main._unhandled_input). Devolve true se tratou o evento.
func entrada(ev: InputEvent) -> bool:
	if not ligado or jogo.hud.mapa_aberto:
		return false
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if not ev.pressed:
				segurando = false
				return true
			var p = ponto_no_chao(ev.position)
			if p == null:
				return true
			var a := alvo_em(p, false)
			if a.is_empty():
				ir(p, {"tipo": "chao"})
			else:
				ir_usar(a)
			segurando = a.is_empty()
			_t_seg = 0.0
			return true
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			if ev.pressed:
				var p = ponto_no_chao(ev.position)
				if p != null:
					ir_usar(alvo_em(p, true))
			return true
	elif ev is InputEventMouseMotion and not segurando:
		# mãozinha sobre o que dá para usar com o clique esquerdo
		var p = ponto_no_chao(ev.position)
		var mao := p != null and not alvo_em(p, false).is_empty()
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if mao else Input.CURSOR_ARROW)
	return false

## Ponto do chão (x, z) sob a posição da tela, ou null.
func ponto_no_chao(tela: Vector2) -> Variant:
	var cam: Camera3D = jogo.cam
	var o := cam.project_ray_origin(tela)
	var d := cam.project_ray_normal(tela)
	if absf(d.y) < .01:
		return null
	var y := 0.0
	var p := Vector2.ZERO
	for i in 2:   # acerta a altura do chão (barranco, ponte) com uma volta a mais
		var t := (y - o.y) / d.y
		p = Vector2(o.x + d.x * t, o.z + d.z * t)
		y = jogo.deck_y(p.x, p.y)
	return p

## O que há para usar no ponto p. direito: clique direito (qualquer lugar vale).
func alvo_em(p: Vector2, direito: bool) -> Dictionary:
	var b: Dictionary = jogo.bichos.bicho_perto(p.x, p.y)
	if not b.is_empty():
		return {"tipo": "bicho", "a": b.a, "raio": 1.3}
	var dentro: bool = jogo.interiores.dentro != ""
	if dentro:
		var porta: Dictionary = jogo.interiores.porta_do_clique(p)
		if not porta.is_empty():
			return {"tipo": "ponto", "p": porta.p, "raio": porta.raio}
	var longe: bool = jogo.lugares.ativo != ""   # na Vila e nos outros lugares
	if not dentro and longe:
		var e: Dictionary = jogo.lugares.perto(p.x, p.y)
		if not e.is_empty():
			return {"tipo": "ponto", "p": Vector2(e.x, e.z), "raio": maxf(.6, float(e.raio) * .8)}
	elif not dentro:
		var c: Dictionary = jogo.caes.cao_perto(p.x, p.y)
		if not c.is_empty():
			return {"tipo": "cao", "a": c, "raio": .9}
		var fixos := [[jogo.PORTA_CASA, .9], [jogo.CAIXA, 1.2], [jogo.bichos.DEPOSITO.pos, .9]]
		for s in jogo.lugares.SAIDAS_SITIO:
			fixos.append([Vector2(s.marco[0], s.marco[1]), .4])
		if direito:
			fixos.append([jogo.POCO, 1.2])
		for id in jogo.interiores.SALAS:
			var s: Dictionary = jogo.interiores.SALAS[id]
			if s.obra != "" and jogo.obras.feitos.has(s.obra):
				fixos.append([jogo.interiores.fora(id), .7])
		for f in fixos:
			if p.distance_to(f[0]) < 1.3:
				return {"tipo": "ponto", "p": f[0], "raio": f[1]}
	if not direito:
		return {}
	if not dentro and not longe:
		var q := Vector2i(int(floor(p.x)), int(floor(p.y)))
		var ob: Dictionary = jogo.limpeza.perto(p.x, p.y, .6)
		if not ob.is_empty():
			q = ob.q
		if not jogo.lavoura_em(q.x + .5, q.y + .5).is_empty():
			return {"tipo": "quadrado", "q": q}
	return {"tipo": "ponto", "p": p, "raio": .9 if dentro else .3}

## Anda até o alvo e, chegando, faz o mesmo que o F.
func ir_usar(a: Dictionary) -> void:
	a["usar"] = true
	match a.tipo:
		"bicho", "cao":
			ir(Vector2(a.a.x, a.a.z), a)
		"ponto":
			ir(a.p, a)
		"quadrado":
			# para num dos 4 vizinhos do quadrado (o mais perto que esteja livre)
			var q: Vector2i = a.q
			var pos := Vector2(jogo.pl.x, jogo.pl.z)
			var melhor := Vector2.INF
			for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var c: Vector2i = q + d
				var pc := Vector2(c.x + .5, c.y + .5)
				if Vector2i(int(floor(pos.x)), int(floor(pos.y))) == c:
					melhor = pos   # já está do lado: só vira
					break
				if jogo._livre(pc.x, pc.y) and pos.distance_to(pc) < pos.distance_to(melhor):
					melhor = pc
			if melhor == Vector2.INF:
				jogo.hud.aviso("Não dá para chegar nesse quadrado.")
				return
			a["raio"] = .15
			ir(melhor, a)

func ir(p: Vector2, a: Dictionary) -> void:
	alvo = a
	raio = float(a.get("raio", .12))
	_dentro = jogo.interiores.dentro
	_preso_n = 0
	_preso_t = 0.0
	_preso_pos = Vector2(jogo.pl.x, jogo.pl.z)
	_grade = null   # clique novo: grade nova
	if not _rota(p):
		return
	marca.visible = true
	_marca_t = 0.0
	_marca_f = 0.0
	_marca_onde = _onde()

## Refaz o caminho até p. Falso se o Juca já está lá.
func _rota(p: Vector2) -> bool:
	destino = p
	var pos := Vector2(jogo.pl.x, jogo.pl.z)
	ativo = true
	if pos.distance_to(p) <= raio:
		caminho = PackedVector2Array([p])
		i_cam = 0
		return true
	var c0 := _cel(pos)
	var c1 := _cel(p)
	if jogo.interiores.dentro == "":
		if jogo.lugares.ativo != "":
			_grade = jogo.lugares.astar   # pronta desde a chegada (lugares._grade_de_andar)
			_reg = _grade.region
			_dentro = ""
		else:
			_grade_mapa()
		c1 = c1.clamp(_reg.position, _reg.end - Vector2i.ONE)
	elif _grade == null or _grade == _mapa or not _reg.has_point(c0) or not _reg.has_point(c1) or _dentro != jogo.interiores.dentro:
		_montar(pos, p)
	var era: bool = _grade.is_point_solid(c0)
	_grade.set_point_solid(c0, false)   # encostado numa cerca o centro pode estar "dentro"
	var ids := _grade.get_id_path(c0, c1, true)
	_grade.set_point_solid(c0, era)
	caminho = PackedVector2Array()
	for k in range(1, ids.size()):
		caminho.append(Vector2((ids[k].x + .5) * CEL, (ids[k].y + .5) * CEL))
	if ids.is_empty() or (ids[ids.size() - 1] == c1 and c1 == _cel(p)):
		caminho.append(p)
	i_cam = 0
	return true

func _cel(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / CEL)), int(floor(p.y / CEL)))

static func _nova(reg: Rect2i) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = reg
	g.cell_size = Vector2.ONE
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	return g

## Confere as células de n0 até n1 (em ordem de linha) da grade g na região reg.
func _conferir(g: AStarGrid2D, reg: Rect2i, n0: int, n1: int) -> void:
	var w := reg.size.x
	for n in range(n0, n1):
		var c := reg.position + Vector2i(n % w, n / w)
		if not jogo._livre((c.x + .5) * CEL, (c.y + .5) * CEL):
			g.set_point_solid(c, true)

## Dentro (salas pequenas): grade em volta do Juca e do destino.
func _montar(a: Vector2, b: Vector2) -> void:
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * MARGEM
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * MARGEM
	var c0 := _cel(lo)
	_reg = Rect2i(c0, _cel(hi) - c0 + Vector2i.ONE)
	_dentro = jogo.interiores.dentro
	_grade = _nova(_reg)
	_conferir(_grade, _reg, 0, _reg.size.x * _reg.size.y)

## Lá fora: a grade do mapa todo, terminando o que falta preencher.
func _grade_mapa() -> void:
	_vigiar_mapa()
	var reg := Rect2i(0, 0, jogo.CW, jogo.CH)
	_conferir(_mapa, reg, _mapa_n, reg.size.x * reg.size.y)
	_mapa_n = reg.size.x * reg.size.y
	_grade = _mapa
	_reg = reg
	_dentro = ""

## Recomeça a grade do mapa se a colisão mudou.
func _vigiar_mapa() -> void:
	var ch: int = hash([jogo.colisao, jogo.limpeza.por_q.size(), jogo.limpeza.lista.size(), jogo.obras.feitos.size(), jogo._ponte_quebrada()])
	if _mapa == null or ch != _mapa_chave:
		_mapa_chave = ch
		_mapa = _nova(Rect2i(0, 0, jogo.CW, jogo.CH))
		_mapa_n = 0

func _process(dt: float) -> void:
	if jogo == null:
		return
	_marca(dt)
	if not ligado or jogo.interiores.dentro != "" or jogo.lugares.ativo != "":
		return
	_chave_t -= dt
	if _chave_t <= 0:
		_chave_t = .5
		_vigiar_mapa()
	var total: int = jogo.CW * jogo.CH
	if _mapa_n < total:
		var n1 := mini(total, _mapa_n + POR_QUADRO)
		_conferir(_mapa, Rect2i(0, 0, jogo.CW, jogo.CH), _mapa_n, n1)
		_mapa_n = n1

## Linha reta livre de a até b (para cortar caminho em vez de andar de quina em quina).
func _reta_livre(a: Vector2, b: Vector2) -> bool:
	var n := int(ceil(a.distance_to(b) / .2))
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		if not jogo._livre(p.x, p.y):
			return false
	return true

## Direção pedida neste quadro (main._mover), ou zero.
func direcao(dt: float) -> Vector2:
	if not ativo:
		return Vector2.ZERO
	if _dentro != jogo.interiores.dentro:
		cancelar()
		return Vector2.ZERO
	_t_ref -= dt
	var pos := Vector2(jogo.pl.x, jogo.pl.z)
	# segurando o botão: segue o cursor
	if segurando:
		_t_seg += dt
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			segurando = false
		elif _t_seg > SEGURAR and _t_ref <= 0:
			var p = ponto_no_chao(jogo.get_viewport().get_mouse_position())
			if p != null and p.distance_to(destino) > .3:
				_rota(p)
				_t_ref = REFAZER
	# bicho ou cão andando: o destino vai atrás
	if alvo.get("tipo", "") in ["bicho", "cao"] and _t_ref <= 0:
		var pa := Vector2(alvo.a.x, alvo.a.z)
		if pa.distance_to(destino) > .4:
			_rota(pa)
			_t_ref = REFAZER
	if pos.distance_to(destino) <= raio:
		_chegou(pos)
		return Vector2.ZERO
	# pula pontos do caminho quando dá para ir reto até o seguinte
	var olhados := 0
	while i_cam < caminho.size() - 1 and (pos.distance_to(caminho[i_cam]) < .2 or (olhados < OLHAR and _reta_livre(pos, caminho[i_cam + 1]))):
		i_cam += 1
		olhados += 1
	if i_cam >= caminho.size() or (i_cam == caminho.size() - 1 and pos.distance_to(caminho[i_cam]) < .12):
		# fim do caminho sem chegar (o destino estava fechado): para o mais perto possível
		if alvo.get("usar", false) and pos.distance_to(destino) <= raio + .35:
			_chegou(pos)
		else:
			if alvo.get("usar", false):
				jogo.hud.aviso("O Juca não acha caminho até lá.")
			cancelar()
		return Vector2.ZERO
	# preso (um bicho na frente, uma quina): tenta outro caminho, depois desiste
	_preso_t += dt
	if _preso_t > .6:
		if pos.distance_to(_preso_pos) < .15:
			_preso_n += 1
			if _preso_n > 3:
				cancelar()
				return Vector2.ZERO
			_rota(destino)
		else:
			_preso_n = 0
		_preso_t = 0.0
		_preso_pos = pos
	return (caminho[i_cam] - pos).normalized()

func _chegou(pos: Vector2) -> void:
	var a := alvo
	ativo = false
	segurando = false
	if not a.get("usar", false):
		return
	# vira para o alvo e faz o mesmo que o F
	var p: Vector2 = destino
	match a.tipo:
		"bicho", "cao":
			p = Vector2(a.a.x, a.a.z)
		"quadrado":
			p = Vector2(a.q.x + .5, a.q.y + .5)
	if p.distance_to(pos) > .05:
		jogo.pl.f = atan2(-(p.y - pos.y), p.x - pos.x)
		jogo.mov.mira_de(float(jogo.pl.f))
	jogo._atualizar_cursor()
	jogo.usar()
	alvo = {}

func _onde() -> String:
	return "%s/%s" % [jogo.lugares.ativo, jogo.interiores.dentro]

## A marca acende macia com uma onda que abre, fica quieta e apaga quando o Juca vai chegando
## (para não ficar desenhada por cima dos pés dele).
func _marca(dt: float) -> void:
	if not marca.visible:
		return
	if _marca_onde != _onde():
		marca.visible = false
		return
	_marca_t += dt
	marca.position = Vector3(destino.x, jogo.deck_y(destino.x, destino.y) + .06, destino.y)
	var quer := 0.0
	if ativo:
		quer = smoothstep(.35, 1.1, Vector2(jogo.pl.x, jogo.pl.z).distance_to(destino))
	_marca_f = move_toward(_marca_f, quer, dt / (.12 if quer > _marca_f else .25))
	var k := minf(_marca_t / .55, 1.0)
	_marca_mat.set_shader_parameter("forca", _marca_f)
	_marca_mat.set_shader_parameter("noite", float(jogo.sol.noite))
	_marca_mat.set_shader_parameter("onda", 1.0 - (1.0 - k) * (1.0 - k))   # abre rápido e freia
	if not ativo and _marca_f <= 0.0:
		marca.visible = false
