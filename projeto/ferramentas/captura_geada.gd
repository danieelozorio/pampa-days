extends SceneTree
## Captura da geada: campo, capim e açude com lâmina de gelo, cedo e derretendo (xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_geada.gd -- <pasta> [prefixo]
var m: Node
var passo := 0
var saida := "/tmp/capt"
var pre := "geada"
# nome, x, z, zoom, hora, força da geada, dia
const CENAS := [["campo", 26.5, 13.0, 0.9, 7.6, 1.0, 66], ["perto", 21.0, 16.0, 2.0, 7.6, 1.0, 66],
	["acude", 12.5, 53.5, 1.1, 7.6, 1.0, 66], ["acude_perto", 12.5, 54.6, 2.2, 7.6, 1.0, 66],
	["derretendo", 26.5, 13.0, 0.9, 9.8, 1.0, 66], ["sem_geada", 26.5, 13.0, 0.9, 7.6, 0.0, 66]]

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		pre = a[1]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo < 3:
		return false
	var i := (passo - 3) / 10
	var k := (passo - 3) % 10
	if i >= CENAS.size():
		Salvar.apagar()
		quit()
		return false
	var c: Array = CENAS[i]
	if k == 0:
		m.dia = c[6]
		m.geada = c[5]
		m.aplicar_estacao()
		m.pl.x = c[1]; m.pl.z = c[2]; m.pl.f = -PI / 2
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.clock_m = c[4] * 60.0
		m.set_zoom(c[3])
	if k == 8:
		root.get_texture().get_image().save_png(saida + "/" + pre + "_" + c[0] + ".png")
		print("ok ", c[0], " pl=", m.pl, " alvo=", m.alvo)
	return false
