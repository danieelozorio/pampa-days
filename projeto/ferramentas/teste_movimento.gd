extends SceneTree
## Teste sem tela do movimento do Juca (juca_mov.gd):
## godot --headless --path projeto --script res://ferramentas/teste_movimento.gd
## Confere embalo, freada curta, ritmo das pernas e que gesto com ferramenta para o Juca.
var m: Node
var q := 0
var falhas := 0
var x0 := 0.0
var t := 0.0   # segundos desde o passo anterior

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, t: String) -> void:
	print(("ok   " if c else "FALHOU ") + t)
	if not c:
		falhas += 1

func _process(dt: float) -> bool:
	if m.dormindo:
		return false
	t += minf(.05, dt)
	# cada passo espera o tempo pedido antes de rodar
	var espera := {4: 0.0, 30: 0.6, 60: 0.8, 75: 0.6, 80: 0.4, 90: 0.12, 91: 0.0, 92: 1.6, 93: 1.0, 94: 0.3, 95: 0.0}
	var prox := q + 1
	while prox < 96 and not espera.has(prox) and prox != 3:
		prox += 1
	if q >= 3 and t < float(espera.get(prox, 0.0)):
		return false
	q = prox if q >= 3 else q + 1
	t = 0.0
	match q:
		3:
			m.pl.x = 26.5; m.pl.z = 15.0
			m.mov.parar()
			x0 = m.pl.x
			Input.action_press("direita")
		4:
			_ok(m.mov.v.length() < 3.2 and m.mov.v.length() > 0, "sai com embalo (%.2f m/s no 1º quadro)" % m.mov.v.length())
		30:
			_ok(absf(m.pl.z - 15.0) < .001, "seta para a direita anda reto na grade (z %.3f)" % m.pl.z)
			_ok(m.mov.mira == Vector2i(1, 0), "mira para a direita")
			_ok(m.quadrado_sel.x < 0 or m.quadrado_sel == Vector2i(int(floor(m.pl.x)) + 1, int(floor(m.pl.z))), "quadrado marcado é o vizinho da direita")
			_ok(absf(m.mov.v.length() - JucaMov.VEL_ANDAR) < .01, "chega a %.1f m/s andando" % m.mov.v.length())
			_ok(m.anim_jogador.current_animation == "andar", "anima andar")
			_ok(absf(m.anim_jogador.speed_scale - JucaMov.VEL_ANDAR / JucaMov.PASSO.andar) < .01, "pernas no ritmo (%.2fx)" % m.anim_jogador.speed_scale)
			Input.action_press("correr")
		60:
			_ok(m.anim_jogador.current_animation == "correr", "anima correr")
			_ok(absf(m.mov.v.length() - JucaMov.VEL_CORRER) < .01, "chega a %.1f m/s correndo" % m.mov.v.length())
			Input.action_release("correr")
			Input.action_release("direita")
			x0 = m.pl.x
		75:
			_ok(not m.pl.mv, "parou")
			_ok(m.pl.x - x0 < .8, "freada curta (%.2f m)" % (m.pl.x - x0))
		80:
			_ok(m.anim_jogador.current_animation == "parado" and m.anim_jogador.speed_scale == 1.0, "volta ao parado em 1x")
			Input.action_press("esquerda")
		90:
			_ok(m.mov.v.x < 0, "vira para o outro lado")
			var j: Node3D = m.jogador
			var esq := Basis(Vector3.UP, j.rotation.y) * Vector3(0, 0, -1)
			var cima := j.global_transform.basis.y
			print("     giro %.2f rad/s, inclinação %.1f°" % [m.mov.giro, rad_to_deg(m.mov.lado)])
			_ok(absf(m.mov.giro) < .05 or signf(cima.dot(esq)) == signf(m.mov.giro), "inclina para dentro da curva")
			m._acao("golpe", "machado")
		91:
			_ok(m.mov.v.length() == 0 and m.anim_jogador.speed_scale == 1.0, "gesto com ferramenta para o Juca e toca em 1x")
			Input.action_release("esquerda")
		92:
			m.acao_t = 0.0
			m.mov._espera = 0.3
		93:
			_ok(m.anim_jogador.current_animation in JucaMov.GESTOS_PARADO, "parado um tempo faz um gesto (%s)" % m.anim_jogador.current_animation)
			Input.action_press("direita")
		94:
			_ok(m.anim_jogador.current_animation == "andar", "andar interrompe o gesto")
			Input.action_release("direita")
			_ok(JucaMov.imantar(Vector2.from_angle(deg_to_rad(12))).is_equal_approx(Vector2.RIGHT), "arrasto quase reto gruda na grade")
			_ok(not JucaMov.imantar(Vector2.from_angle(deg_to_rad(22.5))).is_equal_approx(Vector2.from_angle(deg_to_rad(45))), "arrasto no meio não gruda")
		95:
			print("falhas: ", falhas)
			return true
	return false
