extends "res://ferramentas/captura_graficos.gd"
## Fotos do ar: neblina da manhã (com geada e no arroio), bruma da tarde, noite e zoom aberto.
## Uso igual ao captura_graficos.gd: -- <pasta> [filtro] [preset]. Nomes: ar_*.

func _dia(dia: int, geada: float, choveu: bool) -> void:
	m.dia = dia
	m.geada = geada
	m.choveu_ontem = choveu

func _montar() -> void:
	var c := func(n: String, p: Callable, q := 6): fila.append([n, p, q])
	c.call("ar_geada", func(): _dia(65, .8, true); _sitio(28, 13, 7.4, .9))
	c.call("ar_arroio", func(): _dia(40, 0.0, true); _sitio(24, 27, 6.8, .9))
	c.call("ar_poente", func(): _dia(5, 0.0, false); _sitio(28, 13, 19.0, .9))
	c.call("ar_aberto", func(): _dia(40, 0.0, false); _sitio(28, 18, 7.0, .5))
	c.call("ar_lagoa", func(): _dia(40, 0.0, true); _lugar("lagoa", 31, 40, 6.8, .9))
	c.call("ar_lagoa_tarde", func(): _dia(5, 0.0, false); _lugar("lagoa", 31, 44, 18.6, .95))
	c.call("ar_vila", func(): _dia(40, 0.0, true); _lugar("vila", 39, 41, 6.8, .85))
	c.call("ar_cena", func():   # câmera baixa das cenas (cena.gd)
		_dia(40, 0.0, true); _sitio(28, 13, 6.8, 1.0)
		m.cena.ativa = true; m.cena.foco = Vector2(28, 13); m.cena.zoom = 1.3; m.pitch = deg_to_rad(m.cena.pitch_graus))
	if filtro != "":
		var fs := filtro.split(",")
		fila = fila.filter(func(e): return Array(fs).any(func(f): return e[0].contains(f)))
