extends SceneTree
## Capturas dos abrigos por dentro, nível 1 e ampliado, de noite: cada bicho no seu lugar
## na frente do seu cochinho (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_lugares.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const SALAS := ["galinheiro", "chiqueiro", "celeiro", "estabulo"]

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

## Quadros: 3 prepara o nível 1, 200 amplia; cada sala leva 40 quadros (entra, espera, foto, sai).
func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		for id in SALAS:
			m.obras.consertar(id)
		m.pilas = 99999
		for t in ["galinha", "porco", "vaca", "ovelha"]:
			for i in 5 if t != "vaca" and t != "ovelha" else 4:
				m.bichos.comprar(t)
		_trato()
	elif passo == 200:
		m.liberar_tudo()
		_trato()
	var k := passo - 10 if passo < 200 else passo - 210
	if k >= 0 and k < SALAS.size() * 40:
		var id: String = SALAS[k / 40]
		var nv := 1 if passo < 200 else 2
		match k % 40:
			0:
				m.clock_m = 21.5 * 60.0
				m.interiores.entrar(id, true)
			36: _salvar("%s_n%d" % [id, nv])
			38: m.interiores.sair(true)
	if passo > 400:
		quit()
	return false

## Trato para uns e não para outros: dá para ver os lugares cheios e vazios.
func _trato() -> void:
	for c in m.bichos.cochos:
		m.bichos.encher_caixas(c, maxi(0, m.bichos.quantos_no(c) - 2))
