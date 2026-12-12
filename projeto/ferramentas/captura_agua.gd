extends SceneTree
## Captura da água do arroio: dia, perto, fim de tarde e congelada (xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_agua.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const CENAS := [["agua_dia", 10, 11.0, 0.9, false], ["agua_perto", 10, 11.0, 1.9, false], ["agua_tarde", 10, 18.2, 1.0, false], ["agua_gelo", 66, 11.0, 1.4, true]]

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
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
		m.dia = c[1]
		m.neve_chao = 1.0 if c[4] else 0.0
		m.aplicar_estacao()
		m.pl.x = 16.0; m.pl.z = 29.6; m.pl.f = -PI / 2
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.clock_m = c[2] * 60.0
		m.set_zoom(c[3])
	if k == 8:
		root.get_texture().get_image().save_png(saida + "/" + c[0] + ".png")
		print("ok ", c[0])
	return false
