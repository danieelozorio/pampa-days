extends SceneTree
## Tira os remendos escuros no meio das áreas de pano claro (aventais, saias, camisas): pontos escuros cercados de creme viram creme.
## Roda uma vez (godot --headless --path projeto --script res://ferramentas/texturas_remendos.gd) e regrava os .jpg.
const R := 4        # janela de (2R+1)^2 pixels
func _creme(c: Color) -> bool:
	return minf(c.r, minf(c.g, c.b)) > .6 and maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) < .3 and c.r >= c.b

func _initialize() -> void:
	var dir := DirAccess.open("res://assets/modelos/pessoas")
	for f in dir.get_files():
		if not f.ends_with(".jpg"):
			continue
		var im := Image.load_from_file("res://assets/modelos/pessoas/" + f)
		im.convert(Image.FORMAT_RGB8)
		var w := im.get_width()
		var h := im.get_height()
		# soma acumulada da máscara de creme (imagem integral)
		var ii := PackedInt32Array()
		ii.resize((w + 1) * (h + 1))
		for y in h:
			var linha := 0
			for x in w:
				linha += 1 if _creme(im.get_pixel(x, y)) else 0
				ii[(y + 1) * (w + 1) + x + 1] = ii[y * (w + 1) + x + 1] + linha
		var n := 0
		var out := im.duplicate() as Image
		for y in range(R, h - R):
			for x in range(R, w - R):
				if _creme(im.get_pixel(x, y)):
					continue
				var x0 := x - R
				var y0 := y - R
				var x1 := x + R + 1
				var y1 := y + R + 1
				var cont := ii[y1 * (w + 1) + x1] - ii[y0 * (w + 1) + x1] - ii[y1 * (w + 1) + x0] + ii[y0 * (w + 1) + x0]
				if cont >= 60:       # de 81: quase tudo em volta é pano claro
					var fio := .93 if (x / 2 + y / 2) % 2 == 0 else 1.0
					var g := fio * (.9 if (x % 24 < 3 or y % 24 < 3) else 1.0)
					out.set_pixel(x, y, Color(.9 * g, .84 * g, .72 * g))
					n += 1
		out.save_jpg("res://assets/modelos/pessoas/" + f, .92)
		print(f, " remendos trocados: ", n)
	quit()
