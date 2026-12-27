extends RefCounted
## Cenários 3D dos minijogos das festas (além do rodeio e do saco, que ficam em festas.gd).
## Cada cena lê o estado do jogo (F.g, em coordenadas de 2D do 640x340) e só move os modelos:
## as regras, a nota e o prêmio continuam em festas.gd. F é o nó festas.gd.

const MUNDO := preload("res://scripts/festa_mundo.gd")
const W := 640.0
const H := 340.0
const X0 := -5.2    # corridas: largada
const X1 := 24.8    # e chegada (30 m de pista; a câmera acompanha)
const LANES := [2.7, .95, -.8, -2.55]
const PLATEIA := ["vovo", "padeira", "guri", "gaiteiro", "bolicheiro", "professora", "guria", "peao", "padre", "prenda_azul", "pescador", "prenda_rosa"]
const POR_NOME := {"Vô Zeca": "vovo", "Dona Neusa": "padeira", "Tio Nestor": "gaiteiro", "Seu Ataliba": "bolicheiro", "Professora Marlene": "professora", "Piazinho": "guri"}
const CORES_COL := {4: ["#d9534f", "#f0ad4e", "#5cb85c", "#5bc0de"], 3: ["#ff5c8a", "#ffd23f", "#5ce1e6"]}

static func montar(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	m3.nos = {}
	match String(f.id):
		"natacao": _natacao(F, f, tela, mundo)
		"cavalo": _cavalo(F, f, tela, mundo)
		"tomate": _tomate(F, f, tela, mundo)
		"pinhao": _pinhao(F, f, tela, mundo)
		"churrasco": _churrasco(F, f, tela, mundo)
		"pesca": _pesca(F, f, tela, mundo)
		"fandango": _danca(F, f, tela, mundo, "vila")
		"chula": _danca(F, f, tela, mundo, "ctg")
		"virada": _virada(F, f, tela, mundo)
		"natal": _natal(F, f, tela, mundo)

static func atualizar(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	match String(F.g.f.id):
		"natacao": _at_natacao(F, dt)
		"cavalo": _at_cavalo(F, dt)
		"tomate": _at_tomate(F, dt)
		"pinhao": _at_pinhao(F, dt)
		"churrasco": _at_churrasco(F, dt)
		"pesca": _at_pesca(F, dt)
		"fandango", "chula", "virada": _at_danca(F, dt)

## Avisos da lógica (acertou, errou, bateu a nota...) para dar vida à cena.
static func evento(F: Node, nome: String, d: Dictionary) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	match nome:
		"jogou_meu":
			MUNDO.uma_vez(m3.juca, "jogar")
		"jogou_dele":
			MUNDO.uma_vez(m3.inim[clampi(int(d.get("i", 0)), 0, 2)], "jogar")
		"jogou_aliado":
			var xa := float(d.x)
			var mais: Node3D = m3.alia[0]
			for al in m3.alia:
				if absf((al as Node3D).position.x - _x3(xa)) < absf(mais.position.x - _x3(xa)):
					mais = al
			MUNDO.uma_vez(mais, "jogar")
		"bloqueou":
			mundo.poeira(Vector3(float(d.x), 1.0, float(d.z)), Color(.85, .1, .1, .9), 14, 1.4, .5)
			_mancha(F, Vector3(float(d.x), .02, float(d.z) + (.45 if float(d.z) > 0.0 else -.45)))
			F._letreiro("Barril!", bool(d.get("de_mim", false)) == false)
		"levou_aliado":
			var al: Node3D = m3.alia[clampi(int(d.i), 0, 1)]
			mundo.poeira(al.position + Vector3(0, 1.0, 0), Color(.85, .1, .1, .9), 16, 1.8, .6)
		"acerto":
			var alvo_n: Node3D = m3.inim[clampi(int(d.get("i", 0)), 0, 2)]
			var p: Vector3 = alvo_n.position + Vector3(0, 1.1, 0)
			mundo.poeira(p, Color(.85, .1, .1, .9), 22, 2.2, .7)
			if bool(d.get("meu", true)):
				F._letreiro("Acertou!", true)
			m3.vibra = 1.2
			alvo_n.scale = Vector3.ONE * 1.15
			alvo_n.create_tween().tween_property(alvo_n, "scale", Vector3.ONE, .3)
		"levou":
			var p2: Vector3 = (m3.juca as Node3D).position + Vector3(0, 1.0, 0)
			mundo.poeira(p2, Color(.85, .1, .1, .9), 22, 2.2, .7)
			F._letreiro("Ui! Levou tomatada", false)
			m3.vermelho = .5
		"caiu":
			_mancha(F, Vector3(float(d.x), .02, float(d.z)))
		"pegou":
			mundo.poeira(Vector3(float(d.x), 1.2, 0.4), Color("#c98a4b"), 8, 1.4, .4)
			m3.pulo = .25
			m3.vibra = .35
		"furou":
			mundo.poeira(Vector3(float(d.x), 1.2, 0.4), Color(.9, .2, .1, .9), 14, 2.0, .5)
			F._letreiro("Ai! Ouriço!", false)
			m3.vermelho = .5
		"tirou":
			if bool(d.ok):
				mundo.fogos((m3.juca as Node3D).position + Vector3(1.4, 2.4, .6), Color("#9be35f"))
				F._letreiro("No ponto!", true)
			else:
				mundo.poeira(Vector3(0, 1.2, 0), Color(.2, .2, .2, .8), 14, 1.6, .7)
				F._letreiro("Cru ou passado...", false)
			m3.vibra = 1.0 if bool(d.ok) else 0.0
			m3.tirou = .8
		"pescou":
			if bool(d.ok):
				m3.peixe = {"t": 0.0}
				F._letreiro("Fisgou!", true)
				m3.vibra = 1.2
			else:
				F._letreiro(String(d.msg), false)
		"bateu":
			var col: int = int(d.col)
			m3.ritmo_t = .5
			m3.vibra = .45
			if String(F.g.f.id) == "virada":
				var x: float = -6.5 + (col + .5) * 3.0 + float(F.g.get("fogo_dx", 0.0))
				mundo.fogos(Vector3(x, 4.2 + float(F.jogo.sorteio.randf()) * 2.4, -6.0), Color(String(d.cor)), .16)
			else:
				mundo.poeira((m3.juca as Node3D).position + Vector3(0, .1, 0), Color(.95, .85, .5, .8), 8, 1.2, .5)
		"perdeu":
			if String(F.g.f.id) == "virada":
				mundo.poeira(Vector3(-3.0 + float(F.jogo.sorteio.randf()) * 3.0, 3.0, -6.0), Color(.5, .5, .55, .7), 8, .9, .8)

static func _mancha(F: Node, pos: Vector3) -> void:
	var mundo: Node = F.g.mundo
	var d: MeshInstance3D = mundo.disco(pos, .3 + F.jogo.sorteio.randf() * .15, Color(.75, .08, .05, .85))
	d.create_tween().tween_property(d.material_override, "albedo_color:a", 0.0, 6.0).set_delay(2.0)
	mundo.poeira(pos + Vector3(0, .1, 0), Color(.85, .1, .1, .9), 8, 1.2, .5)
	mundo._sumir(d, 8.5)

## Texto, chips e teclas por cima da cena. Devolve a dica do alto da tela (some depois da contagem).
static func hud(F: Node, c: Control, S: Vector2) -> String:
	var g: Dictionary = F.g
	var seg: float = maxf(0.0, float(g.t)) if g.fase != "contagem" else 0.0
	var ativa: bool = g.fase == "jogando"
	var ajuda := ""
	var cx := S.x / 2.0
	var by := S.y - 44.0
	match String(g.f.id):
		"natacao":
			F._chip(c, Vector2(S.x - 14, 14), "Tempo: %.1f s" % seg, 20, true)
			F._chip(c, Vector2(S.x - 14, 58), "%dº lugar de 4" % (F._lugar_corrida() + 1), 18, true)
			ajuda = "Braçadas: ← e →. Respire com ESPAÇO quando o fôlego acabar"
			F._tecla_cap(c, Vector2(cx - 100, by), "←", int(g.esp) == 0 and ativa)
			F._tecla_cap(c, Vector2(cx - 30, by), "→", int(g.esp) == 1 and ativa)
			F._tecla_cap(c, Vector2(cx + 80, by), "ESPAÇO", ativa and float(g.folego) < .4, 120.0)
			_barra(F, c, Rect2(14, S.y - 44, 230, 22), float(g.folego), Color("#7fd7ff"), "fôlego")
		"cavalo":
			F._chip(c, Vector2(S.x - 14, 14), "Tempo: %.1f s" % seg, 20, true)
			F._chip(c, Vector2(S.x - 14, 58), "%dº lugar de 4" % (F._lugar_corrida() + 1), 18, true)
			ajuda = "Esporeie o cavalo com ESPAÇO. Cavalo cansado empaca"
			F._tecla_cap(c, Vector2(cx, by), "ESPAÇO", ativa and float(g.est) >= .15, 150.0)
			_barra(F, c, Rect2(14, S.y - 44, 230, 22), float(g.est), Color("#f2c14e"), "energia do cavalo")
		"tomate":
			F._chip(c, Vector2(S.x - 14, 14), "Acertos: %d" % int(g.acertos), 20, true)
			F._chip(c, Vector2(S.x - 14, 58), "Levou: %d" % int(g.levou), 18, true)
			F._chip(c, Vector2(S.x - 14, 98), "Faltam %d s" % maxi(0, int(ceil(float(g.dur) - float(g.t)))), 18, true)
			ajuda = "3 contra 3: mexa com ← e →, jogue com ESPAÇO. Atrás do barril você se esconde, mas não joga"
			F._tecla_cap(c, Vector2(cx - 110, by), "←", Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
			F._tecla_cap(c, Vector2(cx - 40, by), "→", Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))
			F._tecla_cap(c, Vector2(cx + 80, by), "ESPAÇO", ativa and float(g.cool) <= 0.0, 120.0)
			if float(g.flash) > 0.0:
				c.draw_rect(Rect2(Vector2.ZERO, S), Color(.8, .05, .05, float(g.flash) * .5))
		"pinhao":
			F._chip(c, Vector2(S.x - 14, 14), "Pinhões: %d" % int(g.pts), 20, true)
			F._chip(c, Vector2(S.x - 14, 58), "Faltam %d s" % maxi(0, int(ceil(float(g.dur) - float(g.t)))), 18, true)
			ajuda = "Pegue os pinhões na cesta com ← e →. Fuja dos ouriços"
			F._tecla_cap(c, Vector2(cx - 40, by), "←", Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
			F._tecla_cap(c, Vector2(cx + 40, by), "→", Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))
			if float(g.flash) > 0.0:
				c.draw_rect(Rect2(Vector2.ZERO, S), Color(.8, .05, .05, float(g.flash) * .45))
		"churrasco":
			F._chip(c, Vector2(S.x - 14, 14), "Espeto %d de 3" % mini(int(g.rodada) + 1, 3), 20, true)
			ajuda = "Tire o espeto do fogo quando a carne estiver na faixa verde"
			F._tecla_cap(c, Vector2(cx, by), "ESPAÇO", ativa and float(g.fim_rodada) <= 0.0, 150.0)
			_barra_ponto(F, c, Rect2(cx - 260, S.y - 118, 520, 34))
		"pesca":
			F._chip(c, Vector2(S.x - 14, 14), "Peixe %d de 5" % mini(int(g.rodada) + 1, 5), 20, true)
			F._chip(c, Vector2(S.x - 14, 58), "Pescados: %d" % _pescados(g), 18, true)
			ajuda = "Espere a boia afundar e só então puxe com ESPAÇO"
			F._tecla_cap(c, Vector2(cx, by), "ESPAÇO", ativa and float(g.fim_rodada) <= 0.0, 150.0)
			if g.estado == "fisgou":
				F._txt(c, Vector2(3, S.y * .36 + 3), "PUXA!", 84, Color(.1, .05, .02, .8), S.x, HORIZONTAL_ALIGNMENT_CENTER)
				F._txt(c, Vector2(0, S.y * .36), "PUXA!", 84, F.hud.OURO, S.x, HORIZONTAL_ALIGNMENT_CENTER)
		"fandango", "chula", "virada":
			var n: int = int(F.RITMOS[g.f.modo].col)
			F._chip(c, Vector2(14, 58), "Acertos: %d de %d" % [_acertados(g), (g.notas as Array).size()], 18, false)
			ajuda = "Aperte a tecla da coluna quando a bolinha chegar no círculo"
			_pista(F, c, Rect2(S.x - 200, 80, 176, S.y - 250), String(g.f.modo) == "fogos")
		"natal":
			F._chip(c, Vector2(S.x - 14, 14), "Presentes: %d de 3" % int(g.acertos), 20, true)
	return ajuda

static func _pescados(g: Dictionary) -> int:
	var n := 0
	for k in g.marcas:
		n += 1 if bool(k) else 0
	return n

static func _acertados(g: Dictionary) -> int:
	var n := 0
	for k in g.notas:
		n += 1 if int(k.e) == 1 else 0
	return n

static func _barra(F: Node, c: Control, r: Rect2, v: float, cor: Color, rotulo: String) -> void:
	c.draw_rect(r.grow(3), Color(.14, .08, .04, .8))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), cor)
	F._txt(c, r.position + Vector2(8, r.size.y - 5), rotulo, 15, Color(.1, .06, .03) if v > .3 else F.hud.CREME)

## A barra do ponto da carne (cru → carvão) com a faixa verde e a marca.
static func _barra_ponto(F: Node, c: Control, r: Rect2) -> void:
	var g: Dictionary = F.g
	c.draw_style_box(F.jogo.paineis._fundo(F.hud.BORDA, F.hud.LUZ_MADEIRA), r.grow(6))
	for i in 40:
		var t := i / 40.0
		c.draw_rect(Rect2(r.position.x + t * r.size.x, r.position.y, r.size.x / 40.0 + 1, r.size.y), _cor_carne(t))
	var a: float = g.alvo
	var l: float = g.larg
	c.draw_rect(Rect2(r.position.x + (a - l / 2) * r.size.x, r.position.y, l * r.size.x, r.size.y), Color("#6fae3e", .92))
	c.draw_rect(Rect2(r.position.x + (a - l / 6) * r.size.x, r.position.y, l / 3 * r.size.x, r.size.y), Color("#a5dc62"))
	var mx: float = r.position.x + clampf(F._pos_barra(), 0, 1) * r.size.x
	c.draw_rect(Rect2(mx - 3, r.position.y - 12, 6, r.size.y + 24), F.hud.CREME)
	F._txt(c, r.position + Vector2(0, -12), "cru", 15)
	F._txt(c, r.position + Vector2(r.size.x - 50, -12), "carvão", 15)

static func _cor_carne(t: float) -> Color:
	return Color("#e88f8f").lerp(Color("#8a4a28"), clampf(t * 1.6, 0, 1)).lerp(Color("#1c1410"), clampf((t - .75) * 4, 0, 1))

## A pista do ritmo (as bolinhas caem até os círculos) sobre um painel translúcido.
static func _pista(F: Node, c: Control, r: Rect2, noite: bool) -> void:
	var g: Dictionary = F.g
	g.pista = r
	var cf: Dictionary = F.RITMOS[g.f.modo]
	var n := int(cf.col)
	var cw := r.size.x / n
	var yl := r.end.y - 40.0
	var k := clampf(cw / 74.0, .55, 1.0)      # ícones menores quando as colunas são estreitas
	c.draw_style_box(F.jogo.paineis._fundo(Color(.06, .04, .1 if noite else .03, .42), F.hud.OURO), r.grow(6))
	var dirs: Array = {4: [3, 2, 0, 1], 3: [3, 0, 1]}[n]      # 0 cima, 1 direita, 2 baixo, 3 esquerda
	var perto: Dictionary = {}      # colunas com uma nota chegando: o alvo brilha
	for nt in g.notas:
		if int(nt.e) == 0 and absf(float(nt.t) - float(g.t)) < .28:
			perto[int(nt.l)] = true
	for i in n:
		var cx := r.position.x + (i + .5) * cw
		var cor := Color(String(cf.cores[i]))
		c.draw_rect(Rect2(r.position.x + i * cw + 3, r.position.y, cw - 6, r.size.y), Color(1, 1, 1, .06))
		var viva: bool = perto.has(i)
		if viva:
			c.draw_circle(Vector2(cx, yl), 40 * k, Color(cor, .22))
		c.draw_circle(Vector2(cx, yl), 30 * k, Color(.05, .03, .02, .55))
		c.draw_arc(Vector2(cx, yl), 30 * k, 0, TAU, 32, Color(cor, 1.0 if viva else .85), 4, true)
		_seta(c, Vector2(cx, yl), int(dirs[i]), 15.0 * k, Color(cor, .9 if viva else .55), false)
	for nt in g.notas:
		if int(nt.e) != 0:
			continue
		var y: float = yl - (float(nt.t) - float(g.t)) / float(cf.queda) * (yl - r.position.y - 20.0)
		if y > r.position.y and y < r.end.y:
			var p := Vector2(r.position.x + (int(nt.l) + .5) * cw, y)
			var cn := Color(String(cf.cores[int(nt.l)]))
			c.draw_circle(p + Vector2(2, 3), 24 * k, Color(0, 0, 0, .28))
			c.draw_circle(p, 24 * k, cn.darkened(.25))
			c.draw_circle(p, 21 * k, cn)
			c.draw_circle(p + Vector2(-5, -7) * k, 12 * k, Color(1, 1, 1, .16))
			_seta(c, p, int(dirs[int(nt.l)]), 13.0 * k, Color(1, 1, 1, .96), true)
	for q in g.fx:
		var cor := Color(String(q.cor), 1.0 - float(q.t) / .7)
		c.draw_arc(Vector2(r.position.x + float(q.x) / W * r.size.x, yl), 28.0 + float(q.t) * 60.0, 0, TAU, 28, cor, 4, true)
	F._txt(c, Vector2(r.position.x, r.position.y - 8), String(g.get("nota_txt", "")), 20, F.hud.OURO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)

## Seta desenhada (0 cima, 1 direita, 2 baixo, 3 esquerda), cheia ou só o contorno.
static func _seta(c: Control, p: Vector2, dir: int, s: float, cor: Color, cheia: bool) -> void:
	var base: Array = [Vector2(0, -s), Vector2(s * .95, 0), Vector2(s * .38, 0), Vector2(s * .38, s * .9), Vector2(-s * .38, s * .9), Vector2(-s * .38, 0), Vector2(-s * .95, 0)]
	var pts := PackedVector2Array()
	for q in base:
		pts.append(p + (q as Vector2).rotated(dir * PI / 2.0))
	if cheia:
		c.draw_colored_polygon(pts, cor)
	else:
		pts.append(pts[0])
		c.draw_polyline(pts, cor, 3.0, true)

# ---------------------------------------------------------------- peças comuns
static func _gente(F: Node, mundo: Node, id: String, nome: String, pos: Vector3, rot: float) -> Node3D:
	var o: Node3D = mundo.juca() if id == "juca" else mundo.morador(id, nome)
	o.position = pos
	o.rotation.y = rot
	return o

## Cenário que se repete ao longo da pista (a câmera acompanha a prova): cercas, bandeirinhas,
## arquibancadas, árvores e torcida a cada trecho. Devolve a torcida para animar.
static func decorar(F: Node, mundo: Node, tipo: String) -> Array:
	var gente: Array = []
	var k := 0
	var x := X0 - 2.0
	while x < X1 + 8.0:
		if tipo != "agua":
			for j in 4:
				mundo.peca("cerca", Vector3(x + j * 3.0, 0, -4.2))
			mundo.peca("bandeirinhas", Vector3(x + 3.0, 0, -3.9))
			mundo.peca("arquibancada", Vector3(x + 5.0, 0, -6.6))
			mundo.peca("araucaria_a" if k % 2 == 0 else "araucaria_b", Vector3(x + 9.0, 0, -8.5 - (k % 3)), k * 55.0)
		else:
			mundo.peca("bandeirinhas", Vector3(x + 3.0, 0, -4.4))
			if k % 2 == 0:
				mundo.peca("araucaria_a", Vector3(x + 8.0, 0, -8.0))
		var ids: Array = []
		for j in 6:
			ids.append(PLATEIA[(k * 5 + j) % PLATEIA.size()])
		var ya := .1 if tipo == "agua" else .6
		if tipo != "agua":
			mundo.caixa(Vector3(x + 5.5, .3, -5.2), Vector3(12.0, .6, 1.4), Color("#7a5a3a"))   # palanque: a torcida aparece por cima da cerca
		gente += mundo.plateia(ids, Vector3(x, ya, -5.0 if tipo == "agua" else -5.2), Vector3(x + 11.0, ya, -5.0 if tipo == "agua" else -5.2), -PI / 2.0)
		k += 1
		x += 12.0
	return gente

static func _pistas(F: Node, mundo: Node, terra: float) -> void:
	for z in [1.82, .08, -1.67]:
		mundo.caixa(Vector3((X0 + X1) / 2, .012, z), Vector3(X1 - X0 + 1.6, .02, .07), Color(1, 1, 1, .9))
	mundo.caixa(Vector3(X0 - .5, .015, 0), Vector3(.18, .03, 6.6), Color("#fbefd5"))
	mundo.caixa(Vector3(X1 + .6, .012, 0), Vector3(.5, .02, 6.0), Color("#fbefd5"))

# ---------------------------------------------------------------- natação (Lagoa)
static func _natacao(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), Color("#a89468"), "", -1.4)
	mundo.camera_seguindo(Vector3(-.2, 3.7, 8.4), Vector3(-.2, -.1, .7), 40.0, X0 + 2.0)
	mundo.agua(Vector3((X0 + X1) / 2, -.12, 2.0), Vector2(120, 13.4))
	mundo.caixa(Vector3((X0 + X1) / 2, -.55, -9.2), Vector3(120, 1.3, 8.0), Color("#b8a06a"))
	mundo.caixa(Vector3((X0 + X1) / 2, -.55, 13.0), Vector3(120, 1.3, 4.0), Color("#b8a06a"))
	for z in [1.82, .08, -1.67]:
		for k in int((X1 - X0) / .45) + 6:
			mundo.esfera(Vector3(X0 - .6 + k * .45, -.04, z), .1, Color("#e8584a") if k % 2 == 0 else Color("#fbefd5"))
	mundo.caixa(Vector3(X0 - .5, .6, 0), Vector3(.12, .12, 6.6), Color("#fbefd5"))
	for z in [-3.3, 3.3]:
		mundo.caixa(Vector3(X1 + .6, 1.1, z), Vector3(.14, 2.2, .14), Color("#5a3b22"))
	mundo.caixa(Vector3(X1 + .6, 2.1, 0), Vector3(.12, .4, 6.6), Color("#e8584a"))
	mundo.peca("trapiche", Vector3(-8.2, 0, -3.9), 0.0)
	mundo.peca("farol", Vector3(X1 + 6.0, 0, -6.4))
	mundo.peca("barco_a", Vector3(-9.5, -.1, -2.6), 20.0)
	mundo.peca("barco_b", Vector3(11.0, -.1, 8.0), 80.0)
	m3.plateia = decorar(F, mundo, "agua")
	var ids := ["juca", "guarda", "enfermeira", "guarda"]
	# quem usa pala não serve aqui: a malha não tem os ombros da camisa debaixo do pano (blender/scripts/lugares/pala.py)
	var ids2 := ["juca", "delegado", "enfermeira", "guarda"]
	var corr: Array = []
	for i in 4:
		var o: Node3D = _gente(F, mundo, "juca" if i == 0 else ids2[i], "" if i == 0 else String(f.riv[i - 1]), Vector3(0, -.8, 0), 0.0)
		var w := Node3D.new()
		mundo.raiz.add_child(w)
		o.get_parent().remove_child(o)
		w.add_child(o)
		Banho.vestir(o, Color(["#e8584a", "#2f78d0", "#f2c230", "#2fa37a"][i]), ids2[i] == "enfermeira", Color(["#3a2312", "#1c1410", "#7a4a1e", "#c9a050"][i]))
		var apn := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if apn != null:
			apn.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		o.rotation.z = -PI / 2.0      # de bruços: a cabeça vai para a frente
		o.scale = Vector3.ONE * 1.5   # maiores, para o jogador reconhecer quem é quem na água
		o.position = Vector3(-1.3, -.18, 0)
		w.position = Vector3(X0, 0, LANES[i])
		corr.append({"w": w, "o": o, "ant": 0.0, "sp": 0.0, "fim": false, "fase": float(i)})
	m3.corr = corr

static func _at_natacao(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	var g: Dictionary = F.g
	m3.vibra = maxf(0.0, float(m3.vibra) - dt)
	for o in m3.plateia:
		MUNDO.tocar(o, "comemorar" if float(m3.vibra) > 0.0 else "acenar", 1.2 if float(m3.vibra) > 0.0 else .8)
	for i in 4:
		var c: Dictionary = m3.corr[i]
		var pos: float = minf(float(g.pos[i]), 100.0)
		var w: Node3D = c.w
		var x := lerpf(X0, X1, pos / 100.0)
		var anda: bool = pos > float(c.ant) + .001 and pos < 100.0
		c.ant = pos
		c.sp = float(c.sp) - dt
		var folga := 0.0
		if anda:
			folga = sin(float(g.t) * 9.0 + i) * .06
			if float(c.sp) <= 0.0:
				c.sp = .3
				mundo.poeira(Vector3(x + .4, .0, LANES[i]), Color(.85, .95, 1.0, .85), 6, 1.5, .5)
		w.position = Vector3(x, folga, LANES[i])
		if i == 0:
			mundo.seguir(x + 2.0, dt)
		MUNDO.tocar(c.o, "parado", 1.0)
		var apn := (c.o as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
		if apn != null:
			apn.advance(dt)
		c.fase = float(c.fase) + dt * (7.5 if anda else 1.6)
		Banho.nadar(c.o, F.jogo, float(c.fase))
		if pos >= 100.0 and not c.fim:
			c.fim = true
			m3.vibra = 1.4
			mundo.fogos(Vector3(x, 2.2, LANES[i]), Color("#ffd36b") if i == 0 else Color("#8fd0ff"))

# ---------------------------------------------------------------- corrida de cavalos (CTG)
static func _cavalo(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), F._cor_chao(.8))
	mundo.camera_seguindo(Vector3(-.2, 3.2, 8.8), Vector3(-.2, 1.2, 0.0), 42.0, X0 + 2.0)
	_pistas(F, mundo, .8)
	mundo.peca("galpao_ctg", Vector3(X0 + 6.0, 0, -12.0))
	mundo.peca("galpao_ctg", Vector3(X1 - 2.0, 0, -12.0))
	mundo.peca("mastro_rs", Vector3(X1 + 1.2, 0, -3.6))
	mundo.peca("mastro_br", Vector3(X1 + 1.2, 0, 3.6))
	m3.plateia = decorar(F, mundo, "grama")
	var ids := ["juca", "patrao", "peao", "prenda_azul"]
	var corr: Array = []
	for i in 4:
		var cav: Node3D = mundo.bicho("Cavalo")
		jogo_preparar(F, cav)
		mundo.selar(cav, [Color("#efe3c8"), Color("#c0392b"), Color("#2f78d0"), Color("#f2c230")][i])
		mundo.pintar_cavalo(cav, [Color(1, 1, 1), Color(1.0, .62, .45), Color(.62, .64, .72), Color(.42, .36, .34)][i])      # baio, alazão, tordilho, preto
		var o: Node3D = _gente(F, mundo, ids[i], "" if i == 0 else String(f.riv[i - 1]), Vector3.ZERO, 0.0)
		cav.position = Vector3(X0, 0, LANES[i])
		corr.append({"cav": cav, "o": o, "ant": 0.0, "pd": 0.0, "fim": false})
	m3.corr = corr
	m3.juca = (corr[0] as Dictionary).o

static func jogo_preparar(F: Node, cav: Node3D) -> void:
	F.jogo.cavalgada.preparar(cav.find_child("AnimationPlayer", true, false) as AnimationPlayer)

static func _at_cavalo(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	var g: Dictionary = F.g
	m3.vibra = maxf(0.0, float(m3.vibra) - dt)
	for o in m3.plateia:
		MUNDO.tocar(o, "comemorar" if float(m3.vibra) > 0.0 else "acenar", 1.2 if float(m3.vibra) > 0.0 else .8)
	for i in 4:
		var c: Dictionary = m3.corr[i]
		var pos: float = minf(float(g.pos[i]), 100.0)
		var cav: Node3D = c.cav
		var x := lerpf(X0, X1, pos / 100.0)
		var v: float = (pos - float(c.ant)) / maxf(dt, .001)   # pontos por segundo
		c.ant = pos
		var anda: bool = v > .5 and pos < 100.0
		cav.position = Vector3(x, 0, LANES[i])
		if i == 0:
			mundo.seguir(x + 2.0, dt)
		var gaito := "parado"
		if anda:
			gaito = "galope_m" if v > 6.0 or i != 0 else "trote_m"
		MUNDO.tocar(cav, gaito, clampf(v / 9.0, .5, 2.4) if anda else 1.0)
		mundo.sentar(c.o, cav, dt, .35 if anda else .05)
		c.pd = float(c.pd) - dt
		if anda and float(c.pd) <= 0.0:
			c.pd = .13
			mundo.poeira(Vector3(x - .9, .08, LANES[i]), Color(.8, .7, .5, .6), 5, 1.0, .5)
		if pos >= 100.0 and not c.fim:
			c.fim = true
			m3.vibra = 1.5
			mundo.fogos(Vector3(x, 2.6, LANES[i]), Color("#ffd36b") if i == 0 else Color("#8fd0ff"))

# ---------------------------------------------------------------- guerra de tomate (praça da Vila)
const TX := 105.0   # pontos do 2D por metro

static func _x3(x2: float) -> float:
	return (x2 - W / 2.0) / TX

static func _tomate(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), F._cor_chao(.0))
	mundo.camera(Vector3(0, 4.4, 9.2), Vector3(0, .9, -.3), 46.0)
	mundo.peca("casa_amarela", Vector3(-5.5, 0, -10.0))
	mundo.peca("igreja", Vector3(3.5, 0, -12.0))
	mundo.peca("coreto", Vector3(-7.5, 0, -4.8))
	mundo.peca("chafariz", Vector3(7.5, 0, -4.8))
	mundo.peca("bandeirinhas", Vector3(-3.0, 0, -5.4))
	mundo.peca("bandeirinhas", Vector3(3.0, 0, -5.4))
	m3.plateia = mundo.plateia(PLATEIA, Vector3(-9.0, 0, -6.3), Vector3(9.0, 0, -6.3), -PI / 2.0)
	for lado in [-1.0, 1.0]:
		mundo.peca("araucaria_b", Vector3(lado * 10.5, 0, -3.0), 30.0)
	for lado in [[F.BARRIS_A, 1.3], [F.BARRIS_B, -1.3]]:      # abrigos de tipos diferentes, espalhados dos dois lados
		for k in 3:
			var px := _x3(float((lado[0] as Array)[k]))
			var pz: float = float(lado[1]) + (.35 if k == 1 else 0.0) * signf(float(lado[1]))
			match k:
				0: mundo.barril(Vector3(px, 0, pz))
				1: mundo.fardo(Vector3(px, 0, pz), 0.0)
				_: mundo.caixote(Vector3(px, 0, pz))
	# 3 contra 3: Tio Nestor e dois amigos do lado de lá; o Juca e dois aliados do lado de cá
	m3.inim = []
	for k in 3:
		m3.inim.append(_gente(F, mundo, ["gaiteiro", "bolicheiro", "pecuarista"][k], "Tio Nestor" if k == 0 else "", Vector3(0, 0, -2.9), -PI / 2.0))
	m3.tio = m3.inim[0]
	m3.alia = []
	for k in 2:
		m3.alia.append(_gente(F, mundo, ["peao", "prenda_azul"][k], "", Vector3(0, 0, 3.0), PI / 2.0))
	m3.juca = _gente(F, mundo, "juca", "", Vector3(0, 0, 3.0), PI / 2.0)
	m3.vermelho = 0.0

static func _tomate_no(F: Node, mundo: Node, id: int, meu: bool) -> Node3D:
	var m3: Dictionary = F.g.m3
	if m3.nos.has(id):
		return m3.nos[id]
	var n: Node3D = mundo.esfera(Vector3.ZERO, .17, Color("#d9301f"))
	var topo: MeshInstance3D = mundo.cone(Vector3(0, .16, 0), .09, .07, Color("#3f7a2c"))
	topo.get_parent().remove_child(topo)
	n.add_child(topo)
	m3.nos[id] = n
	return n

static func _ator_3d(o: Node3D, p: Dictionary, z: float, dt: float) -> void:
	var nx := _x3(float(p.x))
	var anda: bool = absf(nx - o.position.x) > .004
	o.position.x = nx
	o.position.z = z
	if bool(p.oculto):
		MUNDO.tocar(o, "sentado_chao", 1.0)
	else:
		MUNDO.tocar(o, "correr" if anda else "parado", 1.1)

static func _at_tomate(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	var g: Dictionary = F.g
	m3.vibra = maxf(0.0, float(m3.vibra) - dt)
	for o in m3.plateia:
		MUNDO.tocar(o, "comemorar" if float(m3.vibra) > 0.0 else "acenar", 1.2 if float(m3.vibra) > 0.0 else .8)
	for k in 3:
		_ator_3d(m3.inim[k], g.inim[k], -2.9, dt)
	for k in 2:
		_ator_3d(m3.alia[k], g.alia[k], 3.0, dt)
	var ju: Node3D = m3.juca
	var nj := _x3(float(g.px))
	if bool(g.escondido):
		MUNDO.tocar(ju, "sentado_chao", 1.0)
	else:
		MUNDO.tocar(ju, "correr" if absf(nj - ju.position.x) > .005 else "parado", 1.1)
	ju.position.x = nj
	var vivos := {}
	for t in g.tom:
		var id: int = int(t.id)
		vivos[id] = true
		var no: Node3D = _tomate_no(F, mundo, id, bool(t.meu))
		var u: float = (280.0 - float(t.y)) / 150.0 if bool(t.meu) else (float(t.y) - 130.0) / 150.0
		u = clampf(u, 0.0, 1.0)
		var z: float = lerpf(2.8, -2.8, u) if bool(t.meu) else lerpf(-2.8, 2.8, u)
		no.position = Vector3(_x3(float(t.x)), 1.0 + .35 * 4.0 * u * (1.0 - u), z)
		no.rotation.x += dt * 9.0
	for id in m3.nos.keys():
		if not vivos.has(id):
			var n: Node = m3.nos[id]
			if is_instance_valid(n):
				n.queue_free()
			m3.nos.erase(id)

# ---------------------------------------------------------------- festa do pinhão (Mata da Cascata)
static func _pinhao(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), F._cor_chao(.0).lightened(.12))
	mundo.camera(Vector3(0, 2.4, 7.4), Vector3(0, 2.6, 0), 56.0)
	var arvs := [[-10.5, -7.0, 1.5, 20.0], [-6.2, -5.4, 1.0, 140.0], [-2.0, -8.0, 1.3, 75.0], [2.4, -6.0, 1.1, 200.0], [6.8, -8.5, 1.6, 10.0], [10.5, -5.5, 1.0, 95.0]]
	for i in arvs.size():
		var av: Array = arvs[i]
		mundo.peca("araucaria_a" if i % 2 == 0 else "araucaria_b", Vector3(av[0], 0, av[1]), av[3], av[2])
	mundo.peca("rochedo_a", Vector3(8.0, 0, -2.6))
	mundo.peca("xaxim", Vector3(-8.0, 0, -2.8))
	# a festa: bandeirinhas, mesa com pinhão cozido, fogo com panela e gente olhando
	mundo.peca("bandeirinhas", Vector3(-4.0, 0, -3.4))
	mundo.peca("bandeirinhas", Vector3(1.5, 0, -3.4))
	mundo.peca("mesa_campo", Vector3(-6.0, 0, -1.6), 20.0)
	mundo.peca("fogo_chao", Vector3(6.2, 0, -1.4), 0.0, .8)
	m3.chama = mundo.chama(Vector3(6.2, .3, -1.4), .8)
	m3.plateia = mundo.plateia(["vovo", "padeira", "guri", "guria", "peao", "prenda_rosa"], Vector3(-7.8, 0, -.4), Vector3(-3.6, 0, -.4), -PI / 2.0 + .3)
	m3.plateia += mundo.plateia(["gaiteiro", "bolicheiro", "professora", "pescador"], Vector3(3.6, 0, -.4), Vector3(7.4, 0, -.4), -PI / 2.0 - .3)
	var ju: Node3D = _gente(F, mundo, "juca", "", Vector3(0, 0, 0), PI / 2.0)      # de costas, com o cesto erguido
	m3.juca = ju
	var cesta := Node3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .5; cm.bottom_radius = .36; cm.height = .36
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#c99a5a")
	mt.roughness = 1.0
	mi.material_override = mt
	cesta.add_child(mi)
	var aro := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .45; tm.outer_radius = .54
	aro.mesh = tm
	aro.material_override = mt
	aro.position.y = .18
	cesta.add_child(aro)
	mundo.raiz.add_child(cesta)
	m3.cesta = cesta
	m3.cx_ant = 0.0
	m3.pulo = 0.0
	m3.vermelho = 0.0

static func _no_pinhao(F: Node, mundo: Node, id: int, ouri: bool) -> Node3D:
	var m3: Dictionary = F.g.m3
	if m3.nos.has(id):
		return m3.nos[id]
	var n: Node3D
	if ouri:
		n = mundo.esfera(Vector3.ZERO, .22, Color("#3a2a1c"))
		for k in 10:
			var e: MeshInstance3D = mundo.cone(Vector3.ZERO, .03, .2, Color("#7b5a38"))
			e.get_parent().remove_child(e)
			n.add_child(e)
			var dir := Vector3(cos(k * 1.3), (float(k % 3) - 1.0) * .6, sin(k * 1.3)).normalized()
			e.position = dir * .24
			e.look_at_from_position(e.position, e.position * 2.0, Vector3.UP)
			e.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	else:
		n = mundo.esfera(Vector3.ZERO, .13, Color("#7a4a26"))
		n.scale = Vector3(.7, 1.3, .7)
		var ponta: MeshInstance3D = mundo.cone(Vector3.ZERO, .07, .09, Color("#d8b98a"))
		ponta.get_parent().remove_child(ponta)
		n.add_child(ponta)
		ponta.position = Vector3(0, .15, 0)
	m3.nos[id] = n
	return n

static func _at_pinhao(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	var g: Dictionary = F.g
	var ju: Node3D = m3.juca
	var x := (float(g.cx) - W / 2.0) / 45.0
	var anda: bool = absf(x - ju.position.x) > .01
	ju.position.x = x
	MUNDO.tocar(ju, "correr" if anda else "parado", 1.1)
	mundo.erguer_bracos(ju, dt)
	m3.pulo = maxf(0.0, float(m3.pulo) - dt)
	(m3.cesta as Node3D).position = Vector3(x, 1.72 + float(m3.pulo) * .25, 0.0)
	var vivos := {}
	for it in g.itens:
		var id: int = int(it.id)
		vivos[id] = true
		var no: Node3D = _no_pinhao(F, mundo, id, bool(it.ouri))
		var h: float = 7.0 - (float(it.y) + 10.0) / (H + 10.0) * 6.0
		no.position = Vector3((float(it.x) - W / 2.0) / 45.0, h, .5)
		no.rotation.z += dt * (3.0 if bool(it.ouri) else 5.0)
	for id in m3.nos.keys():
		if not vivos.has(id):
			var n: Node = m3.nos[id]
			if is_instance_valid(n):
				n.queue_free()
			m3.nos.erase(id)

# ---------------------------------------------------------------- churrasco (CTG)
static func _churrasco(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), F._cor_chao(.6))
	mundo.camera(Vector3(0, 3.4, 7.4), Vector3(0, .9, -.3), 44.0)
	mundo.peca("galpao_ctg", Vector3(0, 0, -8.5))
	mundo.peca("mesa_campo", Vector3(-3.8, 0, -3.0))
	mundo.peca("mesa_campo", Vector3(3.8, 0, -3.0))
	mundo.peca("bandeirinhas", Vector3(-2.5, 0, -2.2))
	mundo.peca("bandeirinhas", Vector3(2.5, 0, -2.2))
	mundo.peca("fogo_chao", Vector3(0, 0, 0), 0.0, 1.5)
	m3.chama = mundo.chama(Vector3(0, .35, 0), 1.6)
	m3.plateia = mundo.plateia(["vovo", "padeira", "bolicheiro", "professora"], Vector3(-5.5, 0, -4.4), Vector3(5.5, 0, -4.4), -PI / 2.0)
	m3.juca = _gente(F, mundo, "juca", "", Vector3(-2.7, 0, .4), 0.0)
	m3.tio = _gente(F, mundo, "assador", "Seu Gaudério", Vector3(2.7, 0, .4), PI)
	var esp := Node3D.new()
	mundo.raiz.add_child(esp)
	var pau: MeshInstance3D = mundo.caixa(Vector3(0, 0, 0), Vector3(4.0, .06, .06), Color("#5a3b22"))
	pau.get_parent().remove_child(pau)
	esp.add_child(pau)
	m3.carnes = []
	for k in 5:
		var carne: MeshInstance3D = mundo.caixa(Vector3(-1.2 + k * .6, 0, 0), Vector3(.42, .34, .34), Color("#e88f8f"))
		carne.get_parent().remove_child(carne)
		esp.add_child(carne)
		m3.carnes.append(carne)
	m3.esp = esp
	m3.tirou = 0.0

static func _at_churrasco(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var g: Dictionary = F.g
	m3.vibra = maxf(0.0, float(m3.vibra) - dt)
	for o in m3.plateia:
		MUNDO.tocar(o, "comemorar" if float(m3.vibra) > 0.0 else "acenar", 1.2 if float(m3.vibra) > 0.0 else .8)
	MUNDO.tocar(m3.juca, "segurando")
	MUNDO.tocar(m3.tio, "comemorar" if float(m3.vibra) > 0.0 else "parado", 1.2)
	m3.tirou = maxf(0.0, float(m3.tirou) - dt)
	var esp: Node3D = m3.esp
	var fora: bool = float(g.fim_rodada) > 0.0
	esp.position = Vector3(0, 1.15 + (.55 if fora else 0.0), 0)
	var cor := _cor_carne(float(g.pos))
	for carne in m3.carnes:
		((carne as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = cor
	var ch: CPUParticles3D = m3.chama
	ch.amount = int(30 * (1.2 + .5 * sin(float(g.t) * 3.0)) * 1.6)
	ch.emitting = not fora

# ---------------------------------------------------------------- torneio de pesca (Lagoa)
static func _pesca(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), Color("#a89468"), "", -1.4)
	mundo.camera(Vector3(-1.0, 3.0, 7.6), Vector3(-.6, .8, -.6), 46.0)
	mundo.agua(Vector3(0, -.1, -2.0), Vector2(60, 24))
	mundo.caixa(Vector3(0, -.55, -16.5), Vector3(60, 1.3, 8.0), Color("#b8a06a"))
	mundo.caixa(Vector3(0, -.55, 6.5), Vector3(60, 1.3, 4.0), Color("#b8a06a"))
	# trapiche largo de tábuas, com pilares dentro d'água e corrimão do lado do lago
	var tabua := Color("#8f6d3f")
	mundo.caixa(Vector3(-1.3, .42, .9), Vector3(11.6, .16, 3.6), tabua)
	for k in 13:
		mundo.caixa(Vector3(-6.8 + k * .92, .505, .9), Vector3(.05, .012, 3.6), Color("#5a3f22"))
	for k in 7:
		for zz in [-.7, 2.5]:
			mundo.caixa(Vector3(-6.7 + k * 1.95, -.2, zz), Vector3(.22, 1.4, .22), Color("#5a3b22"))
	for k in 7:
		mundo.caixa(Vector3(-6.7 + k * 1.95, .95, -.82), Vector3(.12, 1.0, .12), Color("#5a3b22"))
	mundo.caixa(Vector3(-.75, 1.4, -.82), Vector3(11.8, .1, .1), Color("#6b4a2a"))
	mundo.caixa(Vector3(-.75, 1.05, -.82), Vector3(11.8, .07, .07), Color("#6b4a2a"))
	mundo.peca("casa_pesca", Vector3(-9.0, 0, -4.0))
	mundo.peca("farol", Vector3(9.0, 0, -10.0))
	mundo.peca("barco_b", Vector3(5.0, -.1, -3.8), 70.0)
	mundo.peca("barco_a", Vector3(-6.0, -.1, -7.0), 10.0)
	mundo.peca("araucaria_a", Vector3(-12.0, 0, -9.0))
	m3.juca = _gente(F, mundo, "juca", "", Vector3(.8, .5, .9), 0.0)
	m3.tio = _gente(F, mundo, "pescador", "", Vector3(-1.8, .5, .7), 0.0)
	var boia := Node3D.new()
	mundo.raiz.add_child(boia)
	var b1: MeshInstance3D = mundo.esfera(Vector3.ZERO, .17, Color("#d9423a"))
	b1.get_parent().remove_child(b1)
	boia.add_child(b1)
	var b2: MeshInstance3D = mundo.esfera(Vector3(0, .17, 0), .1, Color("#fbefd5"))
	b2.get_parent().remove_child(b2)
	boia.add_child(b2)
	boia.position = Vector3(3.4, -.05, -1.2)
	m3.boia = boia
	var linha: MeshInstance3D = mundo.caixa(Vector3.ZERO, Vector3(.02, .02, 1.0), Color("#fbefd5"))
	m3.linha = linha
	m3.plateia = []
	m3.peixe = {}
	m3.estado_ant = ""
	m3.cena_t = 0.0

static func _at_pesca(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	var g: Dictionary = F.g
	m3.cena_t = float(m3.cena_t) + dt
	var boia: Node3D = m3.boia
	var fisgou: bool = g.estado == "fisgou"
	var base := Vector3(3.4, -.05, -1.2)
	if fisgou:
		boia.position = base + Vector3(0, -.12 - .08 * sin(float(g.t) * 30.0), 0)
	elif g.estado == "fim" and not m3.peixe.is_empty():
		boia.position = base
	else:
		boia.position = base + Vector3(0, sin(float(m3.cena_t) * 3.0) * .03, 0)
	if g.estado != m3.estado_ant:
		if fisgou:
			mundo.poeira(boia.position, Color(.85, .95, 1.0, .9), 14, 1.6, .6)
			MUNDO.uma_vez(m3.juca, "pescar_fisgar")
		elif g.estado == "espera":
			MUNDO.uma_vez(m3.juca, "pescar_lancar")
		m3.estado_ant = g.estado
	var an := (m3.juca as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an != null and not an.is_playing():
		MUNDO.tocar(m3.juca, "pescar_esperar")
	MUNDO.tocar(m3.tio, "parado")
	# a linha vai da vara (mão do Juca) até a boia
	var mao: Vector3 = (m3.juca as Node3D).position + Vector3(.7, 1.6, 0)
	var meio := (mao + boia.position) * .5
	var l: MeshInstance3D = m3.linha
	l.position = meio
	l.look_at_from_position(meio, boia.position, Vector3.UP)
	(l.mesh as BoxMesh).size = Vector3(.02, .02, mao.distance_to(boia.position))
	# o peixe pulado
	if not m3.peixe.is_empty():
		var p: Dictionary = m3.peixe
		p.t = float(p.t) + dt
		if not p.has("no"):
			var corpo: MeshInstance3D = mundo.esfera(Vector3.ZERO, .3, Color("#e8903a"))
			corpo.scale = Vector3(1.8, .8, .6)
			p.no = corpo
			mundo.poeira(boia.position, Color(.85, .95, 1.0, .9), 16, 2.0, .7)
		var u: float = clampf(float(p.t) / 1.0, 0.0, 1.0)
		var alvo: Vector3 = (m3.juca as Node3D).position + Vector3(.6, 1.0, .4)
		(p.no as Node3D).position = base.lerp(alvo, u) + Vector3(0, 3.0 * 4.0 * u * (1.0 - u), 0)
		(p.no as Node3D).rotation.z = u * TAU
		if u >= 1.0:
			(p.no as Node).queue_free()
			m3.peixe = {}

# ---------------------------------------------------------------- fandango e chula (ritmo com dançarinos)
static func _danca(F: Node, f: Dictionary, tela: Control, mundo: Node, lugar: String) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), F._cor_chao(.0 if lugar == "vila" else .6))
	mundo.camera(Vector3(-1.5, 2.0, 6.0), Vector3(-1.6, 1.0, .6), 46.0)
	if lugar == "vila":
		mundo.peca("coreto", Vector3(-5.4, 0, -3.6))
		mundo.peca("chafariz", Vector3(1.8, 0, -6.4))
		mundo.peca("casa_azul", Vector3(-1.0, 0, -11.0))
		mundo.peca("bandeirinhas", Vector3(-3.0, 0, -1.8))
		mundo.peca("bandeirinhas", Vector3(1.0, 0, -1.8))
		mundo.peca("poste", Vector3(-8.5, 0, 0.0))
		mundo.peca("poste", Vector3(3.8, 0, 0.0))
		m3.tio = _gente(F, mundo, "gaiteiro", "Tio Nestor", Vector3(-4.6, 0, -1.2), -PI / 2.0)
	else:
		mundo.peca("galpao_ctg", Vector3(-2.5, 0, -9.0))
		mundo.peca("mastro_rs", Vector3(-7.0, 0, -4.2))
		mundo.peca("mastro_br", Vector3(2.0, 0, -4.2))
		mundo.peca("bandeirinhas", Vector3(-3.0, 0, -3.4))
		mundo.peca("bandeirinhas", Vector3(-.5, 0, -3.4))
		mundo.peca("mesa_campo", Vector3(-8.0, 0, -2.0))
		m3.tio = _gente(F, mundo, "gaiteiro", "Tio Nestor", Vector3(-6.0, 0, -1.4), -PI / 2.0)
	m3.plateia = mundo.plateia(["vovo", "padeira", "guri", "bolicheiro", "professora", "guria", "padre", "pescador"], Vector3(-8.4, 0, -4.8), Vector3(3.6, 0, -4.8), -PI / 2.0)
	var par := "prenda_azul" if lugar == "vila" else "prenda_rosa"
	m3.juca = _gente(F, mundo, "juca", "", Vector3(-3.0, 0, 1.0), 0.0)
	m3.par = _gente(F, mundo, par, "Anita" if lugar == "vila" else "", Vector3(-1.6, 0, 1.0), PI)
	m3.ritmo_t = 0.0
	m3.giro = 0.0

static func _virada(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), Color("#c8b27c"), "", -1.4)
	mundo.noite()
	mundo.camera(Vector3(-1.2, 1.9, 9.4), Vector3(-.6, 3.6, -3.0), 52.0)
	mundo.agua(Vector3(0, -.1, -6.0), Vector2(70, 22), Color(.1, .2, .42, .92))
	mundo.caixa(Vector3(0, -.55, 6.0), Vector3(70, 1.3, 9.0), Color("#a89468"))
	mundo.caixa(Vector3(0, -.55, -19.0), Vector3(70, 1.3, 6.0), Color("#a89468"))
	mundo.peca("farol", Vector3(-9.0, 0, -9.0))
	mundo.peca("trapiche", Vector3(-1.0, 0, 1.0), 0.0)
	mundo.peca("barco_a", Vector3(3.5, -.1, -3.5), 80.0)
	mundo.peca("araucaria_a", Vector3(-10.5, 0, 2.0))
	mundo.peca("bandeirinhas", Vector3(-6.0, 0, 3.0))
	mundo.peca("bandeirinhas", Vector3(-1.0, 0, 3.0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffcf86")
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.position = Vector3(-3.0, 2.6, 3.0)
	mundo.raiz.add_child(lamp)
	var luz2 := OmniLight3D.new()      # luz quente na frente da torcida, que olha para os fogos de costas para a câmera
	luz2.light_color = Color("#ffe0b0")
	luz2.light_energy = 3.0
	luz2.omni_range = 11.0
	luz2.position = Vector3(-2.5, 2.4, 7.0)
	mundo.raiz.add_child(luz2)
	m3.plateia = mundo.plateia(["vovo", "padeira", "guri", "bolicheiro", "professora", "guria", "padre", "pescador", "gaiteiro", "prenda_rosa"], Vector3(-8.0, 0, 3.4), Vector3(3.0, 0, 3.4), PI / 2.0 + PI * 0.0)
	m3.juca = _gente(F, mundo, "juca", "", Vector3(-3.0, 0, 4.4), PI / 2.0)
	m3.ritmo_t = 0.0
	m3.giro = 0.0

static func _at_danca(F: Node, dt: float) -> void:
	var m3: Dictionary = F.g.m3
	var id: String = F.g.f.id
	m3.vibra = maxf(0.0, float(m3.vibra) - dt)
	m3.ritmo_t = maxf(0.0, float(m3.ritmo_t) - dt)
	var dancando: bool = float(m3.ritmo_t) > 0.0
	for o in m3.plateia:
		MUNDO.tocar(o, "comemorar" if (float(m3.vibra) > 0.0 or id == "virada") else "acenar", 1.2 if float(m3.vibra) > 0.0 else .8)
	if id == "virada":
		MUNDO.tocar(m3.juca, "comemorar" if dancando else "acenar", 1.2)
		return
	m3.giro = float(m3.giro) + dt * (4.0 if dancando else 0.0)
	var vel := 1.6 if id == "chula" else 1.1
	MUNDO.tocar(m3.juca, "comemorar" if dancando else "parado", vel)
	MUNDO.tocar(m3.par, "comemorar" if dancando else "parado", vel)
	MUNDO.tocar(m3.tio, "comemorar" if dancando else "parado", 1.0)
	# o casal gira em torno do meio quando acerta
	var centro := Vector3(-2.3, 0, 1.0)
	var a: float = .5 * sin(float(m3.giro) * .7)      # o par balança de lado: a câmera sempre vê os dois de perfil
	(m3.juca as Node3D).position = centro + Vector3(cos(a), 0, sin(a)) * .7
	(m3.par as Node3D).position = centro - Vector3(cos(a), 0, sin(a)) * .7
	(m3.juca as Node3D).rotation.y = -a + PI      # de frente um para o outro; a câmera vê o par de lado
	(m3.par as Node3D).rotation.y = -a

# ---------------------------------------------------------------- ceia de Natal (praça da Vila)
static func _natal(F: Node, f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = F.g.m3
	mundo.montar(F.jogo, tela, Vector2(W, H), Color("#c3d0e0"), "")   # praça nevada
	mundo.noite()
	mundo.camera(Vector3(0, 2.6, 8.4), Vector3(0, .0, -1.0), 56.0)
	mundo.peca("igreja", Vector3(0, 0, -11.0))
	mundo.peca("coreto", Vector3(-8.0, 0, -5.0))
	mundo.peca("casa_rosa", Vector3(8.0, 0, -9.0))
	mundo.peca("mesa_campo", Vector3(3.6, 0, -1.8))
	mundo.peca("mesa_campo", Vector3(5.6, 0, -1.8))
	mundo.peca("bandeirinhas", Vector3(-4.0, 0, -3.8))
	mundo.peca("bandeirinhas", Vector3(1.0, 0, -3.8))
	# a árvore de Natal: três cones de verde, estrela e luzinhas
	var tx := -2.6
	mundo.caixa(Vector3(tx, .3, -1.6), Vector3(.35, .6, .35), Color("#5a3b22"))
	for k in 3:
		mundo.cone(Vector3(tx, 1.15 + k * .8, -1.6), 1.25 - k * .3, 1.4, Color("#2d6a35").lightened(k * .06))
	mundo.esfera(Vector3(tx, 3.7, -1.6), .2, Color("#ffd36b"), 3.0)
	for i in 14:
		var ang := i * 2.4
		var alt := 1.0 + float(i) * .19
		var rr := (1.25 - (alt - .5) / 3.0 * 1.0) * .8
		mundo.esfera(Vector3(tx + cos(ang) * rr, alt, -1.6 + sin(ang) * rr + .3), .07, [Color("#e8584a"), Color("#ffd36b"), Color("#5bc0de")][i % 3], 2.5)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ffd9a0")
	luz.light_energy = 2.0
	luz.omni_range = 8.0
	luz.position = Vector3(tx, 2.2, 0.0)
	mundo.raiz.add_child(luz)
	m3.presentes = []
	m3.juca = _gente(F, mundo, "juca", "", Vector3(-1.0, 0, 1.4), -PI / 2.0 + .4)
	m3.arv_x = tx
	m3.viz = null
	m3.viz_id = ""
	m3.plateia = []
	m3.vibra = 0.0

static func natal_vizinho(F: Node, quem: String) -> void:
	var m3: Dictionary = F.g.m3
	var mundo: Node = F.g.mundo
	if m3.viz != null and is_instance_valid(m3.viz):
		(m3.viz as Node).queue_free()
	var id: String = POR_NOME.get(quem, "vovo")
	var o: Node3D = mundo.morador(id, quem)
	o.position = Vector3(.8, 0, .6)
	o.rotation.y = -PI / 2.0 - .5
	MUNDO.tocar(o, "acenar")
	m3.viz = o
	for k in range(m3.presentes.size(), int(F.g.acertos)):
		var cor: Color = [Color("#c9473a"), Color("#4f8fc9"), Color("#e8b73a")][k % 3]
		var cx: float = float(m3.arv_x) + .5 + k * .7
		var caixa: MeshInstance3D = mundo.caixa(Vector3(cx, .25, -.5 + k * .1), Vector3(.5, .5, .5), cor)
		var fita: MeshInstance3D = mundo.caixa(Vector3(cx, .25, -.5 + k * .1), Vector3(.1, .52, .52), Color("#fbefd5"))
		caixa.scale = Vector3.ONE * .1
		caixa.create_tween().tween_property(caixa, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_BACK)
		m3.presentes.append(caixa)
		mundo.fogos(Vector3(cx, 1.4, -.5), Color("#ffd36b"))
		m3.vibra = 1.2
