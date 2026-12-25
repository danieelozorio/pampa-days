extends SceneTree
## Capturas das seis moças casáveis cada uma no seu lugar (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_mocas.gd -- <pasta>
var m: Node
var q := 0
var saida := "/tmp/capt"
var tarefas := [
	{"nome": "helena_hospital", "lugar": "vila", "sala": "hospital"},
	{"nome": "lucia_farmacia", "lugar": "vila", "sala": "farmacia"},
	{"nome": "isadora_delegacia", "lugar": "vila", "sala": "delegacia"},
	{"nome": "anita_ctg", "lugar": "ctg", "quem": "Anita"},
	{"nome": "jandira_mata", "lugar": "mata", "quem": "Jandira"},
	{"nome": "ligia_missoes", "lugar": "missoes", "quem": "Arqueóloga Lígia"}]
var ti := 0
var t0 := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	q += 1
	if q < 10:
		return false
	if ti >= tarefas.size():
		quit()
		return false
	var t: Dictionary = tarefas[ti]
	var k := q - t0
	if k == 1:
		m.historia._ocupado = true   # sem cenas da história por cima da captura
		m.dia = 200
		m.clock_m = 11.0 * 60.0
		if m.interiores.dentro != "":
			m.interiores.sair(true)
		if m.lugares.ativo != t.lugar:
			m.lugares.viajar(t.lugar, true)
	if k == 99 or k == 160:
		if m.cena.ativa:
			m.cena._fechar_balao()
			m.cena.ativa = false
	if k == 100:
		if t.has("sala"):
			m.interiores.entrar(t.sala, true)
		else:
			for g in m.lugares.gente:
				if str(g.n.nome) == t.quem:
					m.pl.x = g.x + 1.0; m.pl.z = g.z + 2.0
					m.alvo = Vector3(g.x + 1.0, 0, g.z + 2.0)
					m.set_zoom(2.4)
	if k == 170:
		_salvar(t.nome)
		ti += 1
		t0 = q
	return false
