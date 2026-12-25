class_name CoracoesUi
extends Control
## Corações de amizade desenhados em código (a fonte do jogo não tem ♥ e ♡: apareciam quadradinhos).
## cheios de total; por_linha > 0 quebra em fileiras; centro alinha as fileiras ao meio.

var cheios := 0
var total := 0
var lado := 14.0
var por_linha := 0
var centro := false

static func novo(c: int, t: int, l: float, linha: int = 0, no_centro: bool = false) -> CoracoesUi:
	var r := CoracoesUi.new()
	r.cheios = c
	r.total = t
	r.lado = l
	r.por_linha = linha
	r.centro = no_centro
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = r._medida()
	return r

func _colunas() -> int:
	return total if por_linha <= 0 else mini(por_linha, total)

func _medida() -> Vector2:
	var cols := _colunas()
	if cols <= 0:
		return Vector2.ZERO
	var linhas := int(ceil(float(total) / cols))
	return Vector2(cols * (lado + 3.0) - 3.0, linhas * (lado + 4.0) - 4.0)

func _coracao(centro_h: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var t := TAU * i / 28.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(centro_h + Vector2(x, y + 1.0) * (lado / 34.0))
	return pts

func _draw() -> void:
	var cols := _colunas()
	if cols <= 0:
		return
	var rosa := Color("#ff6f86")
	for i in total:
		var lin := i / cols
		var col := i % cols
		var n_na_linha := mini(cols, total - lin * cols)
		var desloc := (size.x - (n_na_linha * (lado + 3.0) - 3.0)) / 2.0 if centro else 0.0
		var c := Vector2(desloc + col * (lado + 3.0) + lado / 2.0, lin * (lado + 4.0) + lado / 2.0)
		var pts := _coracao(c)
		if i < cheios:
			draw_colored_polygon(pts, rosa)
		else:
			pts.append(pts[0])
			draw_polyline(pts, Color(rosa, .75), 1.4, true)
