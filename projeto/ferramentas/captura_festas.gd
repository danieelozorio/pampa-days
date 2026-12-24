extends SceneTree
## Capturas das festas na Vila e no CTG, de dia e de noite (xvfb-run + opengl3):
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_festas.gd -- <pasta> [festa]
var m: Node
var saida := "/tmp/festas"
var festa := "farroupilha"
var fila: Array = []
var t := 0
const DIA := {"churrasco": 14, "rodeio": 42, "pinhao": 70, "farroupilha": 92}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		festa = a[1]
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _em(id: String, x: float, z: float, hora: float, zoom := 1.0) -> void:
	m.dia = DIA[festa]
	if m.lugares.ativo != id:
		m.lugares.viajar(id, true)
	m.clock_m = hora * 60.0
	m.pl.x = m.lugares.origem.x + x; m.pl.z = m.lugares.origem.y + z; m.pl.f = -PI / 2
	m.set_zoom(zoom)
	m.interiores._parar_juca()
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)
	m.metas.cena.atualizar()

func _process(_dt: float) -> bool:
	t += 1
	if fila.is_empty() and t == 5:
		for c in [["vila_dia", "vila", 39, 34.5, 14.0, .8], ["vila_noite", "vila", 39, 34.5, 21.0, .8], ["ctg_dia", "ctg", 37, 25.0, 14.0, .8], ["ctg_noite", "ctg", 37, 25.0, 21.5, .8]]:
			fila.append(c)
		fila.reverse()
	if t < 20 or fila.is_empty():
		return false
	var c: Array = fila.back()
	var passo := (t - 20) % 40
	if passo == 0:
		_em(c[1], c[2], c[3], c[4], c[5])
	elif passo == 38:
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [saida, festa, c[0]])
		fila.pop_back()
		if fila.is_empty():
			quit()
			return true
	return false
