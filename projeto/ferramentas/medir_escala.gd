extends SceneTree
## Mede a altura de cada pessoa em tela (silhueta de lado, câmera ortográfica, chapéu e cabelo incluídos), com o Juca do mapa = 1,00.
## xvfb-run godot --path projeto --rendering-driver opengl3 -s ferramentas/medir_escala.gd
var m: Node
var n := 0
var lista := [["juca", ""], ["peao", ""], ["patrao", ""], ["ferreiro", ""], ["padre", ""], ["guarda", ""], ["delegado", ""], ["pecuarista", ""], ["assador", ""], ["bolicheiro", ""], ["gaiteiro", ""], ["pescador", ""], ["vovo", ""],
	["padeira", ""], ["medica", ""], ["enfermeira", ""], ["farmaceutica", ""], ["professora", ""], ["guia", ""], ["prenda_azul", ""],
	["erveira", "Anita"], ["erveira", "Jandira"], ["erveira", "Arqueóloga Lígia"], ["erveira", "Cabo Isadora"], ["erveira", "Dra. Helena"], ["erveira", "Dona Lúcia"], ["erveira", "Dona Cida"], ["guri", ""], ["guria", ""]]
const POR := 1
var grupo := 0
var cena: Node3D
var env: WorldEnvironment
var cam: Camera3D
var res := {}
func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	m.set_process(false)
	m.set_physics_process(false)
	m.visible = false
	for c in root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	for c in m.find_children("*", "Control", true, false):
		c.visible = false
func _montar() -> void:
	if cena != null:
		cena.queue_free()
	cena = Node3D.new()
	root.add_child(cena)
	env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(1, 0, 1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	cena.add_child(env)
	var x := 0.0
	for i in range(grupo * POR, mini(lista.size(), (grupo + 1) * POR)):
		var p: Array = lista[i]
		var o: Node3D
		if i == 0:
			o = m._cena("Jogador")
			Vida.instalar(o, false, 1.12)      # igual ao main.gd
			Contorno.tamanho(o, 1.3)
		else:
			o = m.lugares.pessoa(p[0], p[1])
		o.position = Vector3(x, 0, 0)
		o.rotation.y = 0.0
		cena.add_child(o)
		var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if an != null and an.has_animation("parado"):
			an.play("parado")
			an.seek(1.0, true)
			an.pause()
		x += 1.5
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.4
	cam.environment = env.environment
	cam.current = true
	cena.add_child(cam)
	cam.position = Vector3(x / 2 - .75, 1.9, 10)
	cam.look_at(Vector3(x / 2 - .75, 1.9, 0))
func _process(_d: float) -> bool:
	n += 1
	if n == 5:
		_montar()
	if n == 12:
		var img := root.get_viewport().get_texture().get_image()
		var ppm := img.get_height() / cam.size      # pixels por metro
		var fundo := img.get_pixel(2, 2)
		var cx0 := img.get_width() / 2.0
		var total := mini(lista.size(), (grupo + 1) * POR) - grupo * POR
		for k in total:
			var xc := int(cx0 + (k - (total - 1) / 2.0) * 1.5 * ppm)
			var topo := -1
			var base := -1
			for y in img.get_height():
				for xx in range(0, img.get_width()):
					var c := img.get_pixel(xx, y)
					if absf(c.r - fundo.r) + absf(c.g - fundo.g) + absf(c.b - fundo.b) > .08:
						if topo < 0:
							topo = y
						base = y
						break
			var nome: String = lista[grupo * POR + k][0] + " " + lista[grupo * POR + k][1]
			res[nome] = (base - topo) / ppm
		if grupo == 0:
			img.save_png("/tmp/medida0.png")
		grupo += 1
		if grupo * POR < lista.size():
			n = 4
		else:
			var j: float = res["juca "]
			for k in res:
				print("MEDIDA %-24s %.2f m  %.2f" % [k, res[k], res[k] / j])
			quit()
	return false
