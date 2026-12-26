extends SceneTree
## Teste sem tela do Acampamento Farroupilha (scripts/acampamento.gd):
## godot --headless --path projeto --script res://ferramentas/teste_acampamento.gd
var m: Node
var L: Node
var A: Node
var C: Acampamento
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

func _botao(txt: String) -> bool:
	for b in (m.hud.p_corpo.find_children("*", "Button", true, false) + m.hud.p_rodape.find_children("*", "Button", true, false)):
		if (b as Button).text.begins_with(txt) and not (b as Button).disabled and not b.is_queued_for_deletion():
			(b as Button).pressed.emit()
			return true
	return false

func _hora(h: float) -> void:
	m.clock_m = h * 60.0
	m.acao_t = 0.0
	m.hud.fechar_painel()

func _process(_dt: float) -> bool:
	t += 1
	if t == 3:
		L = m.lugares; A = m.atividades; C = A.acampamento
		m.dormindo = false
		m.clock_m = 600.0
		L.viajar("acampamento", true)
		_ok(L.ativo == "acampamento" and m._livre(m.pl.x, m.pl.z), "chega no acampamento")
		_passaporte()
		_dia()
		_oficina()
		_osso()
		_guaiba()
		_roda()
		_salvar()
	elif t == 5:
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false

func _passaporte() -> void:
	var ps: Array = L.d.coisas.filter(func(q): return str(q.acao).begins_with("piquete:"))
	_ok(ps.size() == Acampamento.PIQUETES, "%d piquetes no mapa" % ps.size())
	_hora(3.0 + 24.0)
	A.fazer(ps[0].acao)
	_ok(C.carimbos.is_empty(), "de madrugada o piquete não carimba")
	for q in ps:
		_hora(10.0)
		m.pl.x = L.origem.x + q.x; m.pl.z = L.origem.y + q.z; m.pl.f = PI / 2
		_ok(m._livre(m.pl.x, m.pl.z) and L.perto(m.pl.x, m.pl.z).get("o", {}).get("nome", "") == q.nome, "%s: dá para parar na frente" % q.nome)
		L.usar()
	_ok(C.carimbos.size() == Acampamento.PIQUETES, "F na frente de cada um carimba: %d" % C.carimbos.size())
	var antes: int = m.pilas
	A.fazer("hospitalidade")
	_ok(_botao("Receber") and m.pilas == antes + Acampamento.PREMIO, "passaporte completo paga o prêmio")
	A.fazer("hospitalidade")
	_ok(not _botao("Receber"), "e só uma vez")

func _dia() -> void:
	m.pilas = 1000
	m.dia = 1
	_hora(12.0)
	m.energia = 10.0
	A.fazer("costelao")
	_ok(_botao("Comer") and m.energia >= 90.0 and m.pilas == 1000 - Acampamento.COSTELAO, "costelão dá 80 de energia por 35 pilas")
	A.fazer("costelao")
	_ok(not _botao("Comer"), "um costelão por dia")
	A.nova_manha()
	m.dia = 28 * 3 + 20
	_hora(12.0)
	_ok(C.semana_farroupilha(), "20 da primavera é Semana Farroupilha")
	var antes: int = m.pilas
	A.fazer("costelao")
	_ok(_botao("Comer") and m.pilas == antes, "na Semana Farroupilha o costelão é de graça")
	m.dia = 1
	_ok(not C.semana_farroupilha() and not C.tem_show(), "no verão não é Semana Farroupilha, e ao meio-dia não tem show")
	m.energia = 10.0
	A.fazer("show")
	_ok(not A.hoje.has("show"), "sem show ao meio-dia")
	_hora(20.0)
	A.fazer("show")
	_ok(A.hoje.has("show") and m.energia == 30.0 and m._musica_festa() == "festa_farroupilha", "às 20h tem show, com música")
	_hora(20.0)
	A.fazer("chama")
	_ok(A.hoje.has("chama"), "pedido à Chama Crioula")
	for id in ["feira", "doces"]:
		_hora(11.0)
		A.fazer(id)
		_ok(m.hud.painel_aberto, "%s abre às 11h" % id)
	_ok(A.preco_de_compra("feira", "milho") == 36, "a feira paga 20% a mais pelo milho")

func _oficina() -> void:
	A.nova_manha()
	for k in [0, 1]:
		_hora(10.0)
		m.mates = 3
		A.hoje.erase("oficina_mate")
		var antes: int = m.pilas
		A.fazer("oficina_mate")
		for i in Acampamento.OFICINA.size():
			var q: Array = Acampamento.OFICINA[i]
			_ok(_botao(q[1] if k == 0 or i > 0 else q[2][0]), "oficina, passo %d" % (i + 1))
			if i + 1 < Acampamento.OFICINA.size():
				_botao("Próximo")
		if k == 0:
			_ok(m.pilas == antes + Acampamento.PAGA_OFICINA and int(m.mates) == 0, "cinco certas pagam 50 pilas e renovam a erva")
		else:
			_ok(m.pilas == antes and int(m.mates) == 3 and A.hoje.has("oficina_mate"), "com erro não paga, e vale pelo dia")
	A.fazer("oficina_mate")
	_ok(not _botao(Acampamento.OFICINA[0][1]), "uma oficina por dia")

func _osso() -> void:
	for alvo in [3, 0]:
		_hora(14.0)
		var antes: int = m.pilas
		A.fazer("osso")
		_ok(_botao("Jogar") and m.pilas == antes - Acampamento.OSSO_ENTRADA, "paga a entrada do osso")
		for k in 3:
			m.paineis._laco.t = (float(m.paineis._laco.alvo) if alvo == 3 else 0.0) / float(m.paineis._laco.vel)
			m.acao_t = 0.0
			m.paineis._soltar()
			m.paineis._process(1.1)
		_ok(m.pilas == antes - Acampamento.OSSO_ENTRADA + Acampamento.OSSO_PREMIO[alvo] and not m.hud.painel_aberto, "%d suertes pagam %d" % [alvo, Acampamento.OSSO_PREMIO[alvo]])

func _guaiba() -> void:
	var q: Dictionary = L.d.coisas.filter(func(c): return c.acao == "por_do_sol")[0]
	m.pl.x = L.origem.x + q.x; m.pl.z = L.origem.y + q.z
	_ok(m.deck_y(m.pl.x, m.pl.z) > .3 and m._perto_da_agua() and A.peixes().size() == 4, "o trapiche fica em cima da água e dá para pescar")
	_hora(9.0)
	A.fazer("por_do_sol")
	_ok(not A.hoje.has("por_do_sol"), "de manhã não tem pôr do sol")
	_hora(Calendario.nascer_por(m.dia).y - .5)
	A.fazer("por_do_sol")
	_ok(A.hoje.has("por_do_sol"), "pôr do sol no Guaíba")

func _roda() -> void:
	_hora(15.0)
	A.fazer("roda_gigante")
	_ok(A.hoje.has("roda_gigante"), "volta na roda-gigante")
	var r: Dictionary = L._prontos.acampamento.roda
	var a: float = r.a
	L.atualizar(.5)
	_ok(r.a > a and absf((r.cabines[3] as Node3D).position.distance_to(Vector3(0, L.RODA_EIXO, 0)) - L.RODA_RAIO) < .01, "a roda gira e as cabines ficam no aro")

func _salvar() -> void:
	m.hud.fechar_painel()
	C.carimbos.erase(5)
	m.salvar()
	var d: Dictionary = Salvar.ler()
	C.carimbos.clear(); C.premiado = false
	Salvar.aplicar(m, d)
	_ok(C.carimbos.size() == Acampamento.PIQUETES - 1 and C.premiado, "o passaporte volta do jogo salvo")
	for ruim in [null, [], {"carimbos": 3, "premiado": 7}, {"carimbos": ["x", 99, -1, 2.0]}]:
		C.restaurar(ruim)
		_ok(C.carimbos.size() <= 1 and not C.premiado, "save estragado %s não quebra" % str(ruim))
	_ok(C.liberar() and C.carimbos.size() == Acampamento.PIQUETES and not C.liberar(), "Liberar tudo completa o passaporte")
	Salvar.apagar()
