extends SceneTree
## Captura do gato, do rato e dos patos (com tela: xvfb-run + opengl3).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_gato_patos.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	var g: Node = m.gato_patos
	if passo == 3:
		m.pilas = 5000
		m.obras.abrir_campo_sul()
		g.comprar_gato()
		for i in 3:
			g.comprar_pato()
		g.ovos = 4
		g._mostrar_ovos()
		m.pl.x = g.DEPOSITO.x - 1.5; m.pl.z = g.DEPOSITO.y + 2.0; m.pl.f = 0.0
		m.alvo = Vector3(g.DEPOSITO.x + .5, 0, g.DEPOSITO.y + 1.0)
		m.set_zoom(3.6)
	if passo >= 3 and passo < 200:
		m.clock_m = 12.0 * 60.0
	if passo >= 100 and passo < 121:
		var g0: Dictionary = g.gato
		m.pl.x = g0.x - 1.6; m.pl.z = g0.z + 1.0; m.pl.f = 0.0
		m.alvo = Vector3(g0.x, 0, g0.z)
	if passo == 120: _salvar("gato_1_cochilando_de_dia")
	if passo == 121:
		m.clock_m = 22.5 * 60.0
	if passo >= 121 and passo < 300:
		m.clock_m = 22.5 * 60.0
		var gg: Dictionary = g.gato
		m.pl.x = gg.x - 1.6; m.pl.z = gg.z + 1.0; m.pl.f = 0.0
		m.alvo = Vector3(gg.x, 0, gg.z)
		if not g.rato.is_empty() and bool(g.rato.vivo) and gg.estado == "caca" and passo > 130:
			_salvar("gato_2_atras_do_rato")
			passo = 299
	if passo == 301:
		m.pl.x = g.ninho_pos.x + 1.5; m.pl.z = g.ninho_pos.y; m.pl.f = PI
		m.alvo = Vector3(g.ACUDE.x, 0, g.ACUDE.y)
		m.set_zoom(1.3)
	if passo >= 301 and passo < 500:
		m.clock_m = 12.0 * 60.0
	if passo == 480: _salvar("patos_3_acude_e_ninho")
	if passo == 481: quit()
	return false
