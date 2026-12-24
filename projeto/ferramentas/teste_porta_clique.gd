extends SceneTree
## Clicar na porta de dentro leva o Juca até ela e sai, em todas as salas:
## godot --headless --path projeto --script res://ferramentas/teste_porta_clique.gd
var m: Node
var falhas := 0
var q := 0
var ids: Array = []
var i := -1
var fase := 0
var t0 := 0.0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok    " if c else "FALHOU ") + txt)
	if not c:
		falhas += 1

func _process(dt: float) -> bool:
	q += 1
	var it: Node = m.interiores
	if q == 4:
		m.liberar_tudo(); m.clique.escolher(true); m.dormindo = false
		ids = it.SALAS.keys() + SalasLugares.SALAS.keys()
	if q < 6:
		return false
	m.dormindo = false
	if fase == 0:
		i += 1
		if i >= ids.size():
			print("FALHAS: %d" % falhas)
			quit(1 if falhas > 0 else 0)
			return false
		var id: String = ids[i]
		m.clock_m = 11 * 60.0
		if SalasLugares.SALAS.has(id):
			m.lugares.viajar(SalasLugares.SALAS[id].lugar, true)
		elif m.lugares.ativo != "":
			m.lugares.voltar_para_casa()
		it.entrar(id, true)
		var s: Dictionary = it.sala()
		var o: Vector2 = it.origem()
		var porta := Vector2.ZERO
		for c in s.coisas:
			if c[0] == "Porta":
				porta = o + Vector2(c[1], c[2])
		# começa dentro, a uns 2 m da porta
		var ini := porta + Vector2(0, -2.0)
		if not m._livre(ini.x, ini.y):
			ini = porta + Vector2(0, -1.2)
		m.pl.x = ini.x; m.pl.z = ini.y
		m.mov.parar()
		# clica no meio do vão da porta (um pouco para fora da parede)
		var clique := Vector2(o.x + (float(s.porta[0]) + float(s.porta[1])) / 2.0, o.y + float(s.d) + .3)
		var a: Dictionary = m.clique.alvo_em(clique, false)
		_ok(a.get("tipo", "") == "ponto", "%s: clicar na porta vira destino" % id)
		if a.is_empty():
			return false
		m.clique.ir_usar(a)
		t0 = 0.0
		fase = 1
		return false
	if fase == 1:
		t0 += dt
		if it.dentro == "" and not it._trocando:
			_ok(true, "%s: clicou na porta e saiu (%.1f s)" % [ids[i], t0])
			fase = 0
		elif t0 > 25.0:
			_ok(false, "%s: clicou na porta e não saiu (parou em %s)" % [ids[i], it._local(m.pl.x, m.pl.z)])
			it.sair(true)
			fase = 0
	return false
