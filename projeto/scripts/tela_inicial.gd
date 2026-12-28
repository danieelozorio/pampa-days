class_name TelaInicial
extends Control
## Tela inicial: logo sobre o sítio, com Continuar (só se houver jogo salvo), Novo jogo e Opções.
## Enquanto está aberta o jogo fica parado (hud.painel_aberto) e nada é salvo.
## "Novo jogo" com jogo salvo só apaga depois de uma confirmação clara.

static var vista := false   # já passou por aqui nesta execução (recarregar a cena não repete)

var hud: Node
var jogo: Node
var coluna: VBoxContainer
var tem_salvo := false
var _nos_graficos := false
var baixa := false   # tela baixa: logo, espaços e botões menores

func iniciar(h: Node) -> void:
	hud = h
	jogo = h.jogo
	tem_salvo = not Salvar.ler().is_empty()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hud.painel_aberto = true
	hud.tela_inicial_aberta = true
	_hud_visivel(false)
	var veu := ColorRect.new()
	veu.color = Color(.07, .04, .02, .5)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veu)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2 if baixa else 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/interface/l_pampa_days.png")
	var alt: float = hud.raiz.size.y
	baixa = alt < 560.0   # celular deitado ou janela pequena: tudo menor
	logo.custom_minimum_size = Vector2(520, 260) * minf(clampf(alt * 0.34 / 260.0, 0.34, 1.0), (hud.raiz.size.x - 48.0) / 520.0)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(logo)
	# a faixa vermelha-lenço aparece só aqui
	var faixa := PanelContainer.new()
	var fe := StyleBoxFlat.new()
	fe.bg_color = Color("#b8312b")
	fe.set_corner_radius_all(4)
	fe.content_margin_left = 18; fe.content_margin_right = 18
	fe.content_margin_top = 4; fe.content_margin_bottom = 4
	faixa.add_theme_stylebox_override("panel", fe)
	faixa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sub: Label = hud._lbl("Uma vida de sítio no pampa", 17, true)
	sub.add_theme_color_override("font_color", Color("#fff4dc"))
	faixa.add_child(sub)
	v.add_child(faixa)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", EstiloUi.caixa("couro", 20, 8 if baixa else 14))
	caixa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(caixa)
	coluna = VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5 if baixa else 8)
	coluna.custom_minimum_size.x = 280
	caixa.add_child(coluna)
	# o logo flutua devagar
	var tw := logo.create_tween().set_loops()
	tw.tween_property(logo, "position:y", logo.position.y - 4, 2.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(logo, "position:y", logo.position.y, 2.0).set_trans(Tween.TRANS_SINE)
	_menu()

## O HUD de jogo fica escondido atrás da tela inicial.
func _hud_visivel(v: bool) -> void:
	for n in [hud.coluna, hud.botoes_topo, hud.caixa_b]:
		n.visible = v

func _limpar() -> void:
	for c in coluna.get_children():
		coluna.remove_child(c)
		c.queue_free()

func _botao(t: String, dica: String, acao: Callable) -> Button:
	var b: Button = hud._botao(coluna, t, dica, acao)
	b.custom_minimum_size = Vector2(280, 40 if baixa else 52)
	b.add_theme_font_size_override("font_size", 18 if baixa else 20)
	return b

func _foco(b: Button) -> void:
	b.call_deferred("grab_focus")

func _menu() -> void:
	_limpar()
	var primeiro: Button
	if tem_salvo:
		primeiro = _botao("Continuar", "Voltar ao jogo salvo", func(): _entrar())
		_botao("Novo jogo", "Começar de novo (pede confirmação)", func(): _confirmar_novo())
	else:
		primeiro = _botao("Novo jogo", "Começar a jogar", func(): _entrar())
	_botao("Opções", "Gráficos e controle do mouse", func(): _opcoes())
	_foco(primeiro)

func _confirmar_novo() -> void:
	_limpar()
	var t: Label = hud._lbl("Apagar o jogo salvo e começar do primeiro dia? Não dá para desfazer.", 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 280
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(t)
	var voltar := _botao("Voltar", "Não apagar nada", func(): _menu())
	_botao("Apagar e começar", "Apaga o jogo salvo", func():
		vista = true
		jogo.comecar_de_novo())
	_foco(voltar)   # o foco inicial fica no lado seguro

func _opcoes() -> void:
	_limpar()
	var gl: Label = hud._lbl("", 15)
	gl.add_theme_color_override("font_color", hud.OURO.lightened(.3))
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var atual := func():
		gl.text = "Gráficos: %s · Mouse: %s" % [jogo.graficos.NOMES[jogo.graficos.modo], "clicar para andar" if jogo.clique.ligado else "arrastar"]
	atual.call()
	coluna.add_child(gl)
	var tl: Label = hud._lbl("Teclas: andar com clique ou WASD · usar com F ou clique direito · correr com Shift · item com 1 a 0 ou Q · ver área com E · mapa com M · calendário com C · zoom com a roda do mouse ou − e +", 14)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size.x = 360
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(tl)
	var primeiro := _botao("Gráficos", "Presets e cada opção dos gráficos", func(): _graficos())
	_botao("Clicar para andar", "Clicar no chão leva o Juca até lá", func(): jogo.clique.escolher(true); atual.call())
	_botao("Arrastar como joystick", "Arrastar na tela anda", func(): jogo.clique.escolher(false); atual.call())
	_botao("Voltar", "Voltar ao início", func(): _menu())
	_foco(primeiro)

## A janela Gráficos do jogo por cima da tela inicial; ao voltar, a tela inicial reaparece.
func _graficos() -> void:
	visible = false
	_nos_graficos = true
	hud.abrir_graficos(_dos_graficos)

func _dos_graficos() -> void:
	_nos_graficos = false
	hud.fechar_painel()
	hud.painel_aberto = true   # a tela inicial continua segurando o jogo
	visible = true
	_opcoes()

## Fechou a janela Gráficos por outro caminho (Esc ou o X): volta para a tela inicial.
func _process(_dt: float) -> void:
	if _nos_graficos and not hud.painel.visible:
		_dos_graficos()

func _entrar() -> void:
	vista = true
	hud.tela_inicial_aberta = false
	hud.painel_aberto = false
	if hud.aviso_pendente != "":   # o "Bem-vindo de volta" só aparece agora
		hud.aviso(hud.aviso_pendente)
		hud.aviso_pendente = ""
	_hud_visivel(true)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, .3)
	tw.tween_callback(queue_free)

## Esc e teclas do jogo não vazam para trás enquanto a tela está aberta.
func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.keycode in [KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
