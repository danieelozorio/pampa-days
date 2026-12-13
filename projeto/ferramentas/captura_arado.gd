extends SceneTree
## Captura da terra afofada (seca e molhada, com algumas mudas) no primeiro canteiro.
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_arado.gd -- <pasta>
var m: Node
var passo := 0
var pasta := "/tmp/capt"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		var qs: Array = m.roca.arado.keys()
		qs.sort()
		var x0: int = qs[0].x
		for q in qs:
			if q.x >= x0 + 3:
				m.roca.regar(q)
			if q.x == x0 + 4 and q.y % 2 == 0:
				m.roca.plantas[q] = {"cultura": "milho", "dias": 1, "estagio": 0, "no": null}
				m.roca._montar_planta(q)
		var c: Vector2i = qs[qs.size() / 2]
		m.pl.x = c.x + 1.0; m.pl.z = c.y + 3.0; m.pl.f = -PI / 2
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.clock_m = 10.0 * 60.0
		m.set_zoom(1.0)
	if passo == 10:
		root.get_texture().get_image().save_png(pasta + "/arado.png")
		m.set_zoom(2.4)
	if passo == 40:
		root.get_texture().get_image().save_png(pasta + "/arado_perto.png")
		Salvar.apagar()
		quit()
	return false
