class_name GregaUi
extends Control
## Grega fina e discreta (meandro gaúcho) desenhada em vetor, só sob o título das janelas.

func _init() -> void:
	custom_minimum_size = Vector2(0, 9)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var cor := Color(EstiloUi.cor_destaque(), .5)
	var passo := 14.0
	var x := 0.0
	while x + passo <= size.x:
		var pts := PackedVector2Array([
			Vector2(x, 7.5), Vector2(x, 1.5), Vector2(x + 9, 1.5), Vector2(x + 9, 5.5),
			Vector2(x + 4.5, 5.5), Vector2(x + 4.5, 3.5), Vector2(x + 7, 3.5)])
		draw_polyline(pts, cor, 1.1, true)
		draw_line(Vector2(x + 9, 7.5), Vector2(x + passo, 7.5), cor, 1.1, true)
		x += passo
