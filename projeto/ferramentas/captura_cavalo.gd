extends SceneTree
## Capturas do Juca montado (com tela: xvfb-run + opengl3).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_cavalo.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
var lado: Camera3D

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

## Câmera de lado, perto do cavalo (perspectiva), para ver a sela e as pernas.
func _lado(on: bool) -> void:
	if lado == null:
		lado = Camera3D.new()
		lado.fov = 28
		m.add_child(lado)
	if on:
		var p: Vector3 = m.jogador.position
		lado.global_position = Vector3(p.x, p.y + 1.1, p.z + 6.5)
		lado.look_at(Vector3(p.x, p.y + .9, p.z), Vector3.UP)
		lado.current = true
	else:
		m.cam.current = true

func _process(_dt: float) -> bool:
	passo += 1
	var c: Node = m.cavalgada
	match passo:
		3:
			m.obras.consertar("estabulo")
			m.pilas = 5000
			c.comprar()
			m.clock_m = 10.0 * 60.0
			var a: Dictionary = c.cavalo()
			m.pl.x = a.x - .6; m.pl.z = a.z; m.pl.f = 0.0
			m.alvo = Vector3(a.x, 0, a.z)
			m.set_zoom(2.2)
			c.usar()
		12: _salvar("1_parado_camera_do_jogo")
		13: _lado(true)
		20: _salvar("2_parado_de_lado")
		21:
			_lado(false)
			Input.action_press("direita")
		40: _salvar("3_andando_camera_do_jogo")
		41: _lado(true)
		42: _salvar("4_andando_de_lado")
		43:
			_lado(false)
			Input.action_press("correr")
		60: _salvar("5_galopando_camera_do_jogo")
		61: _lado(true)
		62: _salvar("6_galopando_de_lado")
		63:
			Input.action_release("direita")
			Input.action_release("correr")
			print("pos Juca ", m.pl.x, " ", m.pl.z, " cavalo ", c.cavalo().x)
		70: quit()
	if passo > 21 and passo < 70 and passo % 3 == 0 and lado != null and lado.current:
		_lado(true)
	return false
