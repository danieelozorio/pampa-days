extends SceneTree
## Captura da camada de vida: a pessoa de frente para a câmera com o Juca ao lado (saída: ../capturas/vida/).
var o: Node3D
var alvo: Node3D
var n := 0

func _initialize() -> void:
	o = (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate()
	root.add_child(o)
	o.rotation.y = -PI / 2      # de frente para a câmera (+Z)
	alvo = Node3D.new()
	root.add_child(alvo)
	alvo.position = Vector3(-3, 0, 1.0)
	Vida.juca = alvo
	Vida.instalar(o, true)
	var c := Camera3D.new()
	root.add_child(c)
	c.position = Vector3(0, 1.0, 3.2)
	c.fov = 30
	var l := DirectionalLight3D.new()
	root.add_child(l)
	l.rotation_degrees = Vector3(-40, 30, 0)
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	an.play("parado")

func _process(_dt: float) -> bool:
	n += 1
	if n == 90:
		DirAccess.make_dir_recursive_absolute("D:/Pama days/personagens/capturas/vida")
		root.get_texture().get_image().save_png("D:/Pama days/personagens/capturas/vida/olhar.png")
		quit()
	return false
