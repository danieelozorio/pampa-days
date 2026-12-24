extends SceneTree
## Capturas dos bichos do campo (com tela: xvfb-run + opengl3).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_silvestres.gd -- <pasta>
var m: Node
var s: Node
var passo := 0
var saida := "/tmp/capt"
var a1: Dictionary
var a2: Dictionary
var a3: Dictionary
var a4: Dictionary

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	for a in s.lista:
		print("  ", a.tipo, " ", a.estado, " em ", snappedf(a.x, .1), ",", snappedf(a.z, .1), " alt ", snappedf(a.alt, .1), " Juca ", snappedf(m.pl.x, .1), ",", snappedf(m.pl.z, .1), " vis ", a.no.visible, " pos ", a.no.global_position)
	if s.lista.is_empty():
		print("  (lista vazia)")
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _cena(x: float, z: float, hora: float, zoom := 2.0) -> void:
	m.pl.x = x; m.pl.z = z
	m.alvo = Vector3(x, 0, z)
	m.clock_m = hora * 60.0
	m.set_zoom(zoom)

func _process(_dt: float) -> bool:
	passo += 1
	if passo > 3:
		m.clock_m = m.clock_m   # (a hora de cada cena é fixada ao começar)
	match passo:
		3:
			s = m.silvestres
			m.liberar_tudo()
			m.chuva = false
			_cena(30.0, 62.0, 11.0, 1.2)
			a1 = s.nascer("quero_quero", Vector2(30.0, 57.0))
		4, 30, 60: m.clock_m = 11.0 * 60.0
		110: _salvar("silvestres_1_quero_quero_alarme")
		120:
			s.limpar()
			_cena(12.0, 49.0, 7.0, 1.6)
			a2 = s.nascer("capivara", Vector2(21.0, 59.5))
		121, 160, 200: m.clock_m = 7.0 * 60.0
		230: _salvar("silvestres_2_capivara_pastando")
		231:
			m.pl.x = a2.x - 3.0; m.pl.z = a2.z - 3.0   # chega perto: ela vai para a água
		232, 300, 360: m.clock_m = 7.0 * 60.0
		420: _salvar("silvestres_3_capivara_na_agua")
		421:
			s.limpar()
			_cena(30.0, 62.0, 21.5, 2.2)
			a3 = s.nascer("tatu", Vector2(30.0, 66.0))
		422, 500, 600: m.clock_m = 21.5 * 60.0
		650: _salvar("silvestres_4_tatu_fucando_ou_bola")
		651:
			s.limpar()
			_cena(30.0, 61.0, 11.0, 2.3)
			a4 = s.nascer("ema", Vector2(30.0, 64.5))
		652, 656: m.clock_m = 11.0 * 60.0
		657: _salvar("silvestres_5_ema_alerta")
		672: _salvar("silvestres_6_ema_fugindo")
		673: quit()
	if passo >= 651 and passo < 673:
		m.alvo = Vector3(30.0, 0, 63.0)   # câmera no meio entre o Juca e a ema
	return false
