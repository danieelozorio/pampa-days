extends SceneTree
## Teste sem tela dos interiores (scripts/interiores.gd):
## godot --headless --path projeto --script res://ferramentas/teste_interiores.gd
## F na porta de casa entra; lá dentro as paredes e os móveis seguram o Juca; a cama
## pergunta se quer dormir e ele acorda dentro de casa; salvar lá dentro grava a porta
## de fora; andando pela porta ele sai e volta para o pátio.
var m: Node
var q := 0
var t := 0.0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok   " if c else "FALHOU ") + txt)
	if not c:
		falhas += 1

func _soltar() -> void:
	for a in ["direita", "esquerda", "cima", "baixo", "correr"]:
		Input.action_release(a)

func _process(dt: float) -> bool:
	t += minf(.05, dt)
	if q > 0 and t < 1.5:
		return false
	t = 0.0
	q += 1
	var it: Node = m.interiores
	var O: Vector2 = it.ORIGEM
	match q:
		1:
			m.clock_m = 10 * 60.0
			m.pl.x = m.PORTA_CASA.x; m.pl.z = m.PORTA_CASA.y + .9; m.pl.f = PI / 2
			m.usar()
		2:
			_ok(it.dentro == "casa", "F na porta de casa entra")
			_ok(not m.dormindo and not m.hud.painel_aberto, "a cortina abriu e o jogo segue")
			_ok(m.pl.x > O.x and m.pl.z > O.y, "Juca está na sala (%.1f, %.1f)" % [m.pl.x - O.x, m.pl.z - O.y])
			_ok(m.zona_em(m.pl.x, m.pl.z)[0] in ["Porta", "Casa"], "o HUD mostra a casa por dentro")
			Input.action_press("cima")
		3:
			_soltar()
			var z: float = m.pl.z - O.y
			_ok(z > .2 and z < 1.0, "parede do fundo segura o Juca (z %.2f)" % z)
			Input.action_press("esquerda")
		4:
			_soltar()
			var x: float = m.pl.x - O.x
			_ok(x > 1.6, "a cama segura o Juca (x %.2f)" % x)
			# encostado na cama, olhando para ela
			m.pl.x = O.x + 1.75; m.pl.z = O.y + 1.4; m.pl.f = PI
			m.usar()
			_ok(m.hud.painel_aberto, "F na cama pergunta se quer dormir")
			m.hud.fechar_painel()
			var pj: Array = it.posicao_salva()
			_ok(Vector2(pj[0], pj[1]).distance_to(m.PORTA_CASA) < 1.5, "salvar lá dentro grava a porta de fora")
			m.dormindo = false
			m._virar_dia(false)
			m.hud.fechar_painel()
			m.dormindo = false
			_ok(it.dentro == "casa" and m.pl.x > O.x, "dormiu na cama e acordou dentro de casa")
		5:
			# sai andando pela porta
			m.pl.x = O.x + 3.5; m.pl.z = O.y + 4.3; m.pl.f = -PI / 2
			m.mov.parar()
			Input.action_press("baixo")
		6:
			_soltar()
			_ok(it.dentro == "", "passou pela porta e saiu")
			_ok(Vector2(m.pl.x, m.pl.z).distance_to(m.PORTA_CASA) < 3.0, "saiu na porta de casa (%.1f, %.1f)" % [m.pl.x, m.pl.z])
			_ok(not m.dormindo, "o jogo segue depois de sair")
			# dá para chegar andando na porta de cada construção (cercados com passagem)
			for id in ["galinheiro", "chiqueiro", "celeiro", "estabulo"]:
				_ok(_alcanca(Vector2(26.5, 11.5), it.fora(id)), "%s: dá para chegar andando até a porta" % id)
			_ok(not m.hit(m.pl.x, m.pl.z), "o pátio na frente da porta está livre")
			# desmaio lá dentro: a mãe leva para a porta de fora
			it.entrar("casa", true)
			m.dormindo = false
			m._virar_dia(true)
			m.hud.fechar_painel()
			m.dormindo = false
			_ok(it.dentro == "" and m.pl.x < 60, "desmaiado acorda lá fora")
			# abrigos dos bichos: fechados antes do conserto
			_ok(it.porta_perto(16.3, 7.6) == "", "galinheiro quebrado não abre a porta")
			m.liberar_tudo()
			m.gastar("tesoura_poda", 1)   # com todas as ferramentas a mochila fica cheia; as porções precisam de uma vaga
			for id in it.SALAS:
				if id == "casa":
					continue
				var f: Vector2 = it.fora(id)
				_ok(it.porta_perto(f.x, f.y) == id, "%s consertado: F na porta entra" % id)
				_ok(m._livre(f.x, f.y), "%s: a porta de fora está livre" % id)
				it.entrar(id, true)
				_ok(it.dentro == id and m._livre(m.pl.x, m.pl.z), "%s: entra num lugar livre da sala" % id)
				it.sair(true)
				_ok(it.dentro == "" and Vector2(m.pl.x, m.pl.z).distance_to(f) < .1, "%s: sai na porta de fora" % id)
			# porta da casa nos três níveis: livre, dá para chegar andando, entra e sai no mesmo lugar
			for nv in [1, 2, 3]:
				m.obras.mostrar_nivel(nv)
				_ok(m._livre(m.PORTA_CASA.x, m.PORTA_CASA.y + .9), "casa nível %d: o degrau da porta está livre" % nv)
				_ok(_alcanca(Vector2(26.5, 12.5), Vector2(m.PORTA_CASA.x, m.PORTA_CASA.y + .9)), "casa nível %d: dá para chegar andando na porta" % nv)
				it.entrar("casa", true)
				_ok(it.dentro == "casa", "casa nível %d: entra" % nv)
				it.sair(true)
				_ok(it.dentro == "" and Vector2(m.pl.x, m.pl.z).distance_to(m.PORTA_CASA) < 3.0, "casa nível %d: sai na porta" % nv)
			m.obras.mostrar_nivel(3)
			m.clock_m = 22 * 60.0   # de noite os bichos somem do cercado (estão dormindo)
		7:
			# de noite as galinhas dormem no galinheiro
			m.clock_m = 22 * 60.0
			var f: Vector2 = it.SALAS.galinheiro.fora
			m.pl.x = f.x; m.pl.z = f.y; m.pl.f = PI / 2
			m.usar()
		8:
			var o: Vector2 = it.origem("galinheiro")
			_ok(it.dentro == "galinheiro", "F na porta do galinheiro entra")
			var gal: Array = it.moradores("galinheiro")
			_ok(gal.size() > 0, "tem galinhas (%d)" % gal.size())
			var todas := true
			for a in gal:
				if not a.o.visible or a.x < o.x or a.x > o.x + float(it.sala("galinheiro").w) or a.z < o.y or a.z > o.y + float(it.sala("galinheiro").d):
					todas = false
			_ok(todas, "de noite as galinhas aparecem dentro do galinheiro")
			var g: Dictionary = gal[0]
			_ok(not m.bichos.bicho_perto(g.x, g.z).is_empty(), "dá para fazer carinho lá dentro")
			var salvo: Dictionary = m.bichos.coletar()
			_ok(float(salvo.lista[0].x) < 60, "salvar lá dentro grava a galinha no cercado de fora")
			# cada galinha no seu lugar: na frente do seu espaço no cocho, sem repetir lugar
			var lugares_ok := true
			var vistos := {}
			for i in gal.size():
				var lp: Vector3 = it.lugar_de("galinheiro", i, "galinha")
				var chave := "%.2f,%.2f" % [lp.x, lp.y]
				if vistos.has(chave) or Vector2(gal[i].x - o.x, gal[i].z - o.y).distance_to(Vector2(lp.x, lp.y)) > .05:
					lugares_ok = false
				vistos[chave] = true
			_ok(lugares_ok, "cada galinha dorme no seu lugar, na frente do seu espaço no cocho")
			_ok(it._montes.galinheiro.size() == m.bichos.capacidade("galinheiro"), "cocho de dentro com %d lugares" % it._montes.galinheiro.size())
			var c0: Vector2 = it.caixas_de("galinheiro")[0].c
			m.pl.x = o.x + c0.x; m.pl.z = o.y + c0.y + .7; m.pl.f = PI / 2
			for a in gal:
				a.x = o.x + float(it.sala("galinheiro").w) - 1.0; a.z = o.y + float(it.sala("galinheiro").d) - 1.6; a.tx = a.x; a.tz = a.z; a.w = 99.0
			m.hud.lbl_aviso.text = ""
			m.usar()
			_ok(m.acao_t > 0 or m.hud.lbl_aviso.text.contains("cocho") or m.hud.lbl_aviso.text.contains("trato"), "F no cochinho de dentro põe trato (%s)" % m.hud.lbl_aviso.text)
			# a caixa de trato de dentro dá as porções que faltam aqui
			if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
				m.acao_meio = -1.0
				m.acao_efeito.call()
			m.acao_t = 0.0
			m.guardar("trato", 30)
			var antes: int = m.contar("porcao")
			var tc: Array = (it.sala("galinheiro").coisas.filter(func(c): return c[0] == "Caixa de trato"))[0]
			m.pl.x = o.x + tc[1] + .9; m.pl.z = o.y + tc[2]; m.pl.f = PI
			m.usar()
			if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
				m.acao_meio = -1.0
				m.acao_efeito.call()
			m.acao_t = 0.0
			_ok(m.contar("porcao") > antes, "a caixa de trato de dentro dá porções (%d -> %d) | %s" % [antes, m.contar("porcao"), m.hud.lbl_aviso.text])
			m.hud.fechar_painel()
			it.sair(true)
			_ok(g.x < 60 and not g.has("fora"), "ao sair as galinhas voltam para o lugar delas")
			# o cavalo dorme no estábulo
			it.entrar("estabulo", true)
			var cav: Array = it.moradores("estabulo")
			_ok(cav.size() == 1 and cav[0].x > it.origem("estabulo").x, "de noite o cavalo está na baia")
			it.sair(true)
			_ok(cav[0].x < 60, "o cavalo volta para o piquete")
			print("FIM: %d falha(s)" % falhas)
			quit(1 if falhas > 0 else 0)
	return false

## Busca na grade de colisão: o Juca consegue andar de a até perto de b?
func _alcanca(a: Vector2, b: Vector2) -> bool:
	var ini := Vector2i(int(a.x * 4), int(a.y * 4))
	var fim := Vector2i(int(b.x * 4), int(b.y * 4))
	var vis := {ini: true}
	var fila := [ini]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_front()
		if (c - fim).length() < 2:
			return true
		for dl in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dl
			if vis.has(n) or n.x < 0 or n.y < 0 or n.x > 240 or n.y > 320:
				continue
			vis[n] = true
			if m._livre(n.x / 4.0 + .125, n.y / 4.0 + .125):
				fila.append(n)
	return false
