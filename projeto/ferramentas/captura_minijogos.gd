extends SceneTree
## Capturas dos 12 minijogos das festas: começo, meio e fim (xvfb-run + opengl3):
## xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path projeto --script res://ferramentas/captura_minijogos.gd -- <pasta> [id,id...]
var m: Node
var F: Node
var saida := "/tmp/minijogos"
var so := ""
var fila: Array = []
var t := 0
var s := 0.0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		so = a[1]
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

## Joga como um jogador mediano até o segundo s do jogo.
func _bot(ate: float) -> void:
	var id: String = F.g.f.id
	while F.g.fase != "acabou" and s < ate:
		F._passo(.05)
		s += .05
		if F.g.fase != "jogando":
			continue
		match F.g.f.jogo:
			"corrida":
				if id == "cavalo":
					if int(s * 20) % 4 == 0:
						F._tecla("acao")
				elif int(s * 20) % 3 == 0:
					F._tecla("esq" if int(F.g.esp) == 0 else "dir")
					if id == "natacao" and float(F.g.folego) < .3:
						F._tecla("acao")
			"alvo":
				F.g.px = 240.0 + sin(s * 2.0) * 150.0
				if int(s * 20) % 9 == 0:
					F._tecla("acao")
			"pegar":
				for it in F.g.itens:
					if float(it.y) > 150.0 and not bool(it.ouri):
						F.g.cx = float(it.x)
						break
			"barra":
				if float(F.g.fim_rodada) <= 0.0 and absf(F._pos_barra() - float(F.g.alvo)) < float(F.g.larg) * .4 and F.g.estado != "espera":
					F._tecla("acao")
			"ritmo":
				var cols: Array = F.TECLAS_COL[int(F.RITMOS[F.g.f.modo].col)]
				for n in F.g.notas:
					if int(n.e) == 0 and absf(float(n.t) - float(F.g.t)) < .07 and randf() < .8:
						F._tecla(cols[int(n.l)])

func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [saida, fila.back().id, nome])

func _process(_dt: float) -> bool:
	t += 1
	if t == 3:
		F = m.atividades.festas
		m.dormindo = false
		m.historia._ocupado = true
		m.graficos.escolhido = true   # a medição automática baixaria o preset no meio das fotos
		m.graficos.aplicar("alto")
		for c in m.hud.find_children("*", "Control", true, false):
			if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
				c._entrar()
				c.visible = false
		m.liberar_tudo()
		for f in F.FESTAS:
			if so == "" or f.id in so.split(","):
				fila.append(f)
		fila.reverse()
		return false
	if t < 8 or fila.is_empty():
		return false
	var f: Dictionary = fila.back()
	# só desenha os quadros das fotos (precisa de --fixed-fps 60); se o jogo ganhar GPUParticles, tirar
	var q := (t - 8) % 30
	RenderingServer.render_loop_enabled = q in [2, 3, 4, 8, 9, 10, 14, 15, 16, 20, 21, 22] or f.id == "saco"
	match (t - 8) % 30:
		0:
			m.hud.fechar_painel()
			m.dia = int(f.est) * 28 + int(f.dia)
			m.clock_m = (float(f.h[0]) + 1.0) * 60.0
			F._tent_dia = 0
			s = 0.0
			F._comecar(f)
		4:
			_foto("1_comeco")
		5:
			if f.jogo == "presentes":
				for b in (m.hud.p_corpo.find_children("*", "Button", true, false) + m.hud.p_rodape.find_children("*", "Button", true, false)):
					(b as Button).pressed.emit()
					break
			else:
				F.g.fase = "jogando"
				F.g.t = 0.0
				_bot({"corrida": 3.0, "alvo": 9.0, "pegar": 9.0, "barra": 4.0, "ritmo": 5.0}[f.jogo])
		10:
			_foto("2_meio")
		11:
			if f.id == "saco":      # quadros seguidos do pulo
				F._passo(.09)
				_foto("seq1")
			elif f.jogo != "presentes":
				_bot(90.0)
		12, 13, 14:
			if f.id == "saco":
				F._passo(.09)
				_foto("seq%d" % (((t - 8) % 30) - 10))
		15:
			if f.id == "saco":
				_bot(90.0)
		16:
			if f.jogo != "presentes":
				_foto("3_fim")
		18:
			F._fim(70.0)
		22:
			if f.jogo == "presentes":
				_foto("3_fim")
			fila.pop_back()
			if fila.is_empty():
				quit()
				return true
	return false
