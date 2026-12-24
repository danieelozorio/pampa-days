extends SceneTree
## Teste sem tela dos bichos:
## godot --headless --path projeto --script res://ferramentas/teste_bichos.gd
## Conserta o galinheiro e o celeiro, compra bichos, põe trato, faz carinho,
## vira o dia, pega os produtos, vende e confere se salvar/carregar traz tudo de volta.
var m: Node
var passo := 0
var antes := {}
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

## Põe o Juca olhando para o ponto, a 0,7 m ao sul dele.
func _ir(x: float, z: float) -> void:
	m.pl.x = x; m.pl.z = z + .7; m.pl.f = PI / 2
	m._atualizar_cursor()

## Os bichos andam entre salvar e conferir: compara sem a posição.
func _sem_pos(d: Dictionary) -> Dictionary:
	for b in d.lista:
		b.erase("x"); b.erase("z")
	return d

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		var B = m.bichos
		m.clock_m = 9.0 * 60
		ok(B.pode_comprar("galinha").begins_with("Conserte"), "sem conserto não compra: " + B.pode_comprar("galinha"))
		m.obras.consertar("galinheiro"); m.obras.consertar("celeiro")
		m.pilas = 5000
		print(B.comprar("galinha")); print(B.comprar("galinha")); print(B.comprar("vaca")); print(B.comprar("ovelha"))
		ok(B.lista.size() == 4 and m.pilas == 5000 - 600 - 1200 - 900, "comprou 4 bichos, pilas=%d" % m.pilas)
		for i in 3:
			B.comprar("galinha")
		ok(B.quantos("galinha") == 5 and B.pode_comprar("galinha").begins_with("Não cabe"), "galinheiro cheio com 5: " + B.pode_comprar("galinha"))
		ok(B.pode_comprar("porco").begins_with("Conserte"), "porco precisa do chiqueiro")
		# a sombra de contato não pode herdar a textura do bicho (bug do quadrado com pele de vaca no chão)
		var com_sombra := 0
		for a in m.animais:
			var sb := (a.o as Node).get_node_or_null("SombraContato") as MeshInstance3D
			if sb != null:
				com_sombra += 1
				ok(sb.material_override == null and (sb.mesh as PlaneMesh).material is ShaderMaterial, "sombra de contato sem a textura do bicho (%s)" % str(a.type))
		ok(com_sombra > 0, "os bichos têm sombra de contato (%d)" % com_sombra)
		B._process(0.0)
		# cochinho (dentro do galinheiro) sem porção na mochila não enche
		_no_cocho("galinheiro", true)
		ok(B.cochos.galinheiro == 0 and m.hud.lbl_aviso.text.contains("depósito"), "sem porção: " + m.hud.lbl_aviso.text)
		# depósito: 6 no estoque; galinheiro precisa de 5, mangueira de 2 -> pega 6
		m.guardar("trato", 6)
		var dp: Vector2 = B.DEPOSITO.pos
		m.pl.x = dp.x + .9; m.pl.z = dp.y; m.pl.f = PI
		m.usar(); _fim_acao()
		ok(m.contar("porcao") == 6 and m.contar("trato") == 0, "pegou 6 porções no depósito: %d | %s" % [m.contar("porcao"), m.hud.lbl_aviso.text])
		m.guardar("trato", 10)
		m.usar(); _fim_acao()
		ok(m.contar("porcao") == 7 and m.contar("trato") == 9, "pegou só a que faltava: %d, estoque %d" % [m.contar("porcao"), m.contar("trato")])
		m.usar(); _fim_acao()
		ok(m.contar("porcao") == 7 and m.hud.lbl_aviso.text.contains("todos"), "não pega a mais: " + m.hud.lbl_aviso.text)
		_no_cocho("galinheiro")
		ok(B.cochos.galinheiro == 5 and m.contar("porcao") == 2, "cocho do galinheiro: %d lugares cheios, porções sobrando %d | %s" % [B.cochos.galinheiro, m.contar("porcao"), m.hud.lbl_aviso.text])
		m.interiores.entrar("galinheiro", true)
		m.interiores.atualizar(0.0)
		var montes: Array = m.interiores._montes.galinheiro
		var cheios := 0
		for f in montes:
			cheios += 1 if f.visible else 0
		ok(montes.size() == 5 and cheios == 5, "um cochinho por galinha, todos com trato: %d/%d" % [cheios, montes.size()])
		m.interiores.sair(true)
		# mangueira: só com milho na mão e sem trato
		m.gastar("porcao", 2)
		m.guardar("milho", 3)
		m.escolher(m._vaga_de("milho"))
		_no_cocho("celeiro", true)
		ok(B.cochos.mangueira == 2 and m.contar("milho") == 2, "milho no cocho da mangueira: %d, milho sobrando %d | %s" % [B.cochos.mangueira, m.contar("milho"), m.hud.lbl_aviso.text])
		# carinho na vaca
		var vaca: Dictionary = {}
		for b in B.lista:
			if b.tipo == "vaca": vaca = b
		vaca.a.x = 38.0; vaca.a.z = 11.5; vaca.a.w = 99.0
		_ir(vaca.a.x, vaca.a.z)
		var zn: Array = m.zona_em(vaca.a.x, vaca.a.z)
		print("ficha: ", zn)
		m.usar(); _fim_acao()
		ok(vaca.carinho and vaca.amizade == 15, "carinho na %s: amizade %d | %s" % [vaca.nome, vaca.amizade, m.hud.lbl_aviso.text])
		# dorme
		m.clock_m = 22.0 * 60
		m._virar_dia(false)
		m.dormindo = false
		m.hud.fechar_painel()
		print("resumo: ", m.hud.p_corpo.get_child_count())
		var ovelha: Dictionary = {}
		for b in B.lista:
			if b.tipo == "ovelha": ovelha = b
		ok(vaca.pronto >= 1 and ovelha.pronto == 0 and ovelha.cont == 1, "vaca pronta=%d, ovelha pronto=%d cont=%d" % [vaca.pronto, ovelha.pronto, ovelha.cont])
		var galinhas_prontas := 0
		for b in B.lista:
			if b.tipo == "galinha" and b.pronto > 0: galinhas_prontas += 1
		ok(galinhas_prontas == 5, "5 galinhas com ovo")
		ok(not vaca.carinho and B.cochos.mangueira == 0, "carinho e cocho zerados de manhã")
		# tira o leite
		vaca.a.x = 39.0; vaca.a.z = 11.5
		for b in B.lista:   # os outros bichos da mangueira longe da vaca (andam ao acaso)
			if b != vaca and Vector2(b.a.x - 39.0, b.a.z - 11.5).length() < 1.5:
				b.a.x = 36.0; b.a.z = 12.5; b.a.w = 99.0
		_ir(39.0, 11.5)
		m.usar(); _fim_acao()
		ok(m.contar("leite") >= 1 and vaca.pronto == 0, "leite na mochila: %d | %s" % [m.contar("leite"), m.hud.lbl_aviso.text])
		# vende o leite
		m.pl.x = m.CAIXA.x; m.pl.z = m.CAIXA.y + 1.0
		m.escolher(m._vaga_de("leite"))
		var n_leite: int = m.contar("leite")
		m.usar()
		ok(m.caixa.get("leite", 0) == n_leite and m.na_caixa() == 70 * n_leite, "leite na caixa: %d pilas" % m.na_caixa())
		# fome: dia sem trato baixa a amizade e não dá nada
		var amiz: int = vaca.amizade
		m._virar_dia(false); m.dormindo = false; m.hud.fechar_painel()
		ok(vaca.pronto == 0 and vaca.amizade < amiz, "sem trato: sem leite, amizade %d -> %d" % [amiz, vaca.amizade])
		# loja abre nas três abas sem erro
		for aba in ["sementes", "materiais", "bichos"]:
			m.hud.abrir_loja(aba)
			m.hud.fechar_painel()
		# noite: bichos recolhidos
		m.clock_m = 21.0 * 60
		B._process(0.0)
		ok(not vaca.a.o.visible, "de noite a vaca fica no celeiro")
		m.clock_m = 10.0 * 60
		print("salvou: ", m.salvar())
		antes = _sem_pos(Salvar.coletar(m).bichos)
		m.queue_free()
	elif passo == 6:
		m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
		root.add_child(m)
	elif passo == 9:
		var depois: Dictionary = _sem_pos(Salvar.coletar(m).bichos)
		ok(JSON.stringify(depois) == JSON.stringify(antes), "bichos voltaram iguais depois de carregar (%d bichos)" % depois.lista.size())
		if JSON.stringify(depois) != JSON.stringify(antes):
			print(antes, "\n", depois)
		Salvar.apagar()
		print("FALHAS: ", falhas)
		quit(1 if falhas > 0 else 0)
	return false

## Entra na construção e aperta F na frente de cada cochinho (ou só do primeiro), depois sai.
func _no_cocho(id: String, so_um := false) -> void:
	var it = m.interiores
	it.entrar(id, true)
	var o: Vector2 = it.origem(id)
	var cx: Array = it.caixas_de(id)
	for i in (1 if so_um else cx.size()):
		# o Juca fica do lado livre do cochinho (o do bicho, ou o do corredor), olhando para ele
		var c: Dictionary = cx[i]
		var lado: float = 1.0
		var b: float = c.h.y if c.f.x == 0 else c.h.x
		var p: Vector2 = c.c + c.f * (b + .45)
		if it.hit(o.x + p.x, o.y + p.y):
			lado = -1.0
			p = c.c - c.f * (b + .45)
		var olhar: Vector2 = -c.f * lado
		m.pl.x = o.x + p.x; m.pl.z = o.y + p.y; m.pl.f = atan2(-olhar.y, olhar.x)
		m.usar(); _fim_acao()
	it.sair(true)
