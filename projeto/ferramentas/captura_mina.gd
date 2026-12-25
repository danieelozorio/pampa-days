extends SceneTree
## Captura da mina: a boca nas Missões e os andares 1 e 3 (xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_mina.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"

func _initialize() -> void:
	Salvar.apagar()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/mina_" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	var M: Mina = m.atividades.mina
	match passo:
		3:
			var ti = m.hud.raiz.get_node_or_null("TelaInicial")
			if ti != null:
				ti._entrar()
				ti.queue_free()
				m.hud.tela_inicial_aberta = false
			m.historia.vistas["missoes_chegada"] = 1
			m.lugares.viajar("missoes", true)
			m.dia = 5
			m.clock_m = 10.0 * 60.0
			m.pl.x = m.lugares.origem.x + 59.0; m.pl.z = m.lugares.origem.y + 55.2; m.pl.f = -PI / 2
			m.alvo = Vector3(m.pl.x, 0, m.pl.z - 2.0)
			m.set_zoom(1.25)
		14:
			_foto("entrada")
			m.interiores.entrar("mina", true)
		26:
			M.fundo = 20
			M.ir_para(8, true, true)
		38:
			_foto("andar8")
			M.ir_para(13, true, true)
		50:
			_foto("andar13")
			M.ir_para(18, true, true)
		62:
			_foto("andar18")
			M.ir_para(19, true, true)
		74:
			_foto("andar19")
			M.ir_para(10, true, true)
		84:
			_foto("andar10")
			M.ir_para(5, true, true)
		92:
			M._elevador_painel()
		112:
			_foto("elevador")
			m.hud.fechar_painel()
			M.ir_para(3, true, true)
		118:
			var o: Vector2 = m.interiores.origem("mina")
			m.pl.x = o.x + 1.8; m.pl.z = o.y + .9
			m.alvo = m.interiores.alvo_camera(m.alvo)
		124:
			_foto("canto")
			quit()
	return false
