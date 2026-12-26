extends SceneTree
## Capturas da Vila, do CTG, da mata, da lagoa, das Missões e do Acampamento Farroupilha, com tela (xvfb-run + opengl3):
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_lugares_novos.gd -- <pasta> [filtro]
## Também refaz, com o filtro "mapas", as fotos do jogo: assets/texturas/lugares/mapa_<id>.jpg
## (mapa da tecla M, vista de cima) e foto_<id>.jpg (mapa do pampa).
var m: Node
var saida := "/tmp/capt"
var filtro := ""
var fila: Array = []   # [nome, preparar: Callable, quadros]
var t := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		filtro = a[1]
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)   # sem a historinha do jogo novo
	root.add_child(m)

## Fecha o menu inicial na hora: sem isto ele sai escuro por cima de todas as fotos.
func _fechar_tela_inicial() -> void:
	for c in m.hud.find_children("*", "Control", true, false):
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
			c._entrar()
			c.visible = false

func _em(id: String, x: float, z: float, hora: float, zoom := 1.0, f := -PI / 2) -> void:
	if m.interiores.dentro != "":
		m.interiores.sair(true)
	m.hud.fechar_painel()
	if m.hud.mapa_aberto:
		m.hud.alternar_mapa()
	if m.lugares.ativo != id:
		m.lugares.viajar(id, true)
	m.clock_m = hora * 60.0
	m.pl.x = m.lugares.origem.x + x; m.pl.z = m.lugares.origem.y + z; m.pl.f = f
	m.set_zoom(zoom)
	m.interiores._parar_juca()
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)

func _na_saida(id: String, lado: String) -> void:
	if id == "sitio":
		if m.interiores.dentro != "":
			m.interiores.sair(true)
		m.lugares.voltar_para_casa()
	else:
		_em(id, 10, 10, 10.0)
	var s: Dictionary = m.lugares.saidas().filter(func(q): return q.lado == lado)[0]
	if id == "sitio":
		m.hud.fechar_painel()
		if m.hud.mapa_aberto:
			m.hud.alternar_mapa()
		m.clock_m = 600.0
		m.pl.x = s.chega[0]; m.pl.z = s.chega[1]; m.pl.f = s.chega[2]
		m.set_zoom(1.0)
		m.interiores._parar_juca()
	else:
		_em(id, s.chega[0], s.chega[1], 10.0, 1.0, s.chega[2])

func _sala(id: String, x: float, z: float, hora: float) -> void:
	var l: String = SalasLugares.SALAS[id].lugar
	if m.interiores.dentro != "":
		m.interiores.sair(true)
	m.hud.fechar_painel()
	if m.lugares.ativo != l:
		m.lugares.viajar(l, true)
	m.clock_m = hora * 60.0
	m.interiores.entrar(id, true)
	m.pl.x = SalasLugares.ORIGEM.x + x; m.pl.z = SalasLugares.ORIGEM.y + z; m.pl.f = PI / 2
	m.interiores._parar_juca()

func _montar_fila() -> void:
	var c := func(n: String, p: Callable, q := 9): fila.append([n, p, q])
	c.call("vila_praca", func(): _em("vila", 39, 41, 10.0, .85))
	c.call("vila_comercio", func(): _em("vila", 17, 40.5, 15.0, 1.1))
	c.call("vila_padaria", func(): _em("vila", 52, 40.5, 9.0, 1.1))
	c.call("vila_sul", func(): _em("vila", 22, 56, 16.0, 1.0))
	c.call("vila_pecuaria", func(): _em("vila", 50, 56, 11.0, 1.0))
	c.call("vila_hospital", func(): _em("vila", 50, 23, 11.0, 1.0))
	c.call("vila_delegacia", func(): _em("vila", 20, 23, 11.0, 1.0))
	c.call("vila_noite", func(): _em("vila", 39, 27, 20.5, .85))
	c.call("ctg_galpao", func(): _em("ctg", 28, 24.6, 16.0, .95), 40)
	c.call("ctg_laco", func(): _em("ctg", 42.5, 43.6, 16.0, .95))
	c.call("mata_cascata", func(): _em("mata", 36, 31, 11.0, 1.0))
	c.call("mata_perto", func(): _em("mata", 36, 31, 11.0, 2.2))
	c.call("mata_cabana", func(): _em("mata", 46, 43, 11.0, 1.0))
	c.call("lagoa_trapiche", func(): _em("lagoa", 31, 44, 17.5, .95))
	c.call("lagoa_farol", func(): _em("lagoa", 60, 36, 10.0, .85))
	c.call("missoes_fachada", func(): _em("missoes", 34, 32, 16.0, .9))
	c.call("missoes_nave", func(): _em("missoes", 34, 18, 11.0, .9))
	c.call("acamp_entrada", func(): _em("acampamento", 46, 64.6, 10.0, .9))
	c.call("acamp_palco", func(): _em("acampamento", 46, 28.0, 17.0, .85), 40)
	c.call("acamp_noite", func(): _em("acampamento", 47, 29.0, 21.0, .8), 40)
	c.call("acamp_piquetes", func(): _em("acampamento", 68, 48.6, 11.0, .85))
	c.call("acamp_costelao", func(): _em("acampamento", 55, 32.6, 12.0, 1.3), 40)
	c.call("acamp_roda", func(): _em("acampamento", 70, 24.0, 15.0, .8))
	c.call("acamp_pavilhao", func(): _em("acampamento", 27.2, 35.0, 10.0, 1.0))
	c.call("acamp_mate", func(): _em("acampamento", 38.4, 32.0, 10.0, 1.5))
	c.call("acamp_orla", func(): _em("acampamento", 17, 40.0, 18.0, .8))
	c.call("acamp_usina", func(): _em("acampamento", 24, 22.5, 11.0, .8))
	c.call("acamp_oeste", func(): _em("acampamento", 29, 49.0, 11.0, .9))
	c.call("acamp_osso", func(): _em("acampamento", 68, 67.6, 14.0, 1.1))
	for s in [["farmacia", 3.5, 3.2], ["armazem", 4.2, 3.2], ["padaria", 3.9, 3.3], ["ferraria", 3.5, 3.0], ["pecuaria", 4.3, 3.2], ["hospital", 6.0, 3.4], ["delegacia", 3.1, 3.0], ["ctg", 6.3, 5.0], ["museu", 4.0, 2.2], ["hospitalidade", 4.5, 3.6]]:
		c.call("sala_" + s[0], func(): _sala(s[0], s[1], s[2], 11.0))
	for id in m.lugares.LADOS:   # cada saída, como o Juca a vê ao chegar por ela
		for lado in m.lugares.LADOS[id]:
			c.call("saida_%s_%s" % [id, lado], func(): _na_saida(id, lado))
	c.call("ui_sitio_mapa", func(): _na_saida("sitio", "leste"); m.hud.alternar_mapa())
	c.call("ui_conversa", func(): _em("vila", 39, 36, 10.0); m.atividades.conversar(m.lugares.gente[2].n))
	c.call("ui_loja", func(): _sala("armazem", 4.2, 3.2, 10.0); m.guardar("milho", 6); m.guardar("ovo", 3); m.paineis.loja("armazem"))
	c.call("ui_farmacia", func(): _sala("farmacia", 3.5, 3.2, 10.0); m.paineis.loja("farmacia"))
	c.call("ui_padaria", func(): _sala("padaria", 3.5, 3.2, 10.0); m.paineis.loja("padaria"))
	c.call("ui_encomendas", func(): _em("vila", 34, 27, 10.0); m.atividades.fazer("encomendas"))
	c.call("ui_ferreiro", func(): _sala("ferraria", 3.5, 3.0, 10.0); m.paineis.ferreiro())
	c.call("ui_laco", func(): _em("ctg", 42.5, 43.6, 16.0, .95, 0.0); m.paineis.laco())
	c.call("ui_mapa", func(): _em("vila", 39, 36, 10.0); m.hud.alternar_mapa())
	c.call("ui_acamp_mapa", func(): _em("acampamento", 46, 50, 10.0); m.hud.alternar_mapa())
	c.call("ui_acamp_mate", func(): _em("acampamento", 38.4, 31.0, 10.0); m.atividades.fazer("oficina_mate"))
	c.call("ui_acamp_osso", func(): _em("acampamento", 66, 66.0, 14.0); m.atividades.acampamento._osso())
	c.call("ui_baile", func(): m.dia = 6; _sala("ctg", 5.5, 4.6, 21.0))
	if filtro.begins_with("mapas"):
		fila.clear()
		for id in ["vila", "ctg", "mata", "lagoa", "missoes", "acampamento"]:
			c.call("mapa_" + id, func(): _em(id, 10, 10, 11.5); _de_cima())
			c.call("foto_" + id, func(): _em(id, {"vila": 39, "ctg": 27, "mata": 36, "lagoa": 40, "missoes": 34, "acampamento": 47}[id], {"vila": 32, "ctg": 25, "mata": 32, "lagoa": 36.4, "missoes": 33, "acampamento": 28}[id], {"acampamento": 16.5}.get(id, 10.5), {"vila": .8, "acampamento": .8}.get(id, .9)); m.hud.visible = false)
		c.call("foto_sitio", func(): m.lugares.voltar_para_casa(); m.pl.x = 28.0; m.pl.z = 13.0; m.alvo = Vector3(28, 0, 13); m.interiores._parar_juca(); m.set_zoom(.85); m.hud.visible = false)
		if filtro.contains(":"):   # "mapas:ctg" refaz só as fotos de um lugar
			fila = fila.filter(func(e): return e[0].ends_with(filtro.get_slice(":", 1)))
	elif filtro != "":
		fila = fila.filter(func(e): return e[0].contains(filtro))

## Câmera reta de cima, do tamanho do lugar (só para o desenho do mapa).
func _de_cima() -> void:
	m.hud.visible = false
	m.jogador.visible = false
	for o in m.lugares._prontos[m.lugares.ativo].marcos:   # o mapa (M) escreve os nomes por cima
		o.visible = false
	var w: float = m.lugares.W
	var h: float = m.lugares.H
	root.size = Vector2i(1152, int(1152 * h / w))
	var cam := Camera3D.new()
	cam.name = "DeCima"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = w
	cam.near = 1.0; cam.far = 120.0
	m.add_child(cam)
	cam.position = Vector3(m.lugares.origem.x + w / 2, 60, m.lugares.origem.y + h / 2)
	cam.rotation = Vector3(-PI / 2, 0, 0)
	cam.current = true
	m.sol_luz.directional_shadow_max_distance = 90.0
	m.amb.environment.fog_enabled = false   # a câmera fica a 60 m: a névoa de longe esbranquiçava o mapa

func _process(_dt: float) -> bool:
	t += 1
	if t == 4:
		m.graficos.escolhido = true
		m.graficos._medindo = false
		m.graficos.aplicar("alto")
		m.dormindo = false
		_fechar_tela_inicial()
		m.historia._ocupado = true   # nenhuma cena da história começa no meio das fotos
		_montar_fila()
		t = 100
		fila[0][1].call()
	elif t == 100 + int(fila[0][2] if t > 100 else 9999):
		var e: Array = fila.pop_front()
		var img := root.get_texture().get_image()
		if filtro.begins_with("mapas"):
			img.resize(768 if e[0].begins_with("mapa") else 480, int((768.0 if e[0].begins_with("mapa") else 480.0) * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
			img.save_jpg("%s/%s.jpg" % [saida, e[0]], .88)
		else:
			img.save_png("%s/%s.png" % [saida, e[0]])
		print("ok ", e[0])
		var dc := m.get_node_or_null("DeCima")
		if dc:
			m.remove_child(dc)
			dc.free()
			m.cam.current = true
			m.amb.environment.fog_enabled = true
			m.jogador.visible = true
			for o in m.lugares._prontos[m.lugares.ativo].marcos:
				o.visible = true
			root.size = Vector2i(1280, 720)
			m._ajustar_camera()
		if fila.is_empty():
			quit()
			return false
		t = 100
		fila[0][1].call()
	return false
