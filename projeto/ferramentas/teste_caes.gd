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
		m.usar(); _fim_acao()
		ok(int(p.amizade) == m.caes.CARINHO, "só um carinho por dia")
		m._virar_dia(false)
		ok(m.caes.pastor().is_empty(), "dia 2: filhote ainda não chegou")
		m._virar_dia(false)
		var f: Dictionary = m.caes.pastor()
		ok(not f.is_empty() and f.cena == "PastorFilhote", "dia 3: chegou o filhote")
		ok(not p.carinho, "carinho zera de manhã")
		ok(f.nome == "" and m.caes.ficha(f)[2] == "Dar um nome (F)", "filhote chega sem nome")
		m.caes.carinho(f)
		ok(m.hud.painel_aberto and int(f.amizade) == 0, "F no filhote sem nome abre a caixa do nome")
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
		# 125 dias de carinho para 5 corações: mais que um ano (112 dias)
		ok(1000.0 / m.caes.CARINHO > 4 * Itens.DIAS_ESTACAO, "crescer leva mais de um ano")
	if passo == 10:
		for c in m.caes.caes:
			ok(c.anim.current_animation != "", "%s animado: %s" % [c.nome, c.anim.current_animation])
		print("FALHAS: ", falhas)
		Salvar.apagar()
		quit()
	return false
