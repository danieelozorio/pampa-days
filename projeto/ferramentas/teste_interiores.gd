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
			_ok(not m.hit(m.pl.x, m.pl.z), "o pátio na frente da porta está livre")
			# desmaio lá dentro: a mãe leva para a porta de fora
			it.entrar("casa", true)
			m.dormindo = false
			m._virar_dia(true)
			m.hud.fechar_painel()
			m.dormindo = false
			_ok(it.dentro == "" and m.pl.x < 60, "desmaiado acorda lá fora")
			print("FIM: %d falha(s)" % falhas)
			quit(1 if falhas > 0 else 0)
	return false
