extends SceneTree
## Teste sem tela do andar clicando com o mouse (scripts/clique_mov.gd):
## godot --headless --path projeto --script res://ferramentas/teste_clique.gd
## Confere: clique na tela vira destino no chão, o Juca contorna o que está no caminho
## sem atravessar nada, o teclado cancela, e o clique direito num quadrado da lavoura
## leva o Juca até o lado dele e afofa a terra com a pá.
var m: Node
var c: Node
var falhas := 0
var passo := 0
var t := 0.0
var inicio := Vector2.ZERO
var alvo := Vector2.ZERO
var quad := Vector2i(-1, -1)
var bateu := false
var total := 0.0
var antes := true   # escolha do jogador antes do teste, devolvida no fim

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok   " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _fim() -> void:
	c.escolher(antes)
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)

func _process(dt: float) -> bool:
	if m.dormindo or m.hud.painel_aberto:
		return false
	t += minf(.05, dt)
	total += dt
	if total > 120.0 and passo < 4:
		_ok(false, "o teste passou do tempo (passo %d)" % passo)
		_fim()
		passo = 4
	match passo:
		0:
			if t < .5:   # a câmera se posiciona nos primeiros quadros
				return false
			c = m.clique
			antes = c.ligado
			c.escolher(true)
			m.clock_m = 9.0 * 60.0
			# um destino do outro lado de algo (reta fechada), a 6-14 m, com caminho
			inicio = Vector2(26.5, 15.0)
			m.pl.x = inicio.x; m.pl.z = inicio.y
			m.mov.parar()
			var achou := false
			var us := Time.get_ticks_usec()
			c._grade_mapa()
			print("     grade do mapa (%dx%d células) completada em %.1f ms" % [c._reg.size.x, c._reg.size.y, (Time.get_ticks_usec() - us) / 1000.0])
			us = Time.get_ticks_usec()
			c._mapa = null
			c._grade_mapa()
			print("     grade do mapa inteira de uma vez: %.1f ms" % ((Time.get_ticks_usec() - us) / 1000.0))
			for j in range(4, 34):
				for i in range(4, 60):
					var p := Vector2(i + .5, j + .5)
					var d := p.distance_to(inicio)
					if d < 6 or d > 14 or not m._livre(p.x, p.y) or c._reta_livre(inicio, p):
						continue
					var ids: Array = c._grade.get_id_path(c._cel(inicio), c._cel(p))
					if ids.size() > 0 and ids.size() < d / c.CEL * 1.8:
						alvo = p; achou = true
						break
				if achou:
					break
			_ok(achou, "achou um destino com a reta fechada (%.1f, %.1f)" % [alvo.x, alvo.y])
			# clique de verdade: posição na tela do destino
			var tela: Vector2 = m.cam.unproject_position(Vector3(alvo.x, m.deck_y(alvo.x, alvo.y), alvo.y))
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true; ev.position = tela; ev.global_position = tela
			m._unhandled_input(ev)
			ev = ev.duplicate(); ev.pressed = false
			m._unhandled_input(ev)
			_ok(c.ativo and c.destino.distance_to(alvo) < .15, "clique na tela vira destino no chão (%.2f m do ponto)" % c.destino.distance_to(alvo))
			_ok(not m.joy.on, "com o clique ligado, o botão esquerdo não vira joystick")
			passo = 1; t = 0.0
		1:
			if not m._livre(m.pl.x, m.pl.z) and m._livre(inicio.x, inicio.y):
				bateu = true
			if not c.ativo or t > 25.0:
				var pos := Vector2(m.pl.x, m.pl.z)
				_ok(pos.distance_to(alvo) < .3, "chegou contornando (%.2f m do destino, %.1f s)" % [pos.distance_to(alvo), t])
				_ok(not bateu, "não atravessou nada no caminho")
				c.ir(Vector2(m.pl.x + 8, m.pl.z), {"tipo": "chao"})
				Input.action_press("esquerda")
				passo = 2; t = 0.0
		2:
			if t > .2:
				_ok(not c.ativo, "o teclado cancela o clique")
				Input.action_release("esquerda")
				# quadrado da lavoura que a pá pode afofar
				for l in m.mapa.lavouras:
					if l.bloqueada or quad.x >= 0:
						continue
					for j in l.r[3]:
						for i in l.r[2]:
							var q := Vector2i(l.r[0] + i, l.r[1] + j)
							if quad.x < 0 and not m.limpeza.tem(q) and m.roca.erro_arar(q) == "" and not m.roca.esta_arado(q) \
									and m._livre(q.x + .5, q.y - .5) and Vector2(q.x, q.y).distance_to(inicio) > 4:
								quad = q
				_ok(quad.x >= 0, "achou um quadrado para afofar %s" % quad)
				for k in m.VAGAS:
					var it = m.mochila[k]
					if it != null and it.id == "pa":
						m.sel = k
				m.energia = m.ENERGIA_MAX
				c.ir_usar(c.alvo_em(Vector2(quad.x + .5, quad.y + .5), true))
				_ok(c.alvo.get("tipo", "") == "quadrado", "clique direito na lavoura mira o quadrado")
				passo = 3; t = 0.0
		3:
			if (not c.ativo and m.acao_t <= 0 and t > .5) or t > 30.0:
				var lado := Vector2i(int(floor(m.pl.x)), int(floor(m.pl.z))) - quad
				_ok(absi(lado.x) + absi(lado.y) == 1, "parou do lado do quadrado (%s)" % lado)
				_ok(m.roca.esta_arado(quad), "afofou a terra do quadrado clicado")
				_fim()
				passo = 4
	return false
