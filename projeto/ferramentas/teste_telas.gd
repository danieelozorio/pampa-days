extends SceneTree
## Teste sem tela: abre cada janela do HUD (e a tela inicial) em quatro tamanhos de tela e falha
## se algum botão sair da tela ou ficar cortado pela largura da janela.
## godot --headless --path projeto --script res://ferramentas/teste_telas.gd
const TAMANHOS := [Vector2i(1280, 720), Vector2i(390, 844), Vector2i(800, 450), Vector2i(844, 390)]
var m: Node
var n := 0
var falhas := 0
var tarefas: Array = []   # {nome, abrir: Callable}
var ti := 0
var si := 0               # tamanho atual
var aberto_em := 0
var fase := 0             # 0 abrir, 1 conferir

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	if not cond:
		print("FALHOU " + txt)
		falhas += 1

func _montar() -> void:
	var h = m.hud
	tarefas = [
		{"nome": "jogo (sem janela)", "abrir": func(): pass},
		{"nome": "loja sementes", "abrir": func(): h.abrir_loja("sementes")},
		{"nome": "loja materiais", "abrir": func(): h.abrir_loja("materiais")},
		{"nome": "loja bichos", "abrir": func(): h.abrir_loja("bichos")},
		{"nome": "loja obras", "abrir": func(): h.abrir_loja("obras")},
		{"nome": "bancada", "abrir": func(): h.abrir_bancada()},
		{"nome": "calendário", "abrir": func(): h.abrir_calendario()},
		{"nome": "menu Jogo", "abrir": func(): h.abrir_menu_jogo()},
		{"nome": "gráficos", "abrir": func(): h.abrir_graficos()},
		{"nome": "caderno", "abrir": func(): m.metas.abrir()},
		{"nome": "álbum", "abrir": func(): m.metas.abrir_album()},
		{"nome": "moradores", "abrir": func(): m.paineis.moradores()},
		{"nome": "página do morador", "abrir": func(): m.paineis.pagina(m.amizade.pessoa("Dra. Helena"))},
		{"nome": "presente", "abrir": func(): m.guardar("cha", 2); m.guardar("pao", 1); m.guardar("ovo", 3); m.paineis.presente({"nome": "Dra. Helena", "id": "medica"})},
		{"nome": "conserto", "abrir": func(): h.abrir_conserto(Itens.CONSERTOS.keys()[0])},
		{"nome": "obra", "abrir": func(): h.abrir_obra("galinheiro")},
		{"nome": "pergunta", "abrir": func(): h.perguntar("Dormir?", "Já está tarde. Quer ir para a cama e começar um novo dia?", [["Sim", func(): pass], ["Ainda não", func(): pass]])},
		{"nome": "conversa", "abrir": func(): m.paineis.conversa(m.amizade.pessoa("Dra. Helena").id, "Dra. Helena", "Buenas, Juca! Faz tempo que eu queria conversar contigo sobre o posto e sobre como anda a saúde da tua mãe. Se precisar de algo, é só chamar, tá?", [["Mais uma pergunta, por favor", func(): pass], ["Presentear", func(): pass], ["Até logo", func(): pass]])},
		{"nome": "conversa com aviso", "abrir": func(): m.paineis.conversa(m.amizade.pessoa("Dra. Helena").id, "Dra. Helena", "Buenas, Juca!", [["Até logo", func(): pass]]); h.aviso("O jogo estava pesado neste computador: liguei os gráficos leves. Dá para trocar em Jogo.")},
		{"nome": "tela inicial", "abrir": func(): _abrir_inicial()},
	]

func _abrir_inicial() -> void:
	var t := TelaInicial.new()
	t.name = "TelaInicial"
	m.hud.raiz.add_child(t)
	t.iniciar(m.hud)

func _botoes(no: Node, saida: Array) -> void:
	if no is CanvasItem and not (no as CanvasItem).visible:
		return
	if no is Button and (no as Button).is_visible_in_tree():
		saida.append(no)
	for f in no.get_children():
		_botoes(f, saida)

func _dentro_da_rolagem(b: Control) -> ScrollContainer:
	var p := b.get_parent()
	while p != null:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null

func _conferir(nome: String) -> void:
	var h = m.hud
	var tela := Rect2(Vector2.ZERO, h.raiz.size)
	var lista: Array = []
	_botoes(h.raiz, lista)
	var rot := "%s em %dx%d" % [nome, root.size.x, root.size.y]
	_ok(not lista.is_empty(), rot + ": nenhum botão visível")
	for b in lista:
		var b2: Button = b
		if b2.modulate.a < 0.05:
			continue
		var r := b2.get_global_rect()
		var rolagem := _dentro_da_rolagem(b2)
		var texto := b2.text if b2.text != "" else b2.tooltip_text
		if rolagem != null:
			# dentro da rolagem só a largura conta (a altura se alcança rolando)
			var rr := rolagem.get_global_rect()
			_ok(r.position.x >= rr.position.x - 1 and r.end.x <= rr.end.x + 1, "%s: botão \"%s\" cortado pela largura da janela (%d..%d de %d..%d)" % [rot, texto, r.position.x, r.end.x, rr.position.x, rr.end.x])
			_ok(rr.position.y >= -1 and rr.end.y <= tela.end.y + 1, "%s: a rolagem sai da tela" % rot)
		else:
			_ok(r.position.x >= -1 and r.end.x <= tela.end.x + 1 and r.position.y >= -1 and r.end.y <= tela.end.y + 1,
				"%s: botão \"%s\" fora da tela (%s de %s)" % [rot, texto, r, tela])
	if tarefa_jogo(nome):   # a barra de itens mostra os ícones e a barra de energia tem enchimento
		for i in h.vagas.size():
			var v: Dictionary = h.vagas[i]
			if m.mochila[i] != null:
				_ok(v.icone.texture != null and v.icone.size.x > 8.0, "%s: a vaga %d da barra está sem ícone (tamanho %s)" % [rot, i + 1, v.icone.size])
		_ok(h.barra_energia.size.x > 4.0, "%s: a barra de energia está sem enchimento (%s)" % [rot, h.barra_energia.size])
	var tin = h.raiz.get_node_or_null("TelaInicial")
	if tin != null:   # logo, faixa e caixa dos botões também têm que caber
		var pecas: Array = []
		_pecas(tin, pecas)
		for c in pecas:
			var cr: Rect2 = (c as Control).get_global_rect()
			_ok(cr.position.x >= -1 and cr.end.x <= tela.end.x + 1 and cr.position.y >= -1 and cr.end.y <= tela.end.y + 1, "%s: %s da tela inicial fora da tela (%s de %s)" % [rot, c.name if c.name != "" else c.get_class(), cr, tela])
	if h.painel_aberto and h.painel.visible and not h.tela_inicial_aberta:
		var pr: Rect2 = h.painel.get_global_rect()
		_ok(pr.position.x >= -1 and pr.end.x <= tela.end.x + 1 and pr.position.y >= -1 and pr.end.y <= tela.end.y + 1, "%s: a janela passa da tela (%s)" % [rot, pr])
		_ok(h.btn_x.is_visible_in_tree(), rot + ": o × de fechar não aparece")
		_ok(pr.position.x >= 11.0 and pr.end.x <= tela.end.x - 11.0, "%s: a janela sem margem de 12 px dos lados (%s)" % [rot, pr])
		if h.caixa_b.visible:   # com a barra de itens à vista, a janela fica acima dela
			_ok(pr.end.y <= h.caixa_b.get_global_rect().position.y + 1.0, "%s: a janela encosta na barra de itens (fim %d, barra em %d)" % [rot, pr.end.y, h.caixa_b.get_global_rect().position.y])
		if h.placa_aviso.modulate.a > 0.3 and h.lbl_aviso.text != "":   # o aviso não cobre a janela
			var ar: Rect2 = h.placa_aviso.get_global_rect()
			for bb in lista:   # o aviso pode passar pelo título, mas não cobre botão nem texto de baixo
				if (bb as Button).get_global_rect().intersects(ar):
					_ok(false, "%s: o aviso cobre o botão \"%s\" (%s sobre %s)" % [rot, (bb as Button).text, ar, (bb as Button).get_global_rect()])

			_ok(ar.position.x >= -1 and ar.end.x <= tela.end.x + 1, "%s: o aviso passa da tela (%s)" % [rot, ar])
			if h.coluna.visible:   # nem cobre relógio, pilas e energia
				for cc in h.coluna.get_children():
					if cc is Control and (cc as Control).visible:
						_ok(not ar.intersects((cc as Control).get_global_rect()), "%s: o aviso cobre a coluna do HUD (%s sobre %s)" % [rot, ar, (cc as Control).get_global_rect()])
			if h.botoes_topo.visible:
				_ok(not ar.intersects(h.botoes_topo.get_global_rect()), "%s: o aviso cobre os botões do alto" % rot)

func _pecas(no: Node, saida: Array) -> void:
	for f in no.get_children():
		if f is Control and (f as Control).visible and (f is TextureRect or f is Label or f is Button or f is PanelContainer):
			saida.append(f)
		_pecas(f, saida)

func tarefa_jogo(nome: String) -> bool:
	return nome.begins_with("jogo")

func _fechar() -> void:
	var h = m.hud
	var ti_n = h.raiz.get_node_or_null("TelaInicial")
	if ti_n != null:
		ti_n._entrar()
		ti_n.queue_free()
		h.tela_inicial_aberta = false
	h.fechar_painel()
	if h.tela_mapa.visible:
		h.alternar_mapa()

func _process(_d: float) -> bool:
	n += 1
	if n == 3:
		_montar()
		root.size = TAMANHOS[0]
	if n < 6:
		return false
	var h = m.hud
	if fase == 0:
		if ti == 0 and root.size != TAMANHOS[si]:
			root.size = TAMANHOS[si]
			n = 3
			return false
		tarefas[ti].abrir.call()
		fase = 1
		aberto_em = n
		return false
	# fase 1: espera a janela se encaixar e confere
	if n - aberto_em < 10:
		return false
	_conferir(tarefas[ti].nome)
	_fechar()
	fase = 0
	ti += 1
	if ti >= tarefas.size():
		ti = 0
		si += 1
		if si >= TAMANHOS.size():
			print("FALHAS: ", falhas)
			quit(1 if falhas > 0 else 0)
			return true
		root.size = TAMANHOS[si]
	return false
