extends SceneTree
## Teste sem tela da atmosfera (scripts/graficos/atmosfera.gd): física da cor, neblina do dia, salas e opção.
## godot --headless --path projeto --script res://ferramentas/teste_atmosfera.gd
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	m.graficos.escolhido = true
	m.graficos.aplicar("alto")
	var a = m.graficos.modulos.atmosfera
	var env: Environment = m.amb.environment
	# física
	var pino: Vector3 = a.luz_que_chega(68.0, 1.0)
	var baixo: Vector3 = a.luz_que_chega(3.0, 1.0)
	_ok(absf(a.massa_de_ar(90.0) - 1.0) < .01 and a.massa_de_ar(0.0) > 30.0, "massa de ar: 1 a pino, mais de 30 no horizonte")
	_ok(pino.z > .6 and baixo.z < .1 and baixo.x > baixo.z * 5.0, "sol baixo perde o azul (%s)" % baixo)
	var ceu := Color("#cfe6ff")
	var dia: Dictionary = a.ar_em(12.0, 0.0, false, 1.0, ceu)
	var manha: Dictionary = a.ar_em(6.5, 0.0, false, 1.0, ceu)
	var tarde: Dictionary = a.ar_em(18.3, 0.0, false, 1.0, Color("#ffb080"))
	var chuva: Dictionary = a.ar_em(12.0, 0.0, true, 1.0, ceu)
	var noite: Dictionary = a.ar_em(23.0, 1.0, false, 1.0, Color("#33467a"))
	_ok(dia.neblina == 0.0 and dia.dourado == 0.0, "meio-dia limpo")
	_ok(manha.neblina > .8 and a.ar_em(9.0, 0.0, false, 1.0, ceu).neblina == 0.0, "neblina às 6h30 e dissolvida às 9h")
	_ok(manha.extincao > dia.extincao * 2.0 and chuva.extincao > dia.extincao * 2.0, "neblina e chuva fecham o ar")
	_ok(tarde.dourado > .9 and tarde.halo.r > tarde.halo.b * 1.25, "bruma dourada no fim da tarde")
	_ok(tarde.cor.r > tarde.cor.b and dia.cor.b >= dia.cor.r and noite.cor.b > noite.cor.r, "ar quente à tarde, azul de dia e de noite")
	_ok(chuva.cor.s < dia.cor.s, "chuva acinzenta")
	var pulo := 0.0
	var antes: Dictionary = a.ar_em(0.0, 1.0, false, 1.0, ceu)
	for i in range(1, 24 * 60):
		var x: Dictionary = a.ar_em(i / 60.0, 0.0 if i > 400 and i < 1100 else 1.0, false, 1.0, ceu)
		if i != 401 and i != 1100:
			pulo = maxf(pulo, maxf(absf(x.cor.r - antes.cor.r), absf(x.cor.b - antes.cor.b)))
		antes = x
	_ok(pulo < .03, "a cor muda sem salto ao longo do dia (maior passo %.3f por minuto)" % pulo)
	_ok(a.umidade_do_dia(60, true, 0.0, false) > a.umidade_do_dia(60, false, 0.0, false) or a.umidade_do_dia(60, false, 0.0, false) == 1.0, "chuva de ontem engrossa a neblina")
	# em cena
	m.clock_m = 6.5 * 60.0
	m._luz_do_dia(6.5)
	_ok(env.fog_enabled and env.fog_density > .05 and a.veu.visible, "manhã com névoa e véu")
	var d: float = m.DIST * m.dist_montado
	_ok(env.fog_depth_begin > d and env.fog_depth_end > env.fog_depth_begin, "a névoa começa depois do Juca")
	_ok(env.fog_density <= .5, "névoa nunca passa da metade (%.2f)" % env.fog_density)
	env.fog_enabled = false
	m._luz_do_dia(6.5)
	_ok(not env.fog_enabled and not a.veu.visible, "o desenho do mapa consegue desligar tudo")
	env.fog_enabled = true
	m.clock_m = 12.0 * 60.0
	m._luz_do_dia(12.0)
	_ok(not a.veu.visible and env.fog_density < .15, "meio-dia sem véu e quase sem névoa")
	m.clock_m = 6.5 * 60.0
	m.interiores.entrar("casa", true)
	m._luz_do_dia(6.5)
	_ok(env.fog_density == 0.0 and not a.veu.visible, "sala sem névoa")
	m.interiores.sair(true)
	for id in ["lagoa", "vila"]:
		m.lugares.viajar(id, true)
		m._luz_do_dia(6.5)
		var img: Image = (a._mat.get_shader_parameter("umido") as Texture2D).get_image()
		var maior := 0.0
		for y in img.get_height():
			for x in img.get_width():
				maior = maxf(maior, img.get_pixel(x, y).r)
		_ok(a._onde.begins_with(id) and (maior > .9) == not m.lugares._aguas_mundo.get(id, []).is_empty(), "%s: mapa de água" % id)
	m.lugares.voltar_para_casa()
	m.graficos.cfg.volumetrica = 0
	m.graficos._aplicar_tudo()
	m._luz_do_dia(6.5)
	_ok(not env.fog_enabled and a.veu == null, "opção desligada: sem névoa e sem véu")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
