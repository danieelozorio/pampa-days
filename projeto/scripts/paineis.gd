extends Node
## Janelas dos lugares de fora do sítio: conversa com retrato, balcão das lojas, estrada
## (viajar), mural de encomendas, ferreiro e a prova de tiro de laço. Usa o painel do hud.gd;
## as regras e os preços estão em atividades.gd.

var jogo: Node
var hud: CanvasLayer
var _retratos := {}   # pessoa -> textura (desenhada uma vez)

func iniciar(j: Node) -> void:
	jogo = j
	hud = j.hud

# ---------------------------------------------------------------- peças das janelas
## Largura do texto ao lado de um retrato: a normal, ou menos se a tela é estreita (margem de 12 px nos lados).
func _larg_fala(normal: float, lado_retrato: float) -> float:
	var sobra: float = hud.raiz.size.x - 2.0 * hud.MARGEM - 28.0 - 18.0 - (lado_retrato + 6.0) - 14.0 - 12.0
	return maxf(120.0, minf(normal, sobra))

func _linha_botoes(fixa := false) -> HFlowContainer:   # os botões quebram de linha em tela estreita; fixa = fica embaixo, sem rolar
	var hb := HFlowContainer.new()
	hb.add_theme_constant_override("h_separation", 10)
	hb.add_theme_constant_override("v_separation", 6)
	hb.alignment = FlowContainer.ALIGNMENT_END
	(hud.p_rodape if fixa else hud.p_corpo).add_child(hb)
	return hb

func _aviso() -> Label:
	var l: Label = hud._lbl("", 14)
	l.add_theme_color_override("font_color", Color("#ffb08a"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 430
	return l

func _fundo(cor: Color, borda: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(0)
	return s

## Retrato de uma pessoa: busto do modelo, com fundo claro e moldura.
func _moldura(pai: Control, id: String, lado: float, nome := "") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _fundo(Color("#a9c58a"), hud.BORDA))
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.clip_contents = true
	pai.add_child(p)
	var t := TextureRect.new()
	t.texture = retrato(id, nome)
	t.custom_minimum_size = Vector2(lado, lado)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.add_child(t)

func retrato(id: String, nome := "") -> Texture2D:
	if _retratos.has(id + nome):
		return _retratos[id + nome]
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var o: Node3D = jogo.lugares.pessoa(id, nome)
	vp.add_child(o)
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	an.play("parado")
	an.advance(.2)
	var alto: float = (o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_aabb().end.y
	var esc: float = (o.get_node("Juca") as Node3D).scale.y      # pessoas têm alturas diferentes
	var pintada: bool = jogo.lugares.VARIANTES.get(nome, {}).get("pintada", false)      # modelo próprio: a cabeça cresce (coque, chapéu), então enquadra mais alto e com folga
	var c := Vector3(0, (1.27 if pintada else minf(alto, 1.75) - (.40 if id in Rostos.CHAPEU or id == "padeira" else .36)) * esc, 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var chapeu: bool = id in Rostos.CHAPEU or id == "padeira"      # chapéu grande: abre o enquadramento
	cam.size = (.98 if pintada else (1.2 if chapeu else .98)) * esc
	vp.add_child(cam)
	cam.look_at_from_position(c + (Vector3(1.0, .08, .12) if pintada else Vector3(1.0, .12, .42)).normalized() * 6.0, c)
	var sol := DirectionalLight3D.new()
	vp.add_child(sol)
	sol.look_at_from_position(c + (Vector3(1.4, 1.2, .5) if pintada else Vector3(1.2, 1.3, 1.0)), c)
	sol.light_energy = 1.15 if pintada else .8
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff4e2")
	env.ambient_light_energy = 1.0 if pintada else .6
	amb.environment = env
	vp.add_child(amb)
	_retratos[id + nome] = vp.get_texture()
	_revelar(vp, an)
	return _retratos[id + nome]

## espera o esqueleto assumir a pose "parado" (senão sai de braços abertos) e só então desenha
func _revelar(vp: SubViewport, an: AnimationPlayer) -> void:
	for _i in 3:
		await get_tree().process_frame
		if not is_instance_valid(vp):
			return
		an.advance(.05)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _foto(id: String) -> Texture2D:
	var c := "res://assets/texturas/lugares/foto_%s.jpg" % id
	return load(c) if ResourceLoader.exists(c) else null

# ---------------------------------------------------------------- conversa
## Balão de conversa embaixo da tela: retrato, fala e botões [[texto, ação], ...].
func conversa(id: String, nome: String, fala: String, botoes: Array) -> void:
	hud._limpar_painel(nome)
	hud.painel_com_pessoa = true
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hud.p_corpo.add_child(hb)
	var lado := 84.0 if hud.raiz.size.x < 700.0 else 116.0
	_moldura(hb, id, lado, nome)
	var l: Label = hud._lbl(fala, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _larg_fala(420.0, lado)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(l)
	var bt := _linha_botoes(true)
	for b in botoes:
		var acao: Callable = b[1]
		hud._botao(bt, b[0], b[0], func():
			hud.fechar_painel()
			acao.call())
	_embaixo()

## Põe o painel na parte de baixo da tela, para o jogo aparecer em cima.
func _embaixo() -> void:
	await hud._centralizar()
	if hud.painel_aberto:   # embaixo, mas acima da barra de itens (que some em tela baixa)
		var chao: float = hud.raiz.size.y - hud._res_baixo()
		hud.painel.position.y = maxf(hud.painel.position.y, chao - hud.painel.size.y)

# ---------------------------------------------------------------- amizade e presentes
## "♥♥♥♡♡" com os corações cheios e os que faltam.
func coracoes_texto(p: Dictionary) -> String:
	var c: int = jogo.amizade.coracoes(p.id)
	var m: int = jogo.amizade.coracoes_max(p)
	return "♥".repeat(c) + "♡".repeat(m - c)

const GOSTOS := {"adora": ["Adora", "♥♥"], "gosta": ["Gosta", "♥"], "nao_gosta": ["Não gosta", "✖"], "odeia": ["Odeia", "✖✖"], "neutro": ["Tanto faz", "·"]}

## Cabeçalho com retrato, nome, corações e aniversário (presente e caderno).
func _cabecalho(p: Dictionary) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hud.p_corpo.add_child(hb)
	_moldura(hb, p.retrato, 96, p.nome)
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(vb)
	vb.add_child(hud._lbl("%s · %s" % [p.nome, p.papel], 18, true))
	vb.add_child(CoracoesUi.novo(jogo.amizade.coracoes(p.id), jogo.amizade.coracoes_max(p), 22.0))
	vb.add_child(hud._lbl("Aniversário: %s, dia %d" % [Calendario.ESTACOES[int(p.aniversario[0])], int(p.aniversario[1])], 14))

## Janela de presente: retrato, corações e, em cada item, o que o Juca já sabe do gosto da pessoa.
func presente(n: Dictionary) -> void:
	var A: Amizade = jogo.amizade
	var p: Dictionary = A.pessoa(n.nome)
	hud._limpar_painel("Presente para %s" % n.nome)
	hud.ilustra.tipo = "coracao"
	_cabecalho(p)
	hud._texto("1 presente por dia e 2 por semana (no aniversário, sem limite). Gosto que ainda não se descobriu: dê o presente para ver a reação.", 14)
	var aviso_l := _aviso()
	var vistos := {}
	for v in jogo.mochila:
		if v == null or vistos.has(v.id) or Itens.ITENS[v.id].tipo == "ferramenta":
			continue
		vistos[v.id] = true
		var id: String = v.id
		var sub := func() -> String:
			var g: String = A.sabe(p.id, id)
			return "você tem %d · %s" % [jogo.contar(id), ("%s %s" % [GOSTOS[g][1], GOSTOS[g][0]]) if g != "" else "? ainda não sabe"]
		hud._linha_item(id, Itens.nome(id), sub.call(), "Dar", func(l: Label):
			var r: Dictionary = A.presentear(n.nome, id, jogo.dia)
			if not r.ok:
				aviso_l.text = r.motivo
				return
			for i in jogo.mochila.size():
				if jogo.mochila[i] != null and jogo.mochila[i].id == id:
					jogo.tirar(i, 1)
					break
			aviso_l.text = "%s\n(%s%d de carisma)" % [Amizade.frase(r.gosto), "+" if r.ganho >= 0 else "", r.ganho]
			for a in r.avisos:
				aviso_l.text += "\n" + a
				jogo.hud.aviso(a)
			l.text = sub.call())
	if vistos.is_empty():
		hud._texto("A mochila está sem nada que dê de presente.", 15)
	hud.p_corpo.add_child(aviso_l)
	hud._botao(_linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

## Caderno: grade de cartões dos moradores (retrato, nome e corações); clicar abre a página da pessoa.
func moradores() -> void:
	var A: Amizade = jogo.amizade
	hud._limpar_painel("Moradores")
	hud.ilustra.tipo = "coracao"
	hud._texto("Uma página para cada pessoa: corações, aniversário e os gostos que o Juca já descobriu. Os vizinhos às vezes dão dicas.", 15)
	var fam: String = A.resumo_familia(jogo.dia)
	if fam != "":
		hud._texto("♥ " + fam, 15)
	for grupo in [["Para conquistar", true], ["Amigos", false]]:
		hud._texto(grupo[0], 16)
		var g := GridContainer.new()
		g.columns = clampi(int((hud.raiz.size.x - 90.0) / (_larg_morador() + 6.0)), 2, 5)
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 6)
		hud.p_corpo.add_child(g)
		for p in A.cfg.pessoas:
			if p.candidata != grupo[1] or not p.get("existe", true) or int(p.get("desde", 0)) > jogo.dia:
				continue
			g.add_child(_cartao_morador(p))
	hud._botao(_linha_botoes(), "Voltar", "Voltar", func(): jogo.metas.abrir())
	hud._centralizar()

## Largura do cartão de morador: cresce junto com a letra quando o HUD está encolhido (o nome não quebra no meio).
func _larg_morador() -> float:
	return 96.0 * hud._tam(13) / 13.0

func _cartao_morador(p: Dictionary) -> Control:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", EstiloUi.caixa("escuro", 4, 6))
	c.custom_minimum_size = Vector2(_larg_morador(), 0)
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pagina(p))
	c.mouse_entered.connect(func(): c.add_theme_stylebox_override("panel", EstiloUi.caixa("ouro", 4, 6)))
	c.mouse_exited.connect(func(): c.add_theme_stylebox_override("panel", EstiloUi.caixa("escuro", 4, 6)))
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(vb)
	var hb := CenterContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hb)
	_moldura(hb, p.retrato, 56, p.nome)
	var n: Label = hud._lbl(p.nome, 13, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size.x = _larg_morador() - 10.0
	vb.add_child(n)
	var ch := CenterContainer.new()
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(CoracoesUi.novo(jogo.amizade.coracoes(p.id), jogo.amizade.coracoes_max(p), 14.0, 5, true))
	vb.add_child(ch)
	for f in vb.get_children():
		if f is Label:
			f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## Página de uma pessoa: o que se sabe e o que ainda é "?".
func pagina(p: Dictionary) -> void:
	var A: Amizade = jogo.amizade
	hud._limpar_painel(p.nome)
	hud.ilustra.tipo = "coracao"
	_cabecalho(p)
	for g in ["adora", "gosta", "nao_gosta", "odeia"]:
		var total: int = (p[g] as Array).size()
		var sabidos: Array = (p[g] as Array).filter(func(it): return A.sabe(p.id, it) == g)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		hb.custom_minimum_size.y = 38
		hud.p_corpo.add_child(hb)
		var t: Label = hud._lbl("%s %s" % [GOSTOS[g][1], GOSTOS[g][0]], 15, true)
		t.custom_minimum_size.x = 120
		t.size_flags_vertical = Control.SIZE_FILL
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(t)
		for it in sabidos:
			var ic := TextureRect.new()
			ic.texture = hud.icone(it)
			ic.tooltip_text = Itens.nome(it)
			ic.custom_minimum_size = Vector2(36, 36)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(ic)
		for i in total - sabidos.size():
			var q: Label = hud._lbl("?", 22)
			q.custom_minimum_size = Vector2(36, 36)
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hb.add_child(q)
	hud._botao(_linha_botoes(), "Voltar", "Voltar", func(): moradores())
	hud._centralizar()

# ---------------------------------------------------------------- lojas
func loja(id: String, aba := "") -> void:
	var L: Dictionary = jogo.atividades.LOJAS[id]
	hud._limpar_painel(L.nome)
	hud.painel_com_pessoa = true
	var abas: Array = [["comprar", "Comprar"]]
	if L.has("compra") or L.has("compra_ids"):
		abas.append(["vender", "Vender"])
	if L.get("bichos", false):
		abas.append(["bichos", "Bichos"])
	if aba == "":
		aba = "vender" if abas.size() > 1 and abas[1][0] == "vender" and not jogo.atividades.para_vender(id).is_empty() else "comprar"
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	hud.p_corpo.add_child(topo)
	_moldura(topo, L.pessoa, 84)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(vb)
	var fala: Label = hud._lbl(L.fala, 15)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size.x = _larg_fala(360.0, 84.0)
	vb.add_child(fala)
	var saldo: Label = hud._lbl("", 15, true)
	saldo.add_theme_color_override("font_color", hud.OURO)
	vb.add_child(saldo)
	if abas.size() > 1:
		var ha := HBoxContainer.new()
		ha.add_theme_constant_override("separation", 8)
		hud.p_corpo.add_child(ha)
		for x in abas:
			var b: Button = hud._botao(ha, x[1], x[1], func(): loja(id, x[0]))
			if x[0] == aba:
				b.add_theme_stylebox_override("normal", EstiloUi.caixa("ouro", 8, 2))
	var aviso_l := _aviso()
	var info := func(): saldo.text = "Você tem %d pilas." % jogo.pilas
	info.call()
	match aba:
		"comprar":
			for it in L.vende:
				_linha_compra(it, aviso_l, info)
			if L.has("erva_nova"):
				hud._linha_item("cuia", "Erva nova na cuia", "Renova os mates de hoje, 1 vez por dia · %d pilas" % int(L.erva_nova), "Cevar", func(_l: Label):
					aviso_l.text = jogo.atividades.erva_nova()
					info.call())
		"vender":
			_linhas_venda(id, aviso_l, info)
		"bichos":
			hud.linhas_bichos(aviso_l, info)
	hud.p_corpo.add_child(aviso_l)
	hud._botao(_linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

func _linha_compra(id: String, aviso_l: Label, info: Callable) -> void:
	var it: Dictionary = Itens.ITENS[id]
	if it.tipo == "material":
		hud._linha_lote(id, aviso_l, info)
		return
	var sub := "%s · %d pilas" % [it.dica, int(it.preco)]
	if it.tipo == "semente" and Calendario.erro_plantar(it.cultura, jogo.dia) != "":
		sub += "\nFora de época: não pega %s." % Calendario.com("no", jogo.estacao())
	hud._linha_item(id, it.nome, sub, "Comprar", func(_l: Label):
		var erro: String = jogo.comprar(id)
		aviso_l.text = erro if erro != "" else "Comprou %s." % (it.nome.to_lower() if it.tipo == "ferramenta" else Itens.plural(id, 1))
		info.call())

func _linhas_venda(id: String, aviso_l: Label, info: Callable) -> void:
	var l: Array = jogo.atividades.para_vender(id)
	if l.is_empty():
		hud._texto("Você não tem nada na mochila que se venda aqui.", 15)
	for e in l:
		var it: String = e[0]
		var preco: int = jogo.atividades.preco_de_compra(id, it)
		var texto := func() -> String: return "%d pilas cada (na caixa de remessa, %d) · você tem %d" % [preco, int(Itens.ITENS[it].venda), jogo.contar(it)]
		var vende := func(n: int, sub: Label):
			aviso_l.text = jogo.atividades.vender(id, it, n)
			sub.text = texto.call()
			info.call()
		var b: Button = hud._linha_item(it, Itens.nome(it), texto.call(), "Vender 1", func(s: Label): vende.call(1, s))
		var sub_l: Label = b.get_meta("sub")
		hud._botao(b.get_parent(), "Tudo", "Vender tudo", func(): vende.call(9999, sub_l))

# ---------------------------------------------------------------- ferreiro
func ferreiro() -> void:
	hud._limpar_painel("Ferraria do Germano")
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	hud.p_corpo.add_child(topo)
	_moldura(topo, "ferreiro", 84)
	var fala: Label = hud._lbl("Aço bom não se gasta. Me traz o material e o dinheiro da brasa que eu faço na hora. Com aço, tora grande e pedregulho saem da tua lavoura.", 15)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size.x = _larg_fala(360.0, 84.0)
	topo.add_child(fala)
	var aviso_l := _aviso()
	for f in Itens.MELHORIA:
		var m: Dictionary = Itens.MELHORIA[f]
		if jogo.nivel_ferr(f) >= 2:
			hud._linha_item(f, Itens.NIVEIS[f][1], "Pronto: já é seu.", "", Callable())
			continue
		var falta: String = jogo.obras.falta(m.itens, int(m.pilas))
		var b: Button = hud._linha_item(f, Itens.NIVEIS[f][1], "%d pilas, %s%s" % [int(m.pilas), Itens.lista(m.itens), ("\n" + falta + ".") if falta != "" else ""], "Fazer", func(_l: Label):
			var erro: String = jogo.melhorar_ferramenta(f)
			if erro == "":
				hud.fechar_painel()
			else:
				aviso_l.text = erro)
		b.disabled = falta != ""
	for f in Itens.MELHORIA_3:
		if jogo.nivel_ferr(f) < 2:
			continue
		var m3: Dictionary = Itens.MELHORIA_3[f]
		if jogo.nivel_ferr(f) >= 3:
			hud._linha_item(f, Itens.NIVEIS[f][2], "Pronto: já é sua.", "", Callable())
			continue
		var falta3: String = jogo.obras.falta(m3.itens, int(m3.pilas))
		var b3: Button = hud._linha_item(f, Itens.NIVEIS[f][2], "%d pilas, %s%s" % [int(m3.pilas), Itens.lista(m3.itens), ("\n" + falta3 + ".") if falta3 != "" else ""], "Fazer", func(_l: Label):
			var erro3: String = jogo.melhorar_ferramenta(f)
			if erro3 == "":
				hud.fechar_painel()
			else:
				aviso_l.text = erro3)
		b3.disabled = falta3 != ""
	hud._linha_lote("prego", aviso_l, func(): pass)
	hud.p_corpo.add_child(aviso_l)
	hud._botao(_linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

# ---------------------------------------------------------------- encomendas
func encomendas() -> void:
	hud._limpar_painel("Mural de encomendas")
	hud._texto("Os vizinhos deixam recados todo dia. Pagam mais que a caixa de remessa, na hora da entrega.", 15)
	var aviso_l := _aviso()
	for i in jogo.atividades.encomendas.size():
		var e: Dictionary = jogo.atividades.encomendas[i]
		var texto := func() -> String:
			return "Entregue. Obrigado!" if e.feita else "%s Paga %d pilas · você tem %d" % [e.frase, int(e.paga), jogo.contar(e.item)]
		var b: Button = hud._linha_item(e.item, "%s pede %s" % [e.quem, Itens.plural(e.item, int(e.n))], texto.call(), "Entregar", func(l: Label):
			aviso_l.text = jogo.atividades.entregar(i)
			l.text = texto.call()
			if e.feita:
				(l.get_parent().get_parent().get_child(2) as Button).disabled = true)
		b.disabled = e.feita
	hud.p_corpo.add_child(aviso_l)
	hud._botao(_linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

# ---------------------------------------------------------------- estrada
const LARG_CARTAO := 232.0
## Para onde ir: um cartão com foto, tempo de viagem e o que tem em cada lugar.
func viagem() -> void:
	var L: Node = jogo.lugares
	hud._limpar_painel("Para onde vamos?")
	var colunas := clampi(int((hud.raiz.size.x - 80.0) / (LARG_CARTAO + 12.0)), 2, 3)
	var g := GridContainer.new()
	g.columns = colunas
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	hud.p_corpo.add_child(g)
	var aqui: String = L.ativo if L.ativo != "" else "sitio"
	for id in L.INFO:
		g.add_child(_cartao(id, id == aqui, L.minutos(aqui, id)))
	hud._botao(_linha_botoes(), "Ficar aqui", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

func _cartao(id: String, aqui: bool, minutos: int) -> Control:
	var info: Dictionary = jogo.lugares.INFO[id]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _fundo(hud.BORDA, hud.OURO if aqui else hud.LUZ_MADEIRA))
	p.custom_minimum_size.x = LARG_CARTAO
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	p.add_child(vb)
	var t := TextureRect.new()
	t.texture = _foto(id)
	t.custom_minimum_size = Vector2(LARG_CARTAO - 4, 112)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.modulate = Color(.7, .7, .7) if aqui else Color.WHITE
	vb.add_child(t)
	var mg := MarginContainer.new()
	for l in ["left", "right", "bottom"]:
		mg.add_theme_constant_override("margin_" + l, 9)
	mg.add_theme_constant_override("margin_top", 3)
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(mg)
	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 2)
	mg.add_child(v2)
	var tit := HBoxContainer.new()
	v2.add_child(tit)
	var nome: Label = hud._lbl(info.nome, 16, true)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_child(nome)
	if not aqui and id != "sitio" and not jogo.atividades.visitados.has(id):
		var novo: Label = hud._lbl("Novo", 13, true)
		novo.add_theme_color_override("font_color", hud.OURO)
		tit.add_child(novo)
	var fh: Dictionary = jogo.atividades.festas.de_dia(jogo.dia)
	if not fh.is_empty() and fh.lugar == id:
		var fe: Label = hud._lbl("Festa hoje: %s" % fh.nome, 13, true)
		fe.add_theme_color_override("font_color", hud.OURO)
		v2.add_child(fe)
	var d: Label = hud._lbl(info.texto, 13)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = LARG_CARTAO - 24
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(d)
	if aqui:
		var a: Label = hud._lbl("Você está aqui", 14, true)
		a.add_theme_color_override("font_color", hud.OURO)
		a.custom_minimum_size.y = 40
		a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v2.add_child(a)
	else:
		var b: Button = hud._botao(v2, "Ir (%d min)" % minutos, "Chega às %s" % hud._hm(fmod((jogo.clock_m + minutos) / 60.0, 24.0)), func():
			hud.fechar_painel()
			jogo.lugares.viajar(id))
		b.custom_minimum_size.y = 38
	return p

# ---------------------------------------------------------------- tiro de laço
var _laco := {}   # {armada, acertos, t, vel, alvo, larg, espera, no}

const LACO_TXT := {"titulo": "Tiro de laço", "botao": "Soltar o laço (F)", "dica": "Soltar o laço", "vez": "Armada %d de 3. Solte o laço quando a marca passar no verde.",
	"sim": "Laçou! Armada bonita.", "nao": "Passou raspando..."}
## Três armadas: a marca corre a barra e o laço sai no F, no botão ou no clique.
## txt troca os textos para outro jogo de mira (jogo do osso, acampamento.gd); "fim" recebe os acertos.
func laco(txt := LACO_TXT) -> void:
	hud._limpar_painel(txt.titulo)
	var l: Label = hud._texto("", 16)
	var c := Control.new()
	c.custom_minimum_size = Vector2(430, 64)
	hud.p_corpo.add_child(c)
	hud._botao(_linha_botoes(), txt.botao, txt.dica, func(): _soltar())
	_laco = {"armada": 0, "acertos": 0, "t": 0.0, "vel": 0.0, "alvo": 0.0, "larg": 0.0, "espera": 0.0, "no": c, "txt": l, "marcas": [], "falas": txt}
	c.draw.connect(_desenhar_laco)
	_armar()
	_embaixo()

func _armar() -> void:
	var k: int = _laco.armada
	_laco.vel = [.55, .75, 1.0][k]
	_laco.larg = [.2, .16, .12][k]
	_laco.alvo = jogo.sorteio.randf_range(.25, .85)
	_laco.t = 0.0
	(_laco.txt as Label).text = _laco.falas.vez % (k + 1)

func _pos_laco() -> float:
	return pingpong(float(_laco.t) * float(_laco.vel), 1.0)

func _soltar() -> void:
	if _laco.is_empty() or float(_laco.espera) > 0.0:
		return
	var ok := absf(_pos_laco() - float(_laco.alvo)) <= float(_laco.larg) / 2.0
	_laco.acertos += 1 if ok else 0
	(_laco.marcas as Array).append(ok)
	(_laco.txt as Label).text = _laco.falas.sim if ok else _laco.falas.nao
	jogo._acao("jogar", "")
	_laco.espera = 1.0

func _process(dt: float) -> void:
	if _laco.is_empty():
		return
	if not hud.painel_aberto or not is_instance_valid(_laco.no) or not (_laco.no as Node).is_inside_tree():
		_fim_laco()   # fechou no meio (Esc): vale o que acertou
		return
	if float(_laco.espera) > 0.0:
		_laco.espera -= dt
		if float(_laco.espera) <= 0.0:
			_laco.armada += 1
			if int(_laco.armada) >= 3:
				hud.fechar_painel()
				_fim_laco()
				return
			_armar()
	else:
		_laco.t += dt
	(_laco.no as Control).queue_redraw()

func _fim_laco() -> void:
	var n: int = _laco.acertos
	var fim: Callable = _laco.falas.get("fim", jogo.atividades.fim_do_laco)
	_laco = {}
	fim.call(n)

func _input(ev: InputEvent) -> void:
	if not _laco.is_empty() and ev.is_action_pressed("usar"):
		_soltar()
		get_viewport().set_input_as_handled()

func _desenhar_laco() -> void:
	if _laco.is_empty():
		return
	var c: Control = _laco.no
	var w := c.size.x
	c.draw_style_box(_fundo(hud.BORDA, hud.LUZ_MADEIRA), Rect2(0, 8, w, 28))
	var a: float = _laco.alvo
	var g: float = _laco.larg
	c.draw_rect(Rect2((a - g / 2) * w, 11, g * w, 22), Color("#6fae3e"))
	c.draw_rect(Rect2((a - g / 6) * w, 11, g / 3 * w, 22), Color("#a5dc62"))
	var x := clampf(_pos_laco() * w, 5, w - 5)
	c.draw_rect(Rect2(x - 3, 3, 6, 38), hud.CREME)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 0), Vector2(x + 8, 0), Vector2(x, 9)]), hud.OURO)
	for k in 3:
		var p := Vector2(w / 2 + (k - 1) * 30, 54)
		if k < (_laco.marcas as Array).size():
			c.draw_circle(p, 8, Color("#6fae3e") if _laco.marcas[k] else Color("#b5523a"), true, -1, true)
		c.draw_arc(p, 8, 0, TAU, 24, hud.OURO, 2, true)
