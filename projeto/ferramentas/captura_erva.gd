extends SceneTree
## Fotos da erva-mate no jogo de verdade: fases, pé de perto, erval 3 × 3, erval grande, Juca no meio, poda e
## rebrota, erva nativa na mata, ícones e o mate.
##   xvfb-run -a godot --fixed-fps 30 --rendering-method forward_plus --path projeto --script res://ferramentas/captura_erva.gd -- <pasta> [cenas] [preset]
##   (navegador: --rendering-method gl_compatibility --rendering-driver opengl3)
## cenas: nomes separados por vírgula ("" = todas). Também imprime chamadas e triângulos de cada foto.
const DIA := 88          # primavera: estação da erva
## [estagio, dias] na ordem da vida do pé
const FASES := [[0, 0], [0, 2], [1, 4], [1, 7], [2, 9], [3, 0], [3, 2], [3, 4]]
var m: Node
var saida := "/tmp/erva"
var filtro := ""
var preset := "alto"
var cam: Camera3D
var fila: Array = []     # [nome, preparar, quadros]
var t := 0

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

func _pronto(hora: float, zoom: float) -> void:
	m.hud.fechar_painel()
	m.hud.visible = false
	m.clock_m = hora * 60.0
	m.set_zoom(zoom)
	m.interiores._parar_juca()

func _sitio(x: float, z: float, hora := 10.0, zoom := 1.6) -> void:
	if m.lugares.ativo != "": m.lugares.voltar_para_casa()
	_pronto(hora, zoom)
	m.pl.x = x; m.pl.z = z
	m.alvo = Vector3(x, 0, z)
	m.cam.current = true

## Câmera solta: olha o ponto de uma distância e altura escolhidas.
func _olhar(p: Vector3, de: Vector3, fov := 28.0) -> void:
	if cam == null:
		cam = Camera3D.new()
		m.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(p + de, p)
	cam.current = true

func _limpar_roca() -> void:
	for q in m.roca.plantas.keys():
		var p: Dictionary = m.roca.plantas[q]
		if p.get("no") != null:
			p.no.queue_free()
		m.roca.plantas.erase(q)
	if m.roca.has_method("remontar"):
		m.roca.remontar()

func _por(q: Vector2i, fase: Array, molhar := true) -> void:
	if not m.roca.arado.has(q):
		m.roca.arar(q)
	if molhar:
		m.roca.regar(q)
	m.roca.plantas[q] = {"cultura": "erva_mate", "dias": fase[1], "estagio": fase[0], "no": null}
	m.roca._montar_planta(q)

func _erval(x0: int, z0: int, nx: int, nz: int, fase: Callable) -> void:
	_limpar_roca()
	for x in nx:
		for z in nz:
			_por(Vector2i(x0 + x, z0 + z), fase.call(x, z))

func _montar() -> void:
	# lavoura limpa e sem quero-quero na frente da câmera
	for ob in m.limpeza.lista.duplicate():
		if ob.x > 27 and ob.x < 50 and ob.z > 15 and ob.z < 30:
			m.limpeza._remover(ob)
	m.silvestres.visible = false
	var c := func(n: String, p: Callable, q := 8): fila.append([n, p, q])
	c.call("1_fases", func():
		_erval(30, 22, 8, 1, func(x, _z): return FASES[x])
		for x in 8:
			for z in [23, 24]:
				if not m.roca.arado.has(Vector2i(30 + x, z)): m.roca.arar(Vector2i(30 + x, z))
		_sitio(39.6, 22.5)
		_olhar(Vector3(34, .35, 22.6), Vector3(0, 2.6, 4.6), 50.0))
	c.call("2_adulta", func():
		_erval(33, 22, 3, 1, func(_x, _z): return [2, 9])
		_sitio(38, 25)
		_olhar(Vector3(34.5, .5, 22.5), Vector3(.5, 1.7, 3.6), 32.0))
	c.call("3_erval_3x3", func():
		_erval(33, 21, 3, 3, func(_x, _z): return [2, 9])
		_sitio(36.9, 22.6, 10.0, 2.2); m.alvo = Vector3(34.8, 0, 22.5))
	c.call("4_erval_grande", func():
		_erval(29, 18, 14, 9, func(_x, _z): return [2, 9])
		_sitio(36, 27.6, 9.0, 1.15); m.alvo = Vector3(36, 0, 23))
	c.call("4b_erval_tarde", func():
		_erval(29, 18, 14, 9, func(_x, _z): return [2, 9])
		_sitio(36, 27.6, 18.0, 1.15); m.alvo = Vector3(36, 0, 23)
		_olhar(Vector3(36, .4, 23), Vector3(-6, 4.2, 9), 38.0))
	c.call("5_juca", func():
		_erval(31, 18, 10, 9, func(_x, _z): return [2, 9])
		for z in 9:
			_tirar(Vector2i(36, 18 + z))
		_sitio(36.5, 23.4, 10.0, 1.9))
	c.call("6_poda_rebrota", func():
		_erval(30, 20, 9, 3, func(x, _z): return FASES[5 + x / 3])
		_sitio(40.6, 22.4)
		_olhar(Vector3(34.5, .3, 21.5), Vector3(0, 3.6, 5.6), 46.0))
	for e in [["6b_colheita", 9], ["6c_colheita_depois", 26]]:
		c.call(e[0], func():
			_erval(33, 21, 4, 3, func(_x, _z): return [2, 9])
			_sitio(32.2, 23.6)
			m.pl.f = PI / 2
			m.jogador.rotation.y = m.pl.f
			_olhar(Vector3(34.8, .6, 22.8), Vector3(0, 2.2, 4.2), 36.0)
			for x in [34, 35]:
				m.roca.colher(Vector2i(x, 23)), e[1])
	for i in [0, 3]:
		c.call("7_mata_%d" % i, _mata.bind(i, 1.7, false), 14)
	c.call("7_mata_perto", _mata.bind(0, 1.7, true), 14)
	c.call("8_icones", _icones, 8)
	c.call("9_mate", _mate, 26)
	if filtro != "":
		var fs := filtro.split(",")
		fila = fila.filter(func(e): return Array(fs).any(func(f): return e[0].contains(f)))

func _tirar(q: Vector2i) -> void:
	var p: Dictionary = m.roca.plantas[q]
	if p.get("no") != null:
		p.no.queue_free()
	m.roca.plantas.erase(q)
	if m.roca.has_method("remontar"):
		m.roca.remontar()

func _mata(i: int, zoom: float, perto: bool) -> void:
	if m.lugares.ativo != "mata": m.lugares.viajar("mata", true)
	var ervas: Array = m.lugares.coletas.filter(func(c): return c.c.tipo == "erva")
	var c: Dictionary = ervas[i].c
	_pronto(11.0, zoom)
	m.pl.x = m.lugares.origem.x + c.x + 1.3; m.pl.z = m.lugares.origem.y + c.z + .7
	m.alvo = Vector3(m.pl.x - .8, 0, m.pl.z)
	m.cam.current = true
	if perto:
		var o: Vector3 = ervas[i].o.global_position
		_olhar(o + Vector3(.3, .9, 0), Vector3(.8, 1.9, 5.2), 34.0)

func _icones() -> void:
	m.hud.visible = true
	var l := CanvasLayer.new()
	l.layer = 90
	var f := ColorRect.new()
	f.color = Color("#efe3c8")
	f.size = Vector2(1280, 720)
	l.add_child(f)
	var ids := ["sem_erva_mate", "erva", "erva_cancheada", "cuia"]
	for i in ids.size():
		for g in 2:
			var tr := TextureRect.new()
			tr.texture = m.hud.icone(ids[i])
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var s: float = [256.0, 56.0][g]
			tr.size = Vector2(s, s)
			tr.position = Vector2(40 + i * 310 + (256 - s) / 2, [120, 460][g])
			l.add_child(tr)
	l.name = "Icones"
	m.add_child(l)

func _mate() -> void:
	if m.has_node("Icones"):
		m.get_node("Icones").free()
	_limpar_roca()
	_sitio(27.5, 13.5, 17.0, 2.2)
	m.pl.f = -PI / 2 + .5
	m.jogador.rotation.y = m.pl.f
	m.energia = 20.0
	m.mates = 0
	m.tomar_mate()
	var p := Vector3(m.pl.x, 1.05, m.pl.z)
	_olhar(p, Vector3(.9, 1.0, 3.6), 30.0)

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
		m.dia = DIA
		m.aplicar_estacao()
		_montar()
		t = 100
		fila[0][1].call()
	elif t > 100:
		if t == 100 + int(fila[0][2]):
			var e: Array = fila.pop_front()
			root.get_texture().get_image().save_png("%s/%s.png" % [saida, e[0]])
			print("%s chamadas=%d triangulos=%d" % [e[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			if fila.is_empty():
				Salvar.apagar()
				quit()
				return false
			t = 100
			fila[0][1].call()
	return false
