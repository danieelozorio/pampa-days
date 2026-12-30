extends SceneTree
## Canteiro 3 × 3 real de cada cultura nova, pronto para colher, na câmera normal, e a loja de sementes.
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_novas.gd
var m: Node
var passo := 0
const CULT := ["batata_doce", "uva", "erva_mate"]

func _initialize() -> void:
	TelaInicial.vista = true
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		m.dia = 10
		m.aplicar_estacao()
		m.clock_m = 11.0 * 60.0
		for z in 6:
			for x in 6:
				m.roca.arar(Vector2i(19 + x, 17 + z))
		m.pl.x = 21.5; m.pl.z = 22.8; m.pl.f = PI
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
	for k in CULT.size() * 3:
		var p0 := 6 + k * 10
		var est: int = k / CULT.size()
		var cult: String = CULT[k % CULT.size()]
		if passo == p0:
			for q in m.roca.plantas.keys():
				if m.roca.plantas[q].no:
					m.roca.plantas[q].no.queue_free()
			m.roca.plantas.clear()
			m.roca.remontar()
			for z in 3:
				for x in 3:
					var q := Vector2i(20 + x, 18 + z)
					m.roca.plantas[q] = {"cultura": cult, "dias": 0, "estagio": est, "no": null}
					m.roca._montar_planta(q)
		if passo == p0 + 6:
			root.get_texture().get_image().save_png("/tmp/capt/c3_%s_%d.png" % [cult, est])
	if passo == 100:
		for it in ["sem_batata_doce", "sem_uva", "sem_erva_mate", "batata_doce", "uva", "erva_cancheada"]:
			m.guardar(it, 3)
		m.hud.abrir_loja()
	if passo == 104:
		for sc in m.hud.find_children("*", "ScrollContainer", true, false):
			(sc as ScrollContainer).scroll_vertical = 100000
	if passo == 108:
		root.get_texture().get_image().save_png("/tmp/capt/loja_novas.png")
		m.hud.fechar_painel()
	if passo == 113:
		root.get_texture().get_image().save_png("/tmp/capt/barra_icones.png")
		Salvar.apagar()
		quit()
	return false
