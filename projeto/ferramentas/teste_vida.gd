extends SceneTree
## Teste sem tela da camada de vida (scripts/vida.gd): respira e a pessoa vira a cabeça para o Juca.
var o: Node3D
var alvo: Node3D
var esq: Skeleton3D
var n := 0
var cab0 := Basis()
var falhas := 0

func _initialize() -> void:
	o = (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate()
	root.add_child(o)
	alvo = Node3D.new()
	root.add_child(alvo)
	Vida.juca = alvo
	Vida.instalar(o, true)
	esq = o.find_children("*", "Skeleton3D", true, false)[0]

func _conferir(nome: String, ok: bool) -> void:
	print(("ok    " if ok else "FALHOU ") + nome)
	if not ok:
		falhas += 1

func _process(_dt: float) -> bool:
	n += 1
	var cab := esq.find_bone("head")
	if n == 20:
		cab0 = esq.get_bone_global_pose(cab).basis
		_conferir("a Vida entrou no esqueleto", esq.get_node_or_null("Vida") != null)
		alvo.global_position = Vector3(1.5, 0, 2.5)    # a pessoa olha para o lado
	if n == 90:
		var ang := absf(float(esq.get_node("Vida")._yaw))
		_conferir("a cabeça virou para o Juca (%.2f rad)" % ang, ang > .3 and ang < 1.3)
		alvo.global_position = Vector3(40, 0, 0)    # longe: volta a olhar para a frente
	if n == 200:
		var ang2 := absf(float(esq.get_node("Vida")._yaw))
		_conferir("longe, a cabeça volta (%.2f rad)" % ang2, ang2 < .15)
		print("FALHAS: %d" % falhas)
		quit(falhas)
	return false
