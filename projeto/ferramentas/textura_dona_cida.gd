extends SceneTree
## Pinta a textura própria da Dona Cida a partir da atlas da erveira: cabelo castanho, saia azul-petróleo,
## blusa creme, lenço vermelho. Cada pixel é classificado por cor e o rótulo é alisado (voto da vizinhança)
## para não sobrar pontilhado. Gera assets/modelos/pessoas/dona_cida.jpg.
func _rotulo(c: Color) -> int:
	var h := c.h
	var s := c.s
	if s < .22:
		return 1                                  # cabelo (cinza)
	if h > .22 and h < .4 and s > .3:
		return 2                                  # saia (verde)
	if h > .72 and h < .88 and s > .3:
		return 3                                  # blusa (roxo)
	if h > .1 and h < .18 and s > .5 and c.v > .6:
		return 4                                  # lenço (amarelo)
	return 0

func _initialize() -> void:
	var img := Image.load_from_file("res://assets/modelos/pessoas/erveira_erveira.jpg")
	var w := img.get_width()
	var ht := img.get_height()
	var r := PackedInt32Array()
	r.resize(w * ht)
	for y in ht:
		for x in w:
			r[y * w + x] = _rotulo(img.get_pixel(x, y))
	var lis := PackedInt32Array()
	lis.resize(w * ht)
	for y in ht:
		for x in w:
			var cont := [0, 0, 0, 0, 0]
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var xx := clampi(x + dx, 0, w - 1)
					var yy := clampi(y + dy, 0, ht - 1)
					cont[r[yy * w + xx]] += 1
			var melhor := 0
			for k in 5:
				if cont[k] > cont[melhor]:
					melhor = k
			lis[y * w + x] = melhor if cont[melhor] >= 20 else r[y * w + x]
	for y in ht:
		for x in w:
			var c := img.get_pixel(x, y)
			var n := c
			match lis[y * w + x]:
				1: n = Color.from_hsv(.05, .6, clampf(.3 + (c.v - .55) * .22, 0, 1))
				2: n = Color.from_hsv(.5, .6, clampf(.75 + (c.v - .5) * .4, 0, 1))
				3: n = Color.from_hsv(.11, .16, clampf(.9 + (c.v - .6) * .3, 0, 1))
				4: n = Color.from_hsv(.0, .78, clampf(.8 + (c.v - .8) * .5, 0, 1))
			img.set_pixel(x, y, n)
	# alisa o pontilhado da trama (cabelo e saia) com a média dos vizinhos do mesmo rótulo
	var cop := img.duplicate() as Image
	for y in ht:
		for x in w:
			var l0 := lis[y * w + x]
			if l0 != 1 and l0 != 2:
				continue
			var soma := Color(0, 0, 0, 0)
			var q := 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var xx := clampi(x + dx, 0, w - 1)
					var yy := clampi(y + dy, 0, ht - 1)
					if lis[yy * w + xx] == l0:
						soma += cop.get_pixel(xx, yy)
						q += 1
			img.set_pixel(x, y, soma / float(q))
	img.save_jpg("res://assets/modelos/pessoas/dona_cida.jpg", .93)
	print("ok dona_cida")
	quit()
