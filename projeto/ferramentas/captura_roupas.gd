extends SceneTree
## Fila de pessoas com as roupas do Acessorios (poncho, xale, avental), de frente. Não mexe no save.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_roupas.gd
const IDS := ["peao", "ferreiro", "pescador", "vovo", "professora", "guria", "padeira", "patrao", "bolicheiro", "assador", "padre", "medica"]
var n := 0

func _initialize() -> void:
	for i in IDS.size():
		var o := (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate() as Node3D
		root.add_child(o)
		Vida.instalar(o, false, 1.2)
		Acessorios.vestir(o, IDS[i])
		Acessorios.rosto(o, IDS[i])
		Contorno.tamanho(o, 1.5)
		Contorno.aplicar(o, 1.1)
		o.position = Vector3((i % 6 - 2.5) * .9, 0, -(i / 6) * 1.6)
		o.rotation.y = -PI / 2
		(o.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("parado")
	var c := Camera3D.new()
	root.add_child(c)
	c.fov = 25
	c.position = Vector3(0, 1.6, 5.5)
	c.look_at(Vector3(0, 1.3, 0.0))
	var l := DirectionalLight3D.new()
	root.add_child(l)
	l.rotation_degrees = Vector3(-40, 20, 0)

func _process(_dt: float) -> bool:
	n += 1
	if n == 30:
		root.get_texture().get_image().save_png("D:/Pama days/personagens/capturas/vida/roupas.png")
		quit()
	return false
