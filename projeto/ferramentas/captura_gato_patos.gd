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
	if passo >= 100 and passo < 480:
		var g0: Dictionary = g.gato
		if passo < 191 or passo >= 335:
			m.pl.x = g0.x - 1.8; m.pl.z = g0.z - 0.4
		elif passo < 330:
			m.pl.x = g0.x - 1.6; m.pl.z = g0.z + 1.0; m.pl.f = 0.0
		m.alvo = Vector3(g0.x, 0, g0.z)
		g0.t = 99.0
	if passo == 100:
		m.set_zoom(4.2)
		g.gato["x"] = 20.5; g.gato["z"] = 15.0
		g.gato["estado"] = "cochila"; g.gato["soneca"] = false; g.gato["ult"] = "cochila"
	if passo == 140: _salvar("gato_1_sentado")
	if passo == 141:
		g.gato["soneca"] = true
	if passo == 190: _salvar("gato_2_cochilando")
	if passo == 191:
		m.clock_m = 22.5 * 60.0
		g.gato["x"] = g.DEPOSITO.x + 1.3; g.gato["z"] = g.DEPOSITO.y + 1.0
	if passo >= 191 and passo < 330:
		m.clock_m = 22.5 * 60.0
		if not g.rato.is_empty() and passo == 195:
			g.rato.t = 0.0
		if passo > 200 and not g.rato.is_empty() and bool(g.rato.vivo) and g.gato.estado == "caca" and passo % 5 == 0:
			_salvar("gato_3_caca_o_rato")
			passo = 329
	if passo == 335:
		m.clock_m = 12.0 * 60.0
		g.gato["x"] = 20.5; g.gato["z"] = 15.0
		m.pl.x = 19.7; m.pl.z = 15.0; m.pl.f = 0.0
		g.gato["estado"] = "cochila"; g.gato["soneca"] = false
	if passo == 340:
		g.usar()
	if passo == 360: _salvar("gato_4_cafune")
	if passo == 361:
		passo = 480
	if passo == 481:
		m.pl.x = g.ACUDE.x + 1.0; m.pl.z = g.ACUDE.y - 0.5; m.pl.f = PI
		m.alvo = Vector3(g.ACUDE.x, 0, g.ACUDE.y)
		m.set_zoom(1.0)
	if passo >= 481 and passo < 700:
		m.clock_m = 12.0 * 60.0
	if passo == 690: _salvar("patos_3_acude_e_ninho")
	if passo == 691: quit()
	return false
