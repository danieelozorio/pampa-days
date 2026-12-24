extends SceneTree
## Tira as manchas brancas chapadas das texturas das pessoas (saias, aventais, camisas): o branco puro vira creme de lã
## com trama e variação suave. Roda uma vez e regrava os .jpg (godot --headless --path projeto --script res://ferramentas/texturas_gente.gd).
func _initialize() -> void:
	var dir := DirAccess.open("res://assets/modelos/pessoas")
	for f in dir.get_files():
		if not f.ends_with(".jpg"):
			continue
		var im := Image.load_from_file("res://assets/modelos/pessoas/" + f)
		im.convert(Image.FORMAT_RGB8)
		var n := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(f)
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				var mn := minf(c.r, minf(c.g, c.b))
				var mx := maxf(c.r, maxf(c.g, c.b))
				if mn > .78 and mx - mn < .14:
					var fio := .93 if (x / 2 + y / 2) % 2 == 0 else 1.0
					var xadrez := .9 if (x % 24 < 3 or y % 24 < 3) else 1.0
					var ruido := .96 + .04 * sin(x * .11 + sin(y * .07) * 3.0) * cos(y * .13)
					var g := fio * xadrez * ruido
					im.set_pixel(x, y, Color(.9 * g, .84 * g, .72 * g))
					n += 1
		im.save_jpg("res://assets/modelos/pessoas/" + f, .92)
		print(f, " ", im.get_width(), "x", im.get_height(), " pixels brancos trocados: ", n)
	quit()
