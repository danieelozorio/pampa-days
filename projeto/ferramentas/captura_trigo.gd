extends SceneTree
## Captura do trigo na roça e da loja de sementes no outono (xvfb-run + opengl3).
var m: Node
var passo := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		m.dia = 38
		m.aplicar_estacao()
		var i := 0
		for x in range(19, 25):
			for z in range(17, 23):
				var q := Vector2i(x, z)
				if m.roca.arado.has(q):
					m.roca.plantas[q] = {"cultura": "trigo", "dias": 5 if x < 21 else (2 if x < 23 else 0), "estagio": 2 if x < 21 else (1 if x < 23 else 0), "no": null}
					m.roca._montar_planta(q)
		m.pl.x = 22.0; m.pl.z = 21.5; m.pl.f = -PI / 2
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.clock_m = 11.0 * 60.0
		m.set_zoom(1.6)
	if passo == 10:
		root.get_texture().get_image().save_png("/tmp/capt/trigo.png")
		m.hud.abrir_loja()
	if passo == 16:
		root.get_texture().get_image().save_png("/tmp/capt/loja.png")
		Salvar.apagar()
		quit()
	return false
