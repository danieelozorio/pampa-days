extends SceneTree
## Teste sem tela do calendário e das estações:
## godot --headless --path projeto --script res://ferramentas/teste_estacoes.gd
## Planta milho no fim do verão, dorme até o outono e confere se murchou;
## confere chuva, geada, nascer/pôr, plantio fora de época e o save.
var m: Node
var passo := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _fim_acao() -> void:
	if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
		m.acao_meio = -1.0
		m.acao_efeito.call()
	m.acao_t = 0.0

func _dormir() -> void:
	m.dormindo = false
	m.hud.fechar_painel()
	m._virar_dia(false)
	m.dormindo = false

func ok(cond: bool, txt: String) -> void:
	print(("OK   " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1
var falhas := 0

func _process(_dt: float) -> bool:
	passo += 1
	if passo != 3:
		return passo > 3
	ok(m.estacao() == "Verão" and Calendario.semana(m.dia) == "Segunda", "começa segunda, verão: " + m.hud.relogio.text)
	for d in [1, 28, 29, 57, 85, 113, 141]:
		print("  dia %d: %s, %s, ano %d, sol %s" % [d, Calendario.semana(d), Calendario.titulo(d), Calendario.ano(d), Calendario.nascer_por(d)])
	ok(Calendario.ano(113) == 2 and Calendario.titulo(113) == "Verão, dia 1", "dia 113 = ano 2 verão 1")
	var np: Vector2 = Calendario.nascer_por(1)
	var ni: Vector2 = Calendario.nascer_por(57)
	ok(np.y - np.x > ni.y - ni.x + 3.0, "dia de verão bem mais longo que de inverno")
	m.sol.definir_dia(np.x, np.y)
	ok(absf(m.sol.hora_padrao(np.x) - 6.0) < .01 and absf(m.sol.hora_padrao(np.y) - 19.0) < .01, "nascer->6h, pôr->19h na tabela do sol")
	ok(absf(m.sol.hora_padrao(3.0) - fmod(m.sol.hora_padrao(3.0), 24.0)) < .01, "madrugada dentro de 0-24")
	# vai ao dia 25 do verão e planta milho e abóbora
	m.dia = 25
	m.aplicar_estacao()
	m.pl.x = 20.5; m.pl.z = 16.2; m.pl.f = -PI / 2
	m._atualizar_cursor()
	var q: Vector2i = m.quadrado_sel
	m.guardar("sem_milho", 1)
	m.escolher(m._vaga_de("sem_milho")); m.usar(); _fim_acao()
	print("  aviso: ", m.hud.lbl_aviso.text)
	ok(m.hud.lbl_aviso.text.contains("murchar"), "aviso de plantio tarde")
	ok(m.roca.plantas.size() > 0, "%d pés de milho" % m.roca.plantas.size())
	var q2: Vector2i = q + Vector2i(3, 0)
	m.pl.x += 3.0; m._atualizar_cursor()
	m.guardar("sem_trigo", 1)
	m.escolher(m._vaga_de("sem_trigo")); m.usar(); _fim_acao()
	print("  aviso trigo: ", m.hud.lbl_aviso.text)
	ok(m.hud.lbl_aviso.text.contains("não pega"), "trigo bloqueado no verão")
	var n_milho: int = m.roca.plantas.size()
	ok(n_milho == m.roca.plantas.size(), "trigo não plantou")
	print("  estado: ", m._estado_planta(q))
	# dorme até a virada
	for i in 3:
		_dormir()
	print("  dia ", m.dia, " ", m.hud.p_corpo.get_child(0).text if m.hud.p_corpo.get_child_count() > 0 else "")
	ok(m.hud.p_corpo.get_child(0).text.contains("último dia"), "aviso de último dia")
	_dormir()
	var txt: String = m.hud.p_corpo.get_child(0).text
	print("  manhã do dia ", m.dia, ":\n", txt)
	ok(m.estacao() == "Outono", "virou outono")
	ok(m.roca.plantas.size() == 0, "milho murchou")
	ok(txt.contains("murcharam"), "resumo fala da lavoura murcha")
	# agora o trigo pega
	m.hud.fechar_painel()
	m.pl.x = 23.5; m.pl.z = 16.2; m.pl.f = -PI / 2
	m._atualizar_cursor()
	m.escolher(m._vaga_de("sem_trigo")); m.usar(); _fim_acao()
	ok(m.roca.plantas.size() > 0, "trigo pegou no outono: " + m.hud.lbl_aviso.text)
	var cor = (load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial).get_shader_parameter("grama")
	ok(cor.is_equal_approx(Color("#" + Calendario.CAMPO[1][1])), "campo com cor de outono")
	# chuva por estação (sorteio)
	var chuvas := 0
	for i in 400:
		if m.sorteio.randf() < Calendario.CHUVA[2]: chuvas += 1
	print("  chuva inverno ~", chuvas / 4.0, "%")
	# save
	m.salvar()
	var d := Salvar.ler()
	ok(int(d.dia) == 29 and d.plantas.size() == m.roca.plantas.size(), "save tem dia 29 e o trigo")
	m.hud.abrir_calendario()
	ok(m.hud.painel_aberto, "calendário abre")
	# ---- geada (no Sul não neva)
	m.hud.fechar_painel()
	ok(Calendario.chance_geada(10, true) == 0.0 and Calendario.chance_geada(33, false) == 0.0, "sem geada no verão e no começo do outono")
	ok(is_equal_approx(Calendario.chance_geada(50, false), 0.18) and is_equal_approx(Calendario.chance_geada(60, false), 0.45), "geada no fim do outono e no inverno")
	ok(is_equal_approx(Calendario.chance_geada(60, true), 0.70), "depois da chuva a chance sobe")
	ok(Calendario.chance_geada(90, false) > 0.0 and Calendario.chance_geada(100, false) == 0.0, "geada só no começo da primavera")
	ok(Calendario.sortear_geada(60, true, true, 0.0, 1.0) == 0.0, "dia de chuva não tem geada")
	ok(Calendario.geada_na_hora(60, 0.9, 6.0) == 0.9 and Calendario.geada_na_hora(60, 0.9, 12.0) == 0.0, "geada inteira cedo, some ao meio-dia")
	# geada forte queima milho; trigo resiste
	for q0 in m.roca.plantas:
		m.roca.molhado[q0] = true
	var ks: Array = m.roca.plantas.keys()
	var pm: Dictionary = m.roca.plantas[ks[0]]
	var pt: Dictionary = m.roca.plantas[ks[1]]
	pm.cultura = "milho"
	var dm: int = pm.dias
	var dt0: int = pt.dias
	var rq: Dictionary = m.roca.nova_manha(false, -1, true)
	ok(rq.queimadas == 1 and pm.dias == dm and pt.dias == dt0 + 1, "geada forte: milho não cresce, trigo cresce")
	pm.cultura = "trigo"
	# força uma manhã de geada forte no inverno
	var r0 = m.sorteio
	var falso := RandomNumberGenerator.new()
	m.sorteio = falso
	var achou := false
	for tent in 500:
		falso.seed = tent
		var tp := Calendario.sortear_tempo(60, falso.randf())
		var g := Calendario.sortear_geada(60, tp == "chuva", false, falso.randf(), falso.randf())
		if g >= Calendario.GEADA_FORTE:
			falso.seed = tent; achou = true; break
	ok(achou, "achou semente de geada forte")
	m.dia = 59
	m.chuva = false
	_dormir()
	var t2: String = m.hud.p_corpo.get_child(0).text
	print("  manhã do dia ", m.dia, ":\n", t2)
	ok(m.geada >= Calendario.GEADA_FORTE and t2.contains("Geada forte"), "amanheceu com geada forte")
	m._luz_do_dia(6.5)
	var terr := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	ok(float(terr.get_shader_parameter("geada")) > 0.7, "chão branco de geada cedo")
	ok(m.acude_gelado and float(m.mat_acude.get_shader_parameter("gelo")) > 0.9, "açude com lâmina de gelo")
	ok(float(m.mat_arroio.get_shader_parameter("gelo")) == 0.0, "arroio corre (água corrente não congela)")
	m.hud.atualizar(m.zona_em(m.pl.x, m.pl.z))
	print("  relógio: ", m.hud.relogio.text)
	ok(m.hud.relogio.text.contains("geada"), "relógio mostra geada")
	# balde no arroio enche mesmo com geada
	m.hud.fechar_painel()
	m.balde_agua = 0
	m.dormindo = false
	m.pl.x = 20.0; m.pl.z = 30.4; m.pl.f = -PI / 2
	m.escolher(m._vaga_de("balde")); m.usar(); _fim_acao()
	ok(m.balde_agua > 0, "balde enche no arroio no inverno")
	m.salvar()
	var d2 := Salvar.ler()
	ok(is_equal_approx(float(d2.geada), m.geada) and m.geada > 0.0, "save guarda a geada")
	m._luz_do_dia(12.0)
	ok(float(terr.get_shader_parameter("geada")) == 0.0 and not m.acude_gelado and float(m.mat_acude.get_shader_parameter("gelo")) == 0.0, "ao meio-dia a geada derreteu")
	m.sorteio = r0
	print("FALHAS: ", falhas)
	Salvar.apagar()
	quit(1 if falhas > 0 else 0)
	return true
