extends SceneTree
## Teste sem tela da decoração: godot --headless --path projeto --script res://ferramentas/teste_decoracao.gd
var m: Node
var passo := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok   " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	passo += 1
	var d: Node = m.decoracao
	if passo == 3:
		_ok(d.lugar_atual() == "fora", "começa no pátio")
		m.pilas = 0
		_ok(d.comprar("banco").begins_with("Faltam"), "sem pilas não compra")
		m.pilas = 1000
		_ok(d.comprar("banco").begins_with("Comprou") and d.quantas("banco") == 1 and m.pilas == 880, "compra o banco")
		d.comprar("vaso"); d.comprar("quadro"); d.comprar("tapete_grande")
		# pátio: põe o banco em um lugar livre perto da casa
		m.pl.x = 20.0; m.pl.z = 13.0; m.mov.mira = Vector2i(0, 1)
		d.alternar()
		_ok(d.ativo, "modo decorar liga")
		_ok(d._atual() != "", "tem peça para o pátio")
		d.colocar()
		_ok(d.postos.size() == 1 and d.postos[0].lugar == "fora", "colocou no pátio")
		d.girar()
		_ok(d._giro == 45.0, "gira de 45 em 45")
		# lavoura não pode
		m.pl.x = 30.0; m.pl.z = 20.0
		var vaso_antes: int = d.quantas("vaso")
		d._sel = d._disponiveis("fora").find("vaso")
		d.colocar()
		_ok(d.quantas("vaso") == vaso_antes and d.postos.size() == 1, "na lavoura não coloca")
		# guardar de volta
		m.pl.x = 20.0; m.pl.z = 13.0
		d.guardar()
		_ok(d.postos.is_empty() and d.quantas("banco") == 1, "guarda a peça de volta")
		d.colocar()
		# botões da barra (mouse e toque apertam o mesmo botão)
		var botoes := {}
		for b in d._painel.find_children("*", "Button", true, false):
			botoes[(b as Button).text] = b
		_ok(botoes.has("Mover") and botoes.has("Girar") and botoes.has("Colocar") and botoes.has("Guardar") and botoes.has("Pronto"), "barra tem os botões")
		var antes_n: int = d.postos.size()
		botoes["Mover"].emit_signal("pressed")
		_ok(d.postos.size() == antes_n - 1, "Mover tira a peça do lugar")
		m.pl.x = 21.0
		botoes["Colocar"].emit_signal("pressed")
		_ok(d.postos.size() == antes_n, "Colocar põe de novo em outro lugar")
		botoes["Girar"].emit_signal("pressed")
		botoes["Pronto"].emit_signal("pressed")
		_ok(not d.ativo and d._painel == null, "Pronto sai do modo decorar")
		d.alternar()
		d.alternar()
		_ok(not d.ativo, "sai do modo decorar")
		# dentro da casa
		m.interiores.entrar("casa", true)
	elif passo == 6:
		_ok(d.lugar_atual() == "casa", "dentro da casa")
		var o: Vector2 = m.interiores.origem("casa")
		m.pl.x = o.x + 2.0; m.pl.z = o.y + 1.6; m.mov.mira = Vector2i(0, 0)
		d.alternar()
		d._sel = d._disponiveis("casa").find("tapete_grande")
		d.colocar()
		var n_tapete := 0
		for q in d.postos:
			if q.id == "tapete_grande":
				n_tapete += 1
		_ok(n_tapete == 1, "tapete na sala")
		# quadro gruda na parede do fundo
		m.pl.x = o.x + 3.0; m.pl.z = o.y + 0.2
		d._sel = d._disponiveis("casa").find("quadro")
		d.colocar()
		var quadro: Dictionary = {}
		for q in d.postos:
			if q.id == "quadro":
				quadro = q
		_ok(not quadro.is_empty() and absf(float(quadro.z)) < .01, "quadro vai para a parede")
		d.alternar()
		# save e volta
		var s: Dictionary = Salvar.coletar(m)
		_ok(s.decoracao.postos.size() == 3, "save guarda 3 peças: %d" % s.decoracao.postos.size())
		d.restaurar(s.decoracao)
		_ok(d.postos.size() == 3 and d.postos[0].no != null, "restaura as peças com modelo")
		d.restaurar({"tem": {"nada": 3, "banco": "x"}, "postos": [["nada", "casa", 1, 1, 0], ["banco", "lugar_errado", 1, 1, 0], 5]})
		_ok(d.postos.is_empty() and d.quantas("banco") == 0, "save com lixo é ignorado")
		d.restaurar(null)
		d.restaurar(s.decoracao)
		# a casa remontada leva as peças de volta
		m.interiores._montar("casa")
	elif passo == 40:
		d._refazer_casa()
		var sala: Node3D = m.interiores._salas["casa"]
		var ok := true
		for q in d.postos:
			if q.lugar == "casa" and not (is_instance_valid(q.no) and sala.is_ancestor_of(q.no)):
				ok = false
		_ok(ok, "sala remontada recebe as peças da casa")
		m.liberar_tudo()
		_ok(d.quantas("barril") >= 2, "liberar tudo dá amostra de peças")
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
		return true
	return false
