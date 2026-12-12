extends SceneTree
## Capturas das 4 estações (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_estacoes.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const DIAS := [10, 38, 66, 94]
const NOMES := ["verao", "outono", "inverno", "primavera"]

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
	var i := (passo - 3) / 8
	var k := (passo - 3) % 8
	if i >= 4:
		if i == 4 and k == 0:
			m.dia = 66
			m.aplicar_estacao()
			m.hud.abrir_calendario()
		if i == 4 and k == 6:
			root.get_texture().get_image().save_png(saida + "/calendario.png")
			print("ok calendario")
			Salvar.apagar()
			quit()
		return false
	if k == 0:
		m.dia = DIAS[i]
		m.aplicar_estacao()
		m.pl.x = 22.0; m.pl.z = 19.0; m.pl.f = -PI / 2
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.clock_m = 10.0 * 60.0
		m.set_zoom(0.8)
		if i == 2:
			# inverno às 17h já é fim de tarde
			pass
	if k == 6:
		root.get_texture().get_image().save_png(saida + "/" + NOMES[i] + ".png")
		print("ok ", NOMES[i], " ", m.hud.relogio.text)
	return false
