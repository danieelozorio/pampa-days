extends SceneTree
## Teste sem tela das abelhas e do mel:
## godot --headless --path projeto --script res://ferramentas/teste_abelhas.gd
## Compra a colmeia, mel por estação e chuva, F pega o mel, abelhas só de dia e sem chuva, salvar.
var m: Node
var a: Node
var passo := 0
var falhas := 0
var tm := 0.0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _sim(seg: float) -> void:
	var t := 0.0
	while t < seg:
		tm += .1
		a.atualizar(.1, tm)
		t += .1

func _voando(c: Dictionary) -> int:
	var n := 0
	for b in c.abelhas:
		if (b.no as Node3D).visible:
			n += 1
	return n

## Dia de cada estação (0 verão, 1 outono, 2 inverno, 3 primavera): 28 dias cada.
func _dia(est: int) -> int:
	return 1 + est * 28

func _process(_dt: float) -> bool:
	passo += 1
	if passo != 3:
		return false
	a = m.abelhas
	m.pilas = 100
	ok(a.pode_comprar().begins_with("Faltam"), "sem pilas não compra a colmeia")
	m.pilas = 5000
	ok(a.lugares().size() == a.MAX, "o apiário tem %d lugares" % a.MAX)
	for p in a.lugares():
		ok(not m.hit(p.x, p.y), "o lugar da colmeia (%.1f, %.1f) está livre" % [p.x, p.y])
	ok(a.comprar().begins_with("A colmeia 1"), "compra a colmeia")
	ok(a.comprados == 1 and m.pilas == 5000 - a.PRECO, "pagou o preço")
	var c: Dictionary = a.colmeias[0]
	ok(a.flores_perto(c) > 0, "há flores perto da colmeia (%d)" % a.flores_perto(c))

	# mel de um dia, por estação (colmeia vazia, sem chuva) e com chuva ontem
	m.choveu_ontem = false
	var soma := {}
	for est in [0, 1, 2, 3]:
		m.dia = _dia(est)
		soma[est] = _um_dia(c)
	ok(soma[2] == 0.0, "inverno: sem mel")
	ok(soma[0] > soma[1] and soma[3] > soma[1] and soma[1] > 0.0, "verão e primavera rendem mais que o outono, que rende (%s)" % str(soma))
	m.dia = _dia(0)
	m.choveu_ontem = true
	var com_chuva := _um_dia(c)
	m.choveu_ontem = false
	ok(com_chuva < soma[0] and com_chuva > 0.0, "chuva ontem rende menos mel (%.2f contra %.2f)" % [com_chuva, soma[0]])
	for d in 20:
		a.nova_manha()
	ok(c.pronto == a.POTES_MAX, "a colmeia guarda no máximo %d potes" % a.POTES_MAX)

	# F pega o mel
	m.pl.x = c.x; m.pl.z = c.z + .9; m.pl.f = PI / 2
	var antes: int = m.contar("mel")
	ok(a.usar(), "F perto da colmeia é usado")
	ok(m.contar("mel") == antes + a.POTES_MAX and c.pronto == 0, "pegou os %d potes de mel" % a.POTES_MAX)
	ok(a.usar(), "F na colmeia vazia só avisa")

	# abelhas: de dia sem chuva, por estação; nenhuma de noite ou na chuva
	m.dia = _dia(0)
	m.chuva = false
	m.clock_m = 11.0 * 60.0
	m.pl.x = c.x + 6.0; m.pl.z = c.z
	_sim(20.0)
	ok(_voando(c) > 0, "no verão ao meio-dia há abelhas voando (%d)" % _voando(c))
	m.chuva = true
	_sim(3.0)
	ok(_voando(c) == 0, "na chuva nenhuma abelha")
	m.chuva = false
	m.clock_m = 23.0 * 60.0
	_sim(5.0)
	ok(_voando(c) == 0, "de noite nenhuma abelha")
	m.clock_m = 11.0 * 60.0
	m.dia = _dia(2)
	_sim(5.0)
	ok(_voando(c) == 0, "no inverno nenhuma abelha")
	m.dia = _dia(0)
	m.pl.x = c.x + 60.0   # longe: nem simula
	_sim(5.0)
	ok(_voando(c) == 0, "longe da câmera as abelhas não existem")
	# zangadas quando se corre perto
	m.pl.x = c.x + 2.0; m.pl.z = c.z
	m.correndo = true
	_sim(1.0)
	ok(c.zangada > 0.0 and _voando(c) > 0, "correr perto da colmeia deixa as abelhas zangadas")
	m.correndo = false

	# salvar e carregar
	c.pronto = 3; c.acum = .5
	var d: Dictionary = a.coletar()
	a.restaurar({})
	ok(a.comprados == 0, "save antigo (sem colmeias) abre")
	a.restaurar(d)
	ok(a.comprados == 1 and a.colmeias[0].pronto == 3, "salvar e carregar traz a colmeia e o mel")
	print("FIM falhas=%d" % falhas)
	quit(1 if falhas > 0 else 0)
	return false

## Quanto a colmeia vazia rende em uma manhã (potes inteiros mais a fração guardada).
func _um_dia(c: Dictionary) -> float:
	c.pronto = 0; c.acum = 0.0
	a.nova_manha()
	var r: float = int(c.pronto) + float(c.acum)
	c.pronto = 0; c.acum = 0.0
	return r
