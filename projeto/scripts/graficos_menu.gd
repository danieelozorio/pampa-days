class_name GraficosMenu
extends RefCounted
## Conteúdo da janela Gráficos do hud.gd: os presets em botões e uma linha por opção (graficos.gd, OPCOES),
## com ◀ valor ▶. Tudo vale na hora e fica salvo sozinho.

static func montar(hud: Node, g: Node, voltar: Callable) -> void:
	var corpo: Node = hud.p_corpo
	var linhas := {}      # chave -> Label do valor
	var botoes := {}      # preset -> Button
	var atualizar := func():
		for m in botoes:
			(botoes[m] as Button).modulate = Color(1.25, 1.12, .75) if m == g.modo else Color.WHITE
			(botoes[m] as Button).text = ("• " if m == g.modo else "") + String(g.NOMES[m])
		for o in g.OPCOES:
			if linhas.has(o[0]):
				var i: int = (o[2] as Array).find(g.cfg[o[0]])
				(linhas[o[0]] as Label).text = o[3][maxi(i, 0)]
	hud._texto("Escolha um preset ou ajuste cada item. Se o jogo travar, desça um preset. A escolha fica salva sozinha.", 14)
	var hp := HFlowContainer.new()
	hp.add_theme_constant_override("h_separation", 8); hp.add_theme_constant_override("v_separation", 6)
	hp.alignment = FlowContainer.ALIGNMENT_CENTER
	corpo.add_child(hp)
	for m in g.ORDEM + ["personalizado"]:
		botoes[m] = hud._botao(hp, g.NOMES[m], "Suas próprias escolhas, item por item" if m == "personalizado" else "Usar o preset " + String(g.NOMES[m]), func():
			g.escolher(m)
			atualizar.call())
	for o in g.OPCOES:
		if o[4] and not g.completo():
			continue
		if OS.has_feature("web") and o[0] in ["resolucao", "vsync", "fps"]:
			continue   # no navegador quem manda nisso é a página
		var vals: Array = o[2]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		corpo.add_child(h)
		var nome: Label = hud._lbl(o[1], 15)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nome)
		var andar := func(passo: int):
			var i := vals.find(g.cfg[o[0]])
			for k in vals.size():   # pula os valores que só existem no Forward+
				i = posmod(i + passo, vals.size())
				if g.existe(o[0], vals[i]):
					break
			g.escolher_opcao(o[0], vals[i])
			atualizar.call()
		hud._botao(h, "◀", "%s: anterior" % o[1], func(): andar.call(-1))
		var v: Label = hud._lbl("", 15)
		v.custom_minimum_size.x = 120
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(v)
		linhas[o[0]] = v
		hud._botao(h, "▶", "%s: próximo" % o[1], func(): andar.call(1))
	var hf := HBoxContainer.new()
	hf.alignment = BoxContainer.ALIGNMENT_END
	corpo.add_child(hf)
	hud._botao(hf, "Voltar", "Voltar", func(): voltar.call())
	atualizar.call()
