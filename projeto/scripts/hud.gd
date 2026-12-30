extends CanvasLayer
## HUD em placas de madeira: relógio, nome da área, botões, ficha da área e mapa.

# cores de texto e linha: o destaque (OURO) muda com o tema (estilo_ui.gd)
var BORDA := Color("#2e1c10")
var MADEIRA := Color("#4a2f1c")
var LUZ_MADEIRA := Color("#6b4529")
var CREME := Color("#fbefd5")
var OURO: Color = EstiloUi.cor("destaque")

var jogo: Node
var ficha_aberta := false
var mapa_aberto := false
var zona_atual: Array = []
var nome_zona := ""
var toque := false

var fonte: FontVariation
var fonte_b: FontVariation
var fonte_t: Font   # Rye: letra rústica de cartaz, só para títulos
var dica_rolar: Label
var degrade_rolar: TextureRect
var aviso_pendente := ""
var ilustra: IlustraUi
var _botoes_preco: Array = []   # botões de compra: apagam quando falta dinheiro
var _chave_metas := ""
var tela_inicial_aberta := false
var ico_clima: TextureRect
var marcador_metas: PanelContainer
var metas_linhas: VBoxContainer
var btn_metas: Button
var _metas_resumo := ""
var _tempo_jogo := 0.0   # segundos jogados (com janela aberta não conta): a ajuda de teclas some depois de um tempo
var relogio: Label
var placa_zona: PanelContainer
var lbl_zona: Label
var lbl_dica_zona: Label
var dica: PanelContainer
var ficha: PanelContainer
var f_titulo: Label
var f_texto: Label
var f_jogo: Label
var f_rolagem: ScrollContainer   # texto da ficha (rola se a tela for baixa)
var _dica_reservada := false      # a janela rola e guardou o lugar da dica "role para ver mais"
var aviso_cx: VBoxContainer       # caixa do aviso: embaixo; em janela baixa com janela aberta, vai para o alto
var btn_x: Button                 # × no cabeçalho da janela: fecha mesmo com o corpo rolado
var grade_barra: GridContainer
var grega: Control                # fita fina sob o título da janela (some em tela baixa)
var coluna: VBoxContainer       # relógio, paiol e dica de teclas (canto de cima)
var botoes_topo: HBoxContainer
var caixa_b: VBoxContainer      # aviso, nome do item e barra (embaixo)
var tela_mapa: Control
var desenho_mapa: Control
var btn_ver: Button
var btn_usar: Button
var lbl_pilas: Label
# barra de itens, avisos e painéis
var raiz: Control
var vagas: Array = []        # {painel, icone, qtd, agua}
var lbl_item: Label
var placa_aviso: PanelContainer
var lbl_aviso: Label
var tw_aviso: Tween
var painel: PanelContainer
var p_titulo: Label
var p_corpo: VBoxContainer
var p_rodape: VBoxContainer   # botões de resposta: ficam fixos embaixo da janela, fora da rolagem
var p_rolagem: ScrollContainer
var painel_aberto := false
var painel_com_pessoa := false    # conversa ou loja: a câmera chega perto (main.gd)
var grade_atual: GridContainer = null   # loja: cartões em 2 colunas
var cortina: ColorRect
var icones := {}
var kit_ferr: Node3D
var kit_rec: Node3D
var paiol: HBoxContainer   # lenha, pedra, tábua, prego e corda (não ocupam a barra)
var barra_energia: ColorRect
var lbl_energia: Label
var larg_painel := 560.0   # largura da janela aberta; o quadro da ervateira pede mais (volta em _limpar_painel)
const LARG_ENERGIA := 64.0
const LARG_FICHA := 540.0
const TEMPO_DICA := 180.0   # segundos de jogo com a ajuda de teclas na tela
const DIAS_DICA := 3   # depois disso a ajuda de teclas fica no menu Jogo
const RESERVA_TOPO := 72.0    # janelas também não cobrem os botões de cima
const RESERVA_BARRA := 96.0   # mínimo: janelas não cobrem a barra de itens
const TEXTO_MIN := 13.0       # menor letra, em pixels da tela
const LARG_MIN := 540.0       # largura lógica mínima: em tela mais estreita o HUD inteiro encolhe
const MARGEM := 12.0          # folga entre as janelas do HUD e a borda da tela

func iniciar(j: Node) -> void:
	jogo = j
	toque = DisplayServer.is_touchscreen_available()
	var base: FontFile = load("res://assets/fontes/Baloo2.ttf")
	fonte = FontVariation.new(); fonte.base_font = base; fonte.variation_opentype = {"wght": 500}
	fonte_b = FontVariation.new(); fonte_b.base_font = base; fonte_b.variation_opentype = {"wght": 700}
	fonte_t = load("res://assets/fontes/Rye-Regular.ttf") if EstiloUi.t().rye else fonte_b
	raiz = Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	var tela0 := _tela()
	scale = Vector2.ONE * minf(1.0, tela0.x / LARG_MIN)   # antes das letras: _tam() usa a escala
	raiz.size = tela0 / scale.x
	get_viewport().size_changed.connect(_ajustar_escala)
	var tema := Theme.new()
	tema.default_font = fonte
	tema.default_font_size = 16
	raiz.theme = tema
	# relógio (e, embaixo, o paiol e a dica de teclas)
	coluna = VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	coluna.position = Vector2(12, 12)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(coluna)
	var topo := _placa(coluna)
	coluna.custom_minimum_size.x = 252   # as caixas da esquerda com a mesma largura (compactas: o jogo é o que aparece)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 0); topo.add_child(vb)
	var hr := HBoxContainer.new(); hr.add_theme_constant_override("separation", 6); vb.add_child(hr)
	ico_clima = _ico("i_verao", 24)
	hr.add_child(ico_clima)
	relogio = _lbl("Seg, Verão, dia 1 · 08:00", 14)
	hr.add_child(relogio)
	var hp := HBoxContainer.new(); hp.add_theme_constant_override("separation", 6); vb.add_child(hp)
	hp.add_child(_ico("i_pila", 24))
	lbl_pilas = _lbl("200 pilas", 16, true)
	lbl_pilas.add_theme_color_override("font_color", OURO)
	hp.add_child(lbl_pilas)
	# energia: barra verde que amarela e avermelha quando o Juca cansa
	var he := hp   # pilas e energia na mesma linha
	var esp := Control.new(); esp.custom_minimum_size.x = 8; he.add_child(esp)
	he.add_child(_ico("i_energia", 22))
	var fundo := ColorRect.new()
	fundo.color = BORDA
	fundo.custom_minimum_size = Vector2(LARG_ENERGIA + 4, 12)
	fundo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	he.add_child(fundo)
	barra_energia = ColorRect.new()
	barra_energia.position = Vector2(2, 2)
	barra_energia.size = Vector2(LARG_ENERGIA, 8)
	barra_energia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(barra_energia)
	lbl_energia = _lbl("100", 13, true)
	he.add_child(lbl_energia)
	paiol = HBoxContainer.new()
	paiol.add_theme_constant_override("separation", 6)
	vb.add_child(paiol)
	# nome da área
	placa_zona = _placa(raiz)
	placa_zona.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	placa_zona.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var hz := HBoxContainer.new(); hz.add_theme_constant_override("separation", 8); placa_zona.add_child(hz)
	lbl_zona = _lbl_t("", 16); hz.add_child(lbl_zona)
	lbl_dica_zona = _lbl("toque em Ver" if toque else "aperte E", 14); lbl_dica_zona.add_theme_color_override("font_color", OURO); hz.add_child(lbl_dica_zona)
	placa_zona.modulate.a = 0
	# botões
	var bts := HBoxContainer.new()
	botoes_topo = bts
	bts.add_theme_constant_override("separation", 6)
	bts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	bts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	raiz.add_child(bts)
	_botao_ico(bts, "i_jogo", "Jogo", "Salvar ou começar de novo", func(): abrir_menu_jogo())
	_botao_ico(bts, "i_calendario", "Calendário", "Calendário e estações (C)", func(): abrir_calendario())
	if modo_teste():   # pular o tempo é de bastidor
		_botao_ico(bts, "i_hora", "+3h", "Avançar 3 horas (H)", func(): jogo.avancar_hora())
	_botao_ico(bts, "i_mapa", "Mapa", "Mapa (M)", func(): alternar_mapa())
	var zm := _botao(bts, "−", "Afastar (-)", func(): jogo.set_zoom(jogo.zoom_u / 1.2))
	var zp := _botao(bts, "+", "Aproximar (+)", func(): jogo.set_zoom(jogo.zoom_u * 1.2))
	zm.visible = toque   # com mouse o zoom é a roda e as teclas − e +; no celular não há roda, então ficam na tela
	zp.visible = toque
	for zb in [zm, zp]:   # sinais grandes: dá para ver de longe qual afasta e qual aproxima
		zb.custom_minimum_size = Vector2(54, 54)
		zb.add_theme_font_size_override("font_size", 34)
		zb.add_theme_color_override("font_color", OURO)
	# dica de teclas
	dica = _placa(coluna)
	var dl := _lbl("Andar: clique ou WASD · Usar: F ou clique direito\nCorrer: Shift · Item: 1 a 0 ou Q · Ver área: E\nMapa: M · Calendário: C · Hora: H", 13)
	dica.add_child(dl)
	dica.visible = not toque
	# metas do dia: marcador pequeno e fixo, ligado aos dados quando as metas entrarem
	marcador_metas = _placa(coluna, 3)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", -4); marcador_metas.add_child(mv)
	btn_metas = _botao(mv, "Metas do dia  +", "Mostrar ou esconder as metas do dia", func(): metas_alternar())
	btn_metas.flat = true
	btn_metas.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_metas.custom_minimum_size = Vector2(0, 30)
	btn_metas.add_theme_font_size_override("font_size", _tam(14))
	btn_metas.set_meta("tam", 14)
	btn_metas.add_theme_color_override("font_color", OURO)
	metas_linhas = VBoxContainer.new(); metas_linhas.add_theme_constant_override("separation", -4); mv.add_child(metas_linhas)
	metas_linhas.visible = false   # começa recolhida: só o título
	marcador_metas.visible = false
	# ficha da área
	ficha = _placa(raiz, 12)
	# a posição sai de _encaixar_ficha(): acima da barra, sem cobrir o resto do HUD
	ficha.custom_minimum_size.x = LARG_FICHA
	var fv := VBoxContainer.new(); fv.add_theme_constant_override("separation", 2); ficha.add_child(fv)
	var fh := HBoxContainer.new(); fv.add_child(fh)
	f_titulo = _lbl_t("", 22); f_titulo.add_theme_color_override("font_color", EstiloUi.cor("titulo")); f_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL; fh.add_child(f_titulo)
	var bx := _botao(fh, "×", "Fechar", func(): fechar_ficha())
	bx.custom_minimum_size = Vector2(36, 36)
	f_rolagem = ScrollContainer.new()
	f_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fv.add_child(f_rolagem)
	var ft := VBoxContainer.new(); ft.add_theme_constant_override("separation", 2)
	ft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f_rolagem.add_child(ft)
	f_texto = _lbl("", 16); f_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; f_texto.custom_minimum_size.x = LARG_FICHA - 40; ft.add_child(f_texto)
	f_jogo = _lbl("", 14); f_jogo.add_theme_color_override("font_color", OURO)
	f_jogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; f_jogo.custom_minimum_size.x = LARG_FICHA - 40; ft.add_child(f_jogo)
	ficha.visible = false
	# botão Ver (telas de toque)
	btn_ver = _botao(raiz, "Ver", "Ver área", func(): alternar_ficha())
	btn_ver.custom_minimum_size = Vector2(68, 68)
	btn_ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	btn_ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btn_ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btn_ver.visible = toque
	btn_usar = _botao(raiz, "Usar", "Usar (F)", func(): jogo.usar())
	btn_usar.custom_minimum_size = Vector2(76, 76)
	btn_usar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	btn_usar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btn_usar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btn_usar.position.y -= 84
	btn_usar.visible = toque
	_criar_barra()
	_ajustar_escala()
	# mapa
	tela_mapa = ColorRect.new()
	(tela_mapa as ColorRect).color = Color(18 / 255.0, 26 / 255.0, 10 / 255.0, .86)
	tela_mapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela_mapa.visible = false
	tela_mapa.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: alternar_mapa())
	raiz.add_child(tela_mapa)
	desenho_mapa = Control.new()
	desenho_mapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	desenho_mapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desenho_mapa.draw.connect(_desenhar_mapa)
	tela_mapa.add_child(desenho_mapa)
	# cortina (dormir) e painel por cima de tudo
	cortina = ColorRect.new()
	cortina.color = Color("#0d0a12")
	cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	cortina.modulate.a = 0
	cortina.visible = false
	raiz.add_child(cortina)
	painel = _placa(raiz, 14)
	painel.mouse_filter = Control.MOUSE_FILTER_STOP
	painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	painel.custom_minimum_size.x = 560
	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 8); painel.add_child(pv)
	var faixa := PanelContainer.new()
	faixa.add_theme_stylebox_override("panel", EstiloUi.caixa("vermelho", 12, 0))
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(faixa)
	var cab := HBoxContainer.new(); cab.add_theme_constant_override("separation", 10)
	faixa.add_child(cab)
	ilustra = IlustraUi.new()
	cab.add_child(ilustra)
	p_titulo = _lbl_t("", 22); cab.add_child(p_titulo)
	p_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_x = _botao(cab, "×", "Fechar (Esc)", func(): fechar_painel())
	btn_x.custom_minimum_size = Vector2(38, 38)
	btn_x.focus_mode = Control.FOCUS_NONE
	p_titulo.add_theme_color_override("font_color", EstiloUi.cor("titulo"))
	grega = EstiloUi.fita_grega()
	pv.add_child(grega)
	p_rolagem = ScrollContainer.new()
	p_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pilha := PanelContainer.new()   # a rolagem e, por cima, um degradê quando há mais abaixo
	pilha.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	pilha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(pilha)
	pilha.add_child(p_rolagem)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(EstiloUi.cor("painel"), 0), Color(EstiloUi.cor("painel"), 1)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	gt.width = 4; gt.height = 36
	degrade_rolar = TextureRect.new()
	degrade_rolar.texture = gt
	degrade_rolar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	degrade_rolar.custom_minimum_size = Vector2(0, 36)
	degrade_rolar.size_flags_vertical = Control.SIZE_SHRINK_END
	degrade_rolar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	degrade_rolar.visible = false
	pilha.add_child(degrade_rolar)
	dica_rolar = _lbl("· · ·  role para ver mais  · · ·", 14, true)
	dica_rolar.add_theme_color_override("font_color", OURO)
	dica_rolar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica_rolar.visible = false
	pv.add_child(dica_rolar)
	p_rolagem.get_v_scroll_bar().value_changed.connect(func(_v): _ver_dica_rolar())
	p_corpo = VBoxContainer.new(); p_corpo.add_theme_constant_override("separation", 8)
	p_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_rolagem.add_child(p_corpo)
	p_rodape = VBoxContainer.new()
	pv.add_child(p_rodape)
	painel.visible = false
	_subir_aviso()
	# janela mudou de tamanho: ficha e painel voltam a caber na tela
	raiz.resized.connect(func():
		_encaixar_topo()
		_encaixar_ficha()
		if painel_aberto:
			_centralizar())
	atualizar_barra()
	atualizar_materiais()
	# tela inicial: só com janela de verdade (testes sem tela pulam) e uma vez por execução
	if not TelaInicial.vista and DisplayServer.get_name() != "headless":
		var ti := TelaInicial.new()
		ti.name = "TelaInicial"
		raiz.add_child(ti)
		raiz.move_child(ti, painel.get_index())   # abaixo das janelas, acima do resto
		ti.iniciar(self)

func _estilo(pad: int = 5) -> StyleBox:
	return EstiloUi.caixa("couro", pad + 13, pad + 9)

func _placa(pai: Control, pad: int = 5) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _estilo(pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(p)
	return p

func _lbl(t: String, tam: int, negrito: bool = false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", fonte_b if negrito else fonte)
	l.add_theme_font_size_override("font_size", _tam(tam))
	l.set_meta("tam", tam)   # tamanho "de projeto": _refazer_fontes() recalcula quando a escala muda
	l.add_theme_color_override("font_color", CREME)
	return l

func _refazer_fontes(no: Node) -> void:
	if no is Control and no.has_meta("tam"):
		(no as Control).add_theme_font_size_override("font_size", _tam(int(no.get_meta("tam"))))
	for f in no.get_children():
		_refazer_fontes(f)

## Tamanho de letra com piso: com o HUD encolhido (celular em pé) nenhum texto passa de ~13 px na tela.
func _tam(t: int) -> int:
	return maxi(t, ceili(TEXTO_MIN / maxf(scale.x, 0.1)))

const ICO := "res://assets/interface/"

func _ico(nome: String, lado: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ICO + nome + ".png")
	t.custom_minimum_size = Vector2(lado, lado)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t

## Botão da barra de cima: ícone pintado (e texto curto, se tiver).
func _botao_ico(pai: Control, nome: String, t: String, dica_txt: String, acao: Callable) -> Button:
	var b := _botao(pai, t, dica_txt, acao)
	b.icon = load(ICO + nome + ".png")
	b.add_theme_constant_override("icon_max_width", 36)
	b.custom_minimum_size = Vector2(58, 58)
	b.add_theme_constant_override("h_separation", 6)
	return b

func _lbl_t(t: String, tam: int) -> Label:
	var l := _lbl(t, tam, true)
	l.add_theme_font_override("font", fonte_t)
	return l

func _botao(pai: Control, t: String, dica_txt: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.tooltip_text = dica_txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(44, 44)
	b.add_theme_font_override("font", fonte_b)
	b.add_theme_font_size_override("font_size", _tam(16))
	b.set_meta("tam", 16)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREME)
	b.add_theme_stylebox_override("normal", EstiloUi.caixa("claro", 14, 2))
	b.add_theme_stylebox_override("hover", EstiloUi.caixa("ouro", 14, 2))
	b.add_theme_stylebox_override("pressed", EstiloUi.caixa("escuro", 14, 2))
	b.add_theme_stylebox_override("disabled", EstiloUi.caixa("apagado", 14, 2))
	b.add_theme_stylebox_override("focus", EstiloUi.caixa("ouro", 14, 2))
	b.add_theme_color_override("font_disabled_color", Color(CREME, .45))
	if painel_aberto:   # nas janelas, Tab e Enter percorrem os botões
		b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): Som.tocar("clique", -6.0, 0.03))
	b.pressed.connect(acao)
	_dar_vida(b)
	pai.add_child(b)
	return b

## Movimento suave: o botão cresce um pouco ao passar o mouse e dá um "tapa" ao apertar.
func _dar_vida(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.mouse_entered.connect(func():
		if b is BaseButton and (b as BaseButton).disabled: return
		_tween_escala(b, 1.05, .10))
	b.mouse_exited.connect(func(): _tween_escala(b, 1.0, .12))
	if b is BaseButton:
		(b as BaseButton).button_down.connect(func(): _tween_escala(b, .94, .06))
		(b as BaseButton).button_up.connect(func(): _tween_escala(b, 1.05, .10))

func _tween_escala(c: Control, alvo: float, dur: float) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree(): return
	var tw := c.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2(alvo, alvo), dur)

func atualizar(zona: Array) -> void:
	dica.visible = false   # tela limpa: sem ajuda de teclas fixa (as teclas ficam em Opções e no menu Jogo)
	var cm: float = jogo.clock_m
	var hh := int(floor(cm / 60)) % 24
	var mm := int(floor(fmod(cm, 60) / 10)) * 10
	var d: int = jogo.dia
	relogio.text = "%s, %s · %02d:%02d%s" % [Calendario.semana_curta(d), Calendario.titulo(d), hh, mm, " · chuva" if jogo.chuva else (" · geada" if jogo.geada_agora > 0.05 else "")]
	relogio.add_theme_color_override("font_color", Color("#ffb08a") if cm >= 24 * 60 else CREME)
	var ic_nome: String = "i_chuva" if jogo.chuva else ("i_geada" if jogo.geada_agora > 0.05 else ["i_verao", "i_outono", "i_inverno", "i_primavera"][Calendario.estacao_idx(d)])
	if ico_clima.get_meta("nome", "") != ic_nome:
		ico_clima.set_meta("nome", ic_nome)
		ico_clima.texture = load(ICO + ic_nome + ".png")
	if lbl_pilas.text != "%d pilas" % jogo.pilas:
		lbl_pilas.pivot_offset = Vector2(0, lbl_pilas.size.y / 2.0)
		var tp := lbl_pilas.create_tween()   # a conta dá um pulinho quando muda
		tp.tween_property(lbl_pilas, "scale", Vector2(1.15, 1.15), .08)
		tp.tween_property(lbl_pilas, "scale", Vector2.ONE, .14)
	lbl_pilas.text = "%d pilas" % jogo.pilas
	var est_i: int = Calendario.estacao_idx(jogo.dia)
	if est_i != EstiloUi.estacao:   # o destaque das janelas acompanha a estação
		EstiloUi.estacao = est_i
		OURO = EstiloUi.cor("destaque")
		lbl_pilas.add_theme_color_override("font_color", OURO)
	var e: float = clampf(jogo.energia / jogo.ENERGIA_MAX, 0, 1)
	barra_energia.size.x = LARG_ENERGIA * e
	barra_energia.color = Color("#8fcf5a") if e > .3 else (Color("#f0c24a") if e > .1 else Color("#e06a4a"))
	lbl_energia.text = str(int(ceil(jogo.energia)))
	if jogo.metas != null:
		_atualizar_metas()
	zona_atual = zona
	var zn: String = zona[0] if not zona.is_empty() else ""
	if zn != nome_zona:
		nome_zona = zn
		var tw := create_tween()
		if zn != "":
			lbl_zona.text = zn
			_encaixar_topo()
			tw.tween_property(placa_zona, "modulate:a", 1.0, .25)
		else:
			tw.tween_property(placa_zona, "modulate:a", 0.0, .25)
			fechar_ficha()
	if mapa_aberto:
		desenho_mapa.queue_redraw()

func alternar_ficha() -> void:
	if ficha_aberta:
		fechar_ficha(); return
	if zona_atual.is_empty():
		return
	f_titulo.text = zona_atual[0]
	f_texto.text = zona_atual[1]
	f_jogo.text = "No jogo: " + zona_atual[2]
	ficha.visible = true
	ficha_aberta = true
	_encaixar_ficha()
	# o texto quebra as linhas só depois que os contêineres arrumam as larguras
	await get_tree().process_frame
	_encaixar_ficha()

## Nome da área no meio, em cima; se a tela for estreita e ele bater no relógio ou nos
## botões, desce para baixo dos botões, encostado à direita.
func _encaixar_topo() -> void:
	placa_zona.reset_size()
	var t := placa_zona.get_combined_minimum_size()
	var esq := coluna.get_rect().end.x + MARGEM
	var dir := botoes_topo.get_rect().position.x - MARGEM
	var x := (raiz.size.x - t.x) / 2
	if x >= esq and x + t.x <= dir:
		placa_zona.position = Vector2(x, MARGEM)
	elif dir - esq >= t.x:
		placa_zona.position = Vector2((esq + dir - t.x) / 2, MARGEM)
	else:
		placa_zona.position = Vector2(raiz.size.x - MARGEM - t.x, botoes_topo.get_rect().end.y + 8)
	placa_zona.size = t
	_encaixar_ficha()

## Põe a ficha logo acima do aviso/nome do item/barra, centrada, sem passar por cima
## do relógio, dos botões de cima nem do nome da área. Se a tela for baixa, o texto rola.
func _encaixar_ficha() -> void:
	if not ficha.visible:
		return
	var tela := raiz.size
	var larg := minf(LARG_FICHA, tela.x - 2 * MARGEM)
	ficha.custom_minimum_size.x = larg
	f_texto.custom_minimum_size.x = larg - 40
	f_jogo.custom_minimum_size.x = larg - 40
	var x0 := (tela.x - larg) / 2
	var faixa := Rect2(x0, 0, larg, tela.y)
	# o que está em cima e na mesma faixa da tela limita o topo da ficha
	var topo := MARGEM
	for c in [coluna, botoes_topo, placa_zona]:
		var r: Rect2 = (c as Control).get_rect()
		if (c as Control).visible and r.intersects(faixa):
			topo = maxf(topo, r.end.y + MARGEM)
	var baixo := _topo_baixo(faixa) - MARGEM
	# altura do texto: inteiro se couber, senão rola
	f_rolagem.custom_minimum_size.y = 0
	var conteudo: float = (f_rolagem.get_child(0) as Control).get_combined_minimum_size().y
	f_rolagem.custom_minimum_size.y = conteudo
	ficha.reset_size()
	var sobra := (baixo - topo) - ficha.get_combined_minimum_size().y
	if sobra < 0:
		f_rolagem.custom_minimum_size.y = maxf(40, conteudo + sobra)
		ficha.reset_size()
	ficha.size = ficha.get_combined_minimum_size()
	ficha.position = Vector2(x0, maxf(topo, baixo - ficha.size.y))

## Topo do que fica embaixo (aviso, nome do item e barra) e dos botões de toque que cruzam a faixa da ficha.
func _topo_baixo(faixa: Rect2) -> float:
	var y := caixa_b.position.y
	for b in [btn_ver, btn_usar]:
		var r: Rect2 = (b as Control).get_rect()
		if (b as Control).visible and r.intersects(faixa):
			y = minf(y, r.position.y)
	return y

func fechar_ficha() -> void:
	ficha.visible = false
	ficha_aberta = false

func alternar_mapa() -> void:
	mapa_aberto = not mapa_aberto
	tela_mapa.visible = mapa_aberto
	if mapa_aberto:
		desenho_mapa.queue_redraw()

## Tecla M: o mapa de onde o Juca está e, ao lado (embaixo, em tela em pé), o mapa do pampa com os vizinhos.
func _desenhar_mapa() -> void:
	var tam := desenho_mapa.size
	var ar := Rect2(0, 0, tam.x * .57, tam.y - 34)
	var pampa := Rect2(tam.x * .57, 0, tam.x * .43, tam.y - 34)
	if tam.x < tam.y * 1.2:
		ar = Rect2(0, 0, tam.x, tam.y * .62)
		pampa = Rect2(0, tam.y * .62, tam.x, tam.y * .38 - 34)
	if jogo.lugares.ativo != "":
		_desenhar_mapa_lugar(ar)
	else:
		_desenhar_mapa_sitio(ar)
	_desenhar_pampa(pampa)
	var aviso := "Toque ou aperte M para voltar"
	var aw := fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	desenho_mapa.draw_string(fonte, Vector2((tam.x - aw) / 2, tam.y - 14), aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CREME)

## Mapa do pampa: a foto de cada lugar, os caminhos entre vizinhos, onde o Juca está e a festa de hoje.
var _fotos_pampa := {}   # guardadas: senão somem antes do desenho
func _desenhar_pampa(ar: Rect2) -> void:
	var c := desenho_mapa
	var info: Dictionary = jogo.lugares.INFO
	var passo := Vector2(minf((ar.size.x - 12) / 4.0, (ar.size.y - 50) / 3.0 * 1.35), 0)
	passo.y = passo.x / 1.35
	var foto := Vector2(passo.x * .86, passo.x * .86 * .5625)
	var o := ar.position + Vector2((ar.size.x - passo.x * 4) / 2, (ar.size.y - passo.y * 3) / 2 + 16)
	var meio := func(id: String) -> Vector2: return o + (Vector2(info[id].regiao) + Vector2(.5, .5)) * passo - Vector2(0, 9)
	var tit := "Mapa do pampa"
	c.draw_string(fonte_b, Vector2(ar.get_center().x - fonte_b.get_string_size(tit, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x / 2, o.y - 8), tit, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, OURO)
	for id in info:
		for v in jogo.lugares.LADOS[id].values():
			c.draw_line(meio.call(id), meio.call(v), Color("#D1B07A"), 7.0, true)
	var aqui: String = jogo.lugares.ativo if jogo.lugares.ativo != "" else "sitio"
	var festa: Dictionary = jogo.atividades.festas.de_dia(jogo.dia)
	for id in info:
		if not _fotos_pampa.has(id):
			_fotos_pampa[id] = load("res://assets/texturas/lugares/foto_%s.jpg" % id)
		var r := Rect2(meio.call(id) - foto / 2, foto)
		c.draw_rect(r.grow(4 if id == aqui else 2), OURO if id == aqui else MADEIRA)
		c.draw_texture_rect(_fotos_pampa[id], r, false)
		var tem_festa: bool = not festa.is_empty() and festa.lugar == id
		_etiqueta(Vector2(r.get_center().x, r.end.y + 7), info[id].curto + (": festa" if tem_festa else ""), id == aqui or tem_festa)

func _etiqueta(p: Vector2, texto: String, dourada := false) -> void:
	var w := fonte_b.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8
	desenho_mapa.draw_rect(Rect2(p - Vector2(w / 2, 9), Vector2(w, 18)), OURO if dourada else MADEIRA)
	desenho_mapa.draw_string(fonte_b, p + Vector2(4 - w / 2, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MADEIRA if dourada else CREME)

## Nome do vizinho em cada beirada do mapa (canto o, tamanho t, s pixels por metro). Devolve o espaço que ocupam.
func _saidas_no_mapa(o: Vector2, t: Vector2, s: float) -> Array:
	var r: Array = []
	for q in jogo.lugares.saidas():
		var nome: String = jogo.lugares.INFO[jogo.lugares.vizinho(q.lado)].curto
		var w := fonte_b.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24
		var p := o + Vector2(q.chega[0], q.chega[1]) * s
		var fora: Vector2 = {"norte": Vector2.UP, "sul": Vector2.DOWN, "leste": Vector2.RIGHT, "oeste": Vector2.LEFT}[q.lado]
		if fora.x != 0:
			p.x = o.x + (3 + w / 2 if fora.x < 0 else t.x - 3 - w / 2)
		else:
			p.y = o.y + (13 if fora.y < 0 else t.y - 13)
		var cx := Rect2(p - Vector2(w / 2, 10), Vector2(w, 20))
		desenho_mapa.draw_rect(cx, OURO)
		var b := Vector2(cx.position.x + 9 if q.lado != "leste" else cx.end.x - 9, p.y)
		var tr := Vector2(-fora.y, fora.x)
		desenho_mapa.draw_colored_polygon(PackedVector2Array([b + fora * 5, b - fora * 4 + tr * 5, b - fora * 4 - tr * 5]), MADEIRA)
		desenho_mapa.draw_string(fonte_b, Vector2(cx.position.x + (18 if q.lado != "leste" else 6), p.y + 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MADEIRA)
		r.append(cx)
	return r

func _desenhar_mapa_sitio(ar: Rect2) -> void:
	var m: Dictionary = jogo.mapa
	var prop := float(m.altura) / float(m.largura)
	var W := minf(ar.size.x * .94, (ar.size.y - 24) / prop)
	var H := W * prop
	var o := ar.position + Vector2((ar.size.x - W) / 2, (ar.size.y - H) / 2)
	var s := W / float(m.largura)
	var c := desenho_mapa
	c.draw_rect(Rect2(o - Vector2(4, 4), Vector2(W + 8, H + 8)), MADEIRA)
	_foto_mapa = load("res://assets/texturas/chao.png")   # guardada: senão some antes do desenho (mapa branco)
	c.draw_texture_rect(_foto_mapa, Rect2(o, Vector2(W, H)), false)
	for b in m.buildings:
		c.draw_rect(Rect2(o + Vector2(b.x, b.z) * s, Vector2(b.w, b.d) * s), Color(b.telhado, .85))
	if m.get("pond") != null:
		var p: Dictionary = m.pond
		var pts := PackedVector2Array()
		for i in 48:
			var a := i / 48.0 * TAU
			pts.append(o + Vector2(p.x + cos(a) * p.rx, p.y + sin(a) * p.ry) * s)
		c.draw_colored_polygon(pts, Color("#36758F"))
	var rio := PackedVector2Array()
	for q in m.river:
		rio.append(o + Vector2(clampf(q[0], 0, m.largura), clampf(q[1], 0, m.altura)) * s)
	c.draw_polyline(rio, Color("#458095"), 2.1 * s, true)
	var f := fonte_b
	for z in m.zones:
		var nome: String = z.nome
		if nome.contains("Casinha") or nome.contains("Bancada") or nome.contains("Poço") or nome.contains("Caixa") or nome.contains("Cocho") or nome.contains("Depósito") or nome.contains("Saída") or nome.contains("Capão") or nome.contains("Primeiro"):
			continue
		var r: Array = z.ret
		var centro := o + Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0) * s
		var tw := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12
		c.draw_rect(Rect2(centro - Vector2(tw / 2, 11), Vector2(tw, 20)), Color(74 / 255.0, 47 / 255.0, 28 / 255.0, .88))
		c.draw_string(f, centro + Vector2(-tw / 2 + 6, 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CREME)
	var pj: Array = jogo.interiores.posicao_salva()   # lá dentro: marca a porta
	c.draw_arc(o + Vector2(pj[0], pj[1]) * s, 14, 0, TAU, 32, OURO, 4, true)
	_saidas_no_mapa(o, Vector2(W, H), s)

## Mapa da Vila e dos outros lugares: a foto de cima e o nome de cada porta e ponto.
var _foto_mapa: Texture2D
func _desenhar_mapa_lugar(ar: Rect2) -> void:
	var l: Dictionary = jogo.lugares.d
	var c := desenho_mapa
	var prop := float(l.altura) / float(l.largura)
	var W := minf(ar.size.x * .94, (ar.size.y - 60) / prop)
	var H := W * prop
	var o := ar.position + Vector2((ar.size.x - W) / 2, (ar.size.y - H) / 2 + 16)
	var s := W / float(l.largura)
	c.draw_rect(Rect2(o - Vector2(4, 4), Vector2(W + 8, H + 8)), MADEIRA)
	_foto_mapa = load("res://assets/texturas/lugares/mapa_%s.jpg" % l.id)   # guardada: senão some antes do desenho
	c.draw_texture_rect(_foto_mapa, Rect2(o, Vector2(W, H)), false)
	var nomes: Array = []
	for p in l.portas:
		nomes.append([SalasLugares.SALAS.get(p.id, Mina.INFO).nome, p.x, p.z - 2.2])
	for q in l.coisas:
		if not q.acao.begins_with("sair:") and (q.acao != "" or l.portas.is_empty()):
			nomes.append([q.nome, q.x, q.z])
	var postos: Array = _saidas_no_mapa(o, Vector2(W, H), s)
	for n in nomes:
		var w := fonte_b.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 5
		var r := Rect2(o + Vector2(n[1], n[2]) * s - Vector2(w / 2, 10), Vector2(w, 18))
		r.position.x = clampf(r.position.x, o.x + 2, o.x + W - w - 2)
		r.position.y = clampf(r.position.y, o.y + 2, o.y + H - 21)
		# nome em cima de outro nome: desce até achar lugar
		while postos.any(func(z): return z.intersects(r.grow(1))):
			r.position.y += 4
		postos.append(r)
		c.draw_rect(r, Color(MADEIRA, .88))
		c.draw_string(fonte_b, r.position + Vector2(2.5, 14), n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREME)
	var pj: Array = jogo.interiores.posicao_salva()
	c.draw_arc(o + (Vector2(pj[0], pj[1]) - jogo.lugares.origem) * s, 13, 0, TAU, 32, OURO, 4, true)
	var tw := fonte_b.get_string_size(l.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	c.draw_string(fonte_b, Vector2(ar.get_center().x - tw / 2, o.y - 12), l.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, OURO)

# ---------------------------------------------------------------- barra de itens
func _criar_barra() -> void:
	caixa_b = VBoxContainer.new()
	caixa_b.add_theme_constant_override("separation", 4)
	caixa_b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 10)
	caixa_b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa_b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caixa_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(caixa_b)
	placa_aviso = _placa(caixa_b, 6)
	placa_aviso.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lbl_aviso = _lbl("", 15)
	lbl_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placa_aviso.add_child(lbl_aviso)
	placa_aviso.modulate.a = 0
	lbl_item = _lbl("", 14, true)
	lbl_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_item.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04))
	lbl_item.add_theme_constant_override("outline_size", 5)
	caixa_b.add_child(lbl_item)
	var barra := _placa(caixa_b, 4)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hb := GridContainer.new(); hb.add_theme_constant_override("h_separation", 4); hb.add_theme_constant_override("v_separation", 4); barra.add_child(hb)
	grade_barra = hb
	hb.columns = 10 if raiz.size.x >= 700.0 else 5   # celular em pé: duas fileiras de 5, ícones maiores
	var tam := 56 if toque else 60
	for i in jogo.mochila.size():
		var pv := Panel.new()
		pv.custom_minimum_size = Vector2(tam, tam)
		pv.mouse_filter = Control.MOUSE_FILTER_STOP
		pv.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: jogo.escolher(i))
		hb.add_child(pv)
		var ic := TextureRect.new()
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 3; ic.offset_top = 3; ic.offset_right = -3; ic.offset_bottom = -3
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv.add_child(ic)
		var num := _lbl(str((i + 1) % 10), 11)
		num.position = Vector2(4, -2)
		num.add_theme_color_override("font_color", Color(CREME, .55))
		pv.add_child(num)
		var qt := _lbl("", 14, true)
		qt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		qt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		qt.grow_vertical = Control.GROW_DIRECTION_BEGIN
		qt.offset_right = -4; qt.offset_bottom = 2
		qt.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04))
		qt.add_theme_constant_override("outline_size", 4)
		pv.add_child(qt)
		var ag := ColorRect.new()
		ag.color = Color("#6fc3e8")
		ag.position = Vector2(6, tam - 8)
		ag.size = Vector2(tam - 12, 4)
		ag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv.add_child(ag)
		vagas.append({"painel": pv, "icone": ic, "qtd": qt, "agua": ag})

func _estilo_vaga(escolhida: bool) -> StyleBox:
	return EstiloUi.caixa("ouro" if escolhida else "escuro", 0, 0)

func atualizar_barra() -> void:
	if vagas.is_empty():
		return
	var tam: float = vagas[0].painel.custom_minimum_size.x
	for i in vagas.size():
		var v: Dictionary = vagas[i]
		var it = jogo.mochila[i]
		v.painel.add_theme_stylebox_override("panel", _estilo_vaga(i == jogo.sel))
		v.painel.pivot_offset = v.painel.custom_minimum_size / 2
		var alvo := Vector2.ONE * (1.1 if i == jogo.sel else 1.0)
		if v.painel.scale != alvo:   # a vaga escolhida "salta" um pouquinho
			var tv := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tv.tween_property(v.painel, "scale", alvo, .14)
		v.icone.texture = icone(it.id) if it != null else null
		v.qtd.text = str(it.n) if it != null and it.n > 1 else ""
		if it != null and Itens.NIVEIS.has(it.id) and jogo.nivel_ferr(it.id) >= 2:
			v.qtd.text = "aço"
		v.qtd.add_theme_color_override("font_color", OURO if v.qtd.text == "aço" else CREME)
		v.agua.visible = it != null and it.id == "balde"
		if v.agua.visible:
			v.agua.size.x = (tam - 12) * clampf(float(jogo.balde_agua) / jogo.agua_max(), 0, 1)
	var s = jogo.mochila[jogo.sel]
	if s == null:
		lbl_item.text = ""
	else:
		if s.id == "balde":   # só o nome e o estado (quanta água); nada de explicação
			lbl_item.text = "%s: %d de %d regadas" % [jogo.nome_item(s.id), jogo.balde_agua, jogo.agua_max()]
		else:
			lbl_item.text = jogo.nome_item(s.id)

## Modo de teste: mostra o que é só de bastidor (Liberar tudo, metas). Fica ligado no editor,
## nos testes sem tela, na web com `?teste` no endereço, no Windows/Linux com `--teste` e
## no executável de teste (preset "Windows teste", que exporta com a marca "teste").
func modo_teste() -> bool:
	if OS.has_feature("editor") or OS.has_feature("teste") or "--teste" in OS.get_cmdline_user_args() or "--teste" in OS.get_cmdline_args():
		return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('teste')"))
	return false

## Paiol: ícone e quantidade de cada material que o Juca tem.
func atualizar_materiais() -> void:
	if paiol == null:
		return
	for c in paiol.get_children():
		paiol.remove_child(c)
		c.queue_free()
	for id in ["lenha", "pedra", "tabua", "prego", "corda", "trato", "embalagem"]:
		var n: int = jogo.contar(id)
		if n <= 0:
			continue
		var ic := TextureRect.new()
		ic.texture = icone(id)
		ic.custom_minimum_size = Vector2(24, 24)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.tooltip_text = Itens.nome(id)
		paiol.add_child(ic)
		paiol.add_child(_lbl(str(n), 14, true))

## O aviso passa para cima de qualquer janela (senão some atrás dela e sobra uma borda).
func _subir_aviso() -> void:
	var cx := VBoxContainer.new()
	cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cx.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 126)
	cx.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cx.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aviso_cx = cx
	placa_aviso.get_parent().remove_child(placa_aviso)
	cx.add_child(placa_aviso)
	raiz.add_child(cx)

## Liga o marcador às metas de hoje; só refaz as linhas quando algo muda.
func _atualizar_metas() -> void:
	var linhas: Array = []
	var chave := ""
	for m in jogo.metas.hoje:
		var t: String = "%s (%d/%d)" % [m.texto, m.prog, m.alvo] if int(m.alvo) > 1 else str(m.texto)
		linhas.append([t, bool(m.pago)])
		chave += "%s|%s;" % [t, m.pago]
	if chave != _chave_metas:
		_chave_metas = chave
		definir_metas(linhas)

## Marcador das metas do dia. linhas: [[texto, feita]]; vazio esconde o marcador.
func definir_metas(linhas: Array) -> void:
	for c in metas_linhas.get_children():
		metas_linhas.remove_child(c)
		c.queue_free()
	for l in linhas:
		var t := _lbl(("✔ " if l[1] else "• ") + l[0], 14)
		t.add_theme_color_override("font_color", Color("#9fd68a") if l[1] else CREME)
		metas_linhas.add_child(t)
	var feitas := 0
	for l in linhas:
		if l[1]: feitas += 1
	_metas_resumo = "%d/%d" % [feitas, linhas.size()]
	_metas_texto()
	marcador_metas.visible = modo_teste() and not linhas.is_empty()   # metas são dicas: só no modo de teste

func metas_alternar() -> void:
	metas_linhas.visible = not metas_linhas.visible
	_metas_texto()
	marcador_metas.reset_size()

func _metas_texto() -> void:
	btn_metas.text = "Metas do dia  %s  %s" % [_metas_resumo, "−" if metas_linhas.visible else "+"]

func _process(delta: float) -> void:
	if jogo != null and not painel_aberto:
		_tempo_jogo += delta

func aviso(t: String) -> void:
	if tela_inicial_aberta:   # atrás do menu inicial não: fica guardado até entrar no jogo
		aviso_pendente = t
		return
	# com janela aberta o aviso vai para o alto, entre a coluna da esquerda e os botões, e não cobre a janela
	var larg_max := raiz.size.x - 60.0
	if painel_aberto:
		var izq := 12.0
		var der := raiz.size.x - 12.0
		if coluna.visible:   # a coluna pode ainda não ter o tamanho final: olha o fim de cada caixa dela
			var fim := coluna.get_global_rect().end.x
			for cx in coluna.get_children():
				if cx is Control and (cx as Control).visible:
					fim = maxf(fim, (cx as Control).get_global_rect().end.x)
			izq = fim + 12.0
		if botoes_topo.visible:
			der = botoes_topo.get_rect().position.x - 12.0
		if der - izq < 260.0:
			izq = 12.0
			der = raiz.size.x - 12.0
			if _compacto():
				der -= 56.0   # deixa livre o × da janela
		aviso_cx.set_anchors_preset(Control.PRESET_TOP_LEFT, false)   # âncoras no canto e margens em números: a posição não depende do tamanho anterior
		aviso_cx.grow_horizontal = Control.GROW_DIRECTION_END
		aviso_cx.grow_vertical = Control.GROW_DIRECTION_END
		aviso_cx.custom_minimum_size.x = der - izq
		aviso_cx.offset_left = izq
		aviso_cx.offset_top = 8.0
		aviso_cx.offset_right = der
		aviso_cx.offset_bottom = 8.0
		larg_max = der - izq - 36.0
	else:
		aviso_cx.custom_minimum_size.x = 0.0
		aviso_cx.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 126)
		aviso_cx.grow_vertical = Control.GROW_DIRECTION_BEGIN
		aviso_cx.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var larg_t := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0
	lbl_aviso.custom_minimum_size.x = minf(larg_t, larg_max)
	lbl_aviso.text = t
	if tw_aviso:
		tw_aviso.kill()
	placa_aviso.modulate.a = 0
	placa_aviso.pivot_offset = placa_aviso.size / 2
	placa_aviso.scale = Vector2(.92, .92)
	tw_aviso = create_tween()   # entra crescendo e some devagar
	tw_aviso.set_parallel(true)
	tw_aviso.tween_property(placa_aviso, "modulate:a", 1.0, .12)
	tw_aviso.tween_property(placa_aviso, "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_aviso.chain().tween_interval(3.0)
	tw_aviso.chain().tween_property(placa_aviso, "modulate:a", 0.0, .5)

# ---------------------------------------------------------------- ícones (renderizados uma vez)
func icone(id: String) -> Texture2D:
	id = ItensErva.base(id)   # as versões de qualidade da erva têm o mesmo desenho
	# ferramenta melhorada tem ícone próprio por nível: machado_2, picareta_2, picareta_3
	var chave := id
	if Itens.NIVEIS.has(id) and jogo.nivel_ferr(id) > 1:
		chave = "%s_%d" % [id, jogo.nivel_ferr(id)]
	if icones.has(chave):
		return icones[chave]
	# ícone pintado (Gemini) em assets/icones/<id>.png; sem ele, renderiza o modelo 3D
	var arq := "res://assets/icones/%s.png" % chave
	if not ResourceLoader.exists(arq):
		chave = id
		arq = "res://assets/icones/%s.png" % id
	if ResourceLoader.exists(arq):
		icones[chave] = load(arq) as Texture2D
		return icones[chave]
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cena := Node3D.new()
	vp.add_child(cena)
	var modelo := Node3D.new()
	cena.add_child(modelo)
	_modelo_icone(modelo, id)
	var caixa_a := AABB()
	var primeiro := true
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = (mi as Node3D).transform
		var p := (mi as Node3D).get_parent()
		while p != modelo and p != null:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		t = modelo.transform * t
		var bb: AABB = t * (mi as MeshInstance3D).mesh.get_aabb()
		caixa_a = bb if primeiro else caixa_a.merge(bb)
		primeiro = false
	var c := caixa_a.get_center()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(caixa_a.size.length() * .82, .1)
	cena.add_child(cam)
	var peca := id.begins_with("decor_")   # peças de decoração: luz mais marcada, para mostrar o volume
	cam.look_at_from_position(c + (Vector3(.8, .6, 1.0) if peca else Vector3(.55, .7, 1.0)).normalized() * 10.0, c)
	var sol := DirectionalLight3D.new()
	cena.add_child(sol)
	sol.look_at_from_position(c + (Vector3(1.4, 1.1, .5) if peca else Vector3(.6, 1.2, .9)), c)
	sol.light_energy = 1.7 if peca else .9
	if peca:
		var luz2 := DirectionalLight3D.new()   # contraluz quente que desenha a borda
		cena.add_child(luz2)
		luz2.look_at_from_position(c + Vector3(-1.2, .8, -1.0), c)
		luz2.light_color = Color("#ffd9a0")
		luz2.light_energy = .6
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = .32 if peca else .55
	amb.environment = env
	cena.add_child(amb)
	icones[id] = vp.get_texture()
	return icones[id]

func _modelo_icone(n: Node3D, id: String) -> void:
	if IconesErva.montar(n, id, jogo):
		return
	if id == "bicho_gato":
		var og: Node3D = jogo.gato_patos._modelo_gato()
		og.rotation.y = -.6
		og.scale = Vector3.ONE * 1.4
		n.add_child(og)
		return
	if id.begins_with("bicho_"):
		var tipo_b := id.substr(6)
		var o: Node3D = jogo._cena(jogo.CENAS_ANIMAIS[tipo_b])
		jogo.BICHOS.pintar(o, tipo_b, jogo.BICHOS.PELAGENS.get(tipo_b, [""])[0])
		o.rotation.y = -.5
		n.add_child(o)
		return
	if id.begins_with("decor_"):
		jogo.decoracao._modelo(id.substr(6), n, 0.0, 0.0, -30.0, "fora")
		return
	if id.begins_with("obra_"):
		# construção do jeito que vai ficar (o campo do sul usa a ponte de enfeite)
		var oid := id.substr(5)
		var glb := "res://assets/modelos/sitio/ponte.glb"
		if oid != "campo" and oid != "irrigacao":
			var nv: int = mini(jogo.obras.nivel(oid) + 1, Itens.AMPLIACOES[oid].size() + 1)
			glb = "res://assets/modelos/sitio/%s_n%d.glb" % [oid, nv]
			if oid == "ervateira" and not jogo.obras.feitos.has(oid):
				glb = "res://assets/modelos/sitio/ervateira_ok.glb"
		var ob := (load(glb) as PackedScene).instantiate() as Node3D
		ob.rotation.y = -.5
		n.add_child(ob)
		return
	if id == "pilas":
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = .5; cm.bottom_radius = .5; cm.height = .12
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#e2b23c"); mt.metallic = .6; mt.roughness = .4
		mi.mesh = cm; mi.material_override = mt; mi.rotation.x = 1.1
		n.add_child(mi)
		return
	if id == "achado":
		# objeto perdido do delegado: um medalhão de ouro
		var disco := CylinderMesh.new(); disco.top_radius = .3; disco.bottom_radius = .3; disco.height = .08
		_peca(n, disco, Color("#e8b93a"), Vector3(0, .34, 0), Vector3.ONE, Vector3(1.25, 0, 0))
		var pedra := SphereMesh.new(); pedra.radius = .11; pedra.height = .14
		_peca(n, pedra, Color("#b8322c"), Vector3(0, .36, .05))
		return
	var tipo: String = Itens.ITENS[id].tipo
	match tipo:
		"comida", "remedio":
			_comida(n, id)
		"ferramenta" when jogo.GLB_ITEM.has(id):
			var ob := (load(jogo.GLB_ITEM[id]) as PackedScene).instantiate() as Node3D
			# a cuia e o balde de pé; tesoura, foice e vara vêm com o cabo no Z: deitam na diagonal
			ob.rotation = {"cuia": Vector3(0, -.5, 0), "balde": Vector3(0, -.5, PI / 2)}.get(id, Vector3(-PI / 2, 0, -.8))
			n.add_child(ob)
		"ferramenta":
			if kit_ferr == null:
				kit_ferr = (load("res://assets/modelos/ferramentas/ferramentas.glb") as PackedScene).instantiate()
			var nome: String = {"pa": "Pa", "balde": "Balde", "machado": "Machado", "picareta": "Picareta"}.get(id, "Martelo")
			var src := kit_ferr.find_child(nome, true, false) as MeshInstance3D
			var mi := MeshInstance3D.new()
			mi.mesh = src.mesh
			for k in src.get_surface_override_material_count():
				mi.set_surface_override_material(k, src.get_surface_override_material(k))
			mi.rotation = Vector3.ZERO if id == "balde" else Vector3(0, 0, -0.5)
			n.add_child(mi)
		"material" when id == "trato":
			_saco(n, Color("#a9b56a"), Color("#7d8a45"))
			var palha := MeshInstance3D.new()
			var pm := BoxMesh.new(); pm.size = Vector3(.22, .1, .22)
			palha.mesh = pm
			palha.material_override = _mat(Color("#e2c068"))
			palha.position.y = .56
			palha.rotation.y = .6
			n.add_child(palha)
		"racao":
			# a porção: um montinho de trato numa gamela de madeira
			var gm := CylinderMesh.new(); gm.top_radius = .42; gm.bottom_radius = .32; gm.height = .22
			_peca(n, gm, Color("#8a6040"), Vector3(0, .11, 0))
			var mm := SphereMesh.new(); mm.radius = .36; mm.height = .4
			_peca(n, mm, Color("#e2c068"), Vector3(0, .24, 0), Vector3(1, .6, 1))
			var gr := SphereMesh.new(); gr.radius = .07; gr.height = .14
			for k in 4:
				_peca(n, gr, Color("#c99a3c"), Vector3(cos(k * 1.7) * .18, .36, sin(k * 1.7) * .18))
		"material":
			if kit_rec == null:
				kit_rec = (load("res://assets/modelos/conserto/recursos.glb") as PackedScene).instantiate()
			var nome: String = {"lenha": "Lenha", "pedra": "Pedra", "tabua": "Tabua", "prego": "Prego", "corda": "Corda"}[id]
			var src := kit_rec.find_child(nome, true, false) as MeshInstance3D
			var mi := MeshInstance3D.new()
			mi.mesh = src.mesh
			mi.rotation = Vector3(0, .5, 0)
			n.add_child(mi)
		"colheita":
			_fruto(n, id)
		"produto":
			_produto(n, id)
		"semente":
			_saco(n, Color("#c9a26b"), Color("#9c7646"))
			var f := Node3D.new()
			f.position = Vector3(.12, .25, .3)
			f.scale = Vector3.ONE * .55
			n.add_child(f)
			_fruto(f, Itens.CULTURAS[Itens.ITENS[id].cultura].item)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1
	return m

func _peca(n: Node3D, malha: Mesh, cor: Color, pos: Vector3, esc: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat(cor)
	mi.position = pos
	mi.scale = esc
	mi.rotation = rot
	n.add_child(mi)
	return mi

func _saco(n: Node3D, cor: Color, cor_boca: Color) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = .2; cm.bottom_radius = .26; cm.height = .46
	_peca(n, cm, cor, Vector3(0, .23, 0))
	var bm := CylinderMesh.new()
	bm.top_radius = .14; bm.bottom_radius = .2; bm.height = .08
	_peca(n, bm, cor_boca, Vector3(0, .5, 0))

## Produtos dos bichos (ícone e marca em cima do bicho), de formas simples.
func _produto(n: Node3D, id: String) -> void:
	var esf := SphereMesh.new(); esf.radius = .5; esf.height = 1.0
	match id:
		"ferro", "carvao", "quartzo", "prata", "ametista", "ouro", "opala", "fossil":
			var cs: Array = {"ferro": ["#5a3b32", "#9aa6b8"], "carvao": ["#1c1b20", "#4a4c5a"], "quartzo": ["#8a8580", "#f2f0ea"], "prata": ["#454851", "#e2e6ee"],
				"ametista": ["#4a4252", "#a45be8"], "ouro": ["#3d352c", "#ffc21a"], "opala": ["#6a6672", "#9ff0e0"], "fossil": ["#6f6658", "#e0d6bf"]}[id]
			_peca(n, esf, Color(cs[0]), Vector3(0, .2, 0), Vector3(.85, .42, .66))
			for k in 3:
				var cr := BoxMesh.new(); cr.size = Vector3(.16, .42, .16)
				_peca(n, cr, Color(cs[1]), Vector3(-.2 + k * .2, .42, .02 * k), Vector3.ONE, Vector3(.1 * k, k, -.3 + .3 * k))
		"argila":
			_peca(n, esf, Color("#b46f4c"), Vector3(0, .22, 0), Vector3(.85, .46, .7))
			_peca(n, esf, Color("#c9825c"), Vector3(.14, .38, .04), Vector3(.4, .22, .36))
		"cobre":
			_peca(n, esf, Color("#5d544d"), Vector3(0, .2, 0), Vector3(.8, .4, .62))
			for k in 3:
				var cr := BoxMesh.new(); cr.size = Vector3(.14, .4, .14)
				_peca(n, cr, Color("#d9803f") if k != 1 else Color("#4fb596"), Vector3(-.18 + k * .18, .42, .02 * k), Vector3.ONE, Vector3(.1 * k, k, -.3 + .3 * k))
		"ovo":
			_peca(n, esf, Color("#f1e2c4"), Vector3(0, .3, 0), Vector3(.42, .56, .42))
		"leite":
			var corpo := CylinderMesh.new(); corpo.top_radius = .15; corpo.bottom_radius = .17; corpo.height = .42
			_peca(n, corpo, Color("#f7f4ec"), Vector3(0, .21, 0))
			var ombro := CylinderMesh.new(); ombro.top_radius = .07; ombro.bottom_radius = .15; ombro.height = .14
			_peca(n, ombro, Color("#f7f4ec"), Vector3(0, .49, 0))
			var tampa := CylinderMesh.new(); tampa.top_radius = .08; tampa.bottom_radius = .08; tampa.height = .07
			_peca(n, tampa, Color("#3f7fb8"), Vector3(0, .59, 0))
			var rot := CylinderMesh.new(); rot.top_radius = .172; rot.bottom_radius = .172; rot.height = .12
			_peca(n, rot, Color("#3f7fb8"), Vector3(0, .2, 0))
		"la":
			_peca(n, esf, Color("#f3ecdc"), Vector3(0, .3, 0), Vector3(.6, .6, .6))
			var anel := TorusMesh.new(); anel.inner_radius = .29; anel.outer_radius = .33
			_peca(n, anel, Color("#d9ccb0"), Vector3(0, .3, 0), Vector3.ONE, Vector3(.5, 0, .3))
			_peca(n, anel, Color("#d9ccb0"), Vector3(0, .3, 0), Vector3.ONE, Vector3(-.4, .8, 1.2))
			var fio := CylinderMesh.new(); fio.top_radius = .02; fio.bottom_radius = .02; fio.height = .35
			_peca(n, fio, Color("#e7dcc4"), Vector3(.3, .06, .1), Vector3.ONE, Vector3(0, 0, 1.3))
		"ovo_pato":
			_peca(n, esf, Color("#e7efe3"), Vector3(0, .3, 0), Vector3(.46, .6, .46))
		"mel":
			var pote := CylinderMesh.new(); pote.top_radius = .17; pote.bottom_radius = .17; pote.height = .36
			_peca(n, pote, Color("#e0952a"), Vector3(0, .18, 0))
			var tp := CylinderMesh.new(); tp.top_radius = .18; tp.bottom_radius = .18; tp.height = .08
			_peca(n, tp, Color("#7a5a38"), Vector3(0, .4, 0))
			var rot2 := CylinderMesh.new(); rot2.top_radius = .172; rot2.bottom_radius = .172; rot2.height = .14
			_peca(n, rot2, Color("#f3e7c4"), Vector3(0, .18, 0))
		"cogumelo":
			var pe := CylinderMesh.new(); pe.top_radius = .08; pe.bottom_radius = .11; pe.height = .3
			_peca(n, pe, Color("#efe4cc"), Vector3(0, .15, 0))
			_peca(n, esf, Color("#a0583a"), Vector3(0, .32, 0), Vector3(.5, .26, .5))
			for k in 3:
				var a := k * 2.1
				_peca(n, esf, Color("#f3e9d2"), Vector3(cos(a) * .12, .42, sin(a) * .12), Vector3(.06, .03, .06))

		"pinhao":
			for k in 5:
				var a := k * 1.35
				_peca(n, esf, Color(["#8a4526", "#a1552f", "#7a3a20"][k % 3]), Vector3(cos(a) * .16, .14 + (k % 2) * .1, sin(a) * .13), Vector3(.17, .38, .17), Vector3(.5 * sin(a), 0, .9 * cos(a)))
		"marcela", "erva":
			var haste := CylinderMesh.new(); haste.top_radius = .015; haste.bottom_radius = .02; haste.height = .6
			for k in 7:
				var a := k * .9
				var t := Vector3(cos(a) * .14, .62, sin(a) * .14)
				_peca(n, haste, Color("#6f8f3a"), Vector3(t.x * .5, .3, t.z * .5), Vector3.ONE, Vector3(sin(a) * .25, 0, -cos(a) * .25))
				if id == "marcela":
					_peca(n, esf, Color("#f0c53a" if k % 2 == 0 else "#dba92c"), t, Vector3(.17, .12, .17))
				else:
					_peca(n, esf, Color("#4f8a35" if k % 2 == 0 else "#3e7429"), t - Vector3(0, .06 * (k % 3), 0), Vector3(.24, .1, .15), Vector3(0, a, .4))
			var laco := TorusMesh.new(); laco.inner_radius = .05; laco.outer_radius = .09
			_peca(n, laco, Color("#c99a5a"), Vector3(0, .2, 0))
		"concha":
			# leque: gomos que abrem a partir da base
			for k in 9:
				var a := (k - 4) * .27
				_peca(n, esf, Color("#f3cfae" if k % 2 == 0 else "#dd9d78"), Vector3(sin(a) * .26, .08 + cos(a) * .3, 0), Vector3(.13, .52, .2), Vector3(0, 0, -a))
			_peca(n, esf, Color("#c98463"), Vector3(0, .06, 0), Vector3(.2, .12, .2))
		"tainha", "dourado", "lambari", "jundia", "traira":
			var cor := Color({"tainha": "#9fb1bd", "dourado": "#e6a92f", "lambari": "#c7cfcb", "jundia": "#6e6a55", "traira": "#5d5a3c"}[id])
			var g: float = {"lambari": .75, "dourado": 1.1}.get(id, 1.0)
			var p := Node3D.new()
			p.rotation = Vector3(0, 0, .35)
			p.scale = Vector3(g, 1.0, 1.0)
			n.add_child(p)
			_peca(p, esf, cor, Vector3(0, .3, 0), Vector3(.95, .36, .22))
			_peca(p, esf, cor.lightened(.45), Vector3(.02, .24, .01), Vector3(.8, .22, .215))
			var cauda := PrismMesh.new(); cauda.size = Vector3(.36, .26, .05)
			_peca(p, cauda, cor.darkened(.2), Vector3(-.54, .3, 0), Vector3.ONE, Vector3(0, 0, -PI / 2))
			var nad := PrismMesh.new(); nad.size = Vector3(.3, .16, .04)
			_peca(p, nad, cor.darkened(.25), Vector3(-.04, .52, 0))
			_peca(p, esf, Color("#1d1a16"), Vector3(.33, .35, .09), Vector3(.06, .06, .05))

## Pão, cuca, rapadura, chá, fortificante e remédio (ícones da barra e das lojas).
func _comida(n: Node3D, id: String) -> void:
	var esf := SphereMesh.new(); esf.radius = .5; esf.height = 1.0
	var cx := BoxMesh.new(); cx.size = Vector3.ONE
	var cil := CylinderMesh.new(); cil.top_radius = .5; cil.bottom_radius = .5; cil.height = 1.0
	match id:
		"pao":
			_peca(n, esf, Color("#c98338"), Vector3(0, .2, 0), Vector3(1.0, .44, .5))
			for k in 3:
				_peca(n, esf, Color("#f0cf94"), Vector3(-.25 + k * .25, .39, 0), Vector3(.07, .06, .34), Vector3(0, .5, 0))
		"cuca":
			_peca(n, cx, Color("#d8973f"), Vector3(0, .14, 0), Vector3(.95, .28, .6))
			_peca(n, cx, Color("#f1d9a0"), Vector3(0, .3, 0), Vector3(.92, .07, .57))
			for k in 11:
				_peca(n, esf, Color("#5a2550" if k % 3 != 0 else "#f7e7bd"), Vector3(-.38 + (k % 4) * .25, .35, -.18 + (k / 4) * .18), Vector3(.12, .1, .12))
		"rapadura":
			_peca(n, cx, Color("#8a4f22"), Vector3(0, .13, 0), Vector3(.75, .26, .5))
			_peca(n, cx, Color("#a5652f"), Vector3(.08, .38, .02), Vector3(.62, .24, .44), Vector3(0, .35, 0))
			_peca(n, cx, Color("#ead9b0"), Vector3(0, .13, 0), Vector3(.2, .27, .515))
		"cha":
			_peca(n, cil, Color("#f4efe3"), Vector3(0, .25, 0), Vector3(.55, .48, .55))
			_peca(n, cil, Color("#c98a2b"), Vector3(0, .485, 0), Vector3(.47, .03, .47))
			var asa := TorusMesh.new(); asa.inner_radius = .1; asa.outer_radius = .16
			_peca(n, asa, Color("#f4efe3"), Vector3(.33, .26, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
			_peca(n, cil, Color("#e9e0cc"), Vector3(0, .02, 0), Vector3(.9, .05, .9))
			for k in 3:
				_peca(n, esf, Color("#f0c53a"), Vector3(cos(k * 2.1) * .1, .51, sin(k * 2.1) * .1), Vector3(.1, .05, .1))
		"fortificante", "remedio":
			var forte := id == "fortificante"
			_peca(n, cil, Color("#7a3b1c" if forte else "#e9eef0"), Vector3(0, .28, 0), Vector3(.42, .54, .42))
			_peca(n, esf, Color("#7a3b1c" if forte else "#e9eef0"), Vector3(0, .55, 0), Vector3(.42, .22, .42))
			_peca(n, cil, Color("#7a3b1c" if forte else "#e9eef0"), Vector3(0, .68, 0), Vector3(.17, .16, .17))
			_peca(n, cil, Color("#d8b25a" if forte else "#c23b34"), Vector3(0, .8, 0), Vector3(.22, .12, .22))
			_peca(n, cil, Color("#f3e4bd" if forte else "#3f8f63"), Vector3(0, .28, 0), Vector3(.43, .28, .43))
			var cor := Color("#c23b34") if forte else Color("#ffffff")
			_peca(n, cx, cor, Vector3(.1, .28, .19), Vector3(.18, .06, .04), Vector3(0, .5, 0))
			_peca(n, cx, cor, Vector3(.1, .28, .19), Vector3(.06, .18, .04), Vector3(0, .5, 0))

func _fruto(n: Node3D, id: String) -> void:
	match id:
		"cenoura":
			var c := Node3D.new()
			c.rotation = Vector3(0, 0, -1.2)
			c.position.y = .1
			n.add_child(c)
			jogo.roca.montar_cultura(c, "cenoura", 2)
		"trigo":
			var c := Node3D.new()
			c.rotation = Vector3(0, 0, -.5)
			c.scale = Vector3.ONE * 1.2
			n.add_child(c)
			jogo.roca.montar_cultura(c, "trigo", 2)
		"uva":
			var mi := MeshInstance3D.new()
			mi.mesh = load("res://assets/malhas/malha_grapes.res")
			mi.scale = Vector3.ONE * 1.4
			var mu := (load("res://assets/materiais/mat_bancafeira_apple.tres") as Material).duplicate() as StandardMaterial3D
			mu.albedo_color = Color(.55, .38, .75)
			mi.material_override = mu
			n.add_child(mi)
		"batata_doce":
			for k in 2:
				var mb := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = .2; sm.height = .4
				mb.mesh = sm
				mb.scale = Vector3(1.5, .8, .9)
				mb.position = Vector3(0, .15 + k * .0, (k - .5) * .3)
				mb.material_override = _mat(Color("#8d3a8f"))
				n.add_child(mb)
		"erva_cancheada":
			for k in 3:
				var me := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = .16; sp.height = .22
				me.mesh = sp
				me.position = Vector3((k - 1) * .16, .12 + (k % 2) * .08, 0)
				me.material_override = _mat(Color("#5f8f3a"))
				n.add_child(me)
		"milho", "abobora", "tomate", "morango":
			var mi := MeshInstance3D.new()
			mi.mesh = load("res://assets/malhas/malha_%s.res" % {"milho": "corn", "abobora": "pumpkin", "tomate": "tomato", "morango": "strawberry"}[id])
			if id == "tomate" or id == "morango":
				mi.scale = Vector3.ONE * 2.2
			mi.material_override = load("res://assets/materiais/mat_bancafeira_apple.tres")
			n.add_child(mi)

# ---------------------------------------------------------------- painéis
func _limpar_painel(titulo: String) -> void:
	larg_painel = 560.0
	painel_com_pessoa = false
	for c in p_corpo.get_children() + p_rodape.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	p_titulo.text = titulo
	ilustra.tipo = IlustraUi.tipo_de(titulo)
	if not painel.visible:   # janela abre com um fade curto
		if tw_aviso:   # o aviso que estava na tela some: não fica por cima da janela nova
			tw_aviso.kill()
		placa_aviso.modulate.a = 0
		Som.tocar("painel_abre", -6.0)
		painel.modulate.a = 0
		create_tween().tween_property(painel, "modulate:a", 1.0, .15)
	painel.visible = true
	painel_aberto = true
	fechar_ficha()

func _texto(t: String, tam: int = 16) -> Label:
	var l := _lbl(t, tam)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 430
	p_corpo.add_child(l)
	return l

## Tela baixa (celular deitado): a janela usa quase a altura toda, escondendo a barra e os botões de cima.
func _compacto() -> bool:
	return raiz.size.y < 640 or raiz.size.x < 700

## Tela estreita (celular em pé): o HUD todo encolhe para caber em LARG_MIN de largura lógica,
## e os botões de cima perdem o texto para caberem numa linha só.
## Tamanho da janela; sem janela de verdade (testes sem tela, 64x64) vale o tamanho do projeto.
func _tela() -> Vector2:
	var t := get_viewport().get_visible_rect().size
	return t if t.x >= 300.0 else Vector2(1280, 720)

func _ajustar_escala() -> void:
	if raiz == null:
		return
	var tela := _tela()
	var esc := minf(1.0, tela.x / LARG_MIN)
	scale = Vector2(esc, esc)
	raiz.position = Vector2.ZERO
	raiz.size = tela / esc
	_refazer_fontes(raiz)
	var estreito := raiz.size.x < 700.0
	for b in botoes_topo.get_children():
		if not b.has_meta("texto"):
			b.set_meta("texto", b.text)
		if b.icon != null:   # só os que têm ícone perdem o texto (− e + continuam)
			b.text = "" if estreito else b.get_meta("texto")
	_reduzir_depois()
	coluna.position.y = 12.0 + (62.0 if estreito else 0.0)   # embaixo dos botões, não por cima
	_ajustar_vagas()
	_encaixar_topo()
	if painel_aberto:
		_centralizar()

## O que cresceu com letras maiores encolhe de volta, um quadro depois (os mínimos só se atualizam no quadro seguinte).
func _reduzir_depois() -> void:
	for i in 3:   # os mínimos se atualizam aos poucos, de baixo para cima
		await get_tree().process_frame
		for f in raiz.get_children():
			if f != painel and f != tela_mapa and f != cortina:   # a janela e o mapa têm o próprio ajuste
				_reduzir(f)
		_reduzir_so_filhos(painel)
	_encaixar_topo()

func _reduzir_so_filhos(no: Node) -> void:   # o painel mesmo é arrumado por _centralizar()
	for f in no.get_children():
		_reduzir(f)

func _reduzir(no: Node) -> void:   # de dentro para fora, para cada caixa achar o seu tamanho mínimo novo
	for f in no.get_children():
		_reduzir(f)
	if no is Container:   # só as caixas que se arrumam sozinhas (barra de energia, vagas e ícones têm tamanho próprio)
		(no as Container).reset_size()

func _ajustar_vagas() -> void:
	if vagas.is_empty():
		return
	grade_barra.columns = 10 if raiz.size.x >= 700.0 else 5
	var por_fileira := grade_barra.columns
	var tam := clampf(floorf((raiz.size.x - 56.0) / por_fileira) - 4.0, 36.0, 60.0 if por_fileira == 5 else (56.0 if toque else 60.0))
	for v in vagas:
		v.painel.custom_minimum_size = Vector2(tam, tam)
		v.painel.size = Vector2(tam, tam)
		v.agua.position = Vector2(6, tam - 8)
		v.agua.size = Vector2(tam - 12, 4)

func _res_topo() -> float:
	return MARGEM if _compacto() else RESERVA_TOPO

func _res_baixo() -> float:
	return MARGEM if _compacto() else _reserva_barra()

var _gen_centralizar := 0

func _centralizar() -> void:
	_gen_centralizar += 1
	var gen := _gen_centralizar
	if not tela_inicial_aberta:
		botoes_topo.visible = not _compacto()
		caixa_b.visible = not _compacto()
		coluna.visible = not _compacto()   # a janela usa a largura toda do meio
		grega.visible = not _compacto()
	painel.custom_minimum_size.x = minf(larg_painel, raiz.size.x - 2 * MARGEM)
	# o corpo rola quando não cabe na tela (janela baixa, loja cheia)
	p_rolagem.custom_minimum_size.y = 0
	dica_rolar.visible = false
	degrade_rolar.visible = false
	_dica_reservada = false
	painel.reset_size()
	await get_tree().process_frame
	if gen != _gen_centralizar:
		return   # outra chamada mais nova já está arrumando a janela
	var conteudo := p_corpo.get_combined_minimum_size().y
	p_rolagem.custom_minimum_size.y = conteudo
	painel.reset_size()
	var sobra := (raiz.size.y - _res_topo() - MARGEM - _res_baixo()) - painel.get_combined_minimum_size().y - 2.0
	if sobra < 0:
		_dica_reservada = true
		# vai rolar: já guarda o lugar da dica "role para ver mais"
		p_rolagem.custom_minimum_size.y = maxf(60, conteudo + sobra - dica_rolar.get_combined_minimum_size().y - 8.0)
	painel.reset_size()
	var area := Vector2(raiz.size.x, raiz.size.y - _res_topo() - _res_baixo())
	painel.position = Vector2((raiz.size.x - painel.size.x) / 2, _res_topo() + (area.y - painel.size.y) / 2).max(Vector2(MARGEM, _res_topo()))
	await get_tree().process_frame
	if gen != _gen_centralizar:
		return
	_ver_dica_rolar()
	_focar_primeiro(painel)

## Altura de baixo ocupada pela barra de itens (e o nome do item), com uma folga.
func _reserva_barra() -> float:
	return maxf(RESERVA_BARRA, raiz.size.y - caixa_b.position.y + 22.0)

## "role para ver mais" aparece quando o corpo da janela tem o que rolar abaixo.
func _ver_dica_rolar() -> void:
	var sb := p_rolagem.get_v_scroll_bar()
	dica_rolar.visible = painel_aberto and _dica_reservada and sb.max_value > sb.page + 2 and sb.value < sb.max_value - sb.page - 2
	degrade_rolar.visible = dica_rolar.visible

## Teclado: o primeiro botão da janela já nasce com foco (Tab muda, Enter aperta).
func _focar_primeiro(raiz_busca: Node) -> void:
	var botoes: Array = []
	_botoes_de(raiz_busca, botoes)
	for b in botoes:   # a aba atual da loja, se houver
		if b.has_meta("foco"):
			b.grab_focus()
			return
	if not botoes.is_empty():
		botoes[0].grab_focus()

func _botoes_de(no: Node, saida: Array) -> void:
	if no is Button and (no as Button).focus_mode == Control.FOCUS_ALL and not (no as Button).disabled:
		saida.append(no)
	for f in no.get_children():
		_botoes_de(f, saida)

func fechar_painel() -> void:
	if painel.visible:
		Som.tocar("painel_fecha", -6.0)
	if not tela_inicial_aberta:
		botoes_topo.visible = true
		caixa_b.visible = true
		coluna.visible = true
	painel.visible = false
	painel_aberto = false
	painel_com_pessoa = false

func perguntar(titulo: String, texto: String, botoes: Array, em_coluna := false) -> void:
	_limpar_painel(titulo)
	_texto(texto)
	var hb: Container
	if em_coluna:   # uma opção por linha (elevador): a altura não depende da largura
		hb = VBoxContainer.new(); hb.add_theme_constant_override("separation", 6)
	else:
		hb = HFlowContainer.new(); hb.add_theme_constant_override("h_separation", 10); hb.add_theme_constant_override("v_separation", 6); hb.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hb)
	for b in botoes:
		var acao: Callable = b[1]
		_botao(hb, b[0], b[0], func():
			fechar_painel()
			acao.call())
	_centralizar()

## Caixa para o jogador escrever um nome (filhote). ok recebe o nome escolhido.
func pedir_nome(titulo: String, texto: String, ok: Callable) -> void:
	_limpar_painel(titulo)
	_texto(texto)
	var campo := LineEdit.new()
	campo.max_length = 16
	campo.placeholder_text = "Nome"
	campo.custom_minimum_size = Vector2(260, 40)
	campo.add_theme_font_size_override("font_size", 20)
	p_corpo.add_child(campo)
	var aviso_l := _lbl("", 14)
	aviso_l.add_theme_color_override("font_color", OURO)
	p_corpo.add_child(aviso_l)
	var confirmar := func():
		var nome := campo.text.strip_edges()
		if nome == "":
			aviso_l.text = "Escreva um nome."
			return
		fechar_painel()
		ok.call(nome)
	campo.text_submitted.connect(func(_t): confirmar.call())
	var hb := HFlowContainer.new(); hb.add_theme_constant_override("h_separation", 10); hb.add_theme_constant_override("v_separation", 6); hb.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hb)
	_botao(hb, "Pronto", "Dar esse nome", confirmar)
	_botao(hb, "Depois", "Escolher o nome depois (Esc)", func(): fechar_painel())
	_centralizar()
	campo.grab_focus()

func abrir_loja(aba: String = "sementes") -> void:
	_limpar_painel("Caixa de remessa")
	_botoes_preco.clear()
	var abas := HFlowContainer.new(); abas.add_theme_constant_override("h_separation", 8); abas.add_theme_constant_override("v_separation", 6)   # as abas quebram de linha em tela estreita
	p_corpo.add_child(abas)
	for x in [["sementes", "Sementes"], ["materiais", "Materiais"], ["bichos", "Bichos"], ["obras", "Obras"], ["decoracao", "Decoração"]]:
		var bt := _botao(abas, x[1], x[1], func(): abrir_loja(x[0]))
		if x[0] == aba:
			bt.add_theme_stylebox_override("normal", EstiloUi.caixa("vermelho", 14, 2))
			bt.set_meta("foco", true)
	var info := _texto("")
	info.visible = not _compacto()
	var aviso_l := _lbl("", 14)
	aviso_l.add_theme_color_override("font_color", Color("#ffb08a"))
	aviso_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_l.custom_minimum_size.x = 430
	var atualizar_info := func():
		var t := "Você tem %d pilas." % jogo.pilas
		if jogo.na_caixa() > 0:
			t += "  Na caixa para vender amanhã: %d pilas." % jogo.na_caixa()
		info.text = t + " · Para vender, escolha o produto na barra e aperte F."
		_atualizar_precos()
	atualizar_info.call()
	grade_atual = null   # cartões em linha: ícone, texto, preço e botão lado a lado
	match aba:
		"sementes":
			for id in Itens.SEMENTES_LOJA:
				var it: Dictionary = Itens.ITENS[id]
				var fora: String = Calendario.erro_plantar(it.cultura, jogo.dia)
				var sub_s := "%s%s" % [it.dica, "\nFora de época: não pega %s." % Calendario.com("no", jogo.estacao()) if fora != "" else ""]
				_linha_item(id, it.nome, sub_s, "Comprar", func(_l: Label):
					var erro: String = jogo.comprar(id)
					aviso_l.text = erro if erro != "" else "Comprou 1 saco de %s." % it.nome.to_lower()
					atualizar_info.call(), int(it.preco))
		"materiais":
			for id in Itens.MATERIAIS_LOJA + ["trato"]:
				_linha_lote(id, aviso_l, atualizar_info)
			for id in Itens.FERRAMENTAS_LOJA:
				var fe: Dictionary = Itens.ITENS[id]
				_linha_item(id, fe.nome, str(fe.dica), "Comprar", func(_l: Label):
					var erro: String = jogo.comprar(id)
					aviso_l.text = erro if erro != "" else "Comprou %s. Está na barra." % fe.nome.to_lower()
					atualizar_info.call(), int(fe.preco))
		"bichos":
			linhas_bichos(aviso_l, atualizar_info)
			_linha_lote("trato", aviso_l, atualizar_info)
		"decoracao":
			linhas_decoracao(aviso_l, atualizar_info)
		"obras":
			# reformas: o pedido é feito na própria construção (F), aqui só a lista
			for id in Itens.OBRAS_LOJA:
				var p: Dictionary = jogo.obras.proxima(id)
				var nome_o: String = Itens.NOMES_OBRA[id]
				if p.is_empty():
					var bm := _linha_item("obra_" + id, nome_o, "Pronto: já está do tamanho máximo.", "Tamanho máximo", func(_l: Label): pass)
					bm.disabled = true
					continue
				var bl: String = jogo.obras.bloqueio(id)
				var sub_o := "%s · %d pilas, %s\n%s" % [p.ganho, int(p.pilas), Itens.lista(p.custo),
					(bl if id == "ervateira" else "Conserte o %s primeiro." % nome_o.to_lower()) if bl != "" else "Vá até %s e aperte F." % (("a " if id in ["casa", "ervateira"] else "o ") + nome_o.to_lower())]
				var bo := _linha_item("obra_" + id, p.nome, sub_o, "Conserte antes" if bl != "" else "Pedir na obra", func(_l: Label):
					aviso_l.text = "Vá até %s e aperte F." % (("a " if id in ["casa", "ervateira"] else "o ") + nome_o.to_lower()))
				bo.disabled = bl != ""
			# o campo do vizinho, ao sul: compra aqui mesmo
			var cs: Dictionary = Itens.CAMPO_SUL
			var bc: String = jogo.obras.bloqueio_campo()
			var sub_c: String = ("Já é seu." if jogo.obras.campo_sul else "%s · %d pilas%s" % [cs.texto, int(cs.pilas), ("\n" + bc) if bc != "" else ""])
			var btc := _linha_item("obra_campo", cs.nome, sub_c, "" if jogo.obras.campo_sul else "Comprar", func(l: Label):
				var r: String = jogo.comprar_campo()
				aviso_l.text = r
				if jogo.obras.campo_sul:
					l.text = "Já é seu."
				atualizar_info.call())
			if btc:
				btc.disabled = bc != ""
			linha_irrigacao(aviso_l, atualizar_info)
	atualizar_info.call()   # já com os botões: apaga quem não tem dinheiro
	p_corpo.add_child(aviso_l)
	var hb2 := HBoxContainer.new(); hb2.alignment = BoxContainer.ALIGNMENT_END
	p_corpo.add_child(hb2)
	_botao(hb2, "Fechar", "Fechar (Esc)", func(): fechar_painel())
	_centralizar()

## Irrigação do sítio (aba Obras): próxima etapa, custo e botão de fazer.
func linha_irrigacao(aviso_l: Label, atualizar_info: Callable) -> void:
	var ir: Node = jogo.irrigacao
	var p: Dictionary = ir.proxima()
	if p.is_empty():
		_linha_item("obra_irrigacao", "Irrigação", "Pronto: cata-vento e canos regam toda a lavoura.", "", Callable())
		return
	var bl: String = ir.bloqueio()
	var sub := "%s\n%s · %d pilas, %s%s" % [p.texto, p.ganho, int(p.pilas), Itens.lista(p.custo), ("\n" + bl) if bl != "" else ""]
	var bt := _linha_item("obra_irrigacao", p.nome, sub, "Fazer", func(l: Label):
		aviso_l.text = ir.fazer()
		l.text = "Feito."
		atualizar_info.call())
	if bt:
		bt.disabled = bl != ""

## Peças de decoração à venda (aba Decoração): quanto custa e quantas o jogador tem guardadas.
func linhas_decoracao(aviso_l: Label, atualizar_info: Callable) -> void:
	_texto("Compre as peças aqui e aperte V (ou Jogo → Decorar) para colocar na casa e no pátio.", 14)
	for id in jogo.decoracao.ORDEM:
		var c: Dictionary = jogo.decoracao.CATALOGO[id]
		if c.has("premio"):   # troféu e peça da feira do festival: não se compra aqui
			continue
		var onde: String = {"casa": "casa", "fora": "pátio", "ambos": "casa e pátio"}[c.onde]
		_linha_item("decor_" + id, c.nome, "%d pilas · %s · você tem %d" % [int(c.preco), onde, jogo.decoracao.quantas(id)], "Comprar", func(l: Label):
			aviso_l.text = jogo.decoracao.comprar(id)
			atualizar_info.call())

## Bichos à venda (caixa de remessa e pecuária da Vila).
func linhas_bichos(aviso_l: Label, atualizar_info: Callable) -> void:
	for tipo in Itens.BICHOS_LOJA:
		var bi: Dictionary = Itens.BICHOS[tipo]
		var sub := func() -> String:
			var e: String = jogo.bichos.pode_comprar(tipo)
			var t2 := "dá %s · tem %d · %s: %d de %d" % [Itens.nome(bi.produto).to_lower(), jogo.bichos.quantos(tipo),
				Itens.NOMES_OBRA[bi.casa], jogo.bichos.quantos_no(bi.cercado), jogo.bichos.vagas(tipo)]
			return t2 + ("\n" + e if e != "" and not e.begins_with("Faltam") else "")
		var bt := _linha_item("bicho_" + tipo, bi.nome, sub.call(), "Comprar", func(l: Label):
			var r: String = jogo.bichos.comprar(tipo)
			aviso_l.text = r
			l.text = sub.call()
			atualizar_info.call(), int(bi.preco))
		bt.set_meta("bloq", jogo.bichos.pode_comprar(tipo).begins_with("Conserte"))
		bt.disabled = bt.get_meta("bloq")
	# a colmeia (abelhas.gd): até 3, dão mel conforme as flores e a estação
	var ab = jogo.abelhas
	var sub_a := func() -> String:
		var e: String = ab.pode_comprar()
		return "Dá mel todo dia, menos no inverno · tem %d de %d" % [ab.comprados, ab.MAX] + ("\n" + e if e != "" and not e.begins_with("Faltam") else "")
	var bt_a := _linha_item("mel", "Colmeia", sub_a.call(), "Comprar", func(l: Label):
		aviso_l.text = ab.comprar()
		l.text = sub_a.call()
		atualizar_info.call(), int(ab.PRECO))
	bt_a.set_meta("bloq", ab.comprados >= ab.MAX)
	bt_a.disabled = bt_a.get_meta("bloq")
	# gato do avôol e patos do açude (gato_patos.gd)
	var gp = jogo.gato_patos
	var sub_g := func() -> String:
		return "Espanta os ratos do depósito de trato e aceita cafuné · " + ("já mora no paiol" if not gp.gato.is_empty() else "ainda não tem")
	var bt_g := _linha_item("bicho_gato", "Gato", sub_g.call(), "Comprar", func(l: Label):
		aviso_l.text = gp.comprar_gato()
		l.text = sub_g.call()
		atualizar_info.call(), int(gp.PRECO_GATO))
	bt_g.set_meta("bloq", not gp.gato.is_empty())
	bt_g.disabled = bt_g.get_meta("bloq")
	var sub_p := func() -> String:
		var e: String = gp.pode_comprar_pato()
		return "Nada no açude e dá 1 ovo por dia · tem %d de %d" % [gp.patos.size(), gp.MAX_PATOS] + ("\n" + e if e != "" and not e.begins_with("Faltam") else "")
	var bt_p := _linha_item("ovo_pato", "Pato", sub_p.call(), "Comprar", func(l: Label):
		aviso_l.text = gp.comprar_pato()
		l.text = sub_p.call()
		atualizar_info.call(), int(gp.PRECO_PATO))
	bt_p.set_meta("bloq", gp.patos.size() >= gp.MAX_PATOS or not jogo.obras.campo_sul)
	bt_p.disabled = bt_p.get_meta("bloq")

## Linha de material vendido em lote (tábua, prego, corda, trato).
func _linha_lote(id: String, aviso_l: Label, atualizar_info: Callable) -> void:
	var it: Dictionary = Itens.ITENS[id]
	var lote: int = it.get("lote", 1)
	var desc := Itens.plural(id, lote)
	var extra := " no depósito · 1 por bicho por dia" if id == "trato" else ""
	_linha_item(id, desc.substr(0, 1).to_upper() + desc.substr(1), "você tem %d%s" % [jogo.contar(id), extra], "Comprar", func(info_l: Label):
		var erro: String = jogo.comprar(id)
		aviso_l.text = erro if erro != "" else "Comprou %s." % desc
		info_l.text = "você tem %d%s" % [jogo.contar(id), extra]
		atualizar_info.call(), int(it.preco))

## Apaga o Comprar de quem custa mais do que o Juca tem.
func _atualizar_precos() -> void:
	for b in _botoes_preco:
		if not is_instance_valid(b):
			continue
		var preco: int = b.get_meta("preco")
		var falta: int = preco - jogo.pilas
		b.disabled = b.get_meta("bloq", false) or falta > 0
		b.tooltip_text = "Faltam %d pilas" % falta if falta > 0 else "Comprar"

## Linha de painel: ícone, título, texto miúdo (dourado) e um botão.
## acao recebe o rótulo do texto miúdo, para atualizar. Devolve o botão.
func _linha_item(id: String, titulo: String, sub: String, botao: String, acao: Callable, preco: int = -1) -> Button:
	var cartao := PanelContainer.new()
	cartao.add_theme_stylebox_override("panel", EstiloUi.caixa("escuro", 12, 4 if _compacto() else 8))
	p_corpo.add_child(cartao)
	var raiz_c := HBoxContainer.new()
	raiz_c.add_theme_constant_override("separation", 12)
	cartao.add_child(raiz_c)
	var ic := TextureRect.new()
	ic.texture = icone(id)
	ic.custom_minimum_size = Vector2(44, 44) if _compacto() else Vector2(56, 56)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	raiz_c.add_child(ic)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", -2); vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	raiz_c.add_child(vb)
	var t := _lbl(titulo, 17, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 190
	t.add_theme_constant_override("line_spacing", -7)
	vb.add_child(t)
	var d := _lbl(sub, 14)
	d.add_theme_color_override("font_color", Color(CREME, .82))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 190
	d.add_theme_constant_override("line_spacing", -5)
	vb.add_child(d)
	if botao == "":
		return null
	var dir := VBoxContainer.new()   # à direita: preço (com a moeda) e o botão
	dir.add_theme_constant_override("separation", 4)
	dir.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dir.custom_minimum_size.x = 122
	raiz_c.add_child(dir)
	if preco >= 0:
		var hp := HBoxContainer.new()
		hp.alignment = BoxContainer.ALIGNMENT_CENTER
		hp.add_theme_constant_override("separation", 6)
		hp.add_child(_ico("i_pila", 26))
		var lp := _lbl("%d" % preco, 21, true)
		lp.add_theme_color_override("font_color", OURO)
		hp.add_child(lp)
		dir.add_child(hp)
	var bb := _botao(dir, botao, botao, func(): acao.call(d))
	bb.custom_minimum_size = Vector2(122, 40)
	bb.set_meta("sub", d)   # o texto de baixo, para quem precisa atualizá-lo
	if preco >= 0:
		bb.set_meta("preco", preco)
		_botoes_preco.append(bb)
	return bb

# ---------------------------------------------------------------- bancada do avô
func abrir_bancada() -> void:
	_limpar_painel("Bancada do avô")
	_texto("A serra e o martelo do avô ainda servem: aqui a lenha dos tocos vira tábua para os consertos. Machado e picareta de aço, só com o Germano, na ferraria da vila.", 15)
	var aviso_l := _lbl("", 14)
	aviso_l.add_theme_color_override("font_color", Color("#ffb08a"))
	aviso_l.visible = false   # só aparece quando há o que dizer (sem vão vazio)
	var serrar := func(n: int, info_l: Label):
		var erro: String = jogo.serrar_tabuas(n)
		aviso_l.text = erro
		aviso_l.visible = erro != ""
		info_l.text = "1 feixe de lenha vira 1 tábua · lenha: %d · tábuas: %d" % [jogo.contar("lenha"), jogo.contar("tabua")]
	var b1 := _linha_item("tabua", "Serrar tábuas", "1 feixe de lenha vira 1 tábua · lenha: %d · tábuas: %d" % [jogo.contar("lenha"), jogo.contar("tabua")],
		"Serrar 1", func(l: Label): serrar.call(1, l))
	var info_serra: Label = b1.get_meta("sub")
	_botao(b1.get_parent(), "Serrar 5", "Serrar 5", func(): serrar.call(5, info_serra))
	p_corpo.add_child(aviso_l)
	var hb2 := HBoxContainer.new(); hb2.alignment = BoxContainer.ALIGNMENT_END
	p_corpo.add_child(hb2)
	_botao(hb2, "Fechar", "Fechar (Esc)", func(): fechar_painel())
	_centralizar()

# ---------------------------------------------------------------- consertos
func abrir_conserto(cid: String) -> void:
	var c: Dictionary = Itens.CONSERTOS[cid]
	_limpar_painel("Consertar " + ("a " if cid == "ponte" else "o ") + c.nome.to_lower())
	var falta: String = jogo.obras.falta(c.custo)
	for id in c.custo:
		var tem: int = jogo.contar(id)
		var precisa: int = c.custo[id]
		var onde: String = {"tabua": "Serre lenha na bancada do avô ou compre na caixa de remessa.",
			"prego": "Compre na caixa de remessa.", "corda": "Compre na caixa de remessa.",
			"pedra": "Quebre as pedras da lavoura com a picareta.", "lenha": "Corte os tocos da lavoura com o machado."}.get(id, "")
		_linha_item(id, "%s: %d de %d" % [Itens.nome(id), mini(tem, precisa), precisa], ("Pronto. " if tem >= precisa else "") + onde, "", Callable())
	if cid == "ponte":
		_texto("Com a ponte, a lavoura de lá abre: mais 52 sacos de semente.", 14)
	var hb2 := HFlowContainer.new(); hb2.add_theme_constant_override("h_separation", 10); hb2.add_theme_constant_override("v_separation", 6); hb2.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hb2)
	if falta == "":
		_botao(hb2, "Consertar", "Gasta o material e conserta", func():
			fechar_painel()
			jogo.fazer_conserto(cid))
	else:
		var l := _texto(falta + ".", 14)
		l.add_theme_color_override("font_color", Color("#ffb08a"))
		p_corpo.move_child(l, hb2.get_index())
	_botao(hb2, "Fechar", "Fechar (Esc)", func(): fechar_painel())
	_centralizar()

# ---------------------------------------------------------------- reformar e ampliar
func abrir_obra(id: String) -> void:
	var p: Dictionary = jogo.obras.proxima(id)
	_limpar_painel(p.nome)
	_texto(p.texto, 15)
	var g := _texto(p.ganho, 14)
	g.add_theme_color_override("font_color", OURO)
	var falta: String = jogo.obras.falta(p.custo, int(p.pilas))
	_linha_item("pilas", "Pilas: %d de %d" % [mini(jogo.pilas, int(p.pilas)), int(p.pilas)], "", "", Callable())
	for mid in p.custo:
		var tem: int = jogo.contar(mid)
		var precisa: int = p.custo[mid]
		var onde: String = {"tabua": "Serre lenha na bancada do avô ou compre na caixa de remessa.",
			"prego": "Compre na caixa de remessa.", "corda": "Compre na caixa de remessa.",
			"pedra": "Quebre as pedras da lavoura com a picareta.", "ferro": "Tire da mina, nas Missões."}.get(mid, "")
		_linha_item(mid, "%s: %d de %d" % [Itens.nome(mid), mini(tem, precisa), precisa], ("Pronto. " if tem >= precisa else "") + onde, "", Callable())
	var hb2 := HFlowContainer.new(); hb2.add_theme_constant_override("h_separation", 10); hb2.add_theme_constant_override("v_separation", 6); hb2.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hb2)
	if falta == "":
		_botao(hb2, "Fazer a obra", "Gasta as pilas e o material e faz a obra", func():
			fechar_painel()
			jogo.fazer_obra(id))
	else:
		var l := _texto(falta + ".", 14)
		l.add_theme_color_override("font_color", Color("#ffb08a"))
		p_corpo.move_child(l, hb2.get_index())
	_botao(hb2, "Fechar", "Fechar (Esc)", func(): fechar_painel())
	_centralizar()

# ---------------------------------------------------------------- calendário
func abrir_calendario() -> void:
	var d: int = jogo.dia
	var est := Calendario.estacao_idx(d)
	_limpar_painel("Calendário · Ano %d" % Calendario.ano(d))
	# as quatro estações, a de agora em destaque
	var hb_est := HBoxContainer.new(); hb_est.add_theme_constant_override("separation", 6)
	p_corpo.add_child(hb_est)
	for i in 4:
		var pl := PanelContainer.new()
		pl.add_theme_stylebox_override("panel", EstiloUi.caixa("ouro" if i == est else "escuro", 8, 3))
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := _lbl(Calendario.ESTACOES[i], 15, i == est)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i != est:
			l.modulate.a = .6
		pl.add_child(l)
		hb_est.add_child(pl)
	# grade do mês: 4 semanas de segunda a domingo (o dia 1 é sempre segunda)
	var grade := GridContainer.new()
	grade.columns = 7
	grade.add_theme_constant_override("h_separation", 4)
	grade.add_theme_constant_override("v_separation", 4)
	p_corpo.add_child(grade)
	for nome in Calendario.SEMANA_CURTA:
		var l := _lbl(nome, 13, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", OURO)
		grade.add_child(l)
	var hoje := Calendario.dia_estacao(d)
	for i in range(1, Calendario.DIAS_ESTACAO + 1):
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", EstiloUi.caixa("ouro" if i == hoje else ("apagado" if i < hoje else "escuro"), 4, 2))
		c.custom_minimum_size = Vector2(58, 40)
		var l := _lbl(str(i), 16, i == hoje)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if i < hoje:
			l.modulate.a = .4
		c.add_child(l)
		grade.add_child(c)
	# o que a estação muda
	var np := Calendario.nascer_por(d)
	var plantar: Array = []
	for cult in Itens.CULTURAS:
		if Calendario.cultura_serve(cult, est):
			plantar.append(Itens.CULTURAS[cult].nome.to_lower())
	var restam := Calendario.dias_restantes(d)
	var prox := (est + 1) % 4
	var morrem: Array = []
	for cult in Itens.CULTURAS:
		if Calendario.cultura_serve(cult, est) and not Calendario.cultura_serve(cult, prox):
			morrem.append(Itens.CULTURAS[cult].nome.to_lower())
	var t := "Hoje: %s, dia %d de %d. O sol nasce às %s e se põe às %s." % [
		Calendario.semana(d).to_lower(), hoje, Calendario.DIAS_ESTACAO, _hm(np.x), _hm(np.y)]
	var cg := Calendario.chance_geada(d, false)
	t += "\nDá para plantar: %s. Chance de chuva: %d%%%s." % [Itens.juntar(plantar), int(Calendario.CHUVA[est] * 100),
		(", de geada de manhã: %d%%" % int(cg * 100)) if cg > 0 else ""]
	if Calendario.GEADA[est] > 0:
		t += "\nGeada vem nas manhãs limpas, mais depois de chuva, e some com o sol. Geada forte queima milho e abóbora e gela o açude."
	t += "\n%s." % (("Amanhã chega " + Calendario.com("o", Calendario.proxima(d))) if restam == 1 else "Faltam %d dias %s" % [restam, Calendario.com("para o", Calendario.proxima(d))])
	if not morrem.is_empty():
		t += " Na virada murcha: %s." % Itens.juntar(morrem)
	_texto(t, 15)
	var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_END
	p_corpo.add_child(hb)
	_botao(hb, "Fechar", "Fechar (Esc)", func(): fechar_painel())
	_centralizar()

func _hm(h: float) -> String:
	var m := int(round(h * 60.0 / 5.0)) * 5
	return "%dh%02d" % [m / 60, m % 60]

# ---------------------------------------------------------------- jogo salvo
## Barra de volume (música ou efeitos) do menu Jogo; fica salva em user://som.cfg.
func _controle_som(titulo: String, musica: bool) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	p_corpo.add_child(h)
	var l := _lbl(titulo, 16); l.custom_minimum_size = Vector2(80, 0); h.add_child(l)
	var sl := HSlider.new(); sl.min_value = 0; sl.max_value = 1; sl.step = 0.05
	sl.value = Som.vol_musica if musica else Som.vol_efeitos
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sl.custom_minimum_size = Vector2(200, 30)
	sl.focus_mode = Control.FOCUS_NONE
	h.add_child(sl)
	sl.value_changed.connect(func(v: float):
		Som.definir_volumes(v if musica else Som.vol_musica, Som.vol_efeitos if musica else v)
		if not musica:
			Som.tocar("moeda", -6.0))

func abrir_menu_jogo() -> void:
	_limpar_painel("Jogo")
	var info := _texto("")
	var atualizar_info := func():
		info.text = "O jogo salva sozinho a cada hora do jogo, quando o Juca dorme e quando você fecha a página. Salvo por último: %s." % (
			jogo.ultimo_salvo if jogo.ultimo_salvo != "" else "ainda não")
	atualizar_info.call()
	_controle_som("Música", true)
	_controle_som("Sons", false)
	var aviso_l := _lbl("", 14)
	aviso_l.add_theme_color_override("font_color", OURO)
	p_corpo.add_child(aviso_l)
	var teclas := _texto("Teclas: andar com clique ou WASD · usar com F ou clique direito · correr com Shift · item com 1 a 0 ou Q · ver área com E · mapa com M · calendário com C · caderno com N.", 14)
	var hb := HFlowContainer.new(); hb.add_theme_constant_override("h_separation", 10); hb.add_theme_constant_override("v_separation", 6); hb.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hb)
	_botao(hb, "Salvar agora", "Salvar agora", func():
		aviso_l.text = "Salvo." if jogo.salvar() else "Não deu para salvar neste navegador."
		atualizar_info.call())
	_botao(hb, "Começar de novo", "Apaga o jogo salvo", func():
		perguntar("Começar de novo?", "O jogo salvo é apagado e o Juca volta ao primeiro dia, com o sítio abandonado. Não dá para desfazer.",
			[["Apagar e começar", func(): jogo.comecar_de_novo()], ["Cancelar", func(): pass]]))
	if modo_teste():
		_botao(hb, "Liberar tudo", "Libera a ponte, as construções, as reformas e os bichos", func():
			perguntar("Liberar tudo?", "Conserta a ponte e as construções, faz todas as reformas, abre o campo do sul, dá as ferramentas de aço e enche os cercados de bichos, de graça. Fica gravado no jogo salvo; para voltar atrás, só começando de novo.",
				[["Liberar", func(): aviso(jogo.liberar_tudo())], ["Cancelar", func(): pass]]))
	_botao(hb, "Afastar", "Afasta a câmera (tecla −, ou a roda do mouse)", func(): jogo.set_zoom(jogo.zoom_u / 1.2))
	_botao(hb, "Aproximar", "Aproxima a câmera (tecla +, ou a roda do mouse)", func(): jogo.set_zoom(jogo.zoom_u * 1.2))
	_botao(hb, "Decorar", "Colocar e guardar peças de enfeite (tecla V)", func():
		fechar_painel()
		jogo.decoracao.alternar())
	_botao(hb, "Fechar", "Fechar (Esc)", func(): fechar_painel())
	# ver as construções reformadas, sem reformar (só a aparência)
	var tn: Label = null
	var hn: HFlowContainer = null
	if modo_teste():
		tn = _texto("Ver as construções: mostra a casa e as outras construções em cada nível de reforma, sem gastar nada e sem mudar o jogo salvo.")
		hn = HFlowContainer.new(); hn.add_theme_constant_override("h_separation", 10); hn.add_theme_constant_override("v_separation", 6); hn.alignment = FlowContainer.ALIGNMENT_END
		p_corpo.add_child(hn)
		for nv in [[1, "Nível 1"], [2, "Nível 2"], [3, "Nível 3"], [0, "Como estão"]]:
			_botao(hn, nv[1], "Ver as construções no nível %d" % nv[0] if nv[0] > 0 else "Voltar às construções do seu jogo", func():
				aviso_l.text = jogo.obras.mostrar_nivel(nv[0]))
	# cachorros: seguem o Juca ou ficam em casa (também dá com F no cão, depois do carinho)
	var tc := _texto("Cachorros: %s." % ("vão atrás do Juca" if jogo.caes.seguem() else "ficam em casa"))
	var hc := HFlowContainer.new(); hc.add_theme_constant_override("h_separation", 10); hc.add_theme_constant_override("v_separation", 6); hc.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hc)
	for op in [[true, "Seguir o Juca"], [false, "Ficar em casa"]]:
		_botao(hc, op[1], "Os cachorros seguem o Juca" if op[0] else "Os cachorros param de seguir e ficam perto da casinha", func():
			aviso_l.text = jogo.caes.todos_seguem(op[0])
			tc.text = "Cachorros: %s." % ("vão atrás do Juca" if op[0] else "ficam em casa"))
	# controle: andar clicando com o mouse (clique_mov.gd) ou arrastar como joystick
	var tm := _texto("Mouse: %s." % ("clicar para andar (segure para seguir o cursor; clique direito usa o que está na mão)" if jogo.clique.ligado else "arrastar na tela funciona como joystick"))
	var hm := HFlowContainer.new(); hm.add_theme_constant_override("h_separation", 10); hm.add_theme_constant_override("v_separation", 6); hm.alignment = FlowContainer.ALIGNMENT_END
	p_corpo.add_child(hm)
	for op in [[false, "Arrastar (joystick)"], [true, "Clicar para andar"]]:
		_botao(hm, op[1], "Andar arrastando o mouse como joystick" if not op[0] else "Clicar no chão para o Juca andar até lá, desviando do que estiver no caminho", func():
			aviso_l.text = jogo.clique.escolher(op[0])
			tm.text = "Mouse: %s." % ("clicar para andar (segure para seguir o cursor; clique direito usa o que está na mão)" if op[0] else "arrastar na tela funciona como joystick"))
	p_corpo.move_child(teclas, hb.get_index())
	if tn != null:
		p_corpo.move_child(tn, hb.get_index())
		p_corpo.move_child(hn, hb.get_index())
	p_corpo.move_child(tc, hb.get_index())
	p_corpo.move_child(hc, hb.get_index())
	p_corpo.move_child(tm, hb.get_index())
	p_corpo.move_child(hm, hb.get_index())
	# gráficos: presets aqui; as opções uma a uma ficam na janela Gráficos (graficos_menu.gd)
	if jogo.graficos:
		var hg := HBoxContainer.new(); hg.add_theme_constant_override("separation", 10)
		p_corpo.add_child(hg)
		p_corpo.move_child(hg, 1)
		var gl := _lbl("Gráficos: %s" % jogo.graficos.NOMES[jogo.graficos.modo], 16)
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hg.add_child(gl)
		_botao(hg, "Ajustar gráficos", "Presets e cada opção dos gráficos", func(): abrir_graficos())
	_centralizar()

## Janela Gráficos: também abre pela tela inicial (Opções). `ao_voltar` é chamado no botão Voltar.
func abrir_graficos(ao_voltar := Callable()) -> void:
	_limpar_painel("Gráficos")
	GraficosMenu.montar(self, jogo.graficos, ao_voltar if ao_voltar.is_valid() else abrir_menu_jogo)
	_centralizar()

# ---------------------------------------------------------------- dormir
func escurecer(depois: Callable) -> void:
	fechar_painel()
	cortina.visible = true
	cortina.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(cortina, "modulate:a", 1.0, .8)
	tw.tween_interval(.4)
	tw.tween_callback(depois)

func resumo_manha(linhas: Array, fim: Callable) -> void:
	var d: int = jogo.dia
	perguntar("%s, %s" % [Calendario.semana(d), Calendario.titulo(d)], "\n".join(linhas), [["Bom dia!", func():
		var tw := create_tween()
		tw.tween_property(cortina, "modulate:a", 0.0, .7)
		tw.tween_callback(func():
			cortina.visible = false
			fim.call())]])
