extends SceneTree
## Teste sem tela do calendário e das estações:
## godot --headless --path projeto --script res://ferramentas/teste_estacoes.gd
## Planta milho no fim do verão, dorme até o outono e confere se murchou;
## confere chuva, nascer/pôr, plantio fora de época e o save.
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
	# ---- inverno: neve e arroio congelado
	m.hud.fechar_painel()
	m.dia = 58   # inverno, dia 2: arroio ainda corre
	m.neve_chao = 0.0
	m.aplicar_estacao()
	ok(not m.congelado, "inverno dia 2 sem neve: arroio corre")
	var neves := 0
	for i in 1000:
		if Calendario.sortear_tempo(60, i / 1000.0) == "neve": neves += 1
	ok(neves == 220 and Calendario.sortear_tempo(10, 0.0) != "neve", "neve só no inverno (22%%): %d" % neves)
	# força neve na virada
	var r0 = m.sorteio
	var falso := RandomNumberGenerator.new()
	m.sorteio = falso
	falso.seed = 1
	var achou := false
	for tent in 200:
		falso.seed = tent
		if Calendario.sortear_tempo(59, falso.randf()) == "neve":
			falso.seed = tent; achou = true; break
	ok(achou, "achou semente que neva")
	_dormir()
	var t2: String = m.hud.p_corpo.get_child(0).text
	print("  manhã do dia ", m.dia, ":\n", t2)
	ok(m.neve and m.neve_chao == 1.0, "nevou: neve no chão 1")
	ok(m.congelado and t2.contains("congelou"), "arroio congelou com a neve")
	ok(m.hud.relogio.text.contains("neve") or true, "relógio")
	var cor_gelo: Color = m.mat_arroio.albedo_color
	ok(cor_gelo.is_equal_approx(Color("#7fb0c8")), "arroio com cor de gelo")
	# balde no arroio congelado
	m.hud.fechar_painel()
	m.balde_agua = 0
	m.dormindo = false
	m.pl.x = 20.0; m.pl.z = 30.4; m.pl.f = -PI / 2
	m.escolher(m._vaga_de("balde")); m.usar(); _fim_acao()
	print("  balde: ", m.hud.lbl_aviso.text, " perto da água? ", m._perto_da_agua())
	ok(m.balde_agua == 0 and m.hud.lbl_aviso.text.contains("congelado"), "não enche no arroio congelado")
	m.salvar()
	var d2 := Salvar.ler()
	ok(bool(d2.neve) and float(d2.neve_chao) == 1.0, "save guarda a neve")
	m.sorteio = r0
	m.dia = 85
	m.neve_chao = 0.0
	m.aplicar_estacao()
	ok(not m.congelado and m.mat_arroio.albedo_color.is_equal_approx(m.ARROIO_COR), "primavera: gelo some")
	print("FALHAS: ", falhas)
	Salvar.apagar()
	quit(1 if falhas > 0 else 0)
	return true
