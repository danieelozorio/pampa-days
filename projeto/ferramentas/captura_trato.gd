extends SceneTree
## Capturas do depósito de trato e dos lugares no cocho (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_trato.gd -- <pasta>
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
			for id in ["galinheiro", "celeiro"]:
				m.obras.consertar(id)
			m.pilas = 50000
			for i in 5:
				m.bichos.comprar("galinha")
			for i in 4:
				m.bichos.comprar("vaca")
			for i in 4:
				m.bichos.comprar("ovelha")
			m.bichos._process(0.0)
			m.guardar("trato", 30)
		5:
			var d: Vector2 = m.bichos.DEPOSITO.pos
			_pos(d.x + .9, d.y + .3, 2.0, PI)
			m.usar()
		60: _salvar("deposito")
		61:
			m.bichos.cochos.galinheiro = 3
			m.bichos._atualizar_cocho("galinheiro")
			m.bichos.cochos.mangueira = 8
			m.bichos._atualizar_cocho("mangueira")
			var c: Vector2 = m.bichos.CERCADOS.galinheiro.cocho
			_pos(c.x + .9, c.y + .4, 2.4, PI)
		110: _salvar("cocho_galinheiro_3_de_5")
		111:
			var c: Vector2 = m.bichos.CERCADOS.mangueira.cocho
			_pos(c.x - .9, c.y + .4, 2.4, 0.0)
		160: _salvar("cocho_celeiro_8_de_8")
		161: m.hud.abrir_loja("bichos")
		190: _salvar("loja_bichos")
		191: quit()
	return false
