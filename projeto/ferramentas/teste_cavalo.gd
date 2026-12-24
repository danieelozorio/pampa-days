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
		print("FIM falhas=%d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false
