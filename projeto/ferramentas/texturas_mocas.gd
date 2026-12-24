extends SceneTree
## Variantes de textura das moças que dividem o corpo com outra pessoa: Jandira (da guia) e Arqueóloga Lígia (da professora).
## Cada pixel recebe um rótulo por faixa de matiz; o rótulo é alisado pelo voto dos vizinhos (sem pontilhado).
## Regras: [matiz_min, matiz_max, sat_min, novo_matiz, nova_sat, v_mult]
const REGRAS := {
	"jandira": ["guia_guia", [[.09, .2, .35, .34, .6, .85], [.25, .45, .3, .06, .7, 1.0]]],
	"ligia": ["professora_professora", [[.1, .2, .35, .12, .38, .92], [.7, .88, .3, .07, .55, .75], [.88, .99, .3, .5, .6, .85]]],
}

func _rotulo(c: Color, regras: Array) -> int:
	if c.s < .25:
		return 0
	for i in regras.size():
		var r: Array = regras[i]
		if c.h >= r[0] and c.h <= r[1] and c.s >= r[2]:
			return i + 1
	return 0

func _initialize() -> void:
	for nome in REGRAS:
		var cfg: Array = REGRAS[nome]
		var regras: Array = cfg[1]
		var img := Image.load_from_file("res://assets/modelos/pessoas/%s.jpg" % cfg[0])
		var w := img.get_width()
		var ht := img.get_height()
		var r := PackedInt32Array()
		r.resize(w * ht)
		for y in ht:
			for x in w:
				r[y * w + x] = _rotulo(img.get_pixel(x, y), regras)
		var lis := PackedInt32Array()
		lis.resize(w * ht)
		for y in ht:
			for x in w:
				var cont: Array = []
				cont.resize(regras.size() + 1)
				cont.fill(0)
				for dy in range(-3, 4):
					for dx in range(-3, 4):
						cont[r[clampi(y + dy, 0, ht - 1) * w + clampi(x + dx, 0, w - 1)]] += 1
				var m := 0
				for k in cont.size():
					if cont[k] > cont[m]:
						m = k
				lis[y * w + x] = m if cont[m] >= 20 else r[y * w + x]
		for y in ht:
			for x in w:
				var c := img.get_pixel(x, y)
				var l := lis[y * w + x]
				if l > 0:
					var q: Array = regras[l - 1]
					c = Color.from_hsv(q[3], q[4], clampf(c.v * q[5] + .05, 0, 1))
				img.set_pixel(x, y, c)
		img.save_jpg("res://assets/modelos/pessoas/%s.jpg" % nome, .93)
		print("ok ", nome)
	quit()
