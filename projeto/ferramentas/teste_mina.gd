extends SceneTree
## Teste sem tela da mina (mina.gd): entrada nas Missões, andares, escadas, elevador, quebrar rocha e salvar.
## godot --headless --path projeto --script res://ferramentas/teste_mina.gd
var m: Node
var falhas := 0
var t := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok    " if c else "FALHA ") + txt)
	if not c:
		falhas += 1

func _process(_dt: float) -> bool:
	t += 1
	if t < 3:
		return false
	var A: Node = m.atividades
	var M: Mina = A.mina
	var I: Node = m.interiores
	m.lugares.viajar("missoes", true)
	_ok(m.lugares.ativo == "missoes", "chegou nas Missões")
	var L: Node = m.lugares
	# a boca da mina no mapa e porta
	var porta := {}
	for p in L.d.portas:
		if p.id == "mina":
			porta = p
	_ok(not porta.is_empty(), "a Mina tem porta nas Missões")
	_ok(L.hit(L.origem.x + Mina.CENTRO_FORA.x, L.origem.y + Mina.CENTRO_FORA.y), "a boca da mina é sólida")
	_ok(not L.hit(L.origem.x + Mina.PORTA_FORA.x, L.origem.y + Mina.PORTA_FORA.y), "a frente da porta está livre")
	_ok(not L.astar.is_point_solid(Vector2i(int((L.origem.x + Mina.PORTA_FORA.x) * 2), int((L.origem.y + Mina.PORTA_FORA.y) * 2))), "dá para andar até a porta")
	m.pl.x = L.origem.x + Mina.PORTA_FORA.x; m.pl.z = L.origem.y + Mina.PORTA_FORA.y
	_ok(L.perto(m.pl.x, m.pl.z).get("tipo", "") == "porta", "perto da porta, o F abre a mina")
	I.entrar("mina", true)
	_ok(I.dentro == "mina" and M.andar == 1, "entrou no andar 1")
	_ok(I.sala().nome.contains("andar 1"), "nome do andar")
	_ok(not I.hit(m.pl.x, m.pl.z), "chegou em lugar livre")
	var o: Vector2 = I.origem()
	# cada andar tem caminho: já testado na geração; confere os 5 andares e que as rochas têm tipos
	var cobre := [0, 0, 0, 0, 0]
	for a in range(1, Mina.MAX_ANDAR + 1):
		for dia in range(1, 31):
			m.dia = dia
			M._cache.clear()
			M.andar = a
			var d: Dictionary = M.dados()
			for r in d.rochas:
				if r.tipo == "cobre":
					cobre[a - 1] += 1
	_ok(cobre[0] == 0 and cobre[4] > cobre[1], "mais cobre quanto mais fundo %s" % str(cobre))
	m.dia = 1
	M._cache.clear()
	M.andar = 1
	I._montar("mina")
	# quebrar uma rocha com a picareta
	var d1: Dictionary = M.dados()
	var r0: Dictionary = d1.rochas[0]
	var pic := -1
	for i in m.VAGAS:
		if m.mochila[i] != null and m.mochila[i].id == "picareta":
			pic = i
	_ok(pic >= 0, "o Juca tem picareta")
	m.sel = pic
	var antes: int = m.contar("pedra") + m.contar("argila") + m.contar("cobre")
	for k in 6:
		m.acao_t = 0.0
		M.agir("rocha:0")
		if m.acao_efeito.is_valid():
			m.acao_efeito.call()
			m.acao_efeito = Callable()
	_ok(r0.quebrada, "a rocha quebrou com os golpes")
	_ok(m.contar("pedra") + m.contar("argila") + m.contar("cobre") > antes, "ganhou material")
	_ok(not I.hit(o.x + r0.x, o.y + r0.z), "onde era a rocha ficou livre")
	# descer, subir e elevador
	m.energia = 100.0
	M.ir_para(2, true, true)
	m.energia = 100.0
	_ok(M.andar == 2 and M.fundo == 2, "desceu para o andar 2")
	_ok(not I.hit(m.pl.x, m.pl.z), "chegada do andar 2 livre")
	_ok(I.sala().porta == [0.0, 0.0], "andar 2 sem porta para fora (só escada)")
	M.ir_para(5, true, true)
	_ok(M.andar == 5 and M.fundo == 5, "desceu ao andar 5 (mais fundo)")
	_ok(M.dados().coisas.any(func(c): return c[0] == "Elevador"), "o andar 5 tem elevador")
	M.ir_para(20, true, true)
	_ok(M.dados().coisas.any(func(c): return c[0] == "Escada entulhada"), "a escada do andar 20 está entulhada")
	_ok(M.fundo == 20 and M.destinos_elevador().size() == 4, "elevadores 5, 10, 15 e entrada (fora o andar atual) %d" % M.destinos_elevador().size())
	_ok(Mina.nivel_exigido(5) == 1 and Mina.nivel_exigido(6) == 2 and Mina.nivel_exigido(16) == 3, "níveis de picareta por faixa")
	var tem := {}
	for a in range(6, 21):
		M.ir_para(a, true, true)
		for c in M.dados().coisas:
			tem[str(c[0])] = true
	var fixos: Array = [Mina.CHEGADA, Mina.ESCADA_CIMA, Mina.ESCADA_BAIXO, Mina.ELEVADOR, Vector2(9.0, Mina.D - 1.0)]
	for a in range(6, 21):
		M.ir_para(a, true, true)
		var mk: Array = M.dados().marcos
		_ok(not mk.is_empty() and M._alcanca([], fixos, a, mk), "andar %d: marco no lugar e caminho livre" % a)
	_ok(tem.size() > 3, "andares fundos têm minérios variados %s" % str(tem.keys()))
	M.ir_para(1, true, true)  # (o elevador usa a cortina; aqui vai direto)
	_ok(M.andar == 1, "o elevador do andar 5 volta à entrada")
	_ok(M.dados().coisas.any(func(c): return c[0] == "Elevador"), "no andar 1 aparece o elevador")
	# picareta nível 3 no ferreiro
	m.niveis["picareta"] = 2
	m.pilas = 1000
	_ok(m.obras.melhorar("picareta") != "", "sem ferro, carvão e prata não melhora")
	for id in ["ferro", "carvao", "prata"]:
		m.guardar(id, 10)
	_ok(m.melhorar_ferramenta("picareta") == "" and m.nivel_ferr("picareta") == 3, "picareta reforçada (nível 3)")
	_ok(m.nome_item("picareta") == "Picareta reforçada", "nome da picareta nível 3")
	_ok(m.obras.melhorar("picareta") != "", "nível 3 é o máximo")
	# salvar e carregar dentro do andar 3
	M.ir_para(3, true, true)
	m.pl.x = o.x + 8.0; m.pl.z = o.y + 6.0
	var d: Dictionary = Salvar.coletar(m)
	_ok(int(d.atividades.mina.andar) == 3 and int(d.atividades.mina.fundo) == 20, "o save guarda o andar e o mais fundo")
	_ok(d.atividades.mina.pos.size() == 3, "o save guarda o lugar dentro do andar")
	M.restaurar(d.atividades.mina)
	I.sair(true)
	_ok(M.andar == 0, "saiu da mina")
	M.restaurar(d.atividades.mina)
	M.retomar()
	_ok(I.dentro == "mina" and M.andar == 3, "carregar leva de volta ao andar 3")
	_ok(absf(m.pl.x - (o.x + 8.0)) < .05 and absf(m.pl.z - (o.y + 6.0)) < .05, "no mesmo lugar do andar")
	# sair pela porta no andar 1
	M.ir_para(1, false, true)
	I.sair(true)
	_ok(I.dentro == "" and L.ativo == "missoes" and M.andar == 0, "saiu para as Missões")
	# jogo antigo sem mina carrega
	M.restaurar({})
	_ok(M.fundo == 0 and M.andar == 0, "save antigo (sem mina) abre")
	# dormir limpa as rochas do dia
	M.quebradas["1:0"] = true
	M.nova_manha()
	_ok(M.quebradas.is_empty(), "a mina volta nova no dia seguinte")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
