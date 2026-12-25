extends SceneTree
## Teste sem tela das janelas (hud.gd): teclado na loja (Tab percorre, Enter compra, Esc fecha),
## aviso por cima da janela e janela cabendo na tela baixa.
## godot --headless --path projeto --script res://ferramentas/teste_painel.gd
var m: Node
var n := 0
var falhas := 0
var pilas0 := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok   " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _tecla(k: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = p
		Input.parse_input_event(e)

func _foco() -> String:
	var f := root.gui_get_focus_owner()
	return f.text if f is Button else "nenhum"

func _process(_d: float) -> bool:
	n += 1
	if n == 3:
		pilas0 = m.pilas
		m.hud.abrir_loja("sementes")
	if n == 8:
		_ok(m.hud.painel_aberto, "a loja abre")
		_ok(_foco() == "Sementes", "o foco começa na aba atual (%s)" % _foco())
		for i in 5:
			_tecla(KEY_TAB)
	if n == 14:
		_ok(_foco() == "Comprar", "depois de 5 Tabs (uma por aba mais um) o foco está no primeiro Comprar (%s)" % _foco())
		_tecla(KEY_ENTER)
	if n == 20:
		_ok(m.pilas < pilas0, "Enter compra (pilas %d -> %d)" % [pilas0, m.pilas])
		_ok(m.hud.painel_aberto, "a loja continua aberta depois de comprar")
		m.hud.aviso("Nova página no caderno")
		_ok(m.hud.placa_aviso.get_parent().get_index() > m.hud.painel.get_index(), "o aviso fica por cima da janela")
		_tecla(KEY_ESCAPE)
	if n == 26:
		_ok(not m.hud.painel_aberto, "Esc fecha a loja")
		# tela baixa: a janela cabe entre os botões de cima e a barra
		root.size = Vector2i(1024, 480)
	if n == 27:   # a janela do jogo reage ao novo tamanho antes de abrir a loja
		m.hud.abrir_loja("obras")
	if n == 34:
		var p: Control = m.hud.painel
		var r: Rect2 = p.get_global_rect()
		# em tela baixa os botões de cima e a barra somem e a janela usa quase a altura toda
		_ok(m.hud._compacto(), "1024x480 conta como tela baixa")
		_ok(r.position.y >= 0 and r.end.y <= root.size.y, "a janela cabe na tela (y=%d fim=%d de %d)" % [int(r.position.y), int(r.end.y), root.size.y])
		_ok(r.size.y >= root.size.y * 0.8, "a janela usa quase a altura toda (%d de %d)" % [int(r.size.y), root.size.y])
		_ok(not m.hud.botoes_topo.visible and not m.hud.caixa_b.visible, "botões de cima e barra ficam escondidos com a janela aberta")
		m.hud.fechar_painel()
	if n == 35:
		_ok(m.hud.botoes_topo.visible and m.hud.caixa_b.visible, "ao fechar, botões de cima e barra voltam")
	if n == 37:
		# ajuda de teclas e metas: compactas no jogo
		m.hud.metas_linhas.visible = false
		_ok(not m.hud.metas_linhas.visible, "as metas começam recolhidas")
		m.hud.metas_alternar()
		_ok(m.hud.metas_linhas.visible, "clicar no título abre as metas")
		m.hud._tempo_jogo = m.hud.TEMPO_DICA + 1.0
		m.hud.atualizar([])
		_ok(not m.hud.dica.visible, "a ajuda de teclas some depois dos primeiros minutos")
	if n == 38:
		print("FALHAS: ", falhas)
		quit(1 if falhas > 0 else 0)
	return false
