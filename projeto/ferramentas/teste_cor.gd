extends SceneTree
## Teste sem tela da cor final (scripts/graficos/cor.gd): curvas, horas, salas, níveis de bloom e estado do ambiente.
## godot --headless --path projeto --script res://ferramentas/teste_cor.gd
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

func _hora(h: float) -> void:
	m.clock_m = h * 60.0
	m._luz_do_dia(h)

func _foto(e: Environment) -> Array:
	# sem tela o motor não regrava a textura: compara o clima de que a curva é feita
	return [e.glow_enabled, e.glow_intensity, e.glow_hdr_threshold, e.adjustment_saturation, str(m.graficos.modulos.cor.clima)]

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	var g = m.graficos
	var c = g.modulos.cor
	var env: Environment = m.amb.environment
	g.escolhido = true
	m.chuva = false
	# curvas: sobem sempre, ficam entre 0 e 1 e não esmagam os escuros
	var sobe := true
	var dentro := true
	var escuro := 9.0
	for fp in [false, true]:
		for chuva in [false, true]:
			for coberto in [false, true]:
				for q in 49:
					var cl: Dictionary = c.clima_em(q * .5, chuva, coberto, fp)
					var antes := Vector3.ZERO
					for i in 257:
						var v: Vector3 = c.tom(i / 256.0, cl)
						sobe = sobe and v.x >= antes.x and v.y >= antes.y and v.z >= antes.z
						dentro = dentro and v.x < 1.001 and v.y < 1.001 and v.z < 1.001
						antes = v
					escuro = minf(escuro, c.tom(.1, cl).y / .1)
	_ok(sobe, "as curvas sobem sempre")
	_ok(dentro, "as curvas não passam do branco")
	_ok(escuro > .75, "os escuros continuam visíveis (o menor é %.2f do original)" % escuro)
	# níveis
	for fp in [false, true]:
		var nome := "Forward+" if fp else "navegador"
		for nivel in [0, 1, 2]:
			c.aplicar({"bloom": nivel}, fp)
			_hora(12.0)
			_ok(not env.glow_enabled, "%s, bloom %d: sem passes de brilho ao meio-dia" % [nome, nivel])
			_hora(22.0)
			_ok(env.glow_enabled == (nivel > 0), "%s, bloom %d: brilho de noite" % [nome, nivel])
			_ok(env.adjustment_color_correction != null, "%s, bloom %d: graduação ligada" % [nome, nivel])
			_ok(env.tonemap_mode == Environment.TONE_MAPPER_LINEAR and is_equal_approx(env.tonemap_exposure, 1.12), "%s, bloom %d: tonemap da água intacto" % [nome, nivel])
	# vinheta
	g.aplicar("alto")
	_hora(12.0)
	_ok(not g._usos.get("cor", false), "alto: sem passe de tela")
	g.aplicar("cinema")
	_hora(12.0)
	_ok(g._usos.get("cor", false) and g.tela().get_shader_parameter("cor_vinheta") > 0.0, "cinema: vinheta")
	m.interiores.entrar("casa", true)
	_hora(12.0)
	_ok(not g._usos.cor and g.tela().get_shader_parameter("cor_vinheta") == 0.0, "sala: sem vinheta")
	m.interiores.sair(true)
	_hora(12.0)
	_ok(g._usos.cor, "de volta lá fora a vinheta volta")
	g.aplicar("muito_baixo")
	_ok(not g._usos.cor and not env.glow_enabled, "muito baixo: sem brilho nem vinheta")
	# nada fica para trás: sala, chuva, viagem e troca de preset voltam ao mesmo estado
	g.aplicar("alto")
	for h in [12.0, 22.0]:
		_hora(h)
		var antes := _foto(env)
		m.interiores.entrar("casa", true)
		_hora(h)
		_ok(_foto(env)[4] != antes[4], "%d h: a sala tem a sua curva" % h)
		m.interiores.sair(true)
		_hora(h)
		_ok(_foto(env) == antes, "%d h: sair da sala devolve a cor" % h)
		m.chuva = true
		_hora(h)
		_ok(env.adjustment_saturation < antes[3], "%d h: chuva tira cor" % h)
		m.chuva = false
		m.lugares.viajar("vila", true)
		_hora(h)
		_ok(_foto(env) == antes, "%d h: a Vila tem a mesma cor do sítio" % h)
		m.lugares.voltar_para_casa()
		g.aplicar("muito_baixo")
		g.aplicar("cinema")
		g.aplicar("alto")
		_hora(h)
		_ok(_foto(env) == antes, "%d h: trocar de preset e voltar dá na mesma" % h)
	# as festas copiam o ambiente do jogo (festa_mundo.gd): a cópia tem que levar a curva junto
	var copia: Environment = env.duplicate(true)
	_ok(copia.adjustment_color_correction != null and copia.adjustment_color_correction.get_width() == 256, "a cópia das festas leva a curva")
	var t0 := Time.get_ticks_usec()
	for i in 20:
		c._curva(env)
	print("refazer a curva: %.2f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	t0 = Time.get_ticks_usec()
	for i in 1000:
		c.atualizar(.016)
	print("quadro parado: %.4f ms" % ((Time.get_ticks_usec() - t0) / 1.0e6))
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
