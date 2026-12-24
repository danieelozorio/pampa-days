extends SceneTree
## Teste sem tela do cavalo:
## godot --headless --path projeto --script res://ferramentas/teste_cavalo.gd
## Compra (com o estábulo consertado), monta, anda mais rápido, desce, salva e carrega.
var m: Node
var passo := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		var c: Node = m.cavalgada
		ok(c.pode_comprar().begins_with("Conserte"), "sem o estábulo consertado não compra")
		m.obras.feitos["estabulo"] = true
		m.pilas = 100
		ok(c.pode_comprar().begins_with("Faltam"), "sem pilas não compra")
		m.pilas = 5000
		ok(c.comprar().begins_with("O cavalo é seu"), "compra o cavalo")
		ok(c.meu and m.pilas == 5000 - c.PRECO, "pagou o preço")
		var a: Dictionary = c.cavalo()
		ok(not a.is_empty(), "o cavalo do estábulo existe")
		m.pl.x = a.x - .5; m.pl.z = a.z; m.pl.f = 0.0
		ok(c.usar() and c.montado, "F perto do cavalo monta")
		ok(m.jogador.position.y >= 0.0, "Juca sobe na sela")
		m.mov.montaria = c.VEL
		var d: Vector2 = m.mov.passo(Vector2(1, 0), false, false, 1.0)
		ok(d.length() > 0.0, "anda montado")
		m.mov.parar(); m.mov.montaria = 1.0
		var d2: Vector2 = m.mov.passo(Vector2(1, 0), false, false, 1.0)
		ok(d.x > d2.x, "montado anda mais rápido que a pé")
		var x0: float = m.pl.x
		m.pl.x += 3.0
		c.atualizar(.016)
		ok(absf(a.x - m.pl.x) < .01, "o cavalo vai junto")
		ok(c.usar() and not c.montado, "F montado desce")
		ok(not a.has("montado"), "cavalo solto depois de descer")
		c.montar(a)
		c.nova_manha()
		ok(not c.montado, "nova manhã desmonta")
		ok(c.coletar().meu == true, "coletar guarda o cavalo")
		c.meu = false
		c.restaurar({"meu": true})
		ok(c.meu, "restaurar traz o cavalo")
		c.restaurar({})
		ok(not c.meu, "save antigo (sem cavalo) abre")
		# montar e descer colado em cerca, água, parede: ninguém fica preso
		c.meu = true
		var pontos := {"cerca do piquete": Vector2(46.4, 11.0), "parede do estábulo": Vector2(48.0, 8.9), "canto do piquete": Vector2(46.4, 9.7)}
		for e in m.mapa.get("zones", []):
			pass
		for xi in range(460, 550, 2):
			var px := xi / 10.0
			if not m.hit(px, 11.0) and m.hit(px + .45, 11.0):
				pontos["cerca/parede do piquete"] = Vector2(px, 11.0)
				break
		var agua := _achar_agua()
		if agua != Vector2.ZERO:
			pontos["beira da água"] = agua
		for nome in pontos:
			var p: Vector2 = pontos[nome]
			if m.hit(p.x, p.y):
				print("(pulado: ponto sólido) ", nome)
				continue
			var cav: Dictionary = c.cavalo()
			cav.x = p.x + .5; cav.z = p.y; cav.erase("fora")
			m.pl.x = p.x; m.pl.z = p.y; m.pl.f = 0.0
			c.montar(cav)
			ok(c.montado, "monta em " + nome)
			c.atualizar(.016)
			c.apear()
			ok(not c.montado, "desce em " + nome)
			var livre := false
			for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var nx: float = m.pl.x + dir.x * .15
				var nz: float = m.pl.z + dir.y * .15
				if m._livre(nx, nz) and not m.esbarra_em_alguem(m.pl.x, m.pl.z, nx, nz):
					livre = true
			if not livre:
				var qtos := 0
				for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					if m._livre(m.pl.x + dir.x * .15, m.pl.z + dir.y * .15):
						qtos += 1
				print("  (sem cavalo no caminho: %d direções livres; Juca em %s, cavalo em %s,%s)" % [qtos, Vector2(m.pl.x, m.pl.z), cav.x, cav.z])
			ok(livre, "não prende o Juca em " + nome)
		print("FIM falhas=%d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false

func _achar_agua() -> Vector2:
	for x in range(2, 60):
		for z in range(2, 60):
			if m.celula(float(x), float(z)) == 2 and not m.hit(float(x) - .9, float(z)):
				var n := 0
				for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					if m._livre(float(x) - .9 + d.x * .15, float(z) + d.y * .15):
						n += 1
				if n >= 3 and x > 10:
					return Vector2(float(x) - .9, float(z))
	return Vector2.ZERO
