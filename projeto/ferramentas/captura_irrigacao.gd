extends SceneTree
## Capturas da irrigação nas três etapas, de manhã, com o canteiro regado (com tela):
## xvfb-run godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_irrigacao.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _pos(x: float, z: float, zoom: float) -> void:
	m.pl.x = x; m.pl.z = z; m.pl.f = -PI / 2
	m.alvo = Vector3(x, 0, z)
	m.clock_m = 7.5 * 60.0
	m.set_zoom(zoom)

func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")

func _process(_dt: float) -> bool:
	passo += 1
	match passo:
		3:
			for c in root.find_children("*", "", true, false):   # sai da tela inicial
				if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
					c._entrar()
			m.obras.consertar("ponte")
			m.obras.abrir_campo_sul()
			# canteiro: terra afofada com milho em duas faixas (perto e longe do arroio)
			for z in range(19, 29):
				for x in range(10, 22):
					m.roca.arar(Vector2i(x, z))
			for cz in [20, 23, 26]:
				for cx in [11, 14, 17, 20]:
					m.roca.plantar_saco(Vector2i(cx, cz), "milho")
			m.roca.nova_manha(false)   # amanhecer: tudo seco, só a irrigação rega
			_pos(16.0, 25.0, 1.8)
		40: _foto("0_sem_irrigacao")
		41:
			m.irrigacao.subir(1)
			m.irrigacao.regar_manha()
			m.roca.nova_manha(false)
			m.irrigacao.regar_manha()
		80: _foto("1_valas")
		81:
			_pos(16.0, 22.0, 1.0)
			m.irrigacao.subir(2)
			m.roca.nova_manha(false)
			m.irrigacao.regar_manha()
		120: _foto("2_roda_dagua")
		121:
			_pos(31.0, 28.8, 1.9)
		160: _foto("2_roda_perto")
		161:
			m.irrigacao.subir(3)
			m.roca.nova_manha(false)
			m.irrigacao.regar_manha()
			_pos(18.0, 25.0, 1.0)
		200:
			_foto("3_cata_vento")
			quit()
	return false
