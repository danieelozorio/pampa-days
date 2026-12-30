extends SceneTree
## Fotos da vegetação e das lavouras, sempre nos mesmos lugares, para comparar antes e depois:
## xvfb-run -a godot --rendering-method forward_plus --path projeto --script res://ferramentas/captura_vegetacao.gd -- <pasta> [filtro] [preset]
## (Compatibility: --rendering-method gl_compatibility --rendering-driver opengl3)
## Anota chamadas, triângulos e tempo de quadro em <pasta>/medidas_<filtro>.csv. Uma pasta de dados por processo
## (XDG_DATA_HOME) permite rodar vários filtros ao mesmo tempo.
## Cenas: estagios (z10, z16), t33 (cada cultura 3 x 3), trigo, milho, mista, horta, casa, campo, arroio, acude, mata,
## vila, ctg, lagoa, missoes, acampamento, arvores, verao, outono, inverno, primavera.
var m: Node
var saida := "/tmp/veg"
var filtro := ""
var preset := "alto"
var fila: Array = []
var t := 0
var _t0 := 0
var _olha := Vector3.ZERO
var linhas: PackedStringArray = ["cena,ms,chamadas,triangulos"]
const CULT := ["cenoura", "milho", "trigo", "tomate", "morango", "abobora", "batata_doce", "uva", "erva_mate"]
const LAV := Vector2i(8, 18)   # canto da lavoura de cá usado nas fotos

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

func _cena(x: float, z: float, zoom := 1.0, dia := 10, lugar := "", hora := 10.5, juca := Vector2.ZERO) -> void:
	if lugar == "" and m.lugares.ativo != "": m.lugares.voltar_para_casa()
	if lugar != "" and m.lugares.ativo != lugar: m.lugares.viajar(lugar, true)
	m.dia = dia
	m.geada = .8 if dia > 56 and dia <= 84 and hora < 9.0 else 0.0
	m.clock_m = hora * 60.0
	m.chuva = false
	m.chuva_fx.emitting = false
	m.aplicar_estacao()
	m.hud.fechar_painel()
	m.hud.visible = false
	m.set_zoom(zoom)
	m.interiores._parar_juca()
	var o: Vector2 = m.lugares.origem if lugar != "" else Vector2.ZERO
	var j := juca if juca != Vector2.ZERO else Vector2(x, z)
	m.pl.x = o.x + j.x; m.pl.z = o.y + j.y
	_olha = Vector3(o.x + x, 0, o.y + z)
	m.alvo = _olha

func _limpar() -> void:
	for q in m.roca.plantas.keys():
		if m.roca.plantas[q].no: m.roca.plantas[q].no.queue_free()
	m.roca.plantas.clear()
	if m.roca.has_method("remontar"): m.roca.remontar()

## Afofa um pedaço inteiro, para as fases se verem sem capim na frente.
func _terra(w: int, h: int) -> void:
	for x in w:
		for z in h:
			var q := LAV + Vector2i(x, z)
			if m.limpeza.tem(q): m.limpeza._remover(m.limpeza.em(q))
			if not m.roca.arado.has(q): m.roca.arar(q)

## fase: [estágio, dias]
func _pe(q: Vector2i, cultura: String, estagio: int, dias: int, molha := false) -> void:
	if m.limpeza.tem(q):
		m.limpeza._remover(m.limpeza.em(q))
	if not m.roca.arado.has(q): m.roca.arar(q)
	if molha: m.roca.regar(q)
	m.roca.plantas[q] = {"cultura": cultura, "dias": dias, "estagio": estagio, "no": null}
	m.roca._montar_planta(q)

## Fases que se veem ao longo da vida do pé, com as regras de Itens.CULTURAS.
func _fases(c: String) -> Array:
	var tot: int = Itens.CULTURAS[c].dias
	var um: int = ceili(tot / 3.0)
	var r: Array = [[0, 0], [0, maxi(um - 1, 1)], [1, um], [1, tot - 1], [2, tot]]
	if Itens.CULTURAS[c].has("rebrota"):
		r.append_array([[3, 0], [3, int(Itens.CULTURAS[c].rebrota) - 1]])
	return r

func _campo(cultura: String) -> void:
	_limpar()
	for x in 17:
		for z in 10:
			var tot: int = Itens.CULTURAS[cultura].dias
			_pe(LAV + Vector2i(x, z), cultura, 2, tot, x > 13)

func _montar() -> void:
	var c := func(n: String, p: Callable): fila.append([n, p])
	for parte in 3:   # três culturas por foto, uma fase por coluna, com um quadrado de folga
		for z in [1.0, 1.6]:
			c.call("estagios_%d_z%d" % [parte, roundi(z * 10)], func():
				_limpar()
				_terra(16, 10)
				for k in 3:
					var cu: String = CULT[parte * 3 + k]
					var fs := _fases(cu)
					for i in fs.size():
						_pe(LAV + Vector2i(1 + i * 2, 1 + k * 3), cu, fs[i][0], fs[i][1])
				_cena(LAV.x + 7.5, LAV.y + 4.5, z * 1.25, 10, "", 10.5, Vector2(LAV.x + 16, LAV.y + 4)))
	for parte in 3:
		c.call("t33_%d" % parte, func():
			_limpar()
			_terra(16, 10)
			for k in 3:
				for d in 9:
					_pe(LAV + Vector2i(1 + k * 5 + d % 3, 3 + d / 3), CULT[parte * 3 + k], 2, 9, k == 1)
			_cena(LAV.x + 7.5, LAV.y + 4.5, 1.6, 10, "", 10.5, Vector2(LAV.x + 5, LAV.y + 6.8)))
	c.call("trigo", func(): _campo("trigo"); _cena(LAV.x + 9, LAV.y + 5, 1.0, 40, "", 16.5, Vector2(LAV.x + 9, LAV.y + 10.8)))
	c.call("milho", func(): _campo("milho"); _cena(LAV.x + 9, LAV.y + 5, 1.0, 10, "", 10.5, Vector2(LAV.x + 9, LAV.y + 10.8)))
	c.call("mista", func():
		_limpar()
		for i in 15:
			for z in 9:
				var cu: String = CULT[(i / 3 + (z / 3) * 2) % 9]
				var fs := _fases(cu)
				_pe(LAV + Vector2i(i + 1, z), cu, fs[4 if (i + z / 3) % 5 else 3][0], fs[4 if (i + z / 3) % 5 else 3][1], z < 3)
		_cena(LAV.x + 9, LAV.y + 4.5, 1.15, 10, "", 10.5, Vector2(LAV.x + 8, LAV.y + 9.8)))
	c.call("horta", func(): _limpar(); _cena(21.7, 12.2, 2.1, 10, "", 10.5, Vector2(24.8, 13)))
	c.call("casa", func(): _cena(27, 11, 1.1))
	c.call("campo", func(): _cena(41, 60, .9))
	c.call("arroio", func(): _cena(22, 30.5, 1.2, 10, "", 10.5, Vector2(24, 29)))
	c.call("acude", func(): _cena(13, 59, 1.1, 10, "", 10.5, Vector2(20, 60)))
	c.call("borda", func(): _cena(50, 38, 1.1))
	c.call("mata", func(): _cena(36, 31, 1.0, 10, "mata"))
	c.call("mata_perto", func(): _cena(30, 36, 1.8, 10, "mata"))
	c.call("vila", func(): _cena(39, 41, .95, 10, "vila"))
	c.call("ctg", func(): _cena(30, 25, .95, 10, "ctg"))
	c.call("lagoa", func(): _cena(31, 40, .95, 10, "lagoa"))
	c.call("missoes", func(): _cena(30, 30, .95, 10, "missoes"))
	c.call("acampamento", func(): _cena(47, 29, .9, 10, "acampamento"))
	var i := 0
	for e in [["verao", 14], ["outono", 45], ["inverno", 66], ["primavera", 98]]:
		c.call("est_%d_%s" % [i, e[0]], func(): _limpar(); _cena(28, 13, .9, e[1]))
		c.call("est_%d_%s_sul" % [i, e[0]], func(): _cena(15, 57, .9, e[1]))
		i += 1
	c.call("est_4_geada", func(): _cena(28, 13, .9, 66, "", 7.6))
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
		m.alvo = _olha   # a câmera do jogo segue o Juca; aqui ela olha para a lavoura
		if RenderingServer.get_current_rendering_method() == "gl_compatibility":
			RenderingServer.render_loop_enabled = t >= 104   # o aquecimento nao desenha; precisa de --fixed-fps 60 e deve sair se o jogo ganhar GPUParticles
		if t == 106:
			_t0 = Time.get_ticks_usec()
		elif t == 108:
			var ms := (Time.get_ticks_usec() - _t0) / 2000.0
			var e: Array = fila.pop_front()
			root.get_texture().get_image().save_png("%s/%s.png" % [saida, e[0]])
			linhas.append("%s,%.0f,%d,%d" % [e[0], ms,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			print(linhas[-1])
			if fila.is_empty():
				var f := FileAccess.open("%s/medidas_%s.csv" % [saida, filtro.replace(",", "-") if filtro != "" else "todas"], FileAccess.WRITE)
				f.store_string("\n".join(linhas) + "\n")
				Salvar.apagar()
				quit()
				return false
			t = 100
			fila[0][1].call()
	return false
