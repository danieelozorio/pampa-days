extends SceneTree
## Capturas das borboletas (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_borboletas.gd -- <pasta>
## Primavera, 10h, Juca na horta da mãe: vista do jogo e uma câmera de perto.
var m: Node
var passo := 0
var saida := "/tmp/capt"
var perto: Camera3D

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		m.dia = 94
		m.chuva = false
		m.aplicar_estacao()
		m.pl.x = 24.0; m.pl.z = 14.5; m.pl.f = -PI / 2
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.clock_m = 10.0 * 60.0
		m.set_zoom(2.0)
	if passo == 90:
		root.get_texture().get_image().save_png(saida + "/borboletas_jogo.png")
		var n := 0
		for b in m.borboletas.lista:
			if b.estado != "fora":
				n += 1
				print("borboleta ", b.estado, " ", Vector3(b.x, b.y, b.z))
		print("ok jogo, ativas: ", n)
		# câmera de perto na primeira borboleta
		perto = Camera3D.new()
		m.add_child(perto)
		perto.fov = 40
		perto.current = true
	if passo > 90 and perto:
		var b0: Dictionary = _mais_perto()
		var p: Vector3 = b0.no.global_position
		perto.global_position = p + Vector3(0.9, 1.3, 1.1)
		perto.look_at(p)
	if passo == 100 or passo == 103 or passo == 106:
		root.get_texture().get_image().save_png(saida + "/borboleta_perto_%d.png" % passo)
	if passo == 107:
		# verão/inverno/noite/chuva: contagem
		for caso in [[10, 10.0, false], [66, 12.0, false], [94, 22.0, false], [94, 11.0, true]]:
			m.dia = caso[0]; m.clock_m = caso[1] * 60.0; m.chuva = caso[2]
			print("dia ", caso[0], " ", caso[1], "h chuva ", caso[2], ": querem ", m.borboletas._quantas())
		Salvar.apagar()
		quit()
	return false

func _mais_perto() -> Dictionary:
	var melhor: Dictionary = m.borboletas.lista[0]
	var dm := 1e9
	for b in m.borboletas.lista:
		var d := Vector2(b.x - m.pl.x, b.z - m.pl.z).length()
		if b.estado != "fora" and d < dm:
			dm = d; melhor = b
	return melhor
