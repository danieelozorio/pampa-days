extends SceneTree
## Captura da colmeia e das abelhas (com tela: xvfb-run + opengl3).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_abelhas.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true   # sem o menu inicial na frente
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	var ab: Node = m.abelhas
	if passo == 3:
		m.pilas = 5000
		ab.comprar()
		var c: Dictionary = ab.colmeias[0]
		c.pronto = 3
		m.pl.x = c.x + 1.5; m.pl.z = c.z + 1.8; m.pl.f = -PI / 2
		m.alvo = Vector3(c.x + .8, 0, c.z + .6)
		m.set_zoom(2.2)
	if passo >= 3 and passo < 400:
		m.clock_m = 11.0 * 60.0
		m.dia = 1
	if passo == 330: _salvar("abelhas_1_colmeia_e_abelhas")
	if passo == 331:
		m.correndo = true
		m.abelhas.colmeias[0].zangada = 3.0
	if passo == 345: _salvar("abelhas_2_zangadas")
	if passo == 346: quit()
	return false
