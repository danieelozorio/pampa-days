extends SceneTree
## Teste sem tela dos cachorros:
## godot --headless --path projeto --script res://ferramentas/teste_caes.gd
## Pingo no começo, filhote chegando no dia 3, carinho uma vez por dia,
## filhote virando adulto com 5 corações e salvar/carregar.
var m: Node
var passo := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _fim_acao() -> void:
	if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
		m.acao_meio = -1.0
		m.acao_efeito.call()
	m.acao_t = 0.0

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		var cs: Array = m.caes.caes
		ok(cs.size() == 1 and cs[0].nome == "Pingo", "só o Pingo no começo")
		ok(cs[0].anim != null and cs[0].anim.has_animation("olhar"), "Pingo tem esqueleto e animações")
		var z: Array = m.zona_em(cs[0].x, cs[0].z)
		ok(not z.is_empty() and z[0] == "Pingo", "ficha do Pingo: %s" % [z])
		# carinho com F, de frente para ele
		var p: Dictionary = cs[0]
		m.pl.x = p.x; m.pl.z = p.z + .45; m.pl.f = PI / 2
		m.usar(); _fim_acao()
		ok(p.carinho and int(p.amizade) == m.caes.CARINHO, "carinho no Pingo: %d" % p.amizade)
		ok(m.caes.ficha(p)[2] == "Mandar ficar em casa (F)", "depois do carinho, F oferece mandar ficar")
		m.usar(); _fim_acao()
		ok(int(p.amizade) == m.caes.CARINHO, "só um carinho por dia")
		ok(p.fica and m.caes.ficha(p)[2] == "Chamar para seguir (F)", "F de novo: Pingo fica em casa")
		m.usar(); _fim_acao()
		ok(not p.fica, "F de novo: Pingo volta a seguir")
		m.caes.todos_seguem(false)
		ok(p.fica and not m.caes.seguem(), "menu Jogo: cachorros ficam em casa")
		m.hud.abrir_menu_jogo()
		ok(m.hud.p_corpo.find_children("*", "Button", true, false).any(func(b): return b.text == "Ficar em casa"), "menu Jogo tem o botão Ficar em casa")
		m.hud.fechar_painel()
		m._virar_dia(false)
		ok(m.caes.pastor().is_empty(), "dia 2: filhote ainda não chegou")
		m._virar_dia(false)
		var f: Dictionary = m.caes.pastor()
		ok(not f.is_empty() and f.cena == "PastorFilhote", "dia 3: chegou o filhote")
		ok(not p.carinho, "carinho zera de manhã")
		ok(f.nome == "" and m.caes.ficha(f)[2] == "Dar um nome (F)", "filhote chega sem nome")
		m.caes.carinho(f)
		ok(m.hud.painel_aberto and int(f.amizade) == 0, "F no filhote sem nome abre a caixa do nome")
		m.hud.fechar_painel()   # "Depois": não dá nome agora
		m.caes.carinho(f); _fim_acao()
		ok(not m.hud.painel_aberto and f.carinho, "depois de \"Depois\", F no filhote sem nome faz carinho (não pede o nome de novo)")
		m.caes.carinho(f); _fim_acao()
		ok(f.fica, "e o F seguinte manda o filhote sem nome ficar")
		f.fica = false; f.carinho = false; f.amizade = 0; f.pediu_nome = false
		m.caes.carinho(f)
		var campo: LineEdit = m.hud.p_corpo.find_children("*", "LineEdit", true, false)[0]
		campo.text = "Bidu"
		campo.text_submitted.emit("Bidu")
		ok(f.nome == "Bidu" and not m.hud.painel_aberto, "jogador deu o nome: %s" % f.nome)
		var e0: float = f.o.scale.x
		f.amizade = 990
		m.caes.carinho(f); _fim_acao()
		ok(int(f.amizade) == 998 and f.o.scale.x > e0 + .3, "filhote cresce aos poucos: escala %.2f" % f.o.scale.x)
		m._virar_dia(false)
		ok(f.cena == "PastorFilhote", "com 998 ainda é filhote")
		f.carinho = false; m.caes.carinho(f); _fim_acao()
		m._virar_dia(false)
		ok(f.cena == "PastorAdulto" and is_equal_approx(f.o.scale.x, 1.1), "com 5 corações virou adulto")
		ok(f.anim != null and f.anim.has_animation("galope"), "adulto tem animações")
		m.salvar()
		var d := Salvar.ler()
		m.caes.restaurar(d.caes)
		var g: Dictionary = m.caes.pastor()
		ok(m.caes.caes.size() == 2 and g.cena == "PastorAdulto" and int(g.amizade) == 1000 and g.nome == "Bidu", "salvou e carregou os cachorros")
		ok(m.caes.caes[0].id == "pingo", "Pingo continua primeiro")
		ok(m.caes.caes[0].fica, "ficar em casa vai no save")
		# mandado ficar, não segue: Juca longe dentro do alcance, Pingo continua perto da casinha
		m.pl.x = 27.0; m.pl.z = 11.5
		m.caes.caes[0].x = 32.8; m.caes.caes[0].z = 7.6
		# 125 dias de carinho para 5 corações: mais que um ano (112 dias)
		ok(1000.0 / m.caes.CARINHO > Calendario.DIAS_ANO, "crescer leva mais de um ano")
	if passo == 200:
		var pg: Dictionary = m.caes.caes[0]
		ok(Vector2(pg.x, pg.z).distance_to(m.caes.CASA_PINGO) < 3.0 and Vector2(pg.x - m.pl.x, pg.z - m.pl.z).length() > 3.5,
			"Pingo mandado ficar não vai atrás do Juca (%.1f, %.1f)" % [pg.x, pg.z])
		m.caes.todos_seguem(true)
	if passo == 400:
		var pg: Dictionary = m.caes.caes[0]
		ok(Vector2(pg.x - m.pl.x, pg.z - m.pl.z).length() < 2.5, "chamado de volta, vai atrás do Juca")
	if passo == 410:
		for c in m.caes.caes:
			ok(c.anim.current_animation != "", "%s animado: %s" % [c.nome, c.anim.current_animation])
		print("FALHAS: ", falhas)
		Salvar.apagar()
		quit()
	return false
