extends SceneTree
## Capturas dos interiores (scripts/interiores.gd): a casa de dia e de noite, e os abrigos
## de noite com os bichos dormindo. Com tela: xvfb-run + opengl3.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_interiores.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const ABRIGOS := ["galinheiro", "chiqueiro", "celeiro", "estabulo"]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	var it: Node = m.interiores
	match passo:
		3:
			m.clock_m = 10.0 * 60.0
			it.entrar("casa", true)
			m.pl.x = it.origem("casa").x + 3.0; m.pl.z = it.origem("casa").y + 2.2
		40: _salvar("casa_dentro_dia")
		41: m.clock_m = 21.5 * 60.0
		80:
			_salvar("casa_dentro_noite")
			it.sair(true)
			m.liberar_tudo()
	# um abrigo a cada 40 quadros, de noite
	var i := (passo - 90) / 40
	if passo >= 90 and i < ABRIGOS.size():
		var k := (passo - 90) % 40
		if k == 0:
			m.clock_m = (21.0 if i % 2 == 0 else 15.0) * 60.0
			it.entrar(ABRIGOS[i], true)
		elif k == 39:
			_salvar(ABRIGOS[i] + ("_dentro_noite" if i % 2 == 0 else "_dentro_dia"))
			it.sair(true)
	elif passo >= 90:
		quit()
	return false
