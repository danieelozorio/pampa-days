extends SceneTree
## Capturas do Juca montado (com tela: xvfb-run + opengl3).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_cavalo.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
var lado: Camera3D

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
			# chão aberto: uma faixa livre de 30 m para correr, para o cavalo não parar na cerca
			var achou := false
			for z0 in [14, 15, 16]:
				for x0 in range(18, 24):
					var livre := true
					for dx in range(0, 30):
						if m.hit(float(x0 + dx), float(z0)) or m.hit(float(x0 + dx), float(z0) + .6):
							livre = false
							break
					if livre:
						m.pl.x = float(x0); m.pl.z = float(z0)
						achou = true
						break
				if achou:
					break
			print("faixa livre: ", achou, " em ", m.pl.x, ",", m.pl.z)
			m.alvo = Vector3(m.pl.x, 0, m.pl.z)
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
		85: _salvar("5_galopando_camera_do_jogo")
		86: _lado(true)
		87: _salvar("6_galopando_de_lado")
		88:
			Input.action_release("direita")
			Input.action_release("correr")
			print("pos Juca ", m.pl.x, " ", m.pl.z, " cavalo ", c.cavalo().x)
		95:
			Input.action_press("direita")
		96:
			m.pl.x = 48.6; m.pl.z = 8.6; m.pl.f = -PI / 2
			m.alvo = Vector3(48.6, 0, 9.5)
			m.set_zoom(1.0)
		106: _salvar("7_saindo_do_estabulo")
		107: quit()
	if passo >= 12 and passo < 100 and c.montado:
		_medir(c)
	if passo > 21 and passo < 100 and passo % 3 == 0 and lado != null and lado.current:
		_lado(true)
	return false

var _med := {}   # fase -> [menor folga, maior folga, menor y do quadril, maior y do quadril]
func _medir(c: Node) -> void:
	var a: Dictionary = c.cavalo()
	var sh := a.o.find_child("Skeleton3D", true, false) as Skeleton3D
	var sj := m.jogador.find_child("Skeleton3D", true, false) as Skeleton3D
	var lombo: Vector3 = (sh.global_transform * sh.get_bone_global_pose(sh.find_bone("corpo"))).origin
	var quadril: Vector3 = (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("hips"))).origin
	var fase := "parado" if passo < 21 else ("andando" if passo < 43 else ("andando_rapido" if passo < 80 else "galopando"))
	var folga: float = quadril.y - lombo.y - float(c.SELA_CIMA) * a.o.scale.x   # 0 = quadril exatamente na sela
	var r: Array = _med.get(fase, [9.0, -9.0, 9.0, -9.0, 9.0, -9.0])
	r[0] = minf(r[0], folga); r[1] = maxf(r[1], folga)
	r[2] = minf(r[2], lombo.y); r[3] = maxf(r[3], lombo.y)
	r[4] = minf(r[4], quadril.y); r[5] = maxf(r[5], quadril.y)
	_med[fase] = r
	if passo == 99:
		for k in _med:
			print("MEDIDA ", k, " folga quadril-sela [", snappedf(_med[k][0], .001), ", ", snappedf(_med[k][1], .001), "] m; sobe e desce do lombo ", snappedf(_med[k][3] - _med[k][2], .001), " m; do quadril ", snappedf(_med[k][5] - _med[k][4], .001), " m")
