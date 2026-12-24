extends SceneTree
# Preenche o fundo preto do atlas da ovelha com a cor vizinha (acaba com as manchas escuras da lã).
func _init() -> void:
	for n in ["branca", "marrom", "preta"]:
		var caminho := "res://assets/modelos/animais/ovelha_%s.png" % n
		var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width(); var h := img.get_height()
		var cheio := PackedByteArray(); cheio.resize(w * h)
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				cheio[y * w + x] = 1 if (c.r + c.g + c.b > 0.06 or c.a < 0.5 and false) else 0
		for it in 14:
			var novo := img.duplicate() as Image
			var nc := cheio.duplicate()
			for y in h:
				for x in w:
					if cheio[y * w + x] == 1: continue
					var s := Color(0, 0, 0, 0); var q := 0
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var xx := x + dx; var yy := y + dy
							if xx < 0 or yy < 0 or xx >= w or yy >= h or cheio[yy * w + xx] == 0: continue
							s += img.get_pixel(xx, yy); q += 1
					if q > 0:
						var m := s / q; m.a = 1.0
						novo.set_pixel(x, y, m); nc[y * w + x] = 1
			img = novo; cheio = nc
		img.save_png(ProjectSettings.globalize_path(caminho))
		print("ok ", n)
	quit()
