extends SceneTree
## Capturas da família: esposa, filhos nas três fases e as cenas (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_familia.gd -- <pasta>
var m: Node
var passo := 0
var q := 0
var saida := "/tmp/capt"
var pedidos := {}   # trecho de texto do balão -> nome da captura

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _balao(texto: String) -> void:
	for k in pedidos.keys():
		if texto.contains(k):
			await create_timer(.5).timeout
			_salvar(pedidos[k])
			pedidos.erase(k)

func _process(_dt: float) -> bool:
	q += 1
	var A: Amizade = m.amizade
	match passo:
		0:
			if q < 5:
				return false
			m.dia = 400
			A.par = "helena"; A.fase = "casado"; A.casou_dia = 258
			A.filhos = [{"nome": "Aurora", "nasceu": 396, "sexo": 0}]
			m.familia._sincronizar()
			m.clock_m = 10.0 * 60.0
			m.set_zoom(1.6)
			m.pl.x = 26.6; m.pl.z = 13.4; m.pl.f = -1.57
			m.alvo = Vector3(26.6, 0, 13.4)
			var e: Dictionary = m.familia.esposa
			e.x = 27.9; e.z = 13.6; e.t = 100.0
			passo = 1; q = 0
		1:
			if q == 24:
				m.pl.x = 25.2; m.pl.z = 12.9; m.alvo = Vector3(25.2, 0, 12.9); m.set_zoom(3.2)
			if q == 25: _salvar("bebe_no_berco")
			if q == 26:
				m.dia = 330   # criança pequena
				A.filhos[0].nasceu = 300
				m.familia._sincronizar()
				var f: Dictionary = m.familia.filhos[0]
				f.x = 25.0; f.z = 14.6; f.t = 100.0
			if q == 59:
				m.pl.x = 26.6; m.pl.z = 13.4; m.alvo = Vector3(26.6, 0, 13.4); m.set_zoom(1.9)
			if q == 60: _salvar("filho_pequeno")
			if q == 61:
				m.dia = 450
				A.filhos[0].nasceu = 300
				m.familia._sincronizar()
				var f: Dictionary = m.familia.filhos[0]
				f.x = 30.8; f.z = 15.4; f.t = 100.0
				m.familia.esposa.x = 27.6; m.familia.esposa.z = 13.0
			if q == 70:
				m.pl.x = 29.6; m.pl.z = 15.6; m.alvo = Vector3(29.6, 0, 15.6); m.set_zoom(2.2)
			if q == 88: _salvar("filho_crianca")
			if q == 90:
				m.pl.x = 31.6; m.pl.z = 16.0; m.alvo = Vector3(31.6, 0, 16.0); m.set_zoom(1.9)
				var f2: Dictionary = m.familia.filhos[0]
				f2.x = 33.0; f2.z = 16.4; f2.t = 100.0
				m.familia.esposa.x = 29.0; m.familia.esposa.z = 13.6; m.familia.esposa.t = 0.0; m.familia.esposa.i = 0
			if q == 96: _salvar("esposa_rotina")
			if q == 101:
				m.cena.balao_pronto.connect(_balao)
				m.cena.auto = 2.0
				pedidos = {"Sim. Eu caso": "cena_pedido", "Estamos aqui, debaixo": "cena_festa_cerimonia", "Vaneira pra noiva": "cena_festa_danca", "Ele chegou de madrugada": "cena_filho"}
				m.dia = 400
				A.filhos[0].nasceu = 396
				m.familia._sincronizar()
				m.familia._rodar(m.familia.cena_pedido(A.por_id("helena"), 430))
				passo = 2; q = 0
		2:
			if m.cena.ativa:
				return false
			m.familia._rodar(m.familia.cena_casamento(A.por_id("helena")))
			passo = 3
		3:
			if m.cena.ativa:
				return false
			m.familia._rodar(m.familia.cena_filho(1))
			passo = 4
		4:
			if m.cena.ativa:
				return false
			quit()
	return false
