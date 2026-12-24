extends SceneTree
## As quatro construções dos bichos (largada, consertada, ampliada), no mesmo ângulo, para comparar antes e depois.
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_construcoes.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
## id, x, z da câmera, zoom
const OBRAS := [["casa", 26.5, 9.5, 1.2], ["galinheiro", 15.75, 9.5, 1.5], ["chiqueiro", 7.5, 9.5, 1.3], ["celeiro", 39.5, 10.0, 0.9], ["estabulo", 49.5, 10.0, 1.1]]

func _initialize() -> void:
	TelaInicial.vista = true
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _pos(x: float, z: float, zoom: float) -> void:
	m.pl.x = x; m.pl.z = z + 3.0; m.pl.f = -PI / 2
	m.alvo = Vector3(x, 0, z)
	m.clock_m = 10.0 * 60.0
	m.set_zoom(zoom)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")

func _process(_dt: float) -> bool:
	passo += 1
	var k := (passo - 3) / 40
	var r := (passo - 3) % 40
	if passo < 3 or k >= OBRAS.size() * 3:
		if passo > 3 + OBRAS.size() * 3 * 40:
			quit()
		return false
	var o: Array = OBRAS[k / 3]
	var estado: int = k % 3
	if r == 0:
		if estado == 1 and o[0] != "casa":
			m.obras.consertar(o[0])
		elif estado >= 1:
			m.obras.ampliar(o[0])
		_pos(o[1], o[2], o[3])
	elif r == 32:
		_salvar("%s_%d" % [o[0], estado])
	return false
