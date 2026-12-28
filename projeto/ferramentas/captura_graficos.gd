extends SceneTree
## Fotos de referência dos gráficos, sempre nas mesmas cenas e horas, para comparar antes e depois:
##   Windows (Forward+): xvfb-run -a godot --rendering-method forward_plus --path projeto --script res://ferramentas/captura_graficos.gd -- <pasta> [filtro] [preset]
##   Navegador (Compatibility): xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --path projeto --script ... (igual)
## Também anota em <pasta>/medidas.csv o tempo de quadro, as chamadas de desenho, os triângulos e a memória
## de vídeo de cada cena. Sem placa de vídeo (llvmpipe) o tempo só serve para comparar uma linha com a outra.
## Filtro: pedaços do nome da cena separados por vírgula ("" = todas). Preset: qualquer um de graficos.gd.
var m: Node
var saida := "/tmp/graficos"
var filtro := ""
var preset := "alto"
var fila: Array = []   # [nome, preparar, quadros]
var t := 0
var _t0 := 0
var linhas: PackedStringArray = ["cena,ms,chamadas,triangulos,video_mb,textura_mb"]
const MEDE := 3
const DESENHA := 4     # quadros desenhados antes da foto (sombra, sala, água)
var gl := false

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: saida = a[0]
	if a.size() > 1: filtro = a[1]
	if a.size() > 2: preset = a[2]
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	seed(7)
	gl = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	root.size = Vector2i(1280, 720) if OS.get_environment("FOTO_GRANDE") != "" else Vector2i(960, 540)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _pronto(hora: float, zoom: float, chuva := false) -> void:
	m.hud.fechar_painel()
	m.hud.visible = false
	m.clock_m = hora * 60.0
	m.chuva = chuva
	m.chuva_fx.emitting = chuva
	m.set_zoom(zoom)
	m.interiores._parar_juca()

func _sitio(x: float, z: float, hora: float, zoom := 1.0, chuva := false) -> void:
	if m.interiores.dentro != "": m.interiores.sair(true)
	if m.lugares.ativo != "": m.lugares.voltar_para_casa()
	_pronto(hora, zoom, chuva)
	m.pl.x = x; m.pl.z = z
	m.alvo = Vector3(x, 0, z)

func _lugar(id: String, x: float, z: float, hora: float, zoom := 1.0) -> void:
	if m.interiores.dentro != "": m.interiores.sair(true)
	if m.lugares.ativo != id: m.lugares.viajar(id, true)
	_pronto(hora, zoom)
	m.pl.x = m.lugares.origem.x + x; m.pl.z = m.lugares.origem.y + z
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)

func _montar() -> void:
	var c := func(n: String, p: Callable, q := 6): fila.append([n, p, q])
	c.call("sitio_dia", func(): _sitio(28, 13, 11.0, .9))
	c.call("sitio_manha", func(): _sitio(28, 13, 7.0, .9))
	c.call("sitio_tarde", func(): _sitio(28, 13, 18.0, .9))
	c.call("sitio_noite", func(): _sitio(28, 13, 21.5, .9))
	c.call("sitio_perto", func(): _sitio(24, 14, 10.0, 2.0))
	c.call("arroio", func(): _sitio(24, 29.5, 10.0, 1.3))
	c.call("chuva", func(): _sitio(28, 13, 14.0, .9, true), 40)
	c.call("casa_dentro", func(): _sitio(28, 13, 20.5); m.interiores.entrar("casa", true); m.interiores._parar_juca(), 20)
	c.call("vila", func(): _lugar("vila", 39, 41, 10.0, .85))
	c.call("vila_noite", func(): _lugar("vila", 39, 27, 20.5, .85))
	c.call("lagoa", func(): _lugar("lagoa", 31, 44, 17.5, .95))
	c.call("mata", func(): _lugar("mata", 36, 31, 11.0, 1.0))
	c.call("acampamento", func(): _lugar("acampamento", 47, 29, 21.0, .8), 40)
	if filtro != "":
		var fs := filtro.split(",")
		fila = fila.filter(func(e): return Array(fs).any(func(f): return e[0].contains(f)))

func _process(_dt: float) -> bool:
	t += 1
	if t == 4:
		m.graficos.escolhido = true
		m.graficos._medindo = false
		m.graficos.aplicar(preset)
		m.dormindo = false
		for c in m.hud.find_children("*", "Control", true, false):
			if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
				c._entrar()
				c.visible = false
		m.historia._ocupado = true
		_montar()
		t = 100
		fila[0][1].call()
	elif t > 100:
		var q: int = fila[0][2]
		if gl:
			# o aquecimento roda sem desenhar (precisa de --fixed-fps 60); se o jogo ganhar GPUParticles, tirar
			RenderingServer.render_loop_enabled = t >= 100 + q - DESENHA
		if t == 100 + q:
			_t0 = Time.get_ticks_usec()
		elif t == 100 + q + MEDE:
			var ms := (Time.get_ticks_usec() - _t0) / 1000.0 / MEDE
			var e: Array = fila.pop_front()
			root.get_texture().get_image().save_png("%s/%s.png" % [saida, e[0]])
			linhas.append("%s,%.1f,%d,%d,%.1f,%.1f" % [e[0], ms,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
			print(linhas[-1])
			if fila.is_empty():
				var f := FileAccess.open(saida + "/medidas.csv", FileAccess.WRITE)
				f.store_string("\n".join(linhas) + "\n")
				quit()
				return false
			t = 100
			fila[0][1].call()
	return false
