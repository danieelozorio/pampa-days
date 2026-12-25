class_name IlustraUi
extends Control
## Ilustrações pequenas (vetor, 36 px) para o cabeçalho das janelas: cuia, erva-mate, ferradura e quero-quero.
## Desenhadas em código, nítidas em qualquer tamanho de tela.

var tipo := "cuia":
	set(v):
		tipo = v
		queue_redraw()

func _init() -> void:
	custom_minimum_size = Vector2(38, 38)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

static func tipo_de(titulo: String) -> String:
	var t := titulo.to_lower()
	if t.contains("remessa") or t.contains("jogo"):
		return "cuia"
	if t.contains("calend"):
		return "ferradura"
	if t.contains("caderno"):
		return "quero"
	if t.contains("álbum") or t.contains("album"):
		return "erva"
	return ["cuia", "erva", "ferradura", "quero"][absi(t.hash()) % 4]

func _draw() -> void:
	var d: Color = EstiloUi.cor_destaque()
	match tipo:
		"cuia": _cuia()
		"erva": _erva()
		"coracao": _coracao()
		"ferradura": _ferradura(d)
		_: _quero()

## Coração (janelas dos moradores): dois lóbulos e a ponta, com brilho.
func _coracao() -> void:
	var c := Vector2(19, 19)
	var pts := PackedVector2Array()
	for i in range(0, 41):
		var a := TAU * i / 40.0
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		pts.append(c + Vector2(x, y) * .95 + Vector2(0, -1))
	draw_colored_polygon(pts, Color("#d94a64"))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#ffb3c0", .9), 1.6, true)
	draw_circle(c + Vector2(-6, -6), 2.4, Color("#ffd3da", .85))

func _cuia() -> void:
	var c := Vector2(19, 17)
	# erva em montinho, cuia de couro (meia-lua) e a bomba de prata
	var monte := PackedVector2Array()
	for i in range(0, 13):
		var a := PI + PI * i / 12.0
		monte.append(c + Vector2(cos(a) * 11.0, sin(a) * 6.0 - 1))
	draw_colored_polygon(monte, Color("#5f9a3c"))
	var copo := PackedVector2Array()
	for i in range(0, 17):
		var a := PI * i / 16.0
		copo.append(c + Vector2(cos(a) * 12.0, sin(a) * 13.0))
	draw_colored_polygon(copo, Color("#9a6430"))
	draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), Color("#d8a560"), 2.2, true)
	draw_arc(c + Vector2(0, 2), 9.0, .35, PI - .35, 12, Color("#c9122b", .9), 2.0, true)   # faixa vermelha, lenço
	draw_line(Vector2(24, 3), Vector2(19, 15), Color("#e6e9ee"), 2.2, true)
	draw_circle(Vector2(24, 3), 1.8, Color("#e6e9ee"))

func _erva() -> void:
	var verde := Color("#6aa84a")
	draw_line(Vector2(19, 35), Vector2(19, 10), Color("#4d7a35"), 2.2, true)
	for par in [[Vector2(19, 26), -1.0, 11.0], [Vector2(19, 19), 1.0, 11.0], [Vector2(19, 13), -1.0, 9.0], [Vector2(19, 8), 1.0, 8.0]]:
		_folha(par[0], par[1], par[2], verde)
	_folha(Vector2(19, 3), 0.0, 8.0, verde)

func _folha(base: Vector2, lado: float, comp: float, cor: Color) -> void:
	var dir := Vector2(lado * 0.8, -0.6).normalized() if lado != 0.0 else Vector2(0, -1)
	var perp := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([base, base + dir * comp * .5 + perp * comp * .28, base + dir * comp, base + dir * comp * .5 - perp * comp * .28])
	draw_colored_polygon(pts, cor)
	draw_line(base, base + dir * comp * .9, cor.darkened(.3), 1.0, true)

func _ferradura(d: Color) -> void:
	var c := Vector2(19, 20)
	draw_arc(c, 11.0, -PI / 2.0 + .75, PI * 1.5 - .75, 28, d, 5.0, true)
	for i in 3:
		var a := -PI / 2.0 + 1.15 + i * ((PI * 2 - 2.3) / 2.0)
		draw_circle(c + Vector2(cos(a), sin(a)) * 11.0, 1.1, Color(0, 0, 0, .55))
	draw_line(c + Vector2(cos(-PI / 2 + .75), sin(-PI / 2 + .75)) * 11.0, c + Vector2(cos(-PI / 2 + .75), sin(-PI / 2 + .75)) * 11.0 + Vector2(0, -1), d, 5.0, true)

func _quero() -> void:
	# quero-quero visto de lado: corpo cinza, peito preto, barriga branca, topete e pernas finas
	var corpo := PackedVector2Array([Vector2(8, 20), Vector2(14, 12), Vector2(24, 12), Vector2(31, 17), Vector2(28, 25), Vector2(16, 27)])
	draw_colored_polygon(corpo, Color("#8f8b7c"))
	draw_colored_polygon(PackedVector2Array([Vector2(14, 22), Vector2(28, 25), Vector2(24, 28), Vector2(14, 27)]), Color("#f4efe3"))
	draw_circle(Vector2(25, 15), 5.6, Color("#e9e4d4"))        # cabeça
	draw_colored_polygon(PackedVector2Array([Vector2(20, 14), Vector2(26, 9), Vector2(30, 14), Vector2(25, 18)]), Color("#2b2a28"))   # capuz preto
	draw_line(Vector2(24, 10), Vector2(19, 5), Color("#2b2a28"), 1.6, true)   # topete
	draw_line(Vector2(25, 10), Vector2(22, 4), Color("#2b2a28"), 1.6, true)
	draw_colored_polygon(PackedVector2Array([Vector2(30, 14), Vector2(35, 16), Vector2(30, 17)]), Color("#d9a441"))   # bico
	draw_circle(Vector2(27.5, 14), .9, Color("#1b1a18"))
	draw_colored_polygon(PackedVector2Array([Vector2(8, 20), Vector2(3, 24), Vector2(9, 24)]), Color("#2b2a28"))   # cauda
	draw_line(Vector2(19, 27), Vector2(19, 35), Color("#c0392b"), 1.6, true)
	draw_line(Vector2(24, 27), Vector2(25, 35), Color("#c0392b"), 1.6, true)
