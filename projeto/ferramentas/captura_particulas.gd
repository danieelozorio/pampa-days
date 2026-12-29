extends SceneTree
## Fotos de perto das partículas (graficos/particulas.gd): Juca correndo e batendo a enxada, rega, fogo, chaminé,
## chuva no telhado, folhas do outono, vaga-lumes e poeirinha na sala.
## xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 --path projeto \
##   --script res://ferramentas/captura_particulas.gd -- <pasta> [filtro] [preset]
## O aquecimento roda sem desenhar (precisa de --fixed-fps 60); com GPUParticles no jogo isso teria que sair.
var m: Node
var saida := "/tmp/particulas"
var filtro := ""
var preset := "alto"
var fila: Array = []   # [nome, preparar, quadros]
var t := 0
const DESENHA := 4

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: saida = a[0]
	if a.size() > 1: filtro = a[1]
	if a.size() > 2: preset = a[2]
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	seed(7)
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _em(id: String, x: float, z: float, hora: float, zoom: float, dia := 3, chuva := false) -> void:
	for k in ["direita", "esquerda", "correr"]:
		Input.action_release(k)
	if m.interiores.dentro != "": m.interiores.sair(true)
	if id == "" and m.lugares.ativo != "": m.lugares.voltar_para_casa()
	if id != "" and m.lugares.ativo != id: m.lugares.viajar(id, true)
	m.hud.fechar_painel()
	m.acao_t = 0.0; m.acao_meio = -1.0
	m.hud.visible = false
	m.dia = dia
	m.aplicar_estacao()
	m.lugares.aplicar_estacao() if id != "" else null
	m.clock_m = hora * 60.0
	m.chuva = chuva
	m.chuva_fx.emitting = chuva
	m.set_zoom(zoom)
	var o: Vector2 = m.lugares.origem if id != "" else Vector2.ZERO
	m.pl.x = o.x + x; m.pl.z = o.y + z; m.pl.f = -PI / 2
	m.interiores._parar_juca()
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)

func _gesto(item: String, prepara := Callable()) -> void:
	_em("", 18.5, 19.5, 10.0, 2.2)
	m._atualizar_cursor()
	if prepara.is_valid():
		prepara.call(m.quadrado_sel)
	if m.contar(item) == 0:
		m.guardar(item, 1)
	m.escolher(m._vaga_de(item))
	m.usar()

func _montar() -> void:
	var c := func(n: String, p: Callable, q: int): fila.append([n, p, q])
	c.call("correndo", func(): _em("", 14, 14.5, 17.5, 1.7); Input.action_press("direita"); Input.action_press("correr"), 70)
	c.call("correndo_chuva", func(): _em("", 14, 14.5, 12.0, 1.7, 3, true); Input.action_press("direita"); Input.action_press("correr"), 70)
	c.call("enxada", func(): _gesto("pa"), 74)
	c.call("rega", func(): _gesto("balde", func(q): m.roca.arar(q); m.balde_agua = 5), 60)
	c.call("lasca", func():
		_em("", 18, 20, 10.0, 2.2)
		var ob: Dictionary = m.limpeza.lista.filter(func(o): return o.z > 22 and o.z < 30 and o.tipo == "pedra")[0]
		m.pl.x = ob.x; m.pl.z = ob.z - 1.0
		m.alvo = Vector3(ob.x, 0, ob.z)
		if m.contar("picareta") == 0: m.guardar("picareta", 1)
		m._atualizar_cursor(); m.escolher(m._vaga_de("picareta")); m.usar(), 46)
	c.call("chamine", func(): _em("", 21, 6.5, 7.2, 1.5), 200)
	c.call("telhado", func(): _em("", 27, 12, 13.0, 1.6, 3, true), 200)
	c.call("outono", func(): _em("", 14, 20, 16.0, 1.0, 40), 200)
	c.call("paina", func(): _em("", 30, 17, 17.6, 1.2, 90), 200)
	c.call("sala", func(): _em("", 26, 12, 10.0, 1.0); m.interiores.entrar("casa", true); m.interiores._parar_juca(), 120)
	c.call("fogo", func(): _em("acampamento", 46, 31, 21.0, 2.0), 200)
	c.call("costelao", func(): _em("acampamento", 54, 31, 19.0, 1.6), 200)
	c.call("vagalume", func(): _em("lagoa", 31, 40, 21.0, 1.1), 240)
	if filtro != "":
		fila = fila.filter(func(e): return Array(filtro.split(",")).any(func(f): return e[0].contains(f)))

func _process(_dt: float) -> bool:
	t += 1
	if t == 4:
		m.graficos.escolhido = true
		m.graficos._medindo = false
		m.graficos.aplicar(preset)
		m.historia._ocupado = true
		_montar()
		t = 100
		fila[0][1].call()
	elif t > 100:
		var q: int = fila[0][2]
		RenderingServer.render_loop_enabled = t >= 100 + q - DESENHA
		if t == 100 + q:
			var e: Array = fila.pop_front()
			root.get_texture().get_image().save_png("%s/%s.png" % [saida, e[0]])
			print("%s chamadas=%d piscina=%d" % [e[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), m.graficos.modulos.particulas.vivas()])
			if fila.is_empty():
				quit()
				return true
			t = 100
			fila[0][1].call()
	return false
