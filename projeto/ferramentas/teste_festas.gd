extends SceneTree
## Teste sem tela das festas do ano (festas.gd): calendário, aviso da manhã, a largada em cada lugar,
## os seis jogos de ponta a ponta, medalha, prêmio, tentativas e salvar:
## godot --headless --path projeto --script res://ferramentas/teste_festas.gd
var m: Node
var F: Node
var falhas := 0
var t := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok    " if c else "FALHA ") + txt)
	if not c:
		falhas += 1

func _botao(txt: String) -> bool:
	var raizes: Array = [m.hud.p_corpo, m.hud.p_rodape]
	if F != null and F.g.has("tela") and is_instance_valid(F.g.tela):
		raizes.append(F.g.tela)
	var todos: Array = []
	for r in raizes:
		todos.append_array((r as Node).find_children("*", "Button", true, false))
	for b in todos:
		if (b as Button).text.begins_with(txt) and not b.is_queued_for_deletion():
			(b as Button).pressed.emit()
			return true
	return false

## Dia da estação e dia do ano para a festa.
func _dia_de(f: Dictionary) -> int:
	return int(f.est) * 28 + int(f.dia)

func _process(_dt: float) -> bool:
	t += 1
	if t == 3:
		F = m.atividades.festas
		m.dormindo = false
		_calendario()
		_largadas()
		_jogos()
		_desistir_e_tempo()
		_salvar()
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false

func _calendario() -> void:
	var por := [0, 0, 0, 0]
	var ids := {}
	for f in F.FESTAS:
		por[int(f.est)] += 1
		ids[f.id] = true
		_ok(m.lugares.INFO.has(f.lugar) and not F.ponto(f.lugar).is_empty(), "%s: o lugar %s tem a largada" % [f.id, f.lugar])
		_ok(F.de_dia(_dia_de(f)).id == f.id, "%s: cai no dia %d" % [f.id, _dia_de(f)])
		_ok(F.de_dia(_dia_de(f) + 112).id == f.id, "%s: volta no ano seguinte" % f.id)
	_ok(ids.size() == F.FESTAS.size(), "ids únicos")
	for e in 4:
		_ok(por[e] >= 3, "estação %d tem %d festas" % [e, por[e]])
	_ok(F.de_dia(112).id == "virada" and F.de_dia(109).id == "natal", "a virada do ano é o último dia e o Natal vem 3 dias antes")
	m.dia = 7
	var l: Array = F.linhas_manha()
	_ok(l.size() == 1 and String(l[0]).contains("Corrida de saco"), "aviso da manhã no dia da festa")
	m.dia = 5
	l = F.linhas_manha()
	_ok(l.size() == 1 and String(l[0]).contains("daqui a 2 dias"), "aviso 2 dias antes")
	m.dia = 1
	_ok(F.linhas_manha().is_empty(), "sem aviso longe da festa")

func _largadas() -> void:
	var L: Node = m.lugares
	m.dia = 7   # corrida de saco, na vila, das 14h às 20h
	m.clock_m = 11 * 60.0
	L.viajar("vila", true)
	_ok(F.ativa_aqui(), "seta amarela da festa na vila")
	m.hud.fechar_painel()
	var p: Dictionary = F.ponto("vila")
	m.pl.x = L.origem.x + p.x; m.pl.z = L.origem.y + p.z; m.acao_t = 0.0
	m.usar()
	_ok(not m.hud.painel_aberto, "cedo demais: só avisa")
	m.clock_m = 15 * 60.0
	m.acao_t = 0.0
	m.usar()
	_ok(m.hud.painel_aberto and _botao("Participar"), "no horário abre a festa e dá para participar")
	_ok(not F.g.is_empty(), "o jogo começou")
	F.g = {}
	m.hud.fechar_painel()
	m.clock_m = 21 * 60.0
	m.acao_t = 0.0
	m.usar()
	_ok(not m.hud.painel_aberto, "depois do horário: acabou")
	m.dia = 8
	m.clock_m = 15 * 60.0
	m.acao_t = 0.0
	m.usar()
	_ok(m.hud.painel_aberto and _botao("Fechar"), "sem festa: painel de informação com a próxima")
	L.voltar_para_casa()

func _jogar(f: Dictionary) -> void:
	m.dia = _dia_de(f)
	F._tent_dia = 0
	F._comecar(f)
	F.g.fase = "jogando"
	F.g.t = 0.0

func _acabar(max_s := 60.0) -> void:
	var s := 0.0
	while F.g.fase != "acabou" and s < max_s:
		F._passo(.05)
		s += .05
	_ok(F.g.fase == "acabou", "%s: termina sozinho" % F.g.f.id)

func _jogos() -> void:
	var antes: int = m.pilas
	# corrida de saco, natação e cavalo: apertando direitinho vence, parado perde
	for id in ["saco", "natacao", "cavalo"]:
		var f: Dictionary = F.de_dia(0)
		for q in F.FESTAS:
			if q.id == id:
				f = q
		_jogar(f)
		var s := 0.0
		while F.g.fase != "acabou" and s < 60.0:
			F._passo(.05)
			s += .05
			if id == "cavalo":
				if int(s * 20) % 5 == 0:
					F._tecla("acao")   # 4 toques por segundo
			else:
				if id == "natacao" and float(F.g.folego) < .3 and float(F.g.pausa) <= 0.0:
					F._tecla("acao")
				F._tecla("esq" if int(F.g.esp) == 0 else "dir")
				F._tecla("esq" if int(F.g.esp) == 0 else "dir")   # dois por passo: ~40 por segundo, mais rápido que qualquer rival
		_ok(F.g.fase == "acabou", "%s: o corredor chegou" % id)
		_ok(float(F.g.nota) >= 70.0, "%s: bom jogador fica entre os dois primeiros (nota %d)" % [id, int(F.g.nota)])
		F._fim(float(F.g.nota))
		m.hud.fechar_painel()
		_jogar(f)
		_acabar(60.0)
		_ok(float(F.g.nota) <= 15.0, "%s: parado fica em último" % id)
		F._fim(float(F.g.nota))
		m.hud.fechar_painel()
	_ok(m.pilas > antes, "prêmios pagos em pilas")
	# tomate e pinhão: terminam e dão nota entre 0 e 100
	for id in ["tomate", "pinhao"]:
		for q in F.FESTAS:
			if q.id == id:
				_jogar(q)
		F.g.px = 240.0 if F.g.has("px") else 0.0
		_acabar(40.0)
		_ok(float(F.g.nota) >= 0.0 and float(F.g.nota) <= 100.0, "%s: nota válida (%d)" % [id, int(F.g.nota)])
		F._fim(float(F.g.nota))
		m.hud.fechar_painel()
	# barra: rodeio, churrasco e pesca acertando em cima
	for id in ["rodeio", "churrasco", "pesca"]:
		var f: Dictionary = {}
		for q in F.FESTAS:
			if q.id == id:
				f = q
		_jogar(f)
		var s := 0.0
		var rodada_ant := -1
		while F.g.fase != "acabou" and s < 120.0:
			F._passo(.02)
			s += .02
			if float(F.g.fim_rodada) > 0.0:
				continue
			if id == "rodeio":
				F.g.t = (float(F.g.alvo) / float(F.g.vel)) if int(F.g.rodada) != rodada_ant else F.g.t
				rodada_ant = int(F.g.rodada)
				F._tecla("acao")
			elif id == "churrasco":
				F.g.pos = F.g.alvo
				F._tecla("acao")
			elif F.g.estado == "fisgou" and float(F.g.t) < .1:
				F._tecla("acao")
		_ok(F.g.fase == "acabou" and float(F.g.nota) >= 80.0, "%s: acertando em cima dá ouro (nota %d)" % [id, int(F.g.nota)])
		F._fim(float(F.g.nota))
		m.hud.fechar_painel()
	# queimar o churrasco e puxar a vara cedo valem zero
	for q in F.FESTAS:
		if q.id == "churrasco":
			_jogar(q)
	_acabar(120.0)
	_ok(float(F.g.nota) == 0.0, "churrasco esquecido no fogo queima tudo")
	F._fim(0.0)
	m.hud.fechar_painel()
	# ritmo: fandango, chula e fogos, batendo na hora
	for id in ["fandango", "chula", "virada"]:
		var f: Dictionary = {}
		for q in F.FESTAS:
			if q.id == id:
				f = q
		_jogar(f)
		var cols: Array = F.TECLAS_COL[int(F.RITMOS[f.modo].col)]
		for n in F.g.notas:
			F.g.t = float(n.t)
			F._tecla(cols[int(n.l)])
		F.g.t = float(F.g.fim_t) - .06
		F._passo(.1)
		_ok(F.g.fase == "acabou" and float(F.g.nota) >= 99.0, "%s: bater todas as notas dá nota cheia (%d)" % [id, int(F.g.nota)])
		F._fim(float(F.g.nota))
		m.hud.fechar_painel()
		_jogar(f)
		_acabar(90.0)
		_ok(float(F.g.nota) == 0.0, "%s: não bater em nada vale zero" % id)
		F._fim(0.0)
		m.hud.fechar_painel()
	# Natal: três escolhas certas
	for q in F.FESTAS:
		if q.id == "natal":
			_jogar(q)
	for r in 3:
		var p: Dictionary = F.PRESENTES[F.g.ordem[int(F.g.rodada)]]
		_ok(_botao(String(p.certo)), "natal: presente certo %d aparece" % (r + 1))
	_ok(F.g.is_empty() and int(F.fitas.get("natal", -1)) == 3, "natal: três acertos, medalha de ouro")
	m.hud.fechar_painel()
	# tentativas e diferença do prêmio
	var f: Dictionary = F.de_dia(7)
	m.dia = 7
	F._tent_dia = 0
	F._tent.clear(); F._pago.clear(); F.fitas.clear()
	m.clock_m = 15 * 60.0
	var p0: int = m.pilas
	F._comecar(f); F._fim(20.0)       # participação: 20 pilas
	m.hud.fechar_painel()
	F._comecar(f); F._fim(100.0)      # ouro: paga só a diferença (160 - 20)
	m.hud.fechar_painel()
	_ok(m.pilas - p0 == 160, "duas tentativas pagam no máximo o ouro (+%d)" % (m.pilas - p0))
	_ok(int(F.fitas.saco) == 3, "fita de ouro guardada")
	m.lugares.viajar("vila", true)
	m.hud.fechar_painel()
	var pt: Dictionary = F.ponto("vila")
	m.pl.x = m.lugares.origem.x + pt.x; m.pl.z = m.lugares.origem.y + pt.z; m.acao_t = 0.0
	m.usar()
	_ok(m.hud.painel_aberto and not _botao("Participar"), "sem tentativas: não deixa participar de novo")
	m.hud.fechar_painel()
	m.lugares.voltar_para_casa()

func _desistir_e_tempo() -> void:
	var f: Dictionary = F.de_dia(7)
	m.dia = 7
	F._tent_dia = 0
	var p0: int = m.pilas
	var e0: float = m.energia
	F._comecar(f)   # Esc na contagem
	m.hud.fechar_painel()
	F._process(.05)
	_ok(F.g.is_empty() and m.pilas == p0 and is_equal_approx(m.energia, e0), "Esc na contagem: sem prêmio nem energia")
	F._comecar(f)   # botão Desistir no meio
	F.g.fase = "jogando"
	F._passo(.5)
	var bt3d: bool = F.g.has("tela") and (F.g.tela as Node).find_children("*", "Button", true, false).size() > 0
	if bt3d:
		((F.g.tela as Node).find_children("*", "Button", true, false)[0] as Button).pressed.emit()   # jogo em 3D: botão na tela cheia
	_ok((bt3d or _botao("Desistir")) and F.g.is_empty() and m.pilas == p0, "Desistir no meio: sem prêmio")
	for q in F.FESTAS:
		if q.id == "natal":
			_jogar(q)
	_ok(_botao("Desistir") and F.g.is_empty() and m.pilas == p0, "Natal tem Desistir e não paga")
	for q in F.FESTAS:
		if q.id == "natal":
			_jogar(q)
	F._process(F.TEMPO_PRESENTE + 1.0)
	_ok(int(F.g.rodada) == 1, "Natal: passou o tempo, vai para o próximo")
	F._desistir()
	for q in F.FESTAS:
		if q.id == "rodeio":
			_jogar(q)
	var s := 0.0
	while F.g.fase != "acabou" and s < 100.0:
		F._passo(.1)
		s += .1
	_ok(F.g.fase == "acabou" and float(F.g.nota) == 0.0, "rodeio parado termina sozinho (%d s)" % int(s))
	F._process(.05)
	_ok(true, "terminar sem erro de g vazio")
	F.g = {}
	m.hud.fechar_painel()

func _salvar() -> void:
	F.fitas = {"saco": 3, "pesca": 1}
	var d: Dictionary = F.coletar()
	F.fitas = {}
	F.restaurar(JSON.parse_string(JSON.stringify(d)))
	_ok(int(F.fitas.get("saco", -1)) == 3 and int(F.fitas.get("pesca", -1)) == 1, "fitas voltam do jogo salvo")
	F.restaurar({"fitas": "lixo", "tent": 4})
	_ok(F.fitas.is_empty(), "save estragado não derruba")
	m.liberar_tudo()
	_ok(F.fitas.size() == F.FESTAS.size(), "Liberar tudo dá as fitas")
	Salvar.apagar()
