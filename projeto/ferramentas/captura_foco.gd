extends SceneTree
## Profundidade de campo: conversa, cena da história e jogo normal, com e sem o efeito.
## xvfb-run -a godot --rendering-method <forward_plus|gl_compatibility> --fixed-fps 20 --path projeto \
##   --script res://ferramentas/captura_foco.gd -- <pasta> [vila,noite,cena,lagoa,jogo] [nível 0-2]
var m: Node
var pasta := "/tmp/foco"
var quais := "vila,noite,cena,lagoa,jogo"
var nivel := 2

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: pasta = a[0]
	if a.size() > 1: quais = a[1]
	if a.size() > 2: nivel = int(a[2])
	DirAccess.make_dir_recursive_absolute(pasta)
	Salvar.apagar()
	TelaInicial.vista = true
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)
	_rodar()

## O tempo passa sem desenhar; só os últimos quadros vão para a tela.
func _passar(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	var t := 0.0
	while t < s:
		await process_frame
		t += 1.0 / 20.0
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame

func _foto(nome: String) -> void:
	var mod: Node = m.graficos.modulos.foco
	print("%s: situacao=%s raio=%.4f ligado=%s" % [nome, mod.situacao, mod._lente.y, mod._usa])
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])

func _ir(lugar: String, x: float, z: float, h: float) -> void:
	if m.interiores.dentro != "": m.interiores.sair(true)
	if lugar == "":
		if m.lugares.ativo != "": m.lugares.voltar_para_casa()
	elif m.lugares.ativo != lugar:
		m.lugares.viajar(lugar, true)
	m.clock_m = h * 60.0
	var o: Vector2 = m.lugares.origem if lugar != "" else Vector2.ZERO
	m.pl.x = o.x + x; m.pl.z = o.y + z
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)

func _conversa(nome: String, h: float) -> void:
	await _ir("vila", 39, 30, h)
	var g: Dictionary = m.lugares.gente.filter(func(p): return p.n.nome == "Professora Marlene")[0]
	m.pl.x = g.x + 1.3; m.pl.z = g.z + .6
	m.pl.f = atan2(.6, -1.3)
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)
	await _passar(.5)
	m.atividades.conversar(g.n)
	await _passar(2.5)
	_foto(nome)
	m.hud.fechar_painel()
	await _passar(1.5)

func _cena(id: String, espera: float, nome: String) -> void:
	m.cena.auto = 0.0
	m.historia.fatos["pingo_velho"] = true
	m.historia._ocupado = false
	print(id, " ", m.historia.ver_cena(id))
	await _passar(espera)
	_foto(nome)

func _rodar() -> void:
	for i in 6:
		await process_frame
	m.graficos.escolhido = true
	m.graficos._medindo = false
	m.graficos.aplicar("alto")
	m.graficos.cfg.foco = nivel
	m.graficos._aplicar_tudo()
	m.dormindo = false
	m.historia._ocupado = true
	m.hud.fechar_painel()
	var q := quais.split(",")
	if "jogo" in q:
		_ir("", 28, 13, 18.0)
		await _passar(4.0)
		_foto("jogo")
	if "vila" in q:
		await _conversa("conversa_dia", 10.0)
	if "noite" in q:
		await _conversa("conversa_noite", 20.5)
	if "cena" in q:
		_ir("", 28, 13, 6.5)
		await _passar(.5)
		await _cena("pingo_adeus", 16.0, "cena_pingo")
	if "lagoa" in q:
		m.cena.ativa = false
		_ir("lagoa", 31, 44, 17.5)
		await _passar(.5)
		await _cena("passeio_lagoa", 8.0, "cena_lagoa")
	quit()
