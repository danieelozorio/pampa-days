extends SceneTree
## Capturas dos bichos de perto e na câmera normal, de dia e de tarde, para conferir o chão sob eles (sombra de contato).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_bichos_sombra.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const FOTOS := [["dia_perto", 10.0, 2.4], ["dia_normal", 10.0, 1.0], ["tarde_perto", 17.3, 2.4], ["tarde_normal", 17.3, 1.0]]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		m.graficos.escolhido = true; m.graficos._medindo = false; m.graficos.aplicar("alto")
		for id in ["galinheiro", "chiqueiro", "celeiro", "estabulo"]:
			m.obras.consertar(id)
		m.pilas = 90000
		for t in ["galinha", "galinha", "galinha", "galinha", "galinha", "galinha", "porco", "vaca", "vaca", "vaca", "vaca", "ovelha", "ovelha", "ovelha"]:
			m.bichos.comprar(t)
	var k := passo - 5
	if k >= 0 and k / 30 < FOTOS.size():
		var f: Array = FOTOS[k / 30]
		if k % 30 == 0:
			m.pl.x = 38.8; m.pl.z = 14.6; m.pl.f = -PI / 2
			m.alvo = Vector3(38.8, 0, 14.6)
			m.clock_m = f[1] * 60.0
			m.set_zoom(f[2])
		elif k % 30 == 29:
			root.get_texture().get_image().save_png(saida + "/" + f[0] + ".png")
			print("ok ", f[0])
	elif k >= 0:
		quit()
	return false
