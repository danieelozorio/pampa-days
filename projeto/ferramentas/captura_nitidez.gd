extends SceneTree
## Capturas para comparar a nitidez das texturas (ferramentas/nitidez.py), sempre no gráfico "alto"
## (o modo leve liga sozinho quando o xvfb fica lento e renderiza a 75%, o que estraga a comparação).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_nitidez.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const FOTOS := [
	["casa_perto", 26.5, 10.5, 2.4], ["casa", 26.5, 10.5, 1.0], ["bichos_perto", 38.8, 14.6, 2.2],
	["campo", 43.0, 12.5, 1.0], ["galinheiro", 11.5, 11.2, 1.8], ["longe", 30.0, 14.0, 0.6],
]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _alto() -> void:
	m.graficos.escolhido = true
	m.graficos._medindo = false
	m.graficos.aplicar("alto")

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		_alto()
		for id in ["galinheiro", "chiqueiro", "celeiro"]:
			m.obras.consertar(id)
		m.pilas = 20000
		for t in ["galinha", "galinha", "galinha", "porco", "vaca", "vaca", "ovelha", "ovelha"]:
			m.bichos.comprar(t)
	var k := passo - 5
	if k >= 0 and k / 30 < FOTOS.size():
		var f: Array = FOTOS[k / 30]
		if k % 30 == 0:
			m.pl.x = f[1]; m.pl.z = f[2]; m.pl.f = -PI / 2
			m.alvo = Vector3(f[1], 0, f[2])
			m.clock_m = 10.0 * 60.0
			m.set_zoom(f[3])
		elif k % 30 == 29:
			root.get_texture().get_image().save_png(saida + "/" + f[0] + ".png")
			print("ok ", f[0])
	elif k >= 0:
		quit()
	return false
