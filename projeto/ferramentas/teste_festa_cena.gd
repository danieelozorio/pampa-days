extends SceneTree
## Teste sem tela do cenário das 12 festas (scripts/festa_cena.gd) e da meta "participar da festa":
## godot --headless --path projeto --script res://ferramentas/teste_festa_cena.gd
var m: Node
var quadros := 0
var falhas := 0
var passo := 0   # 0 = prepara o caso idx, 1 = confere
var idx := 0
var espera := 0
## id, dia do ano, lugar, hora dentro da festa
const CASOS := [["saco", 7, "vila", 15.0], ["natacao", 14, "lagoa", 15.0], ["tomate", 21, "vila", 16.0], ["cavalo", 35, "ctg", 15.0],
	["pinhao", 42, "mata", 15.0], ["rodeio", 49, "ctg", 15.0], ["churrasco", 63, "ctg", 14.0], ["fandango", 70, "vila", 20.0],
	["pesca", 77, "lagoa", 10.0], ["chula", 104, "ctg", 20.0], ["natal", 109, "vila", 20.0], ["virada", 112, "lagoa", 22.5]]

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5:
		return false
	if espera > 0:
		espera -= 1
		return false
	var cena: Node = m.metas.cena
	if idx < CASOS.size() and passo == 0:
		var c: Array = CASOS[idx]
		m.dia = c[1]
		m.clock_m = float(c[3]) * 60.0
		m.metas.sortear()
		_ok(m.metas.hoje[0].tipo == "festa_dia", "%s: a primeira meta do dia é participar da festa" % c[0])
		if m.lugares.ativo != c[2]:
			m.lugares.viajar(c[2], true)
		m.clock_m = float(c[3]) * 60.0
		passo = 1
		espera = 25
		return false
	if idx < CASOS.size() and passo == 1:
		var c: Array = CASOS[idx]
		m.dia = c[1]
		m.clock_m = float(c[3]) * 60.0
		cena.atualizar()
		_ok(cena.festa_em(c[2]) == c[0], "%s: festa vale em %s às %.1fh" % [c[0], c[2], c[3]])
		_ok(cena.montado(c[2]), "%s: cenário montado" % c[0])
		_ok(cena.gente_extra(c[2]) >= 6, "%s: gente extra (%d)" % [c[0], cena.gente_extra(c[2])])
		_ok(cena.musica() == "festa_" + c[0], "%s: música pedida %s" % [c[0], cena.musica()])
		# movimento: os passeantes andam e quem comemora alterna de gesto
		var ini: Array = []
		for g in m.lugares.gente:
			if g.n.get("festa", false):
				ini.append([g, Vector2(g.x, g.z)])
		m.pl.x += 80.0   # Juca longe (os passeantes só param quando ele chega perto)
		var anda := 0
		var alterna := 0
		var mudou := {}   # quem alternou o gesto em algum momento (o gesto volta ao 0 a cada ciclo: olhar só no fim falha ao acaso)
		for q in 600:
			m.lugares.atualizar(0.1)
			for par in ini:
				if int((par[0] as Dictionary).get("k", 0)) > 0:
					mudou[par[0]] = true
		for par in ini:
			var g: Dictionary = par[0]
			if (par[1] as Vector2).distance_to(Vector2(g.x, g.z)) > 1.0:
				anda += 1
			if g.n.has("alterna") and mudou.has(g):
				alterna += 1
		m.pl.x -= 80.0
		_ok(anda >= 2, "%s: ao menos 2 pessoas da festa andam (%d)" % [c[0], anda])
		_ok(alterna >= 1 or not c[0] in ["saco", "tomate", "rodeio", "churrasco", "pinhao", "pesca", "natal", "virada", "natacao", "cavalo"], "%s: quem comemora alterna o gesto (%d)" % [c[0], alterna])
		m.dia = int(c[1]) + 1
		cena.atualizar()
		_ok(not cena.montado(c[2]) and cena.musica() == "", "%s: no dia seguinte tudo é desmontado" % c[0])
		idx += 1
		passo = 0
		if idx >= CASOS.size():
			passo = 1000
		return false
	if passo == 1000:
		# fora do horário não monta e a música cala
		m.dia = 7
		m.clock_m = 9.0 * 60.0
		m.lugares.viajar("vila", true)
		passo = 1001
		espera = 25
		return false
	if passo == 1001:
		m.clock_m = 9.0 * 60.0
		cena.atualizar()
		_ok(not cena.montado("vila") and cena.musica() == "", "às 9h do dia da corrida de saco ainda não tem cenário nem música")
		m.clock_m = 12.5 * 60.0
		cena.atualizar()
		_ok(cena.montado("vila") and cena.musica() == "", "2 horas antes monta o cenário, sem música")
		var churrasco_gratis: bool = m.atividades.tem_baile() or cena.festa_em("ctg") != ""
		_ok(not churrasco_gratis, "sem festa no CTG o churrasco é pago")
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
		return true
	return false
