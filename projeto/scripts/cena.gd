extends Node
## Base de cena (cutscene) reutilizável: posiciona gente, move a câmera, escurece as bordas, troca a música
## e conta a história em balões curtos com pausa entre eles. A história (historia.gd) usa para as despedidas
## e a cena da lagoa; o casamento e os filhos usam a mesma base.
##
## cena.rodar(passos, ao_fim). Cada passo é um Dictionary com "t" (o tipo):
##   {"t": "preto", "a": 0..1, "s": seg}          tela toda preta (some ou aparece)
##   {"t": "vinheta", "a": 0..1, "s": seg}        bordas escuras, o centro fica claro
##   {"t": "camera", "foco": Vector2, "zoom": z, "s": seg}   câmera vai para o ponto (x, z do mundo); foco "juca" segue ele
##   {"t": "por", "quem": "juca"|"mae"|"pingo"|"lagoa_mae", "x", "z", "f", "pose": "deitado"|"sentada"|""}
##   {"t": "gesto", "quem": "mae"|"juca", "anim": "acenar"|"interagir"|...}   a pessoa faz o gesto e volta a ficar parada
##   {"t": "mala", "on": true|false}              mala na mão do Juca; false: ele larga a mala no chão onde está
##   {"t": "luz", "x", "z", "y", "r", "g", "b", "e"}   luz quente temporária (some no fim da cena)
##   {"t": "anda", "quem": "juca"|"mae", "x", "z", "s": seg, "cam": Vector2 (a câmera acompanha), "espera": false (segue para o próximo passo; {"t":"espera_anda"} espera acabar)}   anda de verdade, com a animação de andar
##   {"t": "musica", "faixa": "musica_casa"}      tema calmo que já existe (Som); "" volta ao normal
##   {"t": "hora", "h": 19.3}                      acerta o relógio (luz do pôr do sol)
##   {"t": "fala", "nome", "texto", "quem"}       balão (quem = retrato: id de pessoa ou "" sem retrato)
##   {"t": "escolha", "nome", "texto", "quem", "opcoes": [{"t": "texto do botão", "passos": [...]}]}
##   {"t": "faz", "f": {...}}                      efeito da história (fatos, pilas, item, acao)
##   {"t": "espera", "s": seg}
## Para teste e captura: cena.auto = segundos de espera em cada balão (sem clique) e o sinal balao_pronto.

signal balao_pronto(texto: String)
signal avancou

const MADEIRA := Color("#4a2f1c")
const BORDA := Color("#2e1c10")
const LUZ := Color("#6b4529")
const CREME := Color("#fbefd5")
const OURO := Color("#ffd98a")

var jogo: Node
var ativa := false
var zoom := 1.0              # a main lê estes dois a cada quadro enquanto ativa
var foco := Vector2.ZERO
var pitch_graus := 32.0      # câmera mais baixa nas cenas: vê o rosto de quem está de frente
var auto := 0.0
var _andando := 0      # quantos passos "anda" sem espera ainda estão andando
var vel_juca := 0.0    # > 0 enquanto o passo "anda" leva o Juca: a main toca a animação de andar nessa velocidade (m/s)
var pulando := false   # Esc pulou a cena: só ficam os passos que arrumam o mundo (faz, por, câmera...)
var pulavel := false   # a cena aceita Esc para pular (a abertura do jogo)
var _seguir_juca := false
var _camada: CanvasLayer
var _preto: ColorRect
var _vinheta: TextureRect
var _tom: ColorRect
var _balao: PanelContainer
var _texto: Label
var _nome: Label
var _dica: Label
var _retrato: TextureRect
var _moldura: PanelContainer
var _botoes: GridContainer
var _esperando := false
var _escolha_fim := -1
var _escolhas: Array = []
var _temp: Array = []
var _escondidos: Array = []
var _deitado := {}           # nó -> escala original, para desfazer a pose

func iniciar(j: Node) -> void:
	jogo = j
	_camada = CanvasLayer.new()
	_camada.layer = 60
	add_child(_camada)
	_preto = ColorRect.new()
	_preto.color = Color.BLACK
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto.modulate.a = 0.0
	_tom = ColorRect.new()
	_tom.color = Color(1.0, .5, .2, 0.0)
	_tom.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_tom)
	_camada.add_child(_preto)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, .38, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(.02, .01, .01, .97)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(.5, .42)
	gt.fill_to = Vector2(1.08, .42)
	gt.width = 256
	gt.height = 256
	_vinheta = TextureRect.new()
	_vinheta.texture = gt
	_vinheta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vinheta.stretch_mode = TextureRect.STRETCH_SCALE
	_vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vinheta.modulate.a = 0.0
	_camada.add_child(_vinheta)
	_montar_balao()

# ---------------------------------------------------------------- balão
func _caixa(cor: Color, borda: Color, largura := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(16)
	s.shadow_color = Color(0, 0, 0, .45)
	s.shadow_size = 8
	return s

func _montar_balao() -> void:
	_balao = PanelContainer.new()
	_balao.add_theme_stylebox_override("panel", EstiloUi.caixa("couro", 22, 16))   # o mesmo vidro das janelas do HUD
	_balao.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_balao.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_balao.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_balao.offset_bottom = -26
	_balao.custom_minimum_size = Vector2(860, 0)
	_balao.visible = false
	_balao.mouse_filter = Control.MOUSE_FILTER_STOP
	_camada.add_child(_balao)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	_balao.add_child(hb)
	_moldura = PanelContainer.new()
	var mold := EstiloUi.caixa("ouro", 3, 3)
	mold.bg_color = Color("#a9c58a")
	_moldura.add_theme_stylebox_override("panel", mold)
	_moldura.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_moldura.clip_contents = true
	hb.add_child(_moldura)
	_retrato = TextureRect.new()
	_retrato.custom_minimum_size = Vector2(150, 150)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moldura.add_child(_retrato)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	hb.add_child(vb)
	_nome = Label.new()
	_nome.add_theme_font_size_override("font_size", 28)
	_nome.add_theme_color_override("font_color", EstiloUi.cor("titulo"))
	vb.add_child(_nome)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 22)
	_texto.add_theme_color_override("font_color", CREME)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(620, 0)
	vb.add_child(_texto)
	_botoes = GridContainer.new()   # uma coluna; com 5 ou mais opções, duas (painel mais baixo)
	_botoes.add_theme_constant_override("h_separation", 10)
	_botoes.add_theme_constant_override("v_separation", 10)
	vb.add_child(_botoes)
	_dica = Label.new()
	_dica.add_theme_font_size_override("font_size", 16)
	_dica.add_theme_color_override("font_color", Color(CREME, .65))
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_dica)
	if jogo != null and jogo.hud.fonte_b != null:
		for l in [_texto, _dica]:
			(l as Label).add_theme_font_override("font", jogo.hud.fonte_b)
		_nome.add_theme_font_override("font", jogo.hud.fonte_t)

## O balão cabe na tela: 860 px no PC, a largura da tela (menos a folga) no celular; retrato menor.
func _ajustar_largura() -> void:
	var tela := get_viewport().get_visible_rect().size.x
	if tela < 300.0:   # sem janela de verdade (testes sem tela)
		tela = 1280.0
	var larg := minf(860.0, tela - 24.0)
	var estreito := larg < 700.0
	_balao.custom_minimum_size.x = larg
	_retrato.custom_minimum_size = Vector2(100, 100) if estreito else Vector2(150, 150)
	var tira := 22.0 * 2 + 18.0 + (_retrato.custom_minimum_size.x + 6.0 if _moldura.visible else 0.0)
	_texto.custom_minimum_size.x = maxf(160.0, larg - tira)
	_texto.add_theme_font_size_override("font_size", 19 if estreito else 22)
	_nome.add_theme_font_size_override("font_size", 24 if estreito else 28)
	_balao.reset_size()

func _botao_grande(rotulo: String, n: int) -> Button:
	var b := Button.new()
	b.text = "%d   %s" % [n + 1, rotulo]
	b.custom_minimum_size = Vector2(0, 62)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	if jogo.hud.fonte_b != null:
		b.add_theme_font_override("font", jogo.hud.fonte_b)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREME)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := EstiloUi.caixa("claro", 22, 10)
	var hover := EstiloUi.caixa("ouro", 22, 10)
	var press := EstiloUi.caixa("escuro", 22, 10)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", press)
	return b

## Mostra um balão e espera o clique (ou F, Espaço, Enter). Com opcoes, devolve o índice escolhido (senão -1).
func balao(nome: String, texto: String, quem := "", opcoes: Array = []) -> int:
	_nome.text = nome
	_nome.visible = nome != ""
	_texto.text = texto
	_texto.visible_ratio = 0.0
	_moldura.visible = quem != ""
	if quem != "":
		_retrato.texture = jogo.paineis.retrato(quem, nome)
	for b in _botoes.get_children():
		b.queue_free()
	_dica.text = ""
	_escolha_fim = -1
	_escolhas = opcoes
	_botoes.columns = 2 if opcoes.size() >= 5 else 1
	_ajustar_largura()
	_balao.modulate.a = 0.0
	_balao.visible = true
	create_tween().tween_property(_balao, "modulate:a", 1.0, .35)
	# a letra vai aparecendo; um clique mostra o resto
	var dur := clampf(texto.length() * 0.028, .6, 5.0) if auto <= 0.0 else .1
	var tw := create_tween()
	tw.tween_property(_texto, "visible_ratio", 1.0, dur)
	_esperando = true
	await get_tree().process_frame
	balao_pronto.emit(texto)
	if auto > 0.0:
		for i in opcoes.size():      # no teste os botões aparecem também (para a captura); a primeira opção vale
			var bt := _botao_grande(str(opcoes[i].t), i)
			_botoes.add_child(bt)
		await get_tree().create_timer(auto).timeout
		_texto.visible_ratio = 1.0
		_esperando = false
		if not opcoes.is_empty():
			_escolha_fim = 0
			await _fechar_balao()
			return 0
		await _fechar_balao()
		return -1
	if opcoes.is_empty():
		await tw.finished
		if pulando:
			await _fechar_balao()
			return -1
		_dica.text = "F, Espaço ou clique para continuar" + ("  ·  Esc pula a abertura" if pulavel else "")
		await avancou
		await _fechar_balao()
		return -1
	await tw.finished
	if pulando:
		await _fechar_balao()
		return 0
	for i in opcoes.size():
		var b := _botao_grande(str(opcoes[i].t), i)
		b.pressed.connect(func(): _escolher(i))
		_botoes.add_child(b)
	_dica.text = "Clique ou aperte %s" % ("/".join(range(1, opcoes.size() + 1).map(func(n): return str(n))))
	while _escolha_fim < 0:
		await avancou
	var r := _escolha_fim
	await _fechar_balao()
	return r

func _escolher(i: int) -> void:
	if not _botoes.get_child_count() or _escolha_fim >= 0:
		return
	Som.tocar("clique", -6.0, 0.03)
	_escolha_fim = i
	avancou.emit()

func _fechar_balao() -> void:
	_esperando = false
	var tw := create_tween()
	tw.tween_property(_balao, "modulate:a", 0.0, .25)
	await tw.finished
	_balao.visible = false
	await get_tree().create_timer(.3 if auto <= 0.0 else 0.0).timeout   # pausa entre as falas

func _input(ev: InputEvent) -> void:
	if ativa and pulavel and not pulando and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		pulando = true
		get_viewport().set_input_as_handled()
		_texto.visible_ratio = 1.0
		_escolha_fim = 0 if _botoes.get_child_count() > 0 else _escolha_fim
		avancou.emit()
		return
	if not ativa or not _esperando:
		return
	var ok := false
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		ok = true
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = ev.keycode
		if _botoes.get_child_count() > 0 and k >= KEY_1 and k <= KEY_9:
			_escolher(k - KEY_1)
			get_viewport().set_input_as_handled()
			return
		ok = k in [KEY_F, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	if not ok:
		return
	get_viewport().set_input_as_handled()
	if _texto.visible_ratio < 1.0:
		_texto.visible_ratio = 1.0
		return
	if _botoes.get_child_count() == 0:
		avancou.emit()

# ---------------------------------------------------------------- rodar
func rodar(passos: Array, ao_fim: Callable = Callable()) -> void:
	if ativa:
		return
	ativa = true
	jogo.dormindo = true      # o jogo para: nada anda, o relógio não corre, F não faz nada
	jogo.pl.mv = false
	jogo.mov.parar()
	zoom = jogo.zoom_conversa
	foco = Vector2(jogo.pl.x, jogo.pl.z)
	_seguir_juca = true
	jogo.hud.fechar_painel()
	jogo.hud.raiz.visible = false      # sem o painel do jogo: só a cena
	await _executar(passos)
	pulando = false
	pulavel = false
	await _limpar()
	ativa = false
	jogo.hud.raiz.visible = true
	jogo.dormindo = false
	if ao_fim.is_valid():
		ao_fim.call()

func _executar(passos: Array) -> void:
	for p in passos:
		if pulando and not (str(p.t) in ["faz", "sitio", "por", "musica", "hora", "preto", "camera", "vinheta"]):
			continue
		if pulando and str(p.t) == "preto" and float(p.a) > 0.5:
			continue
		await _passo(p)

func _passo(p: Dictionary) -> void:
	var s := float(p.get("s", 0.0)) if auto <= 0.0 else 0.01
	match str(p.t):
		"preto":
			await _tween(_preto, "modulate:a", float(p.a), s)
		"vinheta":
			await _tween(_vinheta, "modulate:a", float(p.a), s)
		"tom":
			# véu de cor quente por cima do jogo (pôr do sol)
			var cor := Color(float(p.get("r", 1.0)), float(p.get("g", .5)), float(p.get("b", .2)), float(p.get("a", .2)))
			await _tween(_tom, "color", cor, s)
		"camera":
			var f: Variant = p.get("foco", "juca")
			if f is String:
				f = Vector2(jogo.pl.x, jogo.pl.z)
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(self, "foco", f, maxf(s, .001))
			tw.tween_property(self, "zoom", float(p.get("zoom", zoom)), maxf(s, .001))
			if p.get("espera", true):
				await tw.finished
		"sitio":
			# a cena é no sítio: sai de dentro de casa (e da estrada, se for o caso)
			if jogo.interiores.dentro != "":
				jogo.interiores.sair(true)
			if jogo.lugares.ativo != "":
				jogo.lugares.voltar_para_casa()
		"por":
			_por(p)
		"gesto":
			_gesto(p)
		"mala":
			_mala(p)
		"caes":
			# esconde (on false) os cães durante a cena: eles não ficam se mexendo sozinhos atrás da câmera
			for c in jogo.caes.caes:
				(c.o as Node3D).visible = bool(p.get("on", true))
				if not bool(p.get("on", true)):
					_escondidos.append(c.o)
		"luz":
			_luz(p)
		"anda":
			if p.get("espera", true):
				await _anda(p)
			else:
				_anda(p)
		"espera_anda":
			while _andando > 0:
				await get_tree().process_frame
		"banco":
			_banco(float(p.x), float(p.z))
		"musica":
			Som.tema_cena = str(p.get("faixa", ""))
			Som.cena_db = -7.0 if Som.tema_cena != "" else 0.0
		"hora":
			jogo.clock_m = float(p.h) * 60.0
		"fala":
			await balao(str(p.nome), str(p.texto), str(p.get("quem", "")))
		"escolha":
			var r := await balao(str(p.nome), str(p.texto), str(p.get("quem", "")), p.opcoes)
			if r >= 0 and (p.opcoes[r] as Dictionary).has("passos"):
				await _executar(p.opcoes[r].passos)
		"visita":
			_visita(p)
		"faz":
			jogo.historia._fazer(p.f)
		"espera":
			await get_tree().create_timer(s if auto <= 0.0 else .05).timeout

## O Patrão Valdomiro chega ao sítio com quatro cavalos, um ao lado do outro (cada um com o nome em cima).
## {"t": "visita", "on": true} põe todos; {"t": "visita", "on": false} leva embora; "so_patrao": true
## deixa só o Valdomiro (depois da escolha).
const VISITA_X := 27.6
const VISITA_Z := 16.8
var _visita_nos: Array = []
func _visita(p: Dictionary) -> void:
	for o in _visita_nos:
		if is_instance_valid(o):
			o.queue_free()
	_visita_nos.clear()
	if not p.get("on", true):
		return
	var v: Node3D = jogo.lugares.pessoa("patrao", "Patrão Valdomiro")
	jogo.add_child(v)
	v.position = Vector3(VISITA_X - 2.3, 0.0, VISITA_Z - .3)
	v.rotation.y = 0.0
	v.rotation.y = 0.0
	_visita_nos.append(v)
	_temp.append(v)
	if p.get("so_patrao", false):
		return
	var i := 0
	for nome in jogo.cavalgada.PELAGENS:
		var c: Node3D = jogo._cena("Cavalo")
		jogo.add_child(c)
		c.position = Vector3(VISITA_X + i * 2.1, jogo.altura_chao(VISITA_X + i * 2.1, VISITA_Z), VISITA_Z)
		c.rotation.y = -PI / 2.0
		c.scale = Vector3.ONE * jogo.cavalgada.ESCALA
		jogo.cavalgada.pintar(c, nome)
		var ap := c.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.has_animation("parado"):
			ap.play("parado")
		var l := Label3D.new()
		l.text = nome.capitalize().replace("Alazao", "Alazão")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 64; l.pixel_size = .006; l.outline_size = 14
		l.position = Vector3(0, 1.9, 0)
		c.add_child(l)
		_visita_nos.append(c)
		_temp.append(c)
		i += 1

func _tween(no: Object, prop: String, alvo: Variant, s: float) -> void:
	if s <= 0.0 or auto > 0.0:
		no.set_indexed(NodePath(prop), alvo)
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(no, prop, alvo, s)
	await tw.finished

# ---------------------------------------------------------------- gente
func _por(p: Dictionary) -> void:
	var x := float(p.x)
	var z := float(p.z)
	var f := float(p.get("f", 0.0))
	match str(p.quem):
		"juca":
			jogo.pl.x = x; jogo.pl.z = z; jogo.pl.f = f
			jogo.jogador.rotation.y = f
			jogo.alvo = Vector3(x, 0, z)
			jogo.palanque = float(p.get("y", 0.0))   # em cima de um palco; volta ao chão quando ele sai dali
			jogo.palanque_em = Vector2(x, z)
		"mae":
			for n in jogo.npcs:
				if n.kind == "mae":
					n.x = x; n.z = z; n.f = f
					(n.o as Node3D).visible = true
					(n.o as Node3D).position = Vector3(x, 0.0, z)   # a main não move a gente enquanto o jogo está parado
					(n.o as Node3D).rotation.y = f
					if str(p.get("pose", "")) == "sentada":
						var an := (n.o as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
						if an != null and an.has_animation("sentado_cadeira"):
							an.play("sentado_cadeira")
							(n.o as Node3D).position.y = .12
		"esposa":
			jogo.familia.por(p)
		"pingo":
			for c in jogo.caes.caes:
				if c.id == "pingo":
					c.x = x; c.z = z; c.f = f
					var o: Node3D = c.o
					o.position = Vector3(x, 0.0, z)
					o.rotation.y = f
					if str(p.get("pose", "")) == "deitado":
						_deitar(o, f)
		"lagoa_mae":
			for g in jogo.lugares.gente:
				if str(g.n.nome) == "Vô Onofre":
					(g.o as Node3D).visible = false
					_escondidos.append(g.o)
			# a mãe numa cena fora do sítio: pessoa temporária, sentada no banco
			var o: Node3D = jogo.lugares.pessoa("mae", "Dona Cida")
			jogo.add_child(o)
			o.position = Vector3(x, float(p.get("y", 0.12)), z)
			o.rotation.y = f
			_temp.append(o)
			var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if an != null:
				var nome := "sentado_cadeira" if str(p.get("pose", "")) == "sentada" else "parado"
				if an.has_animation(nome):
					an.play(nome)

## A pessoa faz um gesto (as animações que os moradores já têm) e volta a ficar parada.
func _gesto(p: Dictionary) -> void:
	var o: Node3D = jogo.jogador
	if str(p.quem) != "juca":
		for n in jogo.npcs:
			if n.kind == "mae":
				o = n.o
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var nome := str(p.anim)
	if an == null or not an.has_animation(nome):
		return
	an.get_animation(nome).loop_mode = Animation.LOOP_NONE
	an.speed_scale = 1.0
	an.play(nome, .2)
	if an.has_animation("parado"):
		an.queue("parado")

var _mala_no: Node3D

## Mala de papelão: na mão do Juca (on) ou largada no chão ao lado dele (off).
func _mala(p: Dictionary) -> void:
	if p.get("on", true):
		var mala := Node3D.new()
		var corpo := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(.44, .32, .12)
		corpo.mesh = bx
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("#8a5a32")
		mt.roughness = .85
		corpo.material_override = mt
		mala.add_child(corpo)
		var faixa := MeshInstance3D.new()
		var bf := BoxMesh.new()
		bf.size = Vector3(.05, .27, .11)
		faixa.mesh = bf
		var mf := StandardMaterial3D.new()
		mf.albedo_color = Color("#3a2414")
		faixa.material_override = mf
		faixa.position.x = .1
		mala.add_child(faixa)
		var alca := MeshInstance3D.new()
		var ba := BoxMesh.new()
		ba.size = Vector3(.14, .03, .03)
		alca.mesh = ba
		alca.material_override = mf
		alca.position.y = .15
		mala.add_child(alca)
		# pendurada na mão direita (osso "handslot.r", o mesmo das ferramentas): acompanha o braço que balança.
		# No osso, +X aponta para baixo; o comprimento da mala vai no sentido frente-trás do Juca.
		var mao := jogo.jogador.find_child("MaoDireita", true, false) as Node3D
		if mao != null:
			mao.add_child(mala)
			var cx := Vector3(0, -1, 1).normalized()
			var cy := Vector3(-1, 0, 0)
			mala.transform = Transform3D(Basis(cx, cy, cx.cross(cy)).scaled(Vector3.ONE * .8), Vector3(.2, 0, 0))
		else:
			jogo.jogador.add_child(mala)
			mala.position = Vector3(.05, .24, -.32)
		_mala_no = mala
		_temp.append(mala)
	elif _mala_no != null and is_instance_valid(_mala_no):
		_mala_no.reparent(jogo)
		_mala_no.scale = Vector3.ONE
		_mala_no.position = Vector3(jogo.pl.x + .15, .13, jogo.pl.z + .55)
		_mala_no.rotation = Vector3(0, .5, 0)
		_mala_no = null

func _luz(p: Dictionary) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(float(p.get("r", 1.0)), float(p.get("g", .75)), float(p.get("b", .45)))
	l.light_energy = float(p.get("e", 2.0))
	l.omni_range = float(p.get("alcance", 6.0))
	jogo.add_child(l)
	l.position = Vector3(float(p.x), float(p.get("y", 2.4)), float(p.z))
	_temp.append(l)

## Leva o Juca ou a avó até (x, z) em s segundos, de pé e andando (pernas e giro do corpo).
func _anda(p: Dictionary) -> void:
	_andando += 1
	await _anda_vai(p)
	_andando -= 1

func _anda_vai(p: Dictionary) -> void:
	var quem := str(p.quem)
	var fim := Vector2(float(p.x), float(p.z))
	var dur := float(p.get("s", 3.0)) if auto <= 0.0 else .05
	var o: Node3D = null
	var npc: Dictionary = {}
	var ini := Vector2.ZERO
	if quem == "juca":
		o = jogo.jogador
		ini = Vector2(jogo.pl.x, jogo.pl.z)
	else:
		for n in jogo.npcs:
			if n.kind == "mae":
				npc = n
				o = n.o
				ini = Vector2(n.x, n.z)
	if o == null:
		return
	var d := fim - ini
	var f := atan2(-d.y, d.x) if d.length() > .01 else 0.0
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if quem == "juca":
		jogo.pl.f = f
		vel_juca = d.length() / maxf(dur, .01)
	elif an != null and an.has_animation("andar"):
		npc.f = f
		an.play("andar", .2)
		an.speed_scale = 1.0
	if p.has("cam") and auto <= 0.0:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "foco", p.cam, dur)
	var t := 0.0
	while t < dur:
		await get_tree().process_frame
		t = minf(dur, t + minf(.05, get_process_delta_time()))
		var q := ini.lerp(fim, t / dur)
		if quem == "juca":
			jogo.pl.x = q.x; jogo.pl.z = q.y
			jogo.alvo = Vector3(q.x, 0, q.y)
		else:
			npc.x = q.x; npc.z = q.y
			o.position = Vector3(q.x, 0.0, q.y)
			o.rotation.y = f
	vel_juca = 0.0
	if quem != "juca" and an != null and an.has_animation("parado"):
		an.play("parado", .25)

## Banquinho de madeira para quem senta ao ar livre.
func _banco(x: float, z: float) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.62, .3, .5)
	m.mesh = b
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#7a5232")
	mt.roughness = .9
	m.material_override = mt
	jogo.add_child(m)
	m.position = Vector3(x, .15, z)
	_temp.append(m)

func _deitar(o: Node3D, f: float) -> void:
	if not _deitado.has(o):
		_deitado[o] = o.scale
	var e: Vector3 = _deitado[o]
	o.basis = (Basis(Vector3.UP, f) * Basis(Vector3.RIGHT, deg_to_rad(86.0))).scaled(e)
	o.position.y = .14 * e.y

func _limpar() -> void:
	for o in _deitado:
		if is_instance_valid(o):
			(o as Node3D).basis = Basis(Vector3.UP, (o as Node3D).rotation.y).scaled(_deitado[o])
			(o as Node3D).position.y = 0.0
	_deitado.clear()
	for o in _temp:
		if is_instance_valid(o):
			o.queue_free()
	_temp.clear()
	for o in _escondidos:
		if is_instance_valid(o):
			(o as Node3D).visible = true
	_escondidos.clear()
	Som.tema_cena = ""
	Som.cena_db = 0.0
	var tw := create_tween().set_parallel(true)
	var d := 1.2 if auto <= 0.0 else .02
	tw.tween_property(_vinheta, "modulate:a", 0.0, d)
	tw.tween_property(_preto, "modulate:a", 0.0, d)
	tw.tween_property(_tom, "color:a", 0.0, d)
	tw.tween_property(self, "zoom", 1.0, d)
	tw.tween_property(self, "foco", Vector2(jogo.pl.x, jogo.pl.z), d)
	await tw.finished
	jogo.zoom_conversa = 1.0
	jogo._ajustar_camera()
