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
		_varrer(id)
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

const AREA_MAX := 0.05   # no máximo 5% do chão da sala pode virar "ir até a porta"
const DIST_MAX := 1.0    # e nenhum ponto de chão a mais de 1 m da porta

## Varre o chão da sala de 10 em 10 cm e mede quanto dele leva à porta (fora o vão, que é parede).
func _varrer(id: String) -> void:
	var it: Node = m.interiores
	var s: Dictionary = it.sala()
	var o: Vector2 = it.origem()
	var porta := Vector2.ZERO
	for c in s.coisas:
		if c[0] == "Porta":
			porta = Vector2(c[1], c[2])
	var total := 0
	var da_porta := 0
	var longe := 0.0
	var sobre_movel := 0
	var y := .15
	while y < float(s.d) - .05:
		var x := .15
		while x < float(s.w) - .15:
			total += 1
			var r: Dictionary = it.porta_do_clique(o + Vector2(x, y))
			if not r.is_empty():
				da_porta += 1
				longe = maxf(longe, Vector2(x, y).distance_to(porta))
				var c = it._coisa_perto(o.x + x, o.y + y)
				if not c.is_empty() and c[0] != "Porta":
					sobre_movel += 1
			x += .1
		y += .1
	var frac := float(da_porta) / maxf(1.0, total)
	_ok(frac <= AREA_MAX, "%s: %.1f%% do chão leva à porta (limite %.0f%%, %d pontos)" % [id, frac * 100.0, AREA_MAX * 100.0, total])
	_ok(longe <= DIST_MAX, "%s: o clique mais longe da porta que vale fica a %.2f m" % [id, longe])
	_ok(sobre_movel == 0, "%s: clique em móvel ou item não vira porta" % id)
