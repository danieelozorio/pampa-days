extends SceneTree
## Fotos da expansão "Do Erval ao Chimarrão", tiradas do jogo rodando:
## xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path projeto --script res://ferramentas/captura_ervateira.gd -- <pasta> [foto ...]
## Sem nomes, tira todas. Cada nome é uma função _f_<nome> abaixo. HUD=0 esconde a interface; TAM=1920x1080 muda o tamanho.
const FOTOS := ["erval", "estagios", "erval_grande", "poda", "tapera", "barbaqua", "nivel1", "nivel2", "nivel3", "dentro1", "dentro2", "dentro3", "maquinas", "noite", "painel", "lote",
	"estoque", "maquinas_aba", "receitas", "marca", "embalagens", "prateleiras", "chimarrao", "escolher", "iara", "avo", "encomendas", "reputacao", "melhorias", "festival", "festival_painel", "cevadura", "concurso", "feira", "geral", "icones"]
var m: Node
var e: Node
var saida := "/tmp/erv"
var fila: Array = []
var quadros := 0
var espera := 0
var olho = null   # Vector3: centro da foto, no lugar de seguir o Juca
var atual := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	fila = a.slice(1) if a.size() > 1 else FOTOS.duplicate()
	DirAccess.make_dir_recursive_absolute(saida)
	var t := OS.get_environment("TAM")
	root.size = Vector2i(int(t.get_slice("x", 0)), int(t.get_slice("x", 1))) if t != "" else Vector2i(1600, 900)
	Salvar.apagar()
	load("res://scripts/tela_inicial.gd").vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)
	RenderingServer.frame_pre_draw.connect(func():
		if olho != null and m.cam != null:
			var tr: Transform3D = m.cam.global_transform
			tr.origin += olho - m.alvo
			RenderingServer.camera_set_transform(m.cam.get_camera_rid(), tr))

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 8:
		return false
	if quadros == 8:
		e = m.ervateira
		m.graficos.escolhido = true
		m.graficos._medindo = false
		m.graficos.aplicar(OS.get_environment("GRAFICO") if OS.get_environment("GRAFICO") != "" else "alto")
		m.clock_m = 10.0 * 60.0
		m.liberar_tudo()
		e.missoes.recados = []
		m.pilas = 24380
		e.encomendas.ofertas = []
		for k in 3:
			e.encomendas.sortear()
		e.encomendas.aceitar(int(e.encomendas.ofertas[0].id))
		_marca_da_casa()
		return false
	if atual == "":
		if fila.is_empty():
			quit()
			return false
		atual = fila.pop_front()
		espera = 45
		_arruma()
		var n = call("_f_" + atual)
		if n is int:
			espera = n
		return false
	espera -= 1
	# sem placa de vídeo cada quadro custa caro: só desenha os 14 últimos antes da foto (rode com --fixed-fps 60)
	RenderingServer.render_loop_enabled = espera <= 14
	if m.hud.placa_aviso.modulate.a > 0 and atual != "chimarrao":
		m.hud.placa_aviso.modulate.a = 0
	if espera <= 0:
		root.get_texture().get_image().save_png("%s/%s.png" % [saida, atual])
		print("ok ", atual, " f=", m.pl.f, " rot=", m.jogador.rotation.y)
		atual = ""
	return false

func _marca_da_casa() -> void:
	e.marca.dados.merge({"criada": true, "nome": "Querência do Juca", "slogan": "Do nosso erval à tua cuia", "cor1": "#214e32", "cor2": "#e2b23c", "simbolo": "cavalo", "ilustra": 0, "estilo": 0, "tipo": 0}, true)
	e.marca.mudou()

func _arruma() -> void:
	olho = null
	for k in load("res://scripts/historia_dados.gd").CENAS.map(func(c): return c.id):   # sem a apresentação de quem ainda não conhece o Juca
		m.historia.vistas[k] = true
	m.hud.fechar_painel()
	m.hud.raiz.visible = OS.get_environment("HUD") != "0"
	if m.interiores.dentro != "":
		m.interiores.sair(true)
	if m.lugares.ativo != "":
		m.lugares.viajar("sitio", true) if m.lugares.ativo != "" else null
	m.clock_m = 10.0 * 60.0
	m.dormindo = false
	m.chuva = false

func _juca(x: float, z: float, f := -PI / 2, zoom := 1.2) -> void:
	m.pl.x = x; m.pl.z = z; m.pl.f = f
	m.jogador.rotation.y = f
	m.alvo = Vector3(x, 0, z)
	m.set_zoom(zoom)

func _nivel(n: int) -> void:
	if e.nivel() != n:
		m.obras.niveis["ervateira"] = n
		m.obras._trocar_modelo("Ervateira", m.obras.modelo_glb("ervateira", n))
		m.obras._aplicar_colisao(e.PLANTA[n])
		e.mudou_de_nivel()

func _rodar_tudo() -> void:
	var pr: Variant = e.producao
	pr.lotes = []
	var a: float = pr.agora()
	for x in [["sapeco", "sapeco", "sapecada", 48, 60], ["secagem", "secagem", "seca", 40, 252], ["cancheamento", "cancheamento", "cancheada", 36, 84],
			["moagem", "moagem_fina", "erva_fina_q3", 30, 105], ["mistura", "mistura_marcela", "erva_marcela_q3", 20, 42], ["embalagem", "pacote_tradicional", "pac_tradicional_q3", 40, 21]]:
		pr.lotes.append({"etapa": x[0], "receita": x[1], "id_sai": x[2], "n": x[3], "p": 66.0, "ini": a - x[4] * .45, "fim": a + x[4] * 3.0, "capricho": false, "usou": {}})
	pr.lotes.append({"etapa": "secagem", "receita": "secagem", "id_sai": "seca", "n": 24, "p": 58.0, "ini": a + 756, "fim": a + 1000, "capricho": false, "usou": {}})

var _q0 := Vector2i(-1, -1)
func _erval(cx: int, cz: int, larg: int, alt: int, estagio := 2, dias := 9) -> void:
	for x in range(cx, cx + larg):
		for z in range(cz, cz + alt):
			var q := Vector2i(x, z)
			if m.limpeza.tem(q) or m.lavoura_em(x + .5, z + .5).is_empty():
				continue
			if not m.roca.esta_arado(q):
				m.roca.arar(q)
			if m.roca.plantas.has(q):
				if m.roca.plantas[q].no:
					m.roca.plantas[q].no.queue_free()
			m.roca.plantas[q] = {"cultura": "erva_mate", "dias": dias, "estagio": estagio, "no": null}
			m.roca._montar_planta(q)

## Canto de uma lavoura com espaço larg x alt.
func _canteiro(larg: int, alt: int) -> Vector2i:
	for z in range(12, 40):
		for x in range(6, 60):
			var ok := true
			for a in larg:
				for b in alt:
					ok = ok and not m.lavoura_em(x + a + .5, z + b + .5).is_empty()
			if ok:
				return Vector2i(x, z)
	return Vector2i(20, 20)

func _f_erval() -> void:
	var q := _canteiro(6, 5)
	_erval(q.x, q.y, 6, 5)
	_juca(q.x + 3, q.y + 5.8, -PI / 2, 2.0)
	olho = Vector3(q.x + 3, 0, q.y + 3.6)

## As 8 fases em fila: de recém-plantada a pronta, e de podada a copa refeita.
func _f_estagios() -> void:
	var q := _canteiro(8, 3)
	for v in m.roca.plantas.keys():
		m.roca.plantas.erase(v)
	var fases := [[0, 0], [0, 2], [1, 3], [1, 6], [2, 9], [3, 0], [3, 2], [3, 4]]
	for k in 8:
		_erval(q.x + k, q.y + 1, 1, 1, fases[k][0], fases[k][1])
	_juca(q.x - 1.2, q.y + 2.2, -PI / 2, 2.2)
	olho = Vector3(q.x + 3.4, 0, q.y + 1.9)

func _f_erval_grande() -> void:
	var q := _canteiro(10, 6)
	_erval(q.x, q.y, 14, 9)
	_juca(q.x + 5, q.y + 6.5, -PI / 2, .95)

func _f_poda() -> int:
	var q := _canteiro(6, 5)
	_erval(q.x, q.y, 6, 4)
	_juca(q.x + 1.5, q.y - .7, -PI / 2, 2.6)
	olho = Vector3(q.x + 1.6, 0, q.y - .1)
	m.dar("tesoura_poda")
	for i in m.mochila.size():
		if m.mochila[i] != null and m.mochila[i].id == "tesoura_poda":
			m.sel = i
	m.guardar("ramo_erva", 1) if m.cabe("ramo_erva") else null
	var alvo := q + Vector2i(1, 1)
	e.podar(alvo)
	return 24

func _f_tapera() -> void:
	# a tapera só existe antes da obra: põe o modelo de volta para a foto
	m.obras._trocar_modelo("Ervateira", "res://assets/modelos/sitio/ervateira.glb")
	e._vida.visible = false
	_juca(51.0, 27.4, -PI / 2, 1.9)
	olho = Vector3(51.6, 0, 24.6)

func _f_barbaqua() -> void:
	_nivel(1); _rodar_tudo()
	_juca(50.4, 27.0, -PI / 2, 2.0)
	olho = Vector3(51.6, 0, 24.6)

func _f_nivel1() -> void:
	_nivel(1); _rodar_tudo()
	_juca(51.0, 27.2, -PI / 2, 1.5)
	olho = Vector3(49.2, 0, 24.4)

func _f_nivel2() -> void:
	_nivel(2); _rodar_tudo()
	_juca(51.2, 28.2, -PI / 2, 1.4)
	olho = Vector3(47.8, 0, 24.0)

func _f_nivel3() -> void:
	_nivel(3); _rodar_tudo()
	_juca(51.1, 28.3, -PI / 2, 1.25)
	olho = Vector3(47.4, 0, 23.2)

func _dentro(n: int, x: float, z: float) -> void:
	_nivel(n); _rodar_tudo()
	m.interiores.entrar("ervateira", true)
	var o: Vector2 = m.interiores.origem()
	m.pl.x = o.x + x; m.pl.z = o.y + z; m.pl.f = -PI / 2
	m.jogador.rotation.y = m.pl.f

func _f_dentro1() -> void: _dentro(1, 5.2, 4.2)
func _f_dentro2() -> void: _dentro(2, 7.2, 4.4)
func _f_dentro3() -> void: _dentro(3, 7.6, 5.4)

func _f_maquinas() -> int:
	_dentro(3, 9.9, 3.0)
	m.set_zoom(1.7)
	return 60

func _f_prateleiras() -> void:
	_dentro(3, 12.6, 2.9)
	m.set_zoom(2.4)
	var o: Vector2 = m.interiores.origem()
	olho = Vector3(o.x + 14.6, .5, o.y + 1.6)

func _f_bolicho() -> int:
	m.lugares.viajar("vila", true)
	e.vitrine = {"tradicional": 5, "fina": 4, "nativa": 3, "marcela": 2, "premium": 3}
	m.interiores.entrar("armazem", true)
	var o: Vector2 = m.interiores.origem()
	m.pl.x = o.x + 6.0; m.pl.z = o.y + 2.6; m.pl.f = -PI / 2
	m.set_zoom(2.0)
	return 60

func _f_noite() -> int:
	_nivel(3)
	m.clock_m = 20.8 * 60.0
	_rodar_tudo()
	_juca(51.1, 28.3, -PI / 2, 1.25)
	olho = Vector3(47.4, 0, 23.2)
	return 90

func _f_noite_dentro() -> int:
	_dentro(3, 7.6, 5.4)
	m.clock_m = 21.0 * 60.0
	_rodar_tudo()
	return 90

func _aba(a: String, n := 3) -> void:
	_dentro(n, 7.6, 5.4)
	e.painel.abrir(a)

func _f_painel() -> void: _aba("producao")
func _f_lote() -> void:
	_aba("lote_moagem")
func _f_estoque() -> void: _aba("estoque")
func _f_maquinas_aba() -> void: _aba("maquinas")
func _f_receitas() -> void: _aba("receitas")
func _f_marca() -> void: _aba("marca")
func _f_encomendas() -> void: _aba("encomendas")
func _f_reputacao() -> void: _aba("reputacao")
func _f_melhorias() -> void:
	_nivel(2)
	_aba("melhorias", 2)

## As seis variedades nos três tipos de embalagem, em fila, no pátio.
func _f_embalagens() -> void:
	_nivel(3)
	var no := Node3D.new()
	no.name = "FotoPacotes"
	m.mundo.add_child(no)
	var mesa := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(5.2, .12, 2.6)
	mesa.mesh = bm
	mesa.material_override = m.interiores._mat("#8a6040")
	mesa.position = Vector3(26.5, .5, 14.0)
	no.add_child(mesa)
	for t in 3:
		for k in 6:
			var p: MeshInstance3D = e.marca.pacote(ItensErva.ORDEM[k], t)
			p.position = Vector3(24.4 + k * .84, .56, 13.2 + t * .8)
			p.scale = Vector3.ONE * .85
			no.add_child(p)
	_juca(26.5, 17.0, -PI / 2, 2.2)
	olho = Vector3(26.5, .5, 14.4)

func _f_chimarrao() -> int:
	m.guardar("cuia", 1)
	if m.mundo.has_node("FotoPacotes"):
		m.mundo.get_node("FotoPacotes").free()
	e.chimarrao.na_cuia = "pac_premium_q4"
	m.mates = 0
	m.energia = 40
	_nivel(3); _rodar_tudo()
	_juca(50.6, 29.2, -PI / 2, 2.4)
	olho = Vector3(50.2, 0, 27.9)
	m.sel = 0
	m.tomar_mate()
	return 27

func _f_escolher() -> void:
	_dentro(3, 15.2, 6.4)
	e.chimarrao.na_cuia = ""
	e.chimarrao.escolher()

func _f_iara() -> int:
	m.lugares.viajar("mata", true)
	for g in m.lugares._prontos["mata"].gente:
		if g.n.nome == "Dona Iara":
			_juca(g.x + 1.0, g.z + .6, PI, 1.4)
	e.missoes.feitas = {}
	e.missoes.falar_iara({"id": "erveira", "nome": "Dona Iara"})
	return 60

func _f_avo() -> int:
	e.missoes.liberar()
	e.missoes.feitas.erase("avo")
	e.chimarrao.na_cuia = "erva_tradicional"
	print("cena: ", e.missoes.falar_mae())
	return 420

func _vila() -> void:
	m.dia = Calendario.DIAS_ESTACAO * 3 + 10
	m.clock_m = 15.0 * 60.0
	m.lugares.viajar("vila", true)
	m.atividades.festas.set("nada", 0) if false else null
	if m.metas.get("cena") != null:
		m.metas.cena.atualizar()

func _f_festival() -> int:
	_vila()
	var o: Vector2 = m.lugares.INFO["vila"].origem
	_juca(o.x + 37.5, o.y + 36.6, -PI / 2, .95)
	return 90

func _f_festival_perto() -> int:
	_vila()
	var o: Vector2 = m.lugares.INFO["vila"].origem
	_juca(o.x + 32.6, o.y + 28.4, -PI / 2, 1.7)
	return 90

func _f_festival_painel() -> int:
	_f_festival()
	e.festival.abrir()
	return 60

func _f_cevadura() -> int:
	_f_festival()
	e.festival.cevar()
	for k in 3:
		e.festival.firmar(float(e.festival.PASSOS[k][2]) + .02)
		e.festival._c.espera = 0.0
		e.festival._c.passo = k + 1
	return 34

func _f_concurso() -> int:
	_f_festival()
	m.hud.fechar_painel()
	e.festival.concurso = {}
	m.guardar("pac_premium_q5", 1)
	e.producao.por("pac_premium_q5", 1, 95)
	e.festival.preparo[str(m.dia)] = 92.0
	m.cena.auto = .2   # passa os balões sozinho; a foto é no "Sobe aqui, Juca!"
	m.cena.balao_pronto.connect(func(t: String):
		if t.begins_with("Sobe aqui"):
			m.cena.auto = 60.0
			espera = 24)
	e.festival.concorrer("pac_premium_q5")
	return 4000

func _f_feira() -> int:
	_f_festival()
	e.festival.feira()
	return 60

func _f_geral() -> void:
	_nivel(3); _rodar_tudo()
	var q := _canteiro(10, 6)
	_erval(q.x, q.y, 14, 9)
	_juca(42.0, 21.0, -PI / 2, .5)

func _f_icones() -> void:
	m.hud._limpar_painel("Ícones")
	m.hud.larg_painel = 900
	var g := GridContainer.new()
	g.columns = 9
	m.hud.p_corpo.add_child(g)
	for id in ["ramo_erva", "embalagem", "tesoura_poda", "erva_cancheada"] + ItensErva.MEIO.keys() + ItensErva.ORDEM.map(func(v): return "erva_" + v) + ItensErva.ORDEM.map(func(v): return "pac_" + v) + ["decor_trofeu_ouro", "decor_cuia_prata", "decor_cuia_gigante", "obra_ervateira"]:
		var t := TextureRect.new()
		t.texture = m.hud.icone(id)
		t.custom_minimum_size = Vector2(90, 90)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		g.add_child(t)
	m.hud._centralizar()
