extends SceneTree
## Captura do pasto do campo do sul, sem cerca, com vacas e ovelhas soltas (xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_pasto.gd -- <pasta>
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

func _pos(x: float, z: float, zoom: float = 1.0) -> void:
	m.pl.x = x; m.pl.z = z; m.pl.f = -PI / 2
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
			m.obras.consertar("celeiro")
			m.obras.abrir_campo_sul()
			m.pilas = 50000
			for t in ["vaca", "vaca", "vaca", "ovelha", "ovelha", "ovelha"]:
				m.bichos.comprar(t)
			m.bichos._soltar()
		5: _pos(28, 62, .55)
		200: _salvar("pasto_1")
		500: _salvar("pasto_2")
		501: _pos(41, 63, 1.6)
		560: _salvar("pasto_perto")
		561: quit()
	return false
