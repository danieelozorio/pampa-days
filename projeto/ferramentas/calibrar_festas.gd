extends SceneTree
## Mede a dificuldade dos jogos das festas com robôs parado, descuidado e bom (média de 6 partidas):
## godot --headless --path projeto --script res://ferramentas/calibrar_festas.gd
var m: Node
var F: Node
var t := 0
var r := RandomNumberGenerator.new()

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	t += 1
	if t == 3:
		F = m.atividades.festas
		m.dormindo = false
		for f in F.FESTAS:
			if f.jogo == "presentes":
				continue
			var linha := "%-10s" % f.id
			for bot in ["parado", "descuidado", "bom"]:
				var soma := 0.0
				for k in 6:
					r.seed = 100 + k
					soma += _partida(f, bot)
				linha += "  %s %3d" % [bot, int(round(soma / 6.0))]
			print(linha)
		quit()
	return false

func _partida(f: Dictionary, bot: String) -> float:
	m.dia = int(f.est) * 28 + int(f.dia)
	F._tent_dia = 0
	F._comecar(f)
	F.g.fase = "jogando"; F.g.t = 0.0
	var s := 0.0
	var ult_rodada := -1
	var alvo_t := 0.0
	while F.g.fase != "acabou" and s < 150.0:
		F._passo(.05)
		s += .05
		if F.g.fase == "acabou" or bot == "parado":
			continue
		var bom: bool = bot == "bom"
		match f.jogo:
			"corrida":
				if f.modo == "galope":
					var cada := 4 if bom else 2   # bom: 5 toques/s; descuidado: 10 toques/s (esgota o cavalo)
					if int(round(s * 20)) % cada == 0 and (not bom or float(F.g.est) > .45):
						F._tecla("acao")
				else:
					var cada := 2 if bom else 5   # bom: 10 apertos/s; descuidado: 4 apertos/s com erros
					if int(round(s * 20)) % cada == 0:
						var k: String = "esq" if int(F.g.esp) == 0 else "dir"
						if not bom and r.randf() < .35:
							k = "esq" if k == "dir" else "dir"
						F._tecla(k)
					if f.modo == "natacao" and float(F.g.folego) < (.25 if bom else .05):
						F._tecla("acao")
			"alvo":
				var vai: float = float(F.g.ox) + (85.0 if float(F.g.ox) < 320.0 else -85.0) if bom else float(F.g.ox) + r.randf_range(-120, 120)      # bom: sai da linha dos barris
				if bom:
					for tm in F.g.tom:
						if not bool(tm.meu) and float(tm.y) > 190.0 and absf(float(tm.x) - float(F.g.px)) < 50.0:
							vai = float(F.g.px) + (70.0 if float(tm.x) <= float(F.g.px) else -70.0)
				F.g.px = move_toward(float(F.g.px), clampf(vai, 40, 600), 250.0 * .05)
				if int(round(s * 20)) % (9 if bom else 14) == 0:
					F._tecla("acao")
			"pegar":
				var melhor := -1.0
				var pior := 1e9
				for it in F.g.itens:
					if bom and bool(it.ouri):
						continue
					if float(it.y) > pior - 1e8 and float(it.y) < pior:
						pass
					if melhor < 0.0 or float(it.y) > melhor:
						melhor = float(it.y)
						F.g.cx = move_toward(float(F.g.cx), float(it.x), 300.0 * .05 * (1.0 if bom else .5))
			"barra":
				if float(F.g.fim_rodada) <= 0.0 and F.g.estado != "fim":
					if f.modo == "reacao":
						if F.g.estado == "fisgou" and float(F.g.t) > (.1 if bom else .45):
							F._tecla("acao")
						elif not bom and F.g.estado == "espera" and r.randf() < .02:
							F._tecla("acao")
					else:
						var d: float = absf(F._pos_barra() - float(F.g.alvo))
						if bom and d < float(F.g.larg) * .3:
							F._tecla("acao")
						elif not bom and r.randf() < .03:
							F._tecla("acao")
			"ritmo":
				var cols: Array = F.TECLAS_COL[int(F.RITMOS[f.modo].col)]
				for n in F.g.notas:
					var d: float = float(n.t) - float(F.g.t)
					if int(n.e) == 0 and absf(d) < (.06 if bom else .12) and r.randf() < (.95 if bom else .12):
						F._tecla(cols[int(n.l)])
					if not bom and r.randf() < .02:
						F._tecla(cols[r.randi_range(0, cols.size() - 1)])
	var nota: float = float(F.g.get("nota", F._nota()))
	F.g = {}
	return nota
