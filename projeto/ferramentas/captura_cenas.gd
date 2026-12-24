extends SceneTree
## Capturas das cenas da história (despedida do Pingo, passeio na lagoa e despedida da mãe).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_cenas.gd -- /pasta/saida
var m: Node
var pasta := "/mnt/project-files/capturas/historia"
var n := 0
var prefixo := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	_rodar()

func _foto(rotulo: String) -> void:
	for i in 12:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [pasta, prefixo, rotulo])

func _balao(texto: String) -> void:
	n += 1
	# fotografa o 1º, o 3º, o 5º, o 6º (a escolha) e o 8º balão de cada cena (depois do balão aparecer por inteiro)
	if n in [1, 3, 5, 6, 8]:   # o 6º é a escolha
		await create_timer(.9).timeout
		_foto(str(n))

func _espera(s: float) -> void:
	var t := 0.0
	while m.cena.ativa and t < 120.0:
		await create_timer(.2).timeout
		t += .2

func _rodar() -> void:
	for i in 40:
		await process_frame
	var h: Node = m.historia
	m.hud.fechar_painel()      # painel de abertura do jogo
	for i in 5:
		await process_frame
	m.cena.auto = 2.4
	m.cena.balao_pronto.connect(_balao)
	m.hud.visible = true
	# 1. Pingo
	prefixo = "pingo"
	n = 0
	m.dia = 113
	m.clock_m = 6.0 * 60.0
	h.fatos["pingo_velho"] = true
	h.tentar("manha")
	await _espera(0)
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "so_pingo":
		quit()
		return
	# 2. lagoa
	prefixo = "lagoa"
	n = 0
	m.dia = 150
	h.fatos["passeio"] = "levar"
	m.clock_m = 17.5 * 60.0
	m.lugares.viajar("lagoa", true)
	for i in 200:
		await process_frame
	await _espera(0)
	# 3. mãe
	prefixo = "mae"
	n = 0
	m.lugares.viajar("sitio", true)
	for i in 30:
		await process_frame
	m.dia = 160
	m.clock_m = 6.0 * 60.0
	h.vistas["mae_cansada"] = 100
	h.vistas["pingo_vila"] = 1
	h.tentar("manha")
	await _espera(0)
	print("fim")
	quit()
