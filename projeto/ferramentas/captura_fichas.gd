extends SceneTree
## Capturas da ficha da área (tecla E) e do painel em tamanhos de janela diferentes, fora e dentro da casa,
## para conferir que nada fica por cima da barra, do relógio ou dos botões. Com tela: xvfb-run + opengl3.
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_fichas.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
const TAMANHOS := [Vector2i(1039, 517), Vector2i(1280, 720), Vector2i(800, 450)]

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

func _abrir_ficha() -> void:
	m.hud.fechar_ficha()
	m.hud.alternar_ficha()
	m.hud.aviso("Um aviso qualquer para ver onde ele aparece.")

func _process(_dt: float) -> bool:
	passo += 1
	var i := (passo - 1) / 60     # 60 quadros por tamanho
	var k := (passo - 1) % 60
	if i < TAMANHOS.size():
		var t: Vector2i = TAMANHOS[i]
		match k:
			0:
				root.size = t
				m.clock_m = 10.0 * 60.0
				m.sel = 4 if m.mochila[4] != null else m.sel
				m.hud.atualizar_barra()
				for q in m.mapa.zones:
					if q.nome == "Casa":
						m.pl.x = q.ret[0] + q.ret[2] / 2.0; m.pl.z = q.ret[1] + q.ret[3] + .3
			5: _abrir_ficha()
			15: _salvar("fora_%dx%d" % [t.x, t.y])
			16:
				m.hud.fechar_ficha()
				m.interiores.entrar("casa", true)
				m.pl.x = m.interiores.ORIGEM.x + 3.0; m.pl.z = m.interiores.ORIGEM.y + 2.2
			40: _abrir_ficha()
			50: _salvar("dentro_%dx%d" % [t.x, t.y])
			51:
				m.hud.fechar_ficha()
				m.interiores.sair(true)
		return false
	if i == TAMANHOS.size():
		match k:
			0:
				root.size = Vector2i(1039, 517)
				m.hud.abrir_loja()
			10: _salvar("loja_1039x517")
			11: return true
	return false
