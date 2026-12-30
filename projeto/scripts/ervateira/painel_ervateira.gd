class_name PainelErvateira
extends Node
## O quadro da ervateira: Produção, Estoque, Máquinas, Receitas, Minha marca, Encomendas, Reputação e Melhorias.
## Usa a janela do HUD (rolagem, foco, tela pequena), mais larga, com cartões verdes. Um lote sai com um toque em
## "Começar"; quem quiser escolhe receita, quantidade e capricho em "Ajustar".

const ABAS := [["producao", "Produção"], ["estoque", "Estoque"], ["maquinas", "Máquinas"], ["receitas", "Receitas"], ["marca", "Minha marca"],
	["encomendas", "Encomendas"], ["reputacao", "Reputação"], ["melhorias", "Melhorias"]]
const VERDE := Color("#1f3a2a")
const VERDE_L := Color("#2f5640")
const FOLHA := Color("#a4cc59")
const LARG := 880.0

var jogo: Node
var dona: Node
var aba := ""
var _raiz: Control            # o que este painel pôs na janela: se saiu da árvore, a janela é de outro
var _aviso: Label
var _barras: Array = []       # [barra, rótulo, lote]
var _t := 0.0
# escolhas do lote que está sendo ajustado
var _receita := ""
var _op := 0
var _vezes := 1
var _capricho := false
var _giro: Node3D

func iniciar(j: Node, d: Node) -> void:
	jogo = j
	dona = d

func aberto() -> bool:
	return jogo.hud != null and jogo.hud.painel_aberto and _raiz != null and is_instance_valid(_raiz) and _raiz.is_inside_tree()

func _process(dt: float) -> void:
	if _giro != null and is_instance_valid(_giro):
		_giro.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * .7) * .55
	_t += dt
	if _t > .5:
		_t = 0.0
		for b in _barras:
			if is_instance_valid(b[0]):
				b[0].value = dona.producao.progresso(b[2]) * 100.0
				b[1].text = _quanto_falta(b[2])

## Um lote ficou pronto com a janela aberta: mostra o novo estado sem perder a rolagem.
func refrescar() -> void:
	if aberto():
		abrir(aba, _aviso.text if is_instance_valid(_aviso) else "")

# ---------------------------------------------------------------- peças da janela
func _estilo(cor: Color, borda: Color, raio := 10, larg := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(larg)
	s.set_corner_radius_all(raio)
	s.content_margin_left = 12; s.content_margin_right = 12
	s.content_margin_top = 8; s.content_margin_bottom = 8
	return s

func _larg() -> float:
	return minf(LARG, jogo.hud.raiz.size.x - 2.0 * jogo.hud.MARGEM) - 60.0

func _estreita() -> bool:
	return _larg() < 640.0

func _cartao(pai: Control, destaque := false) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _estilo(Color(VERDE, .92), FOLHA if destaque else VERDE_L, 12, 2 if destaque else 1))
	pai.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	return v

func _grade(col: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 1 if _estreita() else col
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_raiz.add_child(g)
	return g

func _linha(pai: Control, sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	pai.add_child(h)
	return h

func _txt(pai: Control, t: String, tam := 14, negrito := false, cor := Color(0, 0, 0, 0), larg := 0.0) -> Label:
	var l: Label = jogo.hud._lbl(t, tam, negrito)
	if cor.a > 0:
		l.add_theme_color_override("font_color", cor)
	if larg >= 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = larg if larg > 0 else 120.0
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(l)
	return l

func _icone(pai: Control, id: String, lado := 46.0) -> TextureRect:
	var ic := TextureRect.new()
	ic.texture = jogo.hud.icone(id)
	ic.custom_minimum_size = Vector2(lado, lado)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.tooltip_text = ItensErva.nome(id) if (Itens.ITENS.has(id) or ItensErva.MEIO.has(id)) else ""
	pai.add_child(ic)
	return ic

func _bot(pai: Control, t: String, dica: String, acao: Callable, larg := 0.0) -> Button:
	var b: Button = jogo.hud._botao(pai, t, dica, acao)
	b.custom_minimum_size = Vector2(larg, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func _barra(pai: Control, v: float, cor := Color("#a4cc59")) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 100.0
	b.value = v
	b.show_percentage = false
	b.custom_minimum_size = Vector2(60, 13)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := _estilo(Color(0, 0, 0, .4), Color(1, 1, 1, .1), 6)
	var c := _estilo(cor, cor, 6, 0)
	for s in [f, c]:
		s.content_margin_left = 0; s.content_margin_right = 0; s.content_margin_top = 0; s.content_margin_bottom = 0
	b.add_theme_stylebox_override("background", f)
	b.add_theme_stylebox_override("fill", c)
	pai.add_child(b)
	return b

## As estrelas da qualidade, desenhadas (a fonte do jogo pode não ter o sinal).
func _estrelas(pai: Control, q: int, tam := 15.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(tam * 5.3, tam + 2)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.tooltip_text = "Qualidade: %s" % ItensErva.Q_NOMES[clampi(q, 1, 5) - 1]
	c.draw.connect(func():
		for k in 5:
			desenhar_estrela(c, Vector2(tam * (.55 + k * 1.05), tam * .58), tam * .52, Color(ItensErva.Q_CORES[q - 1]) if k < q else Color(1, 1, 1, .16)))
	pai.add_child(c)
	return c

static func desenhar_estrela(c: CanvasItem, p: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + PI * k / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * .45))
	c.draw_colored_polygon(pts, cor)

static func tempo(minutos: float) -> String:
	var m := maxi(0, int(ceil(minutos)))
	if m < 60:
		return "%d min" % m
	return "%dh%02d" % [m / 60, m % 60] if m % 60 != 0 else "%dh" % (m / 60)

func _quanto_falta(l: Dictionary) -> String:
	var a: float = dona.producao.agora()
	return "na fila" if float(l.ini) > a else "faltam " + tempo(float(l.fim) - a)

# ---------------------------------------------------------------- abrir
func abrir(qual := "", aviso := "") -> void:
	if qual == "":
		qual = aba if aba != "" else "producao"
	var hud: Node = jogo.hud
	var mesma := aberto() and qual == aba
	var rolagem: float = hud.p_rolagem.scroll_vertical if mesma else 0
	if not mesma:
		_receita = ""
	aba = qual
	_barras.clear()
	_giro = null
	hud._limpar_painel(["Ervateira", "Barbaquá do avô", "Pequena ervateira", "Ervateira regional"][clampi(dona.nivel(), 0, 3)] if not dona.marca.dados.criada else dona.marca.dados.nome)
	hud.larg_painel = LARG
	_raiz = VBoxContainer.new()
	_raiz.add_theme_constant_override("separation", 10)
	_raiz.custom_minimum_size.x = _larg()
	hud.p_corpo.add_child(_raiz)
	var hf := HFlowContainer.new()
	hf.add_theme_constant_override("h_separation", 6)
	hf.add_theme_constant_override("v_separation", 6)
	_raiz.add_child(hf)
	for a in ABAS:
		var novo: bool = a[0] == "encomendas" and dona.encomendas.tem_nova() and qual != "encomendas"
		var b := _bot(hf, a[1] + (" (nova)" if novo else ""), a[1], func(): abrir(a[0]))
		b.add_theme_font_size_override("font_size", hud._tam(15))
		b.set_meta("tam", 15)
		var eu: bool = qual == a[0] or (qual.begins_with("lote_") and a[0] == "producao")
		b.add_theme_stylebox_override("normal", _estilo(VERDE_L if eu else Color(VERDE, .85), FOLHA if eu else VERDE_L, 10, 2 if eu else 1))
		if eu:
			b.set_meta("foco", true)
	if qual.begins_with("lote_"):
		_aba_lote(qual.substr(5))
	else:
		call("_aba_" + qual)
	_aviso = _txt(_raiz, aviso, 15, true, Color("#ffd98a"))
	_aviso.visible = aviso != ""
	hud._botao(jogo.paineis._linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	await hud._centralizar()
	if mesma and aberto():
		hud.p_rolagem.scroll_vertical = int(rolagem)

func _dizer(t: String) -> void:
	abrir(aba, t)

# ---------------------------------------------------------------- Produção
func _aba_producao() -> void:
	var pr: ProducaoErva = dona.producao
	var topo := _linha(_raiz, 14)
	_txt(topo, "Do ramo ao pacote: cada máquina trabalha sozinha enquanto o Juca cuida do sítio. O que fica pronto vai para o estoque.", 14)
	_txt(topo, "Lenha: %d" % jogo.contar("lenha"), 14, true, FOLHA, -1.0)
	var levar := _na_mochila()
	if levar > 0:
		_bot(topo, "Guardar da mochila (%d)" % levar, "Passa os ramos e as ervas da mochila para o estoque", func():
			var n: int = pr.guardar_tudo()
			_dizer("Guardou %d no estoque." % n if n > 0 else "O estoque está cheio."))
	var g := _grade(3)
	for e in ItensErva.ETAPAS:
		_cartao_etapa(g, e)

func _na_mochila() -> int:
	var n := 0
	for v in jogo.mochila:
		if v != null and dona.producao.aceita(str(v.id)):
			n += int(v.n)
	return n

## A melhor receita para "Começar" com um toque: a que rende mais pilas com o que tem.
func _melhor(etapa: String) -> Dictionary:
	var pr: ProducaoErva = dona.producao
	var melhor := {}
	var vm := -1.0
	for r in pr.receitas_de(etapa):
		if pr.falta(r) != "":
			continue
		var ops: Array = pr.opcoes(r)
		if ops.is_empty():
			continue
		var v: float = valor_saida(r, ops[0], ops[0].vezes, false)
		if v > vm:
			vm = v
			melhor = {"r": r, "op": ops[0], "vezes": ops[0].vezes}
	return melhor

## Pilas estimadas do que sai de um lote (o que ainda está no meio do caminho vale pela erva cancheada).
func valor_saida(r: String, op: Dictionary, vezes: int, capricho: bool) -> float:
	var pr: ProducaoErva = dona.producao
	var p: float = pr.pontos_previstos(r, op, capricho)
	var sai: String = pr._id_sai(r, p)
	var n: int = int(ItensErva.RECEITAS[r].sai[1]) * vezes
	if Itens.ITENS.has(sai):
		return float(Itens.ITENS[sai].get("venda", 0)) * n
	return 45.0 * float(ItensErva.Q_PRECO[ItensErva.estrelas(p) - 1]) * (2.4 if sai.ends_with("_nat") else 1.0) * n

func _cartao_etapa(g: Control, e: String) -> void:
	var pr: ProducaoErva = dona.producao
	var k: int = ItensErva.ETAPAS.find(e)
	var nv: int = dona.nivel()
	var maq: String = ItensErva.MAQUINA[e][nv - 1]
	var fila: Array = pr.fila(e)
	var v := _cartao(g, not fila.is_empty())
	var h := _linha(v, 8)
	_txt(h, "%d. %s" % [k + 1, ItensErva.NOME_ETAPA[e]], 17, true, FOLHA)
	if maq != "":
		var filas := Control.new()   # bolinhas da fila
		var total: int = pr.FILA[nv - 1]
		filas.custom_minimum_size = Vector2(total * 13, 14)
		filas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		filas.tooltip_text = "Lotes nesta máquina: %d de %d" % [fila.size(), total]
		filas.draw.connect(func():
			for q in total:
				filas.draw_circle(Vector2(6 + q * 13, 7), 4.5, FOLHA if q < fila.size() else Color(1, 1, 1, .18)))
		h.add_child(filas)
	_txt(v, maq if maq != "" else "Abre na pequena ervateira (nível 2).", 13, false, Color(jogo.hud.CREME, .75))
	if maq == "":
		return
	if fila.is_empty():
		var m := _melhor(e)
		var l := _linha(v, 8)
		if m.is_empty():
			var motivo := _por_que_nao(e)
			_txt(l, motivo, 13, false, Color("#e8c79a"))
			_bot(l, "Ver", "Ver as receitas desta etapa", func(): abrir("lote_" + e))
			return
		_icone(l, m.op.ing.keys()[0], 38)
		var c: Dictionary = ItensErva.RECEITAS[m.r]
		_txt(l, "%s: %d" % [c.nome, int(c.sai[1]) * int(m.vezes)], 13)
	else:
		for lote in fila.slice(0, 2):
			var l := _linha(v, 8)
			_icone(l, lote.id_sai, 38)
			var q := VBoxContainer.new()
			q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			q.add_theme_constant_override("separation", 1)
			l.add_child(q)
			_txt(q, "%d de %s" % [int(lote.n), ItensErva.nome(ItensErva.base(lote.id_sai)).to_lower()], 13, true)
			var hb := _linha(q, 6)
			var b := _barra(hb, pr.progresso(lote) * 100.0)
			var rt := _txt(hb, _quanto_falta(lote), 12, false, Color(jogo.hud.CREME, .8), -1.0)
			_barras.append([b, rt, lote])
			_estrelas(q, ItensErva.estrelas(float(lote.p)), 11.0)
			if float(lote.ini) > pr.agora():
				_bot(l, "Tirar", "Tira este lote da fila e devolve tudo", func():
					pr.cancelar(lote)
					_dizer("O lote saiu da fila e o material voltou."))
		if fila.size() > 2:
			_txt(v, "e mais %d na fila" % (fila.size() - 2), 12, false, Color(jogo.hud.CREME, .7))
	if fila.size() < pr.FILA[nv - 1]:
		var hb2 := _linha(v, 8)
		var m2 := _melhor(e)
		if not m2.is_empty():
			_bot(hb2, "Começar" if fila.is_empty() else "Mais um lote", "Começa o maior lote que dá, com um toque", func():
				var erro: String = pr.iniciar_lote(m2.r, m2.op, m2.vezes, false)
				if erro == "":
					Som.tocar("colher", -6.0)
				_dizer(erro if erro != "" else "%s: lote na máquina." % ItensErva.NOME_ETAPA[e]))
		_bot(hb2, "Ajustar", "Escolher receita, quantidade e capricho", func(): abrir("lote_" + e))

func _por_que_nao(e: String) -> String:
	var pr: ProducaoErva = dona.producao
	var livre: Array = pr.receitas_de(e).filter(func(r): return pr.trancada(r) == "")
	if livre.is_empty():
		return pr.trancada(pr.receitas_de(e)[0]) if not pr.receitas_de(e).is_empty() else ""
	match e:
		"sapeco":
			if pr.tem("ramo_erva") < 3 and pr.tem("erva") < 3:
				return "Traga ramos frescos do erval (3 rendem 2)."
	return pr.falta(livre[0])

# ---------------------------------------------------------------- um lote, com calma
func _aba_lote(e: String) -> void:
	var pr: ProducaoErva = dona.producao
	var nv: int = dona.nivel()
	if not ItensErva.ETAPAS.has(e) or ItensErva.MAQUINA[e][nv - 1] == "":
		_txt(_raiz, "Esta etapa abre na pequena ervateira (nível 2).", 16)
		return
	_txt(_raiz, "%s · %s" % [ItensErva.NOME_ETAPA[e], ItensErva.MAQUINA[e][nv - 1]], 19, true, FOLHA)
	_txt(_raiz, ItensErva.EXPLICA[e], 14)
	for lote in pr.fila(e):
		var h := _linha(_cartao(_raiz, true), 10)
		_icone(h, lote.id_sai, 34)
		_txt(h, "%d de %s" % [int(lote.n), ItensErva.nome(ItensErva.base(lote.id_sai)).to_lower()], 14, true)
		_estrelas(h, ItensErva.estrelas(float(lote.p)), 12.0)
		var b := _barra(h, pr.progresso(lote) * 100.0)
		var rt := _txt(h, _quanto_falta(lote), 13, false, Color(0, 0, 0, 0), -1.0)
		_barras.append([b, rt, lote])
	var rs: Array = pr.receitas_de(e)
	if _receita == "" or not _receita in rs:
		var m := _melhor(e)
		_receita = m.r if not m.is_empty() else rs[0]
		_op = 0
		_vezes = 9999
		_capricho = false
	if rs.size() > 1:
		var hf := HFlowContainer.new()
		hf.add_theme_constant_override("h_separation", 6)
		hf.add_theme_constant_override("v_separation", 6)
		_raiz.add_child(hf)
		for r in rs:
			var trava: String = pr.trancada(r)
			var bt := _bot(hf, ItensErva.RECEITAS[r].nome, trava if trava != "" else ItensErva.RECEITAS[r].nome, func():
				_receita = r
				_op = 0
				_vezes = 9999
				abrir(aba))
			if r == _receita:
				bt.add_theme_stylebox_override("normal", _estilo(VERDE_L, FOLHA, 10, 2))
			elif trava != "" or pr.falta(r) != "":
				bt.modulate.a = .6
	var c: Dictionary = ItensErva.RECEITAS[_receita]
	var falta: String = pr.falta(_receita)
	var ops: Array = pr.opcoes(_receita)
	var v := _cartao(_raiz)
	if falta != "" or ops.is_empty():
		_txt(v, c.nome, 16, true)
		var h := _linha(v)
		for k in c.entra:
			_ingrediente(h, k, int(c.entra[k]))
		_seta(h)
		_saida(h, c)
		_txt(v, falta if falta != "" else "Falta material para um lote.", 14, false, Color("#ffb08a"))
		return
	_op = clampi(_op, 0, ops.size() - 1)
	var op: Dictionary = ops[_op]
	_vezes = clampi(_vezes, 1, int(op.vezes))
	if ops.size() > 1:   # qual qualidade gastar
		var ho := _linha(v, 6)
		_txt(ho, "Usar:", 14, false, Color(0, 0, 0, 0), -1.0)
		for k in ops.size():
			var id: String = ops[k].ing.keys()[0]
			var bo := _bot(ho, "%s (%d)" % [ItensErva.Q_NOMES[ItensErva.qualidade(id) - 1], pr.tem(id)], ItensErva.nome(id), func():
				_op = k
				_vezes = 9999
				abrir(aba))
			if k == _op:
				bo.add_theme_stylebox_override("normal", _estilo(VERDE_L, FOLHA, 10, 2))
	var h2 := _linha(v)
	for id in op.ing:
		_ingrediente(h2, id, int(op.ing[id]) * _vezes)
	var lenha: int = pr.lenha_de(_receita, op, _vezes)
	if lenha > 0:
		_ingrediente(h2, "lenha", lenha)
	_seta(h2)
	var p: float = pr.pontos_previstos(_receita, op, _capricho)
	var sai: String = pr._id_sai(_receita, p)
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 0)
	h2.add_child(vs)
	_icone(vs, sai, 56)
	_txt(vs, "%d" % (int(c.sai[1]) * _vezes), 15, true, Color(0, 0, 0, 0), -1.0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vi := VBoxContainer.new()
	vi.add_theme_constant_override("separation", 2)
	vi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_child(vi)
	_txt(vi, ItensErva.nome(ItensErva.base(sai)), 15, true)
	_estrelas(vi, ItensErva.estrelas(p), 15.0)
	_txt(vi, "%s · %d pontos de 100" % [ItensErva.Q_NOMES[ItensErva.estrelas(p) - 1], int(p)], 12, false, Color(jogo.hud.CREME, .8))
	_txt(vi, "Tempo: %s · Valor estimado: %d pilas" % [tempo(pr.duracao(_receita, _capricho)), int(valor_saida(_receita, op, _vezes, _capricho))], 13)
	var hq := _linha(v, 6)
	_txt(hq, "Quantidade", 14, true, Color(0, 0, 0, 0), -1.0)
	for d in [["-5", -5], ["-1", -1], ["+1", 1], ["+5", 5], ["Tudo", 9999]]:
		_bot(hq, d[0], "Mudar a quantidade", func():
			_vezes = clampi(_vezes + int(d[1]), 1, int(op.vezes))
			abrir(aba), 46)
	if e in pr.CONTA:
		var bc := _bot(hq, "Com capricho: %s" % ("sim" if _capricho else "não"), "Demora metade a mais e melhora a erva em 3 pontos", func():
			_capricho = not _capricho
			abrir(aba))
		if _capricho:
			bc.add_theme_stylebox_override("normal", _estilo(VERDE_L, FOLHA, 10, 2))
	var hc := _linha(_raiz)
	_txt(hc, "Lote de até %d. %s" % [pr.cap_lote(), _dica_qualidade(p)], 13, false, Color(jogo.hud.CREME, .8))
	var bg := _bot(hc, "Começar o lote", "Põe na máquina", func():
		var erro: String = pr.iniciar_lote(_receita, op, _vezes, _capricho)
		if erro == "":
			Som.tocar("colher", -6.0)
			_vezes = 9999
			abrir("producao", "%s: lote na máquina." % ItensErva.NOME_ETAPA[e])
		else:
			_dizer(erro))
	bg.add_theme_stylebox_override("normal", _estilo(Color("#3f7d3a"), FOLHA, 10, 2))

func _dica_qualidade(p: float) -> String:
	var q := ItensErva.estrelas(p)
	if q >= 5:
		return "Melhor que isso, só o do vô."
	return "Faltam %d pontos para %s." % [ceili(float(ItensErva.Q_PONTOS[q]) - p), String(ItensErva.Q_NOMES[q]).to_lower()]

func _ingrediente(pai: Control, id: String, n: int) -> void:
	var alvo := id
	if id.contains(":"):
		alvo = ("erva_" if id.begins_with("granel:") else "pac_") + id.get_slice(":", 1)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pai.add_child(v)
	_icone(v, alvo, 50)
	var tem: int = jogo.contar(alvo) if alvo in ["embalagem", "lenha"] else dona.producao.tem(alvo)
	var l := _txt(v, "%d de %d" % [n, tem], 13, true, Color("#ffb08a") if tem < n else jogo.hud.CREME, -1.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _saida(pai: Control, c: Dictionary) -> void:
	var s: String = c.sai[0]
	if s.contains(":"):
		s = ("erva_" if s.begins_with("granel:") else "pac_") + s.get_slice(":", 1)
	var v := VBoxContainer.new()
	pai.add_child(v)
	_icone(v, s, 50)
	_txt(v, str(c.sai[1]), 13, true, Color(0, 0, 0, 0), -1.0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _seta(pai: Control) -> void:
	var s := Control.new()
	s.custom_minimum_size = Vector2(34, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.draw.connect(func():
		s.draw_line(Vector2(4, 15), Vector2(24, 15), FOLHA, 4.0)
		s.draw_colored_polygon(PackedVector2Array([Vector2(20, 6), Vector2(33, 15), Vector2(20, 24)]), FOLHA))
	pai.add_child(s)

# ---------------------------------------------------------------- Estoque
func _aba_estoque() -> void:
	var pr: ProducaoErva = dona.producao
	var h := _linha(_raiz, 12)
	_txt(h, "Ocupado: %d de %d" % [pr.total(), pr.cap_estoque()], 15, true, Color(0, 0, 0, 0), -1.0)
	_barra(h, 100.0 * pr.total() / pr.cap_estoque(), FOLHA if pr.total() < pr.cap_estoque() * .9 else Color("#e08a4a"))
	var levar := _na_mochila()
	if levar > 0:
		_bot(h, "Guardar da mochila (%d)" % levar, "Passa os ramos e as ervas da mochila para o estoque", func():
			var n: int = pr.guardar_tudo()
			_dizer("Guardou %d no estoque." % n if n > 0 else "O estoque está cheio."))
	_ganchos()
	if pr.estoque.is_empty():
		_txt(_raiz, "Nada guardado ainda. Traga ramos do erval na mochila e guarde aqui.", 16)
		return
	var ids: Array = pr.estoque.keys()
	ids.sort_custom(func(a, b): return _ordem(a) < _ordem(b))
	var g := _grade(2)
	for id in ids:
		var v := _cartao(g)
		var l := _linha(v)
		_icone(l, id, 52)
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 1)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(t)
		_txt(t, "%d × %s" % [pr.tem(id), ItensErva.nome(ItensErva.base(id))], 15, true)
		_estrelas(t, ItensErva.qualidade(id) if ItensErva.pronta(id) else ItensErva.estrelas(pr.pontos(id)), 13.0)
		if pr.valor(id) > 0:
			_txt(t, "%d pilas cada" % pr.valor(id), 13, false, Color(jogo.hud.CREME, .8))
		if pr.id_mochila(id) != "":
			var bs := VBoxContainer.new()
			bs.add_theme_constant_override("separation", 4)
			l.add_child(bs)
			_bot(bs, "Pegar", "Leva para a mochila (até 10)", func():
				var n: int = pr.pegar(id, 10)
				_dizer("Pegou %d." % n if n > 0 else "A mochila está cheia."))
			if pr.valor(id) > 0:
				_bot(bs, "Vender tudo", "Manda para a caixa de remessa: paga amanhã cedo", func():
					var n: int = pr.para_caixa(id, 9999)
					jogo.salvar()
					_dizer("%d foram para a caixa de remessa. Pagam amanhã cedo." % n))

## Ganchos de ferramenta: sobra vaga na mochila para quem tem de tudo.
func _ganchos() -> void:
	var pr: ProducaoErva = dona.producao
	var tem: Array = []
	for v in jogo.mochila:
		if v != null and Itens.ITENS[v.id].tipo == "ferramenta" and not v.id in pr.gancho:
			tem.append(v.id)
	if tem.is_empty() and pr.gancho.is_empty():
		return
	var v := _cartao(_raiz)
	_txt(v, "Ganchos de ferramenta: toque para pendurar o que não está usando ou pegar de volta.", 13)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 6)
	h.add_theme_constant_override("v_separation", 6)
	v.add_child(h)
	for id in pr.gancho + tem:
		var la: bool = id in pr.gancho
		var b := _bot(h, "", "%s: %s" % [Itens.nome(id), "pegar de volta" if la else "pendurar"], func():
			var erro: String = pr.despendurar(id) if la else pr.pendurar(id)
			_dizer(erro if erro != "" else "%s: %s." % [Itens.nome(id), "de volta na mochila" if la else "no gancho"]), 46)
		b.icon = jogo.hud.icone(id)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(50, 50)
		if la:
			b.add_theme_stylebox_override("normal", _estilo(VERDE_L, FOLHA, 10, 2))

func _ordem(id: String) -> int:
	var b := ItensErva.base(id)
	for k in 6:
		if b == ["ramo_erva", "erva", "marcela", "sapecada", "seca", "cancheada"][k] or b == ["", "", "", "sapecada_nat", "seca_nat", "cancheada_nat"][k]:
			return k
	return 10 + ItensErva.ORDEM.find(ItensErva.variedade(id)) * 20 + (10 if b.begins_with("pac_") else 0) - ItensErva.qualidade(id)

# ---------------------------------------------------------------- Máquinas
func _aba_maquinas() -> void:
	var pr: ProducaoErva = dona.producao
	var nv: int = dona.nivel()
	_txt(_raiz, "Lotes de até %d, %d na fila de cada máquina. %s" % [pr.cap_lote(), pr.FILA[nv - 1],
		["Cada nível da ervateira traz máquinas mais ligeiras e uma erva melhor.", "As máquinas novas trabalham 15% mais depressa e dão 3 pontos de qualidade por etapa.",
		"As máquinas trabalham 30% mais depressa e dão 6 pontos de qualidade por etapa."][nv - 1]], 14)
	if nv >= 3:
		var h := _linha(_cartao(_raiz, pr.automatico), 12)
		_txt(h, "Produção em linha: o lote pronto passa sozinho para a máquina seguinte, até a moagem.", 14)
		_bot(h, "Ligada" if pr.automatico else "Desligada", "Liga e desliga a passagem automática", func():
			pr.automatico = not pr.automatico
			_dizer("Produção em linha %s." % ("ligada" if pr.automatico else "desligada")))
	var g := _grade(2)
	for e in ItensErva.ETAPAS:
		var on: bool = pr.rodando(e)
		var v := _cartao(g, on)
		var maq: String = ItensErva.MAQUINA[e][nv - 1]
		var h := _linha(v)
		_txt(h, maq if maq != "" else ItensErva.NOME_ETAPA[e], 16, true, FOLHA)
		_txt(h, "trabalhando" if on else ("parada" if maq != "" else "nível 2"), 12, true, Color("#f2c65a") if on else Color(jogo.hud.CREME, .55), -1.0)
		_txt(v, ItensErva.EXPLICA[e], 13)
		if nv < 3 and ItensErva.MAQUINA[e][nv] != maq:
			_txt(v, "No próximo nível: %s." % String(ItensErva.MAQUINA[e][nv]).to_lower(), 12, false, Color("#e8c79a"))
	var lh := _linha(_cartao(_raiz))
	_icone(lh, "lenha", 44)
	_txt(lh, "Lenha: %d. O forno e o secador gastam 1 feixe a cada %d folhas. Vem dos tocos da lavoura, da poda do erval, ou da estrada." % [jogo.contar("lenha"), pr.LENHA_CADA], 14)
	_bot(lh, "Comprar 5 (%d pilas)" % (ItensErva.PRECO_LENHA * 5), "O carreteiro entrega na hora", func():
		if jogo.pilas < ItensErva.PRECO_LENHA * 5:
			_dizer("Faltam %d pilas." % (ItensErva.PRECO_LENHA * 5 - jogo.pilas))
			return
		jogo.pilas -= ItensErva.PRECO_LENHA * 5
		jogo.guardar("lenha", 5)
		_dizer("Chegaram 5 feixes de lenha."))
	if nv >= 2:
		var le := _linha(_cartao(_raiz))
		_icone(le, "embalagem", 44)
		_txt(le, "Embalagens: %d. Uma para cada pacote." % jogo.contar("embalagem"), 14)
		_bot(le, "Comprar 10 (40 pilas)", "Papel, barbante e o rótulo da marca", func():
			var erro: String = jogo.comprar("embalagem")
			_dizer(erro if erro != "" else "Chegaram 10 embalagens."))

# ---------------------------------------------------------------- Receitas
func _aba_receitas() -> void:
	var pr: ProducaoErva = dona.producao
	_txt(_raiz, "Quanto rende cada erva, pronta, na qualidade comum. Erva melhor vende por até 60% a mais.", 14)
	var g := _grade(2)
	for v in ItensErva.ORDEM:
		var x: Dictionary = ItensErva.VARIEDADES[v]
		var r := ""
		for q in ItensErva.RECEITAS:
			if ItensErva.RECEITAS[q].sai[0] == "granel:" + v:
				r = q
		var trava: String = pr.trancada(r)
		var c := _cartao(g)
		var h := _linha(c)
		_icone(h, "pac_" + v, 58)
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 1)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		_txt(t, "Erva " + x.nome, 16, true, FOLHA if trava == "" else Color(jogo.hud.CREME, .6))
		_txt(t, x.dica, 13)
		_txt(t, "Saquinho %d · pacote %d pilas · +%d de energia por mate" % [x.granel, x.pacote, x.energia], 13, true)
		var ing: Array = []
		for k in ItensErva.RECEITAS[r].entra:
			ing.append("%d de %s" % [int(ItensErva.RECEITAS[r].entra[k]), ProducaoErva.nome_ing(k).to_lower()])
		_txt(t, "%s dá %d. %s." % [Itens.juntar(ing), int(ItensErva.RECEITAS[r].sai[1]), tempo(ItensErva.RECEITAS[r].min)], 12, false, Color(jogo.hud.CREME, .75))
		if trava != "":
			_txt(t, trava, 13, true, Color("#ffb08a"))
	var como := _cartao(_raiz)
	_txt(como, "Como a erva fica melhor", 16, true, FOLHA)
	_txt(como, "Regue o erval todo dia e pode no inverno. Pé que já rebrotou dá folha melhor. No sapeco, na secagem e na moagem, faça com capricho. Máquina melhor e prática também contam: você já terminou %d lotes." % pr.feitos, 14)

# ---------------------------------------------------------------- Minha marca
func _aba_marca() -> void:
	var m: Node = dona.marca
	if dona.nivel() < 2:
		_txt(_raiz, "A marca nasce com a pequena ervateira (nível 2). Por enquanto, a erva sai no saquinho de pano, como a do avô.", 16)
		return
	var h: BoxContainer = VBoxContainer.new() if _estreita() else HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_raiz.add_child(h)
	h.add_child(_previa(Vector2(250, 330)))
	var f := VBoxContainer.new()
	f.add_theme_constant_override("separation", 6)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(f)
	var hn := _linha(f)
	_txt(hn, "Nome", 14, true, FOLHA, -1.0)
	hn.add_child(_campo(m.dados.nome, 24, func(t): m.dados.nome = t if t.strip_edges() != "" else m.padrao().nome))
	_bot(hn, "Sugerir", "Uma ideia de nome", func():
		m.dados.nome = m.NOMES[(m.NOMES.find(m.dados.nome) + 1) % m.NOMES.size()]
		_marca_mudou())
	var hs := _linha(f)
	_txt(hs, "Slogan", 14, true, FOLHA, -1.0)
	hs.add_child(_campo(m.dados.slogan, 34, func(t): m.dados.slogan = t))
	_bot(hs, "Outro", "Uma ideia de slogan", func():
		m.dados.slogan = m.SLOGANS[(m.SLOGANS.find(m.dados.slogan) + 1) % m.SLOGANS.size()]
		_marca_mudou())
	for q in [["cor1", "Cor principal"], ["cor2", "Cor do detalhe"]]:
		var hc := HFlowContainer.new()
		hc.add_theme_constant_override("h_separation", 5)
		f.add_child(hc)
		_txt(hc, q[1], 14, true, FOLHA, -1.0).custom_minimum_size.x = 118
		for c in m.CORES:
			var b := Button.new()
			b.custom_minimum_size = Vector2(30, 30)
			b.tooltip_text = q[1]
			var eu: bool = m.dados[q[0]] == c
			for est in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(est, _estilo(Color(c), Color.WHITE if eu or est != "normal" else Color(0, 0, 0, .4), 8, 3 if eu else 1))
			b.pressed.connect(func():
				m.dados[q[0]] = c
				_marca_mudou())
			hc.add_child(b)
	var sm := HFlowContainer.new()
	sm.add_theme_constant_override("h_separation", 5)
	sm.add_theme_constant_override("v_separation", 5)
	f.add_child(sm)
	_txt(sm, "Símbolo", 14, true, FOLHA, -1.0).custom_minimum_size.x = 118
	for s in m.SIMBOLOS:
		var ok: bool = m.liberado_simbolo(s)
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 44)
		b.icon = m.simbolo(s)
		b.expand_icon = true
		b.disabled = not ok
		b.tooltip_text = m.SIMBOLOS[s] if ok else "%s: abre com a reputação %s" % [m.SIMBOLOS[s], dona.nome_reputacao(int(m.SIMBOLO_REP[s]))]
		b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, .2))
		for est in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb := _estilo(VERDE_L if m.dados.simbolo == s else Color(VERDE, .9), FOLHA if m.dados.simbolo == s or est == "hover" else VERDE_L, 8, 2 if m.dados.simbolo == s else 1)
			sb.content_margin_left = 5; sb.content_margin_right = 5; sb.content_margin_top = 5; sb.content_margin_bottom = 5
			b.add_theme_stylebox_override(est, sb)
		b.pressed.connect(func():
			m.dados.simbolo = s
			_marca_mudou())
		sm.add_child(b)
	for q in [["ilustra", "Paisagem", m.ILUSTRAS], ["estilo", "Letra", m.ESTILOS], ["tipo", "Embalagem", m.TIPOS]]:
		var hq := HFlowContainer.new()
		hq.add_theme_constant_override("h_separation", 5)
		hq.add_theme_constant_override("v_separation", 5)
		f.add_child(hq)
		_txt(hq, q[1], 14, true, FOLHA, -1.0).custom_minimum_size.x = 118
		for k in q[2].size():
			var ok: bool = q[0] != "tipo" or m.liberado_tipo(k)
			var b := _bot(hq, q[2][k], q[2][k] if ok else "Abre com a reputação %s" % dona.nome_reputacao(int(m.TIPO_REP[k])), func():
				m.dados[q[0]] = k
				_marca_mudou())
			b.disabled = not ok
			b.add_theme_font_size_override("font_size", jogo.hud._tam(14))
			if int(m.dados[q[0]]) == k:
				b.add_theme_stylebox_override("normal", _estilo(VERDE_L, FOLHA, 10, 2))
	if not m.dados.criada:
		var hb := _linha(_raiz)
		_txt(hb, "Gostou? Registre a marca: ela vai para os pacotes, a fachada, as encomendas e o festival. Dá para mudar quando quiser.", 14)
		var bb := _bot(hb, "Registrar a marca", "Fazer a marca valer", func():
			m.dados.criada = true
			m.mudou()
			Som.tocar("comemorar", -4.0)
			dona.missoes.conferir()
			_dizer("%s está registrada. O letreiro já está na fachada!" % m.dados.nome))
		bb.add_theme_stylebox_override("normal", _estilo(Color("#3f7d3a"), FOLHA, 10, 2))

func _marca_mudou() -> void:
	dona.marca.mudou()
	abrir("marca")

func _campo(valor: String, maximo: int, muda: Callable) -> LineEdit:
	var l := LineEdit.new()
	l.text = valor
	l.max_length = maximo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(180, 36)
	l.add_theme_font_override("font", jogo.hud.fonte_b)
	l.add_theme_font_size_override("font_size", jogo.hud._tam(16))
	l.text_changed.connect(func(t):   # a prévia muda enquanto escreve, sem refazer a janela
		muda.call(t)
		dona.marca.mudou())
	return l

## O pacote da marca em 3D, girando devagar.
func _previa(tam: Vector2) -> Control:
	var cx := SubViewportContainer.new()
	cx.custom_minimum_size = tam
	cx.stretch = true
	cx.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	cx.add_child(vp)
	var c := Node3D.new()
	vp.add_child(c)
	_giro = Node3D.new()
	c.add_child(_giro)
	_giro.add_child(dona.marca.pacote("tradicional"))
	for k in 2:   # duas irmãs atrás, para ver a linha
		var p: MeshInstance3D = dona.marca.pacote(["marcela", "premium"][k])
		p.position = Vector3(-.42 + .84 * k, 0, -.55)
		p.scale = Vector3.ONE * .82
		p.rotation.y = .25 - .5 * k
		c.add_child(p)
	var chao := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .8; cm.bottom_radius = .84; cm.height = .06
	chao.mesh = cm
	chao.material_override = jogo.hud._mat(Color("#8a6040"))
	chao.position = Vector3(0, -.03, -.2)
	c.add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 30
	c.add_child(cam)
	cam.look_at_from_position(Vector3(0, .85, 2.75), Vector3(0, .42, -.05))
	var sol := DirectionalLight3D.new()
	c.add_child(sol)
	sol.look_at_from_position(Vector3(.7, 1.4, 1.5), Vector3.ZERO)
	sol.light_energy = .9
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff1dc")
	env.ambient_light_energy = .55
	we.environment = env
	c.add_child(we)
	return cx

# ---------------------------------------------------------------- Encomendas
func _aba_encomendas() -> void:
	var en: EncomendasErva = dona.encomendas
	en.viu()
	_txt(_raiz, "Encomenda é convite, não obrigação: aceite só o que der. Paga mais que a caixa de remessa e espalha o nome da ervateira.", 14)
	for par in [["Em aberto", en.aceitas, true], ["Pedidos no quadro", en.ofertas, false]]:
		if par[1].is_empty() and par[2]:
			continue
		_txt(_raiz, par[0], 17, true, FOLHA)
		if par[1].is_empty():
			_txt(_raiz, "Nenhum pedido hoje. Os recados chegam de manhã.", 14)
		for o in par[1]:
			var tenho: int = en.tenho(o)
			var v := _cartao(_raiz, par[2] and tenho >= int(o.n))
			var h := _linha(v, 12)
			_icone(h, o.item, 58)
			var t := VBoxContainer.new()
			t.add_theme_constant_override("separation", 1)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(t)
			_txt(t, String(o.quem) + (" · contrato de %d semanas" % int(o.semanas) if int(o.semanas) > 1 else ""), 16, true)
			_txt(t, "“%s”" % o.recado, 13, false, Color(jogo.hud.CREME, .85))
			var hq := _linha(t, 8)
			_txt(hq, "%s · tem %d" % [Itens.plural(o.item, int(o.n)), tenho], 14, true, Color("#ffb08a") if tenho < int(o.n) else FOLHA, -1.0)
			_estrelas(hq, int(o.q), 12.0)
			var prazo: String = ("até o dia %d da %s" % [Calendario.dia_estacao(int(o.prazo)), Calendario.estacao(int(o.prazo)).to_lower()]) if par[2] else "%d dias de prazo" % int(o.dias)
			_txt(t, "%d pilas · +%d de reputação · %s" % [int(o.paga), int(o.rep), prazo], 13)
			var bs := VBoxContainer.new()
			bs.add_theme_constant_override("separation", 4)
			bs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(bs)
			if par[2]:
				var b := _bot(bs, "Entregar", "Usa a erva do estoque e da mochila", func(): _dizer(en.entregar(int(o.id))), 104)
				b.disabled = tenho < int(o.n)
			else:
				_bot(bs, "Aceitar", "Pegar esta encomenda", func():
					var erro: String = en.aceitar(int(o.id))
					_dizer(erro if erro != "" else "Encomenda anotada no quadro."), 104)
				_bot(bs, "Recusar", "Sem problema nenhum", func():
					en.recusar(int(o.id))
					_dizer("Fica para a próxima."), 104)

# ---------------------------------------------------------------- Reputação e missões
func _aba_reputacao() -> void:
	var n: int = dona.reputacao_nivel()
	var v := _cartao(_raiz, true)
	var h := _linha(v)
	_txt(h, dona.nome_reputacao(), 20, true, jogo.hud.OURO)
	_txt(h, "%d de reputação" % int(dona.rep), 14, false, Color(0, 0, 0, 0), -1.0)
	if n < 5:
		var a := float(dona.REP_PONTOS[n - 1])
		var b := float(dona.REP_PONTOS[n])
		_barra(v, (dona.rep - a) / (b - a) * 100.0, Color("#f2c65a"))
		_txt(v, "Com %d: %s. %s" % [int(b), dona.nome_reputacao(n + 1), dona.REP_ABRE[n]], 14)
	else:
		_txt(v, dona.REP_ABRE[4], 14)
	_txt(v, "Sobe com venda de erva boa, encomendas, missões e o festival. Ervas vendidas até hoje: %d." % dona.total_vendido(), 13, false, Color(jogo.hud.CREME, .8))
	_txt(_raiz, "O segredo do mate", 17, true, FOLHA)
	var g := _grade(2)
	for m in dona.missoes.MISSOES:
		var feita: bool = dona.missoes.feitas.has(m.id)
		var da: bool = dona.missoes.comecou(m.id)
		var c := _cartao(g, da and not feita)
		_txt(c, m.nome if da else "Ainda por vir", 15, true, Color("#f2c65a") if feita else (FOLHA if da else Color(jogo.hud.CREME, .5)))
		var pg: String = dona.missoes.progresso(m.id)
		_txt(c, "Cumprida." if feita else (m.faz + (" (%s)" % pg if pg != "" else "") if da else "Termine as anteriores."), 13)
	if not dona.trofeus.is_empty():
		_txt(_raiz, "Troféus do Festival do Chimarrão", 17, true, FOLHA)
		var ht := _linha(_raiz)
		for ano in dona.trofeus:
			_txt(ht, "Ano %s: %s" % [ano, ["", "bronze", "prata", "ouro"][int(dona.trofeus[ano])]], 15, true, Color(["", "#c98a4b", "#cfd6dd", "#ffd36b"][int(dona.trofeus[ano])]), -1.0)

# ---------------------------------------------------------------- Melhorias
func _aba_melhorias() -> void:
	var p: Dictionary = jogo.obras.proxima("ervateira")
	if p.is_empty():
		_txt(_raiz, "A ervateira está do tamanho do sonho. Agora é cuidar da erva, da marca e da roda de mate.", 16)
	else:
		var v := _cartao(_raiz, true)
		var h := _linha(v, 14)
		_icone(h, "obra_ervateira", 120)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		_txt(t, p.nome, 18, true, FOLHA)
		_txt(t, p.texto, 14)
		_txt(t, p.ganho, 14, true, jogo.hud.OURO)
		var hc := HFlowContainer.new()
		hc.add_theme_constant_override("h_separation", 14)
		v.add_child(hc)
		_custo(hc, "pilas", jogo.pilas, int(p.pilas))
		for id in p.custo:
			_custo(hc, id, jogo.contar(id), int(p.custo[id]))
		var falta: String = jogo.obras.falta(p.custo, int(p.pilas))
		_txt(v, "Está tudo na mão: saia para o pátio e aperte F na frente da ervateira." if falta == "" else falta + ".", 14, false, FOLHA if falta == "" else Color("#ffb08a"))
	var g := _grade(3)
	for k in 3:
		var c := _cartao(g, dona.nivel() == k + 1)
		_txt(c, "%d. %s" % [k + 1, dona.NOMES_NIVEL[k + 1]], 15, true, FOLHA)
		_txt(c, "Lotes de %d · fila de %d · estoque para %d" % [ProducaoErva.CAP_LOTE[k], ProducaoErva.FILA[k], ProducaoErva.CAP_ESTOQUE[k]], 13)
		_txt(c, ["Sapeco, secagem, cancheamento e moagem tradicional.", "Tambor, soque, moinho, mistura e embalagem com a tua marca.", "Máquinas em linha, erva premium, contratos e exportação."][k], 13, false, Color(jogo.hud.CREME, .8))

func _custo(pai: Control, id: String, tem: int, precisa: int) -> void:
	var h := HBoxContainer.new()
	pai.add_child(h)
	_icone(h, id, 34)
	_txt(h, "%d de %d" % [mini(tem, precisa), precisa], 14, true, FOLHA if tem >= precisa else Color("#ffb08a"), -1.0)
