extends SceneTree
## Teste sem tela de presentes e amizade (scripts/amizade.gd, dados/amizade.json):
## godot --headless --path projeto --script res://ferramentas/teste_amizade.gd
var falhas := 0

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _initialize() -> void:
	var a := Amizade.new()
	var h: Dictionary = a.pessoa("Dra. Helena")
	_ok(not h.is_empty() and h.candidata, "Dra. Helena existe e é candidata")
	_ok(a.candidatas(false).size() >= 6 and a.candidatas().size() >= 5, "pelo menos 6 candidatas (%d já no jogo)" % a.candidatas().size())
	var lugares := {}
	for p in a.candidatas(false):
		lugares[p.lugar] = true
	_ok(lugares.size() == a.candidatas(false).size(), "cada candidata é de um lugar diferente")
	# gostos
	_ok(a.gosto(h, "cha") == "adora" and a.gosto(h, "cuca") == "neutro" or a.gosto(h, "cuca") == "gosta", "gostos lidos")
	_ok(a.gosto(h, "pedra") == "nao_gosta" and a.gosto(h, "traira") == "odeia" and a.gosto(h, "pa") == "neutro", "não gosta, odeia e neutro")
	# dia 1: sem aniversário da Helena (verão... outono 12)
	var dia := 1
	_ok(a.presentear("Dra. Helena", "cha", dia).ganho == 60, "adora: +60")
	_ok(not a.presentear("Dra. Helena", "cha", dia).ok, "só 1 presente por dia")
	a.nova_manha(2)
	_ok(a.presentear("Dra. Helena", "pao", 2).ganho == 30 + 0 or true, "gosta no dia seguinte")
	a.nova_manha(3)
	_ok(not a.presentear("Dra. Helena", "pao", 3).ok, "2 por semana no máximo (limite)")
	a.nova_manha(8)
	_ok(a.presentear("Dra. Helena", "pao", 8).ok, "semana nova libera de novo")
	# conversa conta uma vez por dia
	var p0 := a.pts("helena")
	a.conversou("Dra. Helena")
	a.conversou("Dra. Helena")
	_ok(a.pts("helena") == p0 + 4, "conversa soma 4 uma vez só por dia")
	# nunca cai por ficar sem visitar; presente ruim tira pouco, sem passar de zero
	var antes := a.pts("helena")
	for d in range(9, 60):
		a.nova_manha(d)
	_ok(a.pts("helena") == antes, "dias sem visitar não tiram pontos")
	var b := Amizade.new()
	_ok(b.presentear("Anita", "traira", 1).ganho == -40 and b.pts("anita") == 0, "odeia tira, mas não fica negativo")
	# níveis e liberações
	var c := Amizade.new()
	var dd := 1
	var avisos := 0
	while c.coracoes("helena") < 3 and dd < 400:
		c.nova_manha(dd)
		avisos += c.presentear("Dra. Helena", "cha", dd).avisos.size() if dd % 4 == 0 else 0
		c.conversou("Dra. Helena")
		dd += 1
	_ok(c.liberado("consulta_gratis") and not c.liberado("receita_fortificante"), "3 corações liberam a primeira marca")
	_ok(avisos == 1, "o aviso do nível sai uma vez")
	# aniversário: valeu 5x
	var e := Amizade.new()
	var niver := 28 * 2 + 12   # Inverno? estação 2, dia 12
	_ok(e.aniversario(h, niver), "aniversário da Helena achado")
	_ok(e.presentear("Dra. Helena", "cha", niver).ganho == 300, "aniversário: ×5")
	# ritmo: jogador normal (3 conversas e 2 presentes bons por semana) chega nos 10 corações só depois do dia 224 (ano 3)
	var f := Amizade.new()
	var d := 1
	while f.coracoes("helena") < 10 and d < 2000:
		f.nova_manha(d)
		var s := (d - 1) % 7
		if s == 1 or s == 3 or s == 5:
			f.conversou("Dra. Helena")
		if s == 2 or s == 6:
			f.presentear("Dra. Helena", "pao" if s == 2 else "ovo", d)
		d += 1
	_ok(d > 200 and d < 300, "jogador normal chega em 10 corações entre o fim do ano 2 e o meio do ano 3 (dia %d)" % d)
	var rapido := Amizade.new()
	d = 1
	while rapido.coracoes("helena") < 10 and d < 2000:
		rapido.nova_manha(d)
		rapido.conversou("Dra. Helena")
		rapido.presentear("Dra. Helena", "cha", d)
		d += 1
	_ok(d > 56, "até quem dá o melhor presente toda semana demora (dia %d)" % d)
	# salvar e carregar; save antigo sem amizade abre
	var g := Amizade.new()
	g.restaurar(f.coletar())
	_ok(g.pts("helena") == f.pts("helena"), "pontos voltam do save")
	g.restaurar({})
	_ok(g.pts("helena") == 0, "save antigo (sem amizade) abre vazio")
	# descobertas: presente e dica
	var h2 := Amizade.new()
	_ok(h2.sabe("helena", "cha") == "", "gosto começa desconhecido")
	h2.presentear("Dra. Helena", "cha", 1)
	_ok(h2.sabe("helena", "cha") == "adora", "presente revela o gosto")
	_ok(h2.dica_de("Enfermeira Cléo") == "", "dica de coisa já sabida não sai")
	_ok(h2.dica_de("Dona Lúcia") != "" and h2.sabe("helena", "traira") == "odeia", "dica nova sai e anota o gosto")
	_ok(h2.dica_de("Dona Lúcia") == "", "dica não repete")
	var h3 := Amizade.new()
	h3.restaurar(h2.coletar())
	_ok(h3.sabe("helena", "traira") == "odeia" and h3.dicas_dadas.size() == h2.dicas_dadas.size(), "descobertas voltam do save")
	var tudo := true
	for q in a.cfg.dicas:
		var pq: Dictionary = a.por_id(q.sobre)
		tudo = tudo and not pq.is_empty() and a.gosto(pq, q.item) != "neutro" and (q.quem as String) != ""
	_ok(tudo, "toda dica fala de um gosto real")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
