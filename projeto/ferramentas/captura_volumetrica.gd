extends "res://ferramentas/captura_graficos.gd"
## Fotos da luz volumétrica: feixes de manhã e à tarde, sol pela janela, luar, chuva e halos da noite.
## Uso igual ao captura_graficos.gd: -- <pasta> [filtro] [preset]. Nomes: vol_*.

func _sala(id: String, hora: float, chuva := false) -> void:
	var fora: String = SalasLugares.SALAS.get(id, {}).get("lugar", "")
	if fora == "":
		_sitio(28, 13, hora, 1.0, chuva)
	else:
		_lugar(fora, 30, 30, hora)
	m.interiores.entrar(id, true)
	m.interiores._parar_juca()

func _montar() -> void:
	var c := func(n: String, p: Callable, q := 6): fila.append([n, p, q])
	c.call("vol_sitio_7h", func(): _sitio(28, 13, 7.2, .9))
	c.call("vol_sitio_12h", func(): _sitio(28, 13, 12.0, .9))
	c.call("vol_sitio_18h", func(): _sitio(28, 13, 17.8, .9))
	c.call("vol_noite", func(): _sitio(28, 13, 21.5, .9))
	c.call("vol_mata_7h", func(): _lugar("mata", 36, 31, 7.4, 1.0))
	c.call("vol_mata_17h", func(): _lugar("mata", 30, 22, 17.4, 1.0))
	c.call("vol_vila_18h", func(): _lugar("vila", 39, 41, 17.8, .85))
	c.call("vol_vila_noite", func(): _lugar("vila", 39, 27, 20.5, .85))
	c.call("vol_acamp", func(): _lugar("acampamento", 47, 29, 21.0, .8), 40)
	c.call("vol_casa_9h", func(): _sala("casa", 9.0), 20)
	c.call("vol_casa_13h", func(): _sala("casa", 12.5), 20)
	c.call("vol_casa_17h", func(): _sala("casa", 16.8), 20)
	c.call("vol_casa_chuva", func(): _sala("casa", 10.0, true), 20)
	c.call("vol_casa_noite", func(): _sala("casa", 22.5), 20)
	c.call("vol_hospital", func(): _sala("hospital", 10.0), 20)
	c.call("vol_ferraria", func(): _sala("ferraria", 10.0), 20)
	c.call("vol_estabulo", func(): _sala("estabulo", 16.0), 20)
	c.call("vol_ctg", func(): _sala("ctg", 16.0), 20)
	if filtro != "":
		var fs := filtro.split(",")
		fila = fila.filter(func(e): return Array(fs).any(func(f): return e[0].contains(f)))
