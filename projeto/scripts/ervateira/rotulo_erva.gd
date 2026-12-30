class_name RotuloErva
extends Control
## Desenha o rótulo da marca (pacote) ou o letreiro (fachada, banca da festa). Tudo vetor, com as fontes do jogo e o
## símbolo escolhido (assets/interface/marcas). O mesmo desenho serve para o pacote 3D, a prévia e o ícone.

var marca: Node
var dados := {}
var variedade := "tradicional"
var letreiro := false

const PASTA := "res://assets/interface/marcas/%s.png"

func _fonte(rustica: bool) -> Font:
	return marca.jogo.hud.fonte_t if rustica else marca.jogo.hud.fonte_b

static func claro(c: Color) -> bool:
	return c.get_luminance() > .5

## Texto centrado que encolhe até caber em larg.
func _texto(t: String, y: float, larg: float, tam: int, cor: Color, rustica := true, cx := -1.0) -> void:
	if t == "":
		return
	var f := _fonte(rustica)
	while tam > 9 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
		tam -= 1
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, Vector2((cx if cx >= 0 else size.x / 2.0) - w / 2.0, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

## Nome em até duas linhas.
func _nome(t: String, y: float, larg: float, tam: int, cor: Color) -> void:
	var f := _fonte(true)
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= larg * 1.12 or not t.contains(" "):
		_texto(t, y + tam * .3, larg, tam, cor)
		return
	var p := t.split(" ")
	var melhor := 1
	var dif := 1e9
	for k in range(1, p.size()):
		var a := " ".join(p.slice(0, k)).length()
		var d := absf(a - (t.length() - a))
		if d < dif:
			dif = d
			melhor = k
	_texto(" ".join(p.slice(0, melhor)), y, larg, tam, cor)
	_texto(" ".join(p.slice(melhor)), y + tam * .98, larg, tam, cor)

func _simbolo(c: Vector2, lado: float, cor: Color) -> void:
	draw_texture_rect(marca.simbolo(dados.simbolo), Rect2(c - Vector2.ONE * lado / 2.0, Vector2.ONE * lado), false, cor)

func _folha(p: Vector2, a: float, c: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(p + Vector2(sin(t * PI) * c * .3, -t * c).rotated(a))
	for k in range(7, 0, -1):
		var t := k / 8.0
		pts.append(p + Vector2(-sin(t * PI) * c * .3, -t * c).rotated(a))
	draw_colored_polygon(pts, cor)

func _coxilha(y: float, alto: float, fase: float, cor: Color, r: Rect2) -> void:
	var pts := PackedVector2Array()
	for k in 25:
		var t := k / 24.0
		pts.append(Vector2(r.position.x + r.size.x * t, minf(r.end.y, r.position.y + y + sin(t * 5.0 + fase) * alto)))
	pts.append(r.end)
	pts.append(Vector2(r.position.x, r.end.y))
	draw_colored_polygon(pts, cor)

## A paisagem do rótulo: 0 coxilhas, 1 erval em linha, 2 galpão ao entardecer, 3 noite estrelada.
func _ilustracao(r: Rect2) -> void:
	var il: int = int(dados.ilustra)
	var ceu: Color = [Color("#f6dfa4"), Color("#e8efc4"), Color("#f2a860"), Color("#22304f")][il]
	draw_rect(r, ceu)
	var h := r.size.y
	var w := r.size.x
	if il == 3:
		for k in 22:
			draw_circle(r.position + Vector2(fmod(k * 71.3, w), fmod(k * 37.7, h * .5)), 1.6 + k % 3 * .6, Color(1, 1, .85, .9))
		draw_circle(r.position + Vector2(w * .78, h * .24), h * .1, Color("#fbf0cf"))
		draw_circle(r.position + Vector2(w * .74, h * .21), h * .09, ceu)
	else:
		draw_circle(r.position + Vector2(w * (.72 if il != 1 else .24), h * .4), h * .15, Color("#fff3c4") if il != 2 else Color("#ffe08a"))
	var verdes: Array = [[Color("#9dba6a"), Color("#6f9a45"), Color("#3f7038")], [Color("#a9c878"), Color("#7fa848"), Color("#4f8036")],
		[Color("#b5793f"), Color("#7d5a36"), Color("#4a3a28")], [Color("#38506a"), Color("#2a4348"), Color("#1c3030")]][il]
	_coxilha(h * .55, h * .05, .4, verdes[0], r)
	_coxilha(h * .68, h * .05, 2.6, verdes[1], r)
	if il == 2:   # galpão de contraluz
		var g := r.position + Vector2(w * .24, h * .62)
		draw_rect(Rect2(g + Vector2(-w * .1, -h * .14), Vector2(w * .2, h * .2)), Color("#5a2f22"))
		draw_colored_polygon(PackedVector2Array([g + Vector2(-w * .13, -h * .13), g + Vector2(0, -h * .28), g + Vector2(w * .13, -h * .13)]), Color("#3a1f18"))
		draw_rect(Rect2(g + Vector2(-w * .03, -h * .04), Vector2(w * .06, h * .1)), Color("#ffce6a"))
	if il == 0 or il == 3:   # araucária e umbu ao longe
		for q in [[.16, .6, 1.0], [.88, .62, .8]]:
			var b := r.position + Vector2(w * q[0], h * q[1])
			draw_line(b, b - Vector2(0, h * .2 * q[2]), Color("#3b2a20"), 4.0)
			for k in 3:
				draw_circle(b - Vector2((k - 1) * h * .07, h * (.2 + (.03 if k == 1 else 0.0)) * q[2]), h * .055 * q[2], Color("#2f5a34") if il == 0 else Color("#142626"))
	_coxilha(h * .82, h * .03, 4.4, verdes[2], r)
	if il == 1:   # fileiras do erval
		for l in 3:
			for k in 11:
				var p := r.position + Vector2(w * (k + .5 * (l % 2)) / 10.0, h * (.7 + l * .1))
				if p.x > r.position.x + 8 and p.x < r.end.x - 8:
					draw_circle(p, h * (.035 + l * .012), Color("#2f6b34").lerp(Color("#214e32"), l * .4))
					draw_circle(p + Vector2(-2, -3), h * (.02 + l * .006), Color("#6fa648"))

func _ramos(y: float, cor: Color, larg: float) -> void:
	for s in [-1.0, 1.0]:
		for k in 5:
			_folha(Vector2(size.x / 2.0 + s * (larg * .5 - k * larg * .085), y), s * (-1.0 + k * .06), larg * .1, cor)

func _draw() -> void:
	if marca == null or dados.is_empty():
		return
	if letreiro:
		_desenhar_letreiro()
		return
	var w := size.x
	var h := size.y
	var c1 := Color(dados.cor1)
	var c2 := Color(dados.cor2)
	var v: Dictionary = ItensErva.VARIEDADES[variedade]
	var tinta := Color("#2a1c12")
	var papel := Color("#f7ecd2")
	match int(dados.estilo):
		1:   # Cartaz: a cor da marca inteira, com o sol de raios atrás do símbolo
			draw_rect(Rect2(0, 0, w, h), c1)
			for k in 24:
				if k % 2 == 0:
					var a := TAU * k / 24.0
					draw_colored_polygon(PackedVector2Array([Vector2(w / 2, h * .43), Vector2(w / 2, h * .43) + Vector2.from_angle(a) * h, Vector2(w / 2, h * .43) + Vector2.from_angle(a + TAU / 24.0) * h]), Color(c2, .16))
			draw_rect(Rect2(0, 0, w, h * .27), c1.darkened(.25))
			var cn := papel if not claro(c1) else tinta
			_nome(dados.nome, h * .12, w * .88, int(w * .15), cn)
			draw_circle(Vector2(w / 2, h * .46), w * .27, c2)
			draw_arc(Vector2(w / 2, h * .46), w * .29, 0, TAU, 48, papel, 4.0, true)
			_simbolo(Vector2(w / 2, h * .46), w * .4, c1.darkened(.1) if claro(c2) else papel)
			_texto(dados.slogan, h * .72, w * .84, int(w * .062), cn, false)
		2:   # Antigo: papel, medalhão oval e ramos
			draw_rect(Rect2(0, 0, w, h), papel)
			for k in [[.03, 5.0, c1], [.055, 1.6, c1]]:
				draw_rect(Rect2(w * k[0], w * k[0], w * (1 - 2 * k[0]), h - w * 2 * k[0]), k[2], false, k[1])
			_nome(dados.nome, h * .15, w * .8, int(w * .14), c1 if not claro(c1) else c1.darkened(.5))
			draw_set_transform(Vector2(w / 2, h * .49), 0, Vector2(1.25, 1))
			draw_circle(Vector2.ZERO, h * .165, c1)
			draw_arc(Vector2.ZERO, h * .178, 0, TAU, 48, c2, 4.0, true)
			draw_set_transform(Vector2.ZERO)
			_simbolo(Vector2(w / 2, h * .49), h * .25, papel if not claro(c1) else tinta)
			_ramos(h * .71, c1.lerp(Color("#357a42"), .5), w * .8)
			_texto(dados.slogan, h * .755, w * .74, int(w * .058), tinta, false)
		_:   # Campeiro: a paisagem no meio e o símbolo num selo
			draw_rect(Rect2(0, 0, w, h), papel)
			draw_rect(Rect2(0, 0, w, h * .27), c1)
			_nome(dados.nome, h * .115, w * .88, int(w * .15), papel if not claro(c1) else tinta)
			_ilustracao(Rect2(0, h * .27, w, h * .4))
			draw_rect(Rect2(0, h * .265, w, 6), c2)
			draw_rect(Rect2(0, h * .665, w, 6), c2)
			draw_circle(Vector2(w / 2, h * .47), w * .205, papel)
			draw_circle(Vector2(w / 2, h * .47), w * .19, c1)
			_simbolo(Vector2(w / 2, h * .47), w * .28, papel if not claro(c1) else tinta)
			_texto(dados.slogan, h * .74, w * .86, int(w * .062), tinta, false)
	# faixa da variedade: a cor muda, o lugar não
	var fx := Rect2(0, h * .79, w, h * .135)
	draw_rect(fx, Color(v.cor))
	draw_rect(Rect2(0, fx.position.y, w, 4), Color(v.cor2))
	draw_rect(Rect2(0, fx.end.y - 4, w, 4), Color(v.cor2))
	_texto("ERVA-MATE", h * .833, w * .8, int(w * .055), Color(v.cor2).lightened(.35), false)
	_texto(String(v.nome).to_upper(), h * .9, w * .86, int(w * .1), papel, false)
	_texto("Peso líquido 1 kg · Feita no sítio", h * .972, w * .86, int(w * .045), tinta if int(dados.estilo) != 1 or claro(c1) else papel, false)

func _desenhar_letreiro() -> void:
	var w := size.x
	var h := size.y
	var c1 := Color(dados.cor1)
	var c2 := Color(dados.cor2)
	var dourado: bool = marca.dona.reputacao_nivel() >= 5 or marca.dona.festival.ouro()
	draw_rect(Rect2(0, 0, w, h), c1)
	for k in 5:   # tábuas do letreiro
		draw_line(Vector2(0, h * k / 5.0), Vector2(w, h * k / 5.0), Color(0, 0, 0, .13), 2.0)
	draw_rect(Rect2(5, 5, w - 10, h - 10), Color("#f2c65a") if dourado else c2, false, 5.0)
	var tinta := Color("#fdf0cd") if not claro(c1) else Color("#2a1c12")
	if dourado:
		tinta = Color("#ffd970") if not claro(c1) else tinta
	var lado := h * .84
	_simbolo(Vector2(h * .62, h / 2.0), lado, tinta)
	if w > h * 5.0:
		_simbolo(Vector2(w - h * .62, h / 2.0), lado, tinta)
	var cx := w / 2.0 if w > h * 5.0 else (h * 1.1 + w) / 2.0
	var larg := w - h * 2.5 if w > h * 5.0 else w - h * 1.35
	var com: bool = dados.slogan != ""
	_texto(dados.nome, h * (.58 if com else .68), larg, int(h * .5), tinta, true, cx)
	if com:
		_texto(dados.slogan, h * .84, larg, int(h * .19), tinta, false, cx)
