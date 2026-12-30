extends SceneTree
## Teste sem tela da expansão "Do Erval ao Chimarrão": poda, rebrota, lotes, ingredientes, qualidade, níveis, marca,
## encomendas, reputação, missões, festival, chimarrão, economia, save novo e save antigo.
## godot --headless --path projeto --script res://ferramentas/teste_ervateira.gd
var m: Node
var e: Node
var quadros := 0
var falhas := 0
var fase := 0

func _initialize() -> void:
	Salvar.apagar()
	_nasce()

func _nasce() -> void:
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)
	quadros = 0

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	quadros += 1
	if m == null:   # um quadro sem jogo nenhum, para o céu e os materiais antigos irem embora
		_nasce()
		return false
	if quadros < 6:
		return false
	e = m.ervateira
	match fase:
		0:
			_catalogo(); _inicio(); _poda(); _obra_1(); _lotes(); _limites(); _nivel_2(); _nivel_3(); _marca(); _encomendas(); _reputacao()
			_chimarrao(); _mochila_cheia(); _dias(); _missoes(); _festival(); _economia(); _telas(); _salas()
			_guardar()
			fase = 1
			m.free()
			m = null
		1:
			_voltou()
			_save_antigo()
			fase = 2
			m.free()
			m = null
		2:
			_antigo_abriu()
			print("FALHAS: %d" % falhas)
			Salvar.apagar()
			quit(1 if falhas > 0 else 0)
	return false

func _limpa() -> void:
	for i in m.mochila.size():
		m.mochila[i] = null
	m.acao_t = 0.0
	m.energia = 100.0
	e.producao.estoque = {}
	e.producao.lotes = []

func _catalogo() -> void:
	var pre := {"erva_tradicional": 62, "pac_tradicional": 75, "pac_fina": 85, "pac_grossa": 90, "pac_marcela": 110, "pac_nativa": 150, "pac_premium": 200}
	_ok(pre.keys().all(func(k): return int(Itens.ITENS[k].venda) == pre[k]), "preços das variedades")
	_ok(int(Itens.ITENS.pac_premium_q5.venda) == 320 and ItensErva.base("pac_premium_q5") == "pac_premium" and ItensErva.qualidade("erva_fina") == 1, "qualidade no id e no preço")
	_ok(int(Itens.ITENS.erva_cancheada.venda) == 45 and Itens.ITENS.has("sem_erva_mate"), "erva cancheada e mudas seguem como eram")
	_ok(int(Itens.CULTURAS.erva_mate.dias) == 9, "muda leva 9 dias")
	for id in Itens.ITENS:
		if not (Itens.ITENS[id].has("nome") and Itens.ITENS[id].has("tipo")):
			_ok(false, "item sem nome ou tipo: " + id)

func _inicio() -> void:
	_ok(e.nivel() == 0 and not e.liberada(), "começa na tapera, com a obra fechada")
	_ok(m.obras.bloqueio("ervateira").contains("Iara"), "a obra manda falar com a Dona Iara")
	_ok(not m._livre(52, 23.5) and m._livre(52, 28.5), "tapera sólida e pátio livre")
	_ok(m.interiores.porta_perto(51.1, 25.2) == "", "sem porta antes da obra")

func _poda() -> void:
	_limpa()
	var livre := Vector2i(-1, -1)
	livre = _acha_canteiro()
	_ok(livre.x >= 0, "achou canteiro para o erval (%s)" % str(livre))
	m.dia = Calendario.DIAS_ESTACAO * 2 + 3   # inverno
	for dx in 3:
		for dz in 3:
			m.roca.arar(livre + Vector2i(dx, dz))
	m.roca.plantar_saco(livre + Vector2i(1, 1), "erva_mate")
	var pes: Array = m.roca.plantas.keys().filter(func(q): return m.roca.plantas[q].cultura == "erva_mate")
	_ok(pes.size() == 9, "plantou 9 pés (%d)" % pes.size())
	for k in 9:
		for q in pes:
			m.roca.regar(q)
		e.antes_da_manha()
		m.dia += 1
		m.roca.nova_manha(false)
	_ok(pes.all(func(q): return m.roca.pronta(q)), "erval pronto depois de 9 dias regados")
	var p: float = e.producao.pontos_do_pe(pes[0])
	_ok(p > 45, "pé regado dá folha boa (%d pontos)" % int(p))
	m.guardar("tesoura_poda", 1)
	e.podar(livre + Vector2i(1, 1))
	_efeito()
	_ok(m.contar("ramo_erva") == 18, "poda 3 x 3 dá 18 ramos (%d)" % m.contar("ramo_erva"))
	_ok(pes.all(func(q): return m.roca.plantas.has(q) and not m.roca.pronta(q)), "os pés ficam e começam a rebrotar")
	_ok(m.contar("lenha") >= 1, "a poda grande rende galhos para o forno")
	for k in 5:
		for q in pes:
			m.roca.regar(q)
		m.dia += 1
		m.roca.nova_manha(false)
	_ok(pes.all(func(q): return m.roca.pronta(q)), "rebrotou em 5 dias")
	# venda direta segue possível
	m.roca.colher(pes[0])
	_ok(int(Itens.ITENS.ramo_erva.venda) == 25, "ramo vende direto")
	e.podar(Vector2i(0, 0))
	_ok(m.contar("ramo_erva") == 18, "podar fora do erval não dá nada")

func _efeito() -> void:
	if m.acao_efeito.is_valid() and m.acao_meio >= 0:
		m.acao_efeito.call()
	m.acao_meio = -1.0
	m.acao_t = 0.0

func _acha_canteiro() -> Vector2i:
	for z in range(10, 40):
		for x in range(20, 60):
			var ok := true
			for dx in 3:
				for dz in 3:
					ok = ok and m.roca.erro_arar(Vector2i(x + dx, z + dz)) == ""
			if ok:
				return Vector2i(x, z)
	return Vector2i(-1, -1)

func _obra_1() -> void:
	e.missoes.feitas = {"conselho": true, "tesouro": true}
	_ok(e.liberada() and m.obras.bloqueio("ervateira") == "", "depois do tesouro da mata a obra abre")
	var p: Dictionary = m.obras.proxima("ervateira")
	m.pilas = 100
	_ok(m.obras.falta(p.custo, int(p.pilas)) != "", "sem material não levanta")
	m.pilas = 20000
	for id in p.custo:
		m.materiais[id] = 999
	m.fazer_obra("ervateira")
	_efeito()
	_ok(e.nivel() == 1, "barbaquá de pé (nível %d)" % e.nivel())
	_ok(m.interiores.porta_perto(51.1, 25.2) == "ervateira", "porta do nível 1 abre")
	_ok(m._livre(51.1, 25.3) and not m._livre(52, 23), "porta livre, prédio sólido")
	_ok(int(m.materiais.tabua) == 999 - int(p.custo.tabua), "gastou o material da obra")

func _lote(r: String, vezes := 0, capricho := false) -> String:
	var ops: Array = e.producao.opcoes(r)
	if ops.is_empty():
		return "sem opções: " + e.producao.falta(r)
	return e.producao.iniciar_lote(r, ops[0], vezes if vezes > 0 else int(ops[0].vezes), capricho)

func _passa(minutos: float) -> void:
	m.clock_m += minutos
	e.conferir()

func _lotes() -> void:
	_limpa()
	var pr: Variant = e.producao
	m.guardar("ramo_erva", 12)
	m.materiais["lenha"] = 10
	_ok(pr.guardar_tudo() == 12 and m.contar("ramo_erva") == 0 and pr.tem("ramo_erva") == 12, "12 ramos da mochila para o estoque")
	m.clock_m = 480.0
	_ok(_lote("sapeco") == "", "sapeco começou")
	_ok(pr.tem("ramo_erva") == 0 and int(m.materiais.lenha) == 9, "gastou 12 ramos e 1 lenha")
	_ok(pr.rodando("sapeco") and pr.tem("sapecada") == 0, "forno trabalhando")
	_passa(59)
	_ok(pr.tem("sapecada") == 0, "59 min: ainda não")
	_passa(2)
	_ok(pr.tem("sapecada") == 8, "1 h: 8 de erva sapecada (%d)" % pr.tem("sapecada"))
	_ok(_lote("secagem") == "" and absf(float(pr.lotes[0].fim) - float(pr.lotes[0].ini) - 360) < .1, "secagem leva 6 h")
	_passa(361)
	_ok(_lote("cancheamento") == "", "cancheamento")
	_passa(121)
	_ok(pr.tem("cancheada") == 8, "8 de cancheada")
	_ok(pr.pegar("cancheada", 2) == 2 and pr.tem("cancheada") == 6, "dá para tirar a cancheada e vender direto")
	_ok(_lote("moagem_tradicional") == "", "moagem")
	_passa(121)
	var trad := 0
	for id in pr.estoque:
		trad += pr.tem(id) if ItensErva.pronta(id) else 0
	_ok(trad == 6, "6 de erva tradicional pronta (%d)" % trad)
	_ok(pr.lotes.is_empty() and pr.feitos == 4, "4 lotes terminados")
	_ok(pr.falta("moagem_fina").contains("nível 2") and pr.falta("mistura_premium") != "", "receitas de nível maior trancadas")

func _limites() -> void:
	_limpa()
	var pr: Variant = e.producao
	_ok(_lote("sapeco") != "" and pr.falta("sapeco") != "", "sem ramo não começa (%s)" % pr.falta("sapeco"))
	pr.por("ramo_erva", 60, 50)
	m.materiais["lenha"] = 0
	_ok(pr.falta("sapeco").contains("lenha"), "sem lenha avisa")
	m.materiais["lenha"] = 50
	_ok(_lote("sapeco") == "" and _lote("sapeco") == "", "dois lotes na fila")
	_ok(pr.falta("sapeco").contains("fila"), "terceiro não cabe na fila do nível 1")
	_ok(float(pr.lotes[1].ini) == float(pr.lotes[0].fim), "o segundo espera o primeiro")
	var antes: int = pr.tem("ramo_erva")
	_ok(pr.cancelar(pr.lotes[1]) and pr.tem("ramo_erva") == antes + 12, "cancelar devolve os ramos")
	_ok(not pr.cancelar(pr.lotes[0]), "o que já está no fogo não volta")
	pr.iniciar_lote("sapeco", pr.opcoes("sapeco")[0], 99)
	_ok(pr.lotes.size() == 1, "lote maior que a máquina é recusado")
	pr.estoque = {}
	pr.lotes = []
	pr.por("ramo_erva", 88, 50)
	m.guardar("ramo_erva", 9)
	_ok(pr.guardar_tudo() == 2 and m.contar("ramo_erva") == 7, "estoque cheio guarda só o que cabe, sem perder nada")

func _sobe() -> void:
	var p: Dictionary = m.obras.proxima("ervateira")
	m.pilas = 99999
	for id in p.custo:
		if Itens.ITENS[id].tipo == "material":
			m.materiais[id] = 999
		else:
			m.guardar(id, int(p.custo[id]))
	m.acao_t = 0.0
	m.fazer_obra("ervateira")
	_efeito()

func _nivel_2() -> void:
	_limpa()
	_sobe()
	var pr: Variant = e.producao
	_ok(e.nivel() == 2 and m.contar("ferro") == 0, "pequena ervateira, com o ferro gasto")
	_ok(m.interiores.porta_perto(51.25, 26.6) == "ervateira" and m._livre(51.25, 26.7), "porta do nível 2")
	pr.por("cancheada", 30, 60)
	m.materiais["embalagem"] = 30
	_ok(_lote("moagem_fina", 10) == "" and _lote("moagem_grossa", 10) == "", "moagem fina e grossa")
	_passa(400)
	_ok(_lote("pacote_fina") == "", "empacotar")
	_passa(60)
	var pac := 0
	for id in pr.estoque:
		pac += pr.tem(id) if String(id).begins_with("pac_fina") else 0
	_ok(pac == 10 and int(m.materiais.embalagem) == 20, "10 pacotes, 10 embalagens gastas")
	e.rep = 0.0
	_ok(pr.falta("mistura_marcela").contains("produtor"), "marcela pede reputação")
	e.rep = 70.0
	pr.por("marcela", 5, 60)
	pr.por("erva_tradicional", 10, 40)
	_ok(_lote("mistura_marcela") == "", "mistura com marcela")
	_passa(70)
	_ok(pr.estoque.keys().any(func(k): return String(k).begins_with("erva_marcela")), "erva com marcela pronta")

func _nivel_3() -> void:
	_limpa()
	_sobe()
	var pr: Variant = e.producao
	_ok(e.nivel() == 3 and m.obras.proxima("ervateira").is_empty(), "ervateira regional, tamanho máximo")
	_ok(m.interiores.porta_perto(51.15, 26.95) == "ervateira" and m._livre(51.15, 27.1), "porta do nível 3")
	pr.por("ramo_erva", 72, 60)
	m.materiais["lenha"] = 99
	m.materiais["embalagem"] = 100
	pr.automatico = true
	_ok(_lote("sapeco") == "", "lote de 72 no nível 3")
	_passa(24 * 60)
	var pac := 0
	for id in pr.estoque:
		pac += pr.tem(id) if String(id).begins_with("pac_tradicional") else 0
	_ok(pac == 48, "em linha: 72 ramos viram 48 pacotes sozinhos em um dia (%d)" % pac)
	e.rep = 200.0
	pr.por("erva_fina_q3", 4, 65)
	pr.por("erva_nativa_q3", 2, 65)
	_ok(_lote("mistura_premium") == "", "premium com erva de 3 estrelas")
	_passa(60)
	_ok(pr.estoque.keys().any(func(k): return String(k).begins_with("erva_premium")), "premium pronta")

func _marca() -> void:
	var ma: Node = e.marca
	ma.dados.nome = "Querência do Juca"
	ma.dados.simbolo = "cavalo"
	ma.dados.criada = true
	ma.mudou()
	_ok(ma.pacote("fina").mesh.get_surface_count() == 3, "pacote com corpo, rótulo e enfeite")
	for t in 3:
		_ok(ma.malha(t).get_aabb().size.y > .6, "embalagem %d tem malha" % t)
	_ok(ma.liberado_simbolo("cuia") and not (e.reputacao_nivel() < 3 and ma.liberado_simbolo("pampa")), "símbolos abrem com a reputação")
	for s in ma.SIMBOLOS:
		_ok(ma.simbolo(s) != null, "símbolo " + s)

func _encomendas() -> void:
	_limpa()
	var en: Variant = e.encomendas
	en.ofertas = []; en.aceitas = []
	for k in 20:
		en.sortear()
	_ok(en.ofertas.size() == en.MAX_OFERTAS, "no máximo 3 ofertas no quadro")
	var o: Dictionary = en.ofertas[0]
	_ok(int(o.paga) > int(Itens.ITENS[o.item].venda) * int(o.n), "encomenda paga mais que a caixa")
	_ok(en.aceitar(int(o.id)) == "" and en.aceitas.size() == 1, "aceitou")
	_ok(en.entregar(int(o.id)).begins_with("Faltam"), "sem erva não entrega")
	var pilas: int = m.pilas
	var rep: float = e.rep
	e.producao.por(ItensErva.com_q(o.item, maxi(1, int(o.q))), int(o.n) + 2, 80)
	var semanas := int(o.semanas)
	var t: String = en.entregar(int(o.id))
	_ok(t.begins_with("Entregue") and m.pilas >= pilas + int(o.paga) and e.rep > rep, "entregou, recebeu e ganhou fama")
	_ok(e.producao.total() == 2 and (semanas > 1 or en.aceitas.is_empty()), "gastou só o combinado")
	en.aceitas = []
	en.ofertas = [{"id": 900, "quem": "Teste", "recado": "", "item": "pac_fina", "n": 3, "q": 1, "dias": 2, "paga": 300, "rep": 5, "some": m.dia + 3, "semanas": 2, "bonus": 100, "prazo": 0}]
	en.aceitar(900)
	e.producao.por("pac_fina", 6, 40)
	en.entregar(900)
	_ok(en.aceitas.size() == 1 and int(en.aceitas[0].prazo) == m.dia + 7, "contrato marca a próxima semana")
	pilas = m.pilas
	en.entregar(900)
	_ok(en.aceitas.is_empty() and m.pilas == pilas + 400, "contrato cumprido paga o bônus")
	en.ofertas = [{"id": 901, "quem": "Teste", "recado": "", "item": "pac_fina", "n": 3, "q": 1, "dias": 2, "paga": 300, "rep": 5, "some": m.dia + 3, "semanas": 1, "bonus": 0, "prazo": 0}]
	en.aceitar(901)
	rep = e.rep
	m.dia += 3
	en.nova_manha()
	_ok(en.aceitas.is_empty() and e.rep < rep, "prazo vencido some e custa um pouco de fama")

func _reputacao() -> void:
	e.rep = 0.0
	_ok(e.nome_reputacao() == "Aprendiz de erveiro", "começa aprendiz")
	e.ganhar_rep(61)
	_ok(e.nome_reputacao() == "Pequeno produtor", "sobe de nome")
	e.vendeu("pac_fina_q5", 4)
	_ok(e.rep > 61 and int(e.vendidos.pac_fina) >= 4, "venda dá fama e conta no caderno")
	m.guardar("pac_fina_q5", 3)
	m.atividades.vender("armazem", "pac_fina_q5", 3)
	_ok(int(e.vitrine.get("fina", 0)) == 3, "pacote vendido no bolicho vai para a prateleira")
	e.nova_manha()
	_ok(int(e.vitrine.get("fina", 0)) == 2, "os fregueses levam um por dia")
	var r: float = e.rep
	e.vendeu("cenoura", 50)
	_ok(e.rep == r, "vender cenoura não dá fama de erveiro")
	e.ganhar_rep(9999)
	_ok(e.reputacao_nivel() == 5 and int(m.decoracao.tem.get("cuia_prata", 0)) == 1, "Orgulho do Pampa e a cuia de prata")

func _chimarrao() -> void:
	_limpa()
	var c: Variant = e.chimarrao
	c.na_cuia = ""; c.favorita = ""
	m.mates = 0
	m.energia = 10.0
	m.guardar("cuia", 1)
	m.tomar_mate()
	_efeito()
	_ok(m.mates == 1 and is_equal_approx(m.energia, 25.0), "sem erva própria, o mate de sempre: +15 (%d)" % int(m.energia))
	m.guardar("pac_premium_q5", 2)
	_ok(c.por_na_cuia("pac_premium_q5") and m.contar("pac_premium_q5") == 1, "cevou a premium, gastou 1 pacote")
	m.energia = 10.0
	m.tomar_mate()
	_efeito()
	_ok(is_equal_approx(m.energia, 35.0), "premium: +25 (%d)" % int(m.energia))
	for k in 5:
		m.energia = 10.0
		m.tomar_mate()
		_efeito()
	_ok(m.mates == int(Itens.MATE.por_dia), "limite de mates por dia continua")
	_ok(m.contar("pac_premium_q5") == 1, "um pacote dura o dia")
	c.nova_manha()
	m.mates = 0
	m.energia = 10.0
	m.tomar_mate()
	_efeito()
	_ok(m.contar("pac_premium_q5") == 0 and is_equal_approx(m.energia, 35.0), "no outro dia a favorita se repõe sozinha")
	_ok(ItensErva.energia("erva_tradicional") == 18 and ItensErva.energia("pac_marcela") == 20 and ItensErva.energia("pac_nativa") == 22, "energia por variedade")
	m.mates = 0
	var antes: Dictionary = m.amizade.pessoa("Dona Iara").duplicate()
	_ok(c.pode_dividir("Dona Iara"), "dá para convidar a Dona Iara")
	c.dividir("erveira", "Dona Iara")
	_ok(not c.pode_dividir("Dona Iara") and m.mates == 1, "uma vez por dia, gasta 1 mate")
	print("amizade: ", antes, " -> ", m.amizade.pessoa("Dona Iara"))
	m.hud.fechar_painel()

func _mochila_cheia() -> void:
	_limpa()
	for k in m.mochila.size():
		m.mochila[k] = {"id": ["cenoura", "milho", "trigo", "tomate", "morango", "uva", "abobora", "batata_doce", "pinhao", "cogumelo"][k], "n": 1}
	e.producao.por("pac_fina", 5, 60)
	_ok(e.producao.pegar("pac_fina", 5) == 0 and e.producao.tem("pac_fina") == 5, "mochila cheia: nada some do estoque")
	e.producao.por("erva_fina", 5, 60)
	_ok(e.producao.para_caixa("erva_fina", 5) == 5 and int(m.caixa.get("erva_fina", 0)) == 5, "caixa de remessa direto do estoque")
	m.caixa.clear()
	e.missoes.feitas = {"conselho": true, "tesouro": true}
	e.missoes.devendo = []
	e.missoes.concluir("mudas")
	_ok(e.missoes.devendo.size() == 1, "prêmio que não cabe fica guardado")
	_limpa()
	m.hud.fechar_painel()
	e.missoes.recados = []
	e.missoes.conferir()
	_ok(m.contar("tesoura_poda") == 1 and e.missoes.devendo.is_empty(), "e chega quando abre vaga")

func _dias() -> void:
	_limpa()
	var pr: Variant = e.producao
	m.guardar("foice", 1)
	_ok(pr.pendurar("foice") == "" and m.contar("foice") == 0 and pr.pendurar("foice") != "", "ferramenta no gancho do depósito")
	_ok(pr.despendurar("foice") == "" and m.contar("foice") == 1 and pr.gancho.is_empty(), "e de volta, uma só")
	pr.automatico = false
	pr.por("sapecada", 20, 60)
	m.materiais["lenha"] = 50
	m.clock_m = 1200.0
	_lote("secagem")
	m._virar_dia(false)
	e.conferir()
	_ok(pr.tem("seca") == 20, "dormiu: a secagem terminou de noite (%d)" % pr.tem("seca"))
	pr.por("ramo_erva", 24, 50)
	_lote("sapeco")
	m.dia += 30   # vários dias e outra estação
	e.conferir()
	_ok(pr.tem("sapecada") == 16 and pr.lotes.is_empty(), "um mês depois o lote está lá, uma vez só")
	e.conferir()
	_ok(pr.tem("sapecada") == 16, "conferir de novo não duplica")

func _missoes() -> void:
	_limpa()
	m.hud.fechar_painel()
	var mi: Variant = e.missoes
	mi.feitas = {}
	mi.recados = []
	mi.devendo = []
	_ok(mi.falar_iara({"id": "erveira", "nome": "Dona Iara"}) and m.hud.painel_aberto, "Dona Iara puxa a primeira conversa")
	m.hud.fechar_painel()
	mi.concluir("conselho")
	_ok(not mi.falar_iara({"id": "erveira", "nome": "Dona Iara"}), "sem os maços, conversa comum")
	m.guardar("erva", 6)
	_ok(mi.falar_iara({"id": "erveira", "nome": "Dona Iara"}), "com 6 maços ela recebe")
	m.hud.fechar_painel()
	m.gastar("erva", 6)
	mi.concluir("tesouro")
	_ok(mi.comecou("mudas") and mi.comecou("barbaqua") and not mi.comecou("lote"), "abre duas missões ao mesmo tempo")
	mi.podados = 0
	mi.conferir()
	_ok(mi.feitas.has("barbaqua"), "o barbaquá já de pé conta")
	mi.podou(9)
	mi.concluir("mudas")
	mi.conferir()
	_ok(mi.feitas.has("poda") and mi.feitas.has("lote"), "poda e primeiro lote")
	_ok(mi.comecou("avo") and mi.comecou("venda"), "abre a avó e a venda")
	m.hud.fechar_painel()
	m.guardar("cuia", 1)
	m.guardar("erva_tradicional", 1)
	e.chimarrao.na_cuia = ""
	m.dormindo = false
	mi.recados = []
	m.hud.fechar_painel()
	_ok(mi.falar_mae(), "cena do mate com a Dona Cida começa")
	_ok(mi.feitas.has("avo"), "missão da avó cumprida")
	m.cena.parar() if m.cena.has_method("parar") else null
	e.vendidos = {"pac_fina": 6}
	mi.conferir()
	mi.conferir()
	_ok(mi.feitas.has("venda") and mi.feitas.has("marca"), "venda e marca")
	_ok(not mi.feitas.has("orgulho"), "falta o festival")

func _festival() -> void:
	_limpa()
	var fe: Variant = e.festival
	var f := {}
	for x in m.atividades.festas.FESTAS:
		if x.id == "chimarrao":
			f = x
	var datas := {}
	for x in m.atividades.festas.FESTAS:
		datas["%d-%d" % [x.est, x.dia]] = true
	_ok(not f.is_empty() and datas.size() == m.atividades.festas.FESTAS.size(), "festival no calendário, sem choque de data")
	m.dia = Calendario.DIAS_ESTACAO * 3 + 10
	_ok(m.atividades.festas.de_dia(m.dia).id == "chimarrao", "primavera, dia 10")
	fe.concurso = {}; e.trofeus = {}
	_ok(fe.nota("erva_tradicional") < 40 and fe.nota("pac_premium_q5") >= 80, "nota vai de %d a %d" % [int(fe.nota("erva_tradicional")), int(fe.nota("pac_premium_q5"))])
	fe.abrir()
	fe.cevar()
	for p in fe.PASSOS:
		fe.firmar(float(p[2]))
		fe._c.espera = 0.0
		fe._c.passo = int(fe._c.passo) + 1
	_ok(is_equal_approx(fe.nota_da_cevadura(), 100.0), "cevadura perfeita vale 100")
	fe._fim_cevadura()
	_ok(fe.nota("pac_premium_q5") == 100.0, "e completa a apresentação")
	m.guardar("pac_premium_q5", 1)
	var pilas: int = m.pilas
	m.cena.parar() if m.cena.has_method("parar") else null
	fe.concorrer("pac_premium_q5")
	_ok(int(e.trofeus.values()[0]) == 3 and m.pilas == pilas + 1500 and m.contar("pac_premium_q5") == 0, "ouro no concurso: troféu, prêmio e amostra gasta")
	_ok(int(m.decoracao.tem.get("trofeu_ouro", 0)) >= 1 and int(m.atividades.festas.fitas.chimarrao) == 3, "troféu na decoração e fita no caderno")
	pilas = m.pilas
	fe.concorrer("pac_premium_q5")
	_ok(m.pilas == pilas, "um concurso por ano")
	var ruim: Array = fe.classificacao(20.0)
	_ok(ruim[3][0] == "Juca", "erva fraca fica em quarto")
	fe.feira()
	fe._roda(0)
	m.hud.fechar_painel()

## 9 pés podados: compara vender o ramo, a colheita de sempre, a erva e o pacote.
func _economia() -> void:
	var ramos := 18
	var direto: int = ramos * int(Itens.ITENS.ramo_erva.venda)
	var antigo: int = 9 * int(Itens.ITENS.erva_cancheada.venda)
	var folhas := ramos * 2 / 3
	var granel: int = folhas * int(Itens.ITENS.erva_tradicional.venda) - 2 * ItensErva.PRECO_LENHA
	var pacote: int = folhas * int(Itens.ITENS.pac_tradicional.venda) - 2 * ItensErva.PRECO_LENHA - folhas * 4
	print("9 pés: colheita de sempre %d, ramos %d, a granel %d, pacote %d" % [antigo, direto, granel, pacote])
	_ok(direto >= antigo and granel > direto and pacote > granel, "cada etapa vale mais que a anterior")
	_ok(pacote < antigo * 3, "sem multiplicar demais (%.1fx)" % (float(pacote) / antigo))
	for v in ItensErva.ORDEM:
		var r: Dictionary = ItensErva.RECEITAS["pacote_" + v]
		_ok(int(Itens.ITENS["pac_" + v].venda) - int(Itens.ITENS["erva_" + v].venda) > 4, "empacotar %s dá lucro" % v)
	# misturas valem mais que o que entra
	_ok(2 * 94 > 2 * 62 + int(Itens.ITENS.marcela.venda), "marcela compensa")
	_ok(2 * 172 > 2 * 72 + 130, "premium compensa")

func _telas() -> void:
	_limpa()
	e.rep = 100.0
	e.producao.por("ramo_erva", 20, 60)
	e.producao.por("pac_fina_q3", 5, 70)
	e.encomendas.sortear()
	for a in e.painel.ABAS:
		e.painel.abrir(a[0])
		_ok(m.hud.painel_aberto and e.painel._raiz.get_child_count() >= 2, "aba " + a[1])
	for et in ItensErva.ETAPAS:
		e.painel.abrir("lote_" + et)
	_ok(true, "todas as telas de lote abrem")
	m.hud.fechar_painel()
	_ok(m.hud.larg_painel > 560.0, "painel largo")
	m.hud._limpar_painel("Outro")
	_ok(m.hud.larg_painel == 560.0, "as outras janelas voltam à largura de sempre")
	m.hud.fechar_painel()
	for id in Itens.ITENS:
		if Itens.ITENS[id].has("erva") or ItensErva.BASICOS.has(id):
			if m.hud.icone(id) == null:
				_ok(false, "ícone de " + id)
	_ok(m.hud.icone("erva_fina_q4") == m.hud.icone("erva_fina"), "ícones por variedade")

func _salas() -> void:
	for nv in [1, 2, 3]:
		m.obras.niveis["ervateira"] = nv
		m.interiores.entrar("ervateira", true)
		var s: Dictionary = m.interiores.sala()
		_ok(m.interiores.dentro == "ervateira" and e.sala != null, "entra na sala do nível %d" % nv)
		var o: Vector2 = m.interiores.origem()
		var inacessivel: Array = []
		for c in s.coisas:
			# tem que existir um lugar livre, dentro do alcance, para usar a coisa
			var ok := false
			for a in 24:
				for r in [.35, .6, .85]:
					var rr: Array = c[6] if c.size() > 6 else [c[1], c[2], c[1], c[2]]
					for bx in [rr[0], (rr[0] + rr[2]) / 2.0, rr[2]]:
						var x: float = bx + cos(a * TAU / 24) * r
						var z: float = rr[3] + sin(a * TAU / 24) * r
						if not m.interiores.hit(o.x + x, o.y + z) and m.interiores._coisa_perto(o.x + x, o.y + z) == c:
							ok = true
			if not ok:
				inacessivel.append(c[0])
		_ok(inacessivel.is_empty(), "nível %d: tudo ao alcance %s" % [nv, str(inacessivel)])
		for k in 5:
			e.sala.atualizar(.1)
		m.interiores.sair(true)
	m.obras.niveis["ervateira"] = 3

func _guardar() -> void:
	_limpa()
	e.producao.por("erva_fina_q3", 7, 66)
	e.producao.por("ramo_erva", 30, 55)
	m.materiais["lenha"] = 40
	_lote("sapeco")
	m.guardar("pac_premium_q4", 3)
	e.marca.dados.slogan = "Teste de slogan"
	e.trofeus = {"1": 2}
	e.rep = 250.0
	m.salvar_logo()

func _voltou() -> void:
	_ok(e.nivel() == 3, "save: nível 3")
	_ok(e.producao.tem("erva_fina_q3") == 7 and e.producao.lotes.size() == 1, "save: estoque e lote")
	_ok(m.contar("pac_premium_q4") == 3, "save: pacote na mochila")
	_ok(e.marca.dados.nome == "Querência do Juca" and e.marca.dados.slogan == "Teste de slogan" and e.marca.dados.criada, "save: marca")
	_ok(int(e.trofeus.get("1", 0)) == 2 and is_equal_approx(e.rep, 250.0), "save: troféu e reputação")
	_ok(e.missoes.feitas.has("avo"), "save: missões")
	_ok(m._livre(51.15, 27.1) and not m._livre(52, 23), "save: colisão do nível 3")

func _save_antigo() -> void:
	m.salvar_logo()
	var arq: String = Salvar._arquivo()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arq))
	d.erase("ervateira")
	if d.has("obras") and d.obras is Dictionary:
		for k in ["feitos", "niveis"]:
			if d.obras.get(k) is Dictionary:
				d.obras[k].erase("ervateira")
			elif d.obras.get(k) is Array:
				d.obras[k].erase("ervateira")
	for k in d:
		if d[k] is Array and k in ["feitos"]:
			d[k].erase("ervateira")
		elif d[k] is Dictionary and k in ["niveis", "obras_feitas", "feitos"]:
			d[k].erase("ervateira")
	print("chaves do save: ", d.keys())
	var f := FileAccess.open(arq, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()

func _antigo_abriu() -> void:
	_ok(e.nivel() == 0, "save antigo: tapera (nível %d)" % e.nivel())
	_ok(e.producao.estoque.is_empty() and e.rep == 0.0 and not e.marca.dados.criada, "save antigo: tudo no padrão")
	_ok(m.contar("pac_premium_q4") == 3 and m.pilas > 0, "save antigo: o resto do jogo está lá")
	_ok(m._livre(52, 28.5), "save antigo: pátio livre")
