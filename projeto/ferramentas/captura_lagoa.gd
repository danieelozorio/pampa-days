extends SceneTree
## Só a cena do passeio na lagoa (mesmo esquema de captura_lagoa.gd).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_lagoa.gd -- /pasta/saida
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
	m.cena.auto = 2.4
	m.cena.balao_pronto.connect(_balao)
	m.hud.visible = true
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
	print("fim")
	quit()
