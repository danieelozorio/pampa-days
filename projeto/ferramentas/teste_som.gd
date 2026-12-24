extends SceneTree
## Teste sem tela do som: arquivos existem, variantes, volumes salvos e ligação com o jogo.
## godot --headless --path projeto --script res://ferramentas/teste_som.gd
var m: Node
var quadros := 0
var falhas := 0
var Som: Node

func _initialize() -> void:
	Som = root.get_node("Som")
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
	_ok(AudioServer.get_bus_index("Musica") >= 0 and AudioServer.get_bus_index("Efeitos") >= 0, "barramentos Musica e Efeitos existem")
	for n in ["musica_manha", "musica_tarde", "musica_noite", "musica_chuva", "musica_casa", "amb_vento", "amb_chuva", "amb_grilos", "amb_passaros",
			"porta_abre", "porta_fecha", "bau_abre", "bau_fecha", "serrar", "regar", "jogar", "clique", "painel_abre", "mate", "comemorar", "sino_dia", "cama"]:
		_ok(Som._carregar(n) != null, "som " + n)
	for n in ["enxada", "machado", "martelo", "colher", "semear", "passo_grama", "passo_terra", "passo_madeira", "moeda", "vaca", "ovelha", "porco", "galinha"]:
		_ok(Som._carregar(n + "_1") != null or Som._carregar(n) != null, "som " + n)
	for a in Som.ACOES.values():
		_ok(Som._carregar(a) != null or Som._carregar(a + "_1") != null, "efeito da ação " + a)
	Som.definir_volumes(0.3, 0.5)
	var c := ConfigFile.new()
	_ok(c.load("user://som.cfg") == OK and is_equal_approx(float(c.get_value("som", "musica")), 0.3), "volumes ficam salvos")
	Som.vol_musica = 0.9
	Som._ler()
	_ok(is_equal_approx(Som.vol_musica, 0.3) and is_equal_approx(Som.vol_efeitos, 0.5), "volumes voltam do arquivo")
	Som.definir_volumes(0.0, 0.0, false)
	_ok(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) <= -80.0, "volume 0 deixa mudo")
	Som.definir_volumes(0.7, 0.8)
	Som.atualizar(0.1, 8.0, 0, false, false, true, false, ["vaca"])
	_ok(Som._musica_atual == "musica_manha", "de manhã toca a música da manhã")
	Som.atualizar(0.1, 22.0, 0, false, false, false, false, [])
	_ok(Som._musica_atual == "musica_noite", "à noite troca para a da noite")
	Som.atualizar(0.1, 14.0, 1, true, false, false, false, [])
	_ok(Som._musica_atual == "musica_chuva", "com chuva troca para a da chuva")
	Som.atualizar(0.1, 14.0, 1, false, true, false, false, [])
	_ok(Som._musica_atual == "musica_casa", "dentro de casa toca a da casa")
	_ok(m._tipos_bichos() is Array, "o jogo informa os tipos de bicho")
	var a: float = m._agua_perto()
	_ok(a >= 0.0 and a <= 1.0, "proximidade da água entre 0 e 1 (%.2f)" % a)
	m.pl.x = 26.5; m.pl.z = m.mapa.river[0][1]
	var rio: Array = m.mapa.river
	var melhor := 1e9
	for p in rio:
		melhor = minf(melhor, Vector2(p[0], p[1]).distance_to(Vector2(rio[0][0], rio[0][1])))
	m.pl.x = rio[0][0]; m.pl.z = rio[0][1]
	_ok(m._agua_perto() > 0.99, "em cima do arroio a água soa no máximo")
	m.pl.x = 0.0; m.pl.z = 0.0
	Som.atualizar(0.5, 10.0, 0, false, false, false, false, [], 1.0)
	_ok(Som._amb_alvo["agua"] > 0.5, "perto da água o ambiente da água sobe")
	Som.atualizar(0.5, 10.0, 0, false, false, false, false, [], 0.0)
	_ok(Som._amb_alvo["agua"] == 0.0, "longe da água ele some")
	for f in ["festa_churrasco", "festa_rodeio", "festa_pinhao", "festa_farroupilha"]:
		_ok(Som._carregar("musica_" + f) != null, "música " + f)
		Som.atualizar(0.1, 14.0, 1, false, false, false, false, [], 0.0, f)
		_ok(Som._musica_atual == "musica_" + f, "na festa toca " + f)
	_ok(Som._amb_alvo["festa"] > 0.0 and Som._amb_alvo["fogo"] == 0.0, "murmúrio de gente na festa farroupilha, sem fogo")
	Som.atualizar(0.1, 14.0, 1, false, false, false, false, [], 0.0, "festa_churrasco")
	_ok(Som._amb_alvo["fogo"] == 0.35, "fogo de chão no churrasco")
	Som.atualizar(0.1, 14.0, 1, false, false, false, false, [], 0.0, "")
	_ok(Som._amb_alvo["festa"] == 0.0, "sem festa, sem murmúrio")
	for id in ["saco", "natacao", "tomate", "cavalo", "pinhao", "rodeio", "churrasco", "fandango", "pesca", "chula", "natal", "virada"]:
		var tema: String = Som.tema_festa("festa_" + id)
		_ok(tema != "" and Som._carregar("musica_" + tema) != null, "festa %s toca %s" % [id, tema])
	_ok(Som.tema_festa("festa_inexistente") == "" and Som.tema_festa("") == "", "festa desconhecida não toca nada")
	_ok(m._musica_festa() == "", "sem a cena das festas, o jogo não toca música de festa")
	Som.definir_volumes(0.7, 0.8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://som.cfg"))
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
