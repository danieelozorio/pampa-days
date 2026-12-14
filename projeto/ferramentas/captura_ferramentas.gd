extends SceneTree
## Juca no jogo de verdade (Main.tscn) com cada item na mão, no gesto que o jogo usa:
## xvfb-run -a godot --rendering-driver opengl3 --resolution 600x600 --path projeto --script res://ferramentas/captura_ferramentas.gd -- <pasta> [lado|frente|mao] [Item]
const GESTOS := [["cavando", "Pa"], ["regar", "Balde"], ["usar_item", "Balde"], ["golpe", "Machado"], ["golpe", "Picareta"],
	["martelar", "Martelo"], ["serrar", "Serrote"], ["usar_item", "Cuia"], ["trabalhando", "Tesoura"]]
const QUADROS := [.2, .45, .7]
var m: Node
var cam: Camera3D
var out := ""
var vista := "lado"
var so := ""   # só os gestos deste item (ex.: Cuia)
var quadros := 0
var i := 0
var t0 := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	vista = a[1] if a.size() > 1 else "lado"
	if a.size() > 2:
		so = a[2]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	quadros += 1
	if quadros < 10:
		return false
	if so != "" and i < GESTOS.size() * QUADROS.size() and GESTOS[i / QUADROS.size()][1] != so:
		i += 1
		return false
	if cam == null:
		cam = Camera3D.new()
		m.add_child(cam)
		cam.fov = 24
		cam.current = true
		m.hud.visible = false
	if i >= GESTOS.size() * QUADROS.size():
		Salvar.apagar()
		return true
	var g: Array = GESTOS[i / QUADROS.size()]
	var q: float = QUADROS[i % QUADROS.size()]
	if t0 == 0:
		m.acao_t = 0.0
		m.pl.f = 0.0
		m._acao(g[0], g[1], Callable(), 0.0)
		t0 = quadros
	var tot: float = m.anim_jogador.current_animation_length
	var p: Vector3 = m.jogador.position
	var dir := Vector3(0, .25, 1).normalized() if vista == "lado" else Vector3(1, .3, 0.6).normalized()
	if vista == "mao":
		# bem perto da mão direita, de frente e um pouco de lado
		var mao: Node3D = m.jogador.find_child("MaoDireita", true, false)
		cam.look_at_from_position(mao.global_position + Vector3(.9, .25, .55).normalized() * 1.1, mao.global_position)
	else:
		cam.look_at_from_position(p + Vector3(0, .65, 0) + dir * 4.5, p + Vector3(0, .65, 0))
	# para a animação no ponto q
	m.anim_jogador.seek(tot * q, true)
	m.acao_t = 1.0
	if quadros - t0 >= 3:
		root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, g[1], g[0], int(q * 100)])
		i += 1
		t0 = 0
	return false
