extends SceneTree
## Capturas dos bichos (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_bichos.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _pos(x: float, z: float, zoom: float = 1.0, f: float = -PI / 2) -> void:
	m.pl.x = x; m.pl.z = z; m.pl.f = f
	m.alvo = Vector3(x, 0, z)
	m.clock_m = 10.0 * 60.0
	m.set_zoom(zoom)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			for id in ["galinheiro", "chiqueiro", "celeiro"]:
				m.obras.consertar(id)
			m.pilas = 20000
			for t in ["galinha", "galinha", "galinha", "galinha", "porco", "porco", "vaca", "vaca", "ovelha", "ovelha"]:
				m.bichos.comprar(t)
			m.guardar("trato", 20)
			for c in m.bichos.cochos:
				m.bichos.encher_caixas(c, m.bichos.quantos_no(c))
			for b in m.bichos.lista:
				b.pronto = 1 if b.tipo != "ovelha" else 0
			m.bichos.lista[6].carinho = false
		5: _pos(38.8, 14.6, 1.7)
		60:
			m.bichos._soltar_coracao(Vector3(m.bichos.lista[6].a.x, 0, m.bichos.lista[6].a.z))
		66: _salvar("mangueira")
		67: _pos(11.5, 11.2, 1.5)
		120: _salvar("galinheiro_chiqueiro")
		121:
			m.hud.abrir_loja("bichos")
		150: _salvar("loja_bichos")
		151:
			m.hud.fechar_painel()
			var v: Dictionary = m.bichos.lista[6]
			m.pl.x = v.a.x; m.pl.z = v.a.z + .8
			m.hud.atualizar(m.zona_em(m.pl.x, m.pl.z))
			m.hud.alternar_ficha()
		175: _salvar("ficha_vaca")
		176: quit()
	return false
