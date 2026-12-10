extends CanvasLayer
## HUD em placas de madeira: relógio, nome da área, botões, ficha da área e mapa.

const MADEIRA := Color("#4a2f1c")
const BORDA := Color("#2e1c10")
const LUZ_MADEIRA := Color("#6b4529")
const CREME := Color("#fbefd5")
const OURO := Color("#ffd36b")

var jogo: Node
var ficha_aberta := false
var mapa_aberto := false
var zona_atual: Array = []
var nome_zona := ""
var toque := false

var fonte: FontVariation
var fonte_b: FontVariation
var relogio: Label
var placa_zona: PanelContainer
var lbl_zona: Label
var lbl_dica_zona: Label
var dica: PanelContainer
var ficha: PanelContainer
var f_titulo: Label
var f_texto: Label
var f_jogo: Label
var tela_mapa: Control
var desenho_mapa: Control
var btn_ver: Button

func iniciar(j: Node) -> void:
	jogo = j
	toque = DisplayServer.is_touchscreen_available()
	var base: FontFile = load("res://assets/fontes/Baloo2.ttf")
	fonte = FontVariation.new(); fonte.base_font = base; fonte.variation_opentype = {"wght": 500}
	fonte_b = FontVariation.new(); fonte_b.base_font = base; fonte_b.variation_opentype = {"wght": 700}
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	var tema := Theme.new()
	tema.default_font = fonte
	tema.default_font_size = 16
	raiz.theme = tema
	# relógio
	var topo := _placa(raiz)
	topo.position = Vector2(12, 12)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", -6); topo.add_child(vb)
	vb.add_child(_lbl("Pampa Days", 20, true))
	relogio = _lbl("Dia 1 · Verão · 08:00", 14)
	vb.add_child(relogio)
	# nome da área
	placa_zona = _placa(raiz)
	placa_zona.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	placa_zona.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var hz := HBoxContainer.new(); hz.add_theme_constant_override("separation", 8); placa_zona.add_child(hz)
	lbl_zona = _lbl("", 18, true); hz.add_child(lbl_zona)
	lbl_dica_zona = _lbl("toque em Ver" if toque else "aperte E", 14); lbl_dica_zona.add_theme_color_override("font_color", OURO); hz.add_child(lbl_dica_zona)
	placa_zona.modulate.a = 0
	# botões
	var bts := HBoxContainer.new()
	bts.add_theme_constant_override("separation", 6)
	bts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	bts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	raiz.add_child(bts)
	_botao(bts, "+3h", "Avançar 3 horas (H)", func(): jogo.avancar_hora())
	_botao(bts, "Mapa", "Mapa (M)", func(): alternar_mapa())
	_botao(bts, "−", "Afastar (-)", func(): jogo.set_zoom(jogo.zoom_u / 1.2))
	_botao(bts, "+", "Aproximar (+)", func(): jogo.set_zoom(jogo.zoom_u * 1.2))
	# dica de teclas
	dica = _placa(raiz)
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dica.add_child(_lbl("Andar: WASD ou setas · Correr: Shift · Ver área: E · Ferramenta: F · Mapa: M · Hora: H", 14))
	dica.visible = not toque
	# ficha da área
	ficha = _placa(raiz, 12)
	ficha.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	ficha.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ficha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ficha.custom_minimum_size.x = 540
	var fv := VBoxContainer.new(); fv.add_theme_constant_override("separation", 2); ficha.add_child(fv)
	var fh := HBoxContainer.new(); fv.add_child(fh)
	f_titulo = _lbl("", 24, true); f_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL; fh.add_child(f_titulo)
	var bx := _botao(fh, "×", "Fechar", func(): fechar_ficha())
	bx.custom_minimum_size = Vector2(36, 36)
	f_texto = _lbl("", 16); f_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; f_texto.custom_minimum_size.x = 500; fv.add_child(f_texto)
	f_jogo = _lbl("", 14); f_jogo.add_theme_color_override("font_color", OURO); fv.add_child(f_jogo)
	ficha.visible = false
	# botão Ver (telas de toque)
	btn_ver = _botao(raiz, "Ver", "Ver área", func(): alternar_ficha())
	btn_ver.custom_minimum_size = Vector2(68, 68)
	btn_ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	btn_ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btn_ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btn_ver.visible = toque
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

func _estilo(pad: int = 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = MADEIRA
	s.border_color = BORDA
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0, 0, 0, .35)
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = pad + 9; s.content_margin_right = pad + 9
	s.content_margin_top = pad; s.content_margin_bottom = pad
	return s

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
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", CREME)
	return l

func _botao(pai: Control, t: String, dica_txt: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.tooltip_text = dica_txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(44, 44)
	b.add_theme_font_override("font", fonte_b)
	b.add_theme_font_size_override("font_size", 16)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREME)
	var n := _estilo(0); n.content_margin_left = 12; n.content_margin_right = 12
	var h: StyleBoxFlat = n.duplicate(); h.bg_color = LUZ_MADEIRA
	var p: StyleBoxFlat = n.duplicate(); p.bg_color = BORDA
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.pressed.connect(acao)
	pai.add_child(b)
	return b

func atualizar(zona: Array) -> void:
	var cm: float = jogo.clock_m
	var hh := int(floor(cm / 60)) % 24
	var mm := int(floor(fmod(cm, 60) / 10)) * 10
	relogio.text = "Dia %d · Verão · %02d:%02d" % [jogo.dia, hh, mm]
	zona_atual = zona
	var zn: String = zona[0] if not zona.is_empty() else ""
	if zn != nome_zona:
		nome_zona = zn
		var tw := create_tween()
		if zn != "":
			lbl_zona.text = zn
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
	ficha.reset_size()
	ficha_aberta = true

func fechar_ficha() -> void:
	ficha.visible = false
	ficha_aberta = false

func alternar_mapa() -> void:
	mapa_aberto = not mapa_aberto
	tela_mapa.visible = mapa_aberto
	if mapa_aberto:
		desenho_mapa.queue_redraw()

func _desenhar_mapa() -> void:
	var m: Dictionary = jogo.mapa
	var tam := desenho_mapa.size
	var prop := float(m.altura) / float(m.largura)
	var W := minf(tam.x * .94, tam.y * .82 / prop)
	var H := W * prop
	var o := Vector2((tam.x - W) / 2, (tam.y - H) / 2 - 14)
	var s := W / float(m.largura)
	var c := desenho_mapa
	c.draw_rect(Rect2(o - Vector2(4, 4), Vector2(W + 8, H + 8)), MADEIRA)
	c.draw_texture_rect(load("res://assets/texturas/chao.png"), Rect2(o, Vector2(W, H)), false)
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
		if nome.contains("Casinha") or nome.contains("Poço") or nome.contains("Caixa") or nome.contains("Saída") or nome.contains("Capão") or nome.contains("Primeiro"):
			continue
		var r: Array = z.ret
		var centro := o + Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0) * s
		var tw := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12
		c.draw_rect(Rect2(centro - Vector2(tw / 2, 11), Vector2(tw, 20)), Color(74 / 255.0, 47 / 255.0, 28 / 255.0, .88))
		c.draw_string(f, centro + Vector2(-tw / 2 + 6, 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CREME)
	c.draw_arc(o + Vector2(jogo.pl.x, jogo.pl.z) * s, 14, 0, TAU, 32, OURO, 4, true)
	var aviso := "Toque ou aperte M para voltar"
	var aw := fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	c.draw_string(fonte, Vector2((tam.x - aw) / 2, o.y + H + 30), aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CREME)
