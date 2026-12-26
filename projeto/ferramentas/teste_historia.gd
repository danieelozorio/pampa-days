extends SceneTree
## Teste sem tela da história (scripts/historia.gd, historia_dados.gd e a base de cena cena.gd):
## godot --headless --path projeto --script res://ferramentas/teste_historia.gd
const D := preload("res://scripts/historia_dados.gd")
var m: Node
var h: Node
var falhas := 0

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

## Tenta a cena e espera ela acabar (no teste os balões passam sozinhos e a primeira escolha vale).
func _cena(quando: String, onde := "") -> bool:
	var r: bool = h.tentar(quando, onde)
	var n := 0
	while m.cena.ativa and n < 3000:
		await process_frame
		n += 1
	return r

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 6:
		await process_frame
	h = m.historia
	m.cena.auto = .02
	# dados: todo nó citado existe, com retrato que existe
	var ruim := 0
	for c in D.CENAS:
		if not c.has("enc") and not D.NOS.has(c.no):
			ruim += 1
		if c.has("enc") and not (D.ENC.has(c.enc) or HistoriaCavalo.ENC.has(c.enc)):
			ruim += 1
	for id in D.NOS:
		var n: Dictionary = D.NOS[id]
		if str(n.quem) != "" and str(n.quem) != "mae" and not ResourceLoader.exists("res://assets/modelos/pessoas/%s.glb" % n.quem):
			ruim += 1
		if n.has("vai") and not D.NOS.has(n.vai):
			ruim += 1
		for o in n.get("opcoes", []):
			if not D.NOS.has(o.vai):
				ruim += 1
	_ok(ruim == 0, "cenas, falas e retratos todos existem")
	_ok(h.fatos.is_empty() and h.vistas.is_empty(), "começa sem escolhas")
	# a mãe no primeiro dia: escolha da horta (no teste vale a primeira opção)
	m.dia = 1
	_ok(await _cena("mae"), "F na mãe abre a cena da horta")
	_ok(h.vistas.has("mae_horta") and h.fatos.get("horta") == "ajudou", "a escolha da horta fica guardada")
	_ok(not m.cena.ativa and not m.dormindo, "a cena acaba e solta o jogo")
	_ok(not h.tentar("mae"), "a cena não repete (a mãe tem só 'pingo' depois de 2 dias)")
	m.dia = 4
	_ok(await _cena("mae"), "dois dias depois a mãe fala do Pingo")
	# lugares: a cena de chegada passa uma vez
	var pilas: int = m.pilas
	_ok(await _cena("chegar", "vila") and h.fatos.get("divida") == "perdoou", "chegada na Vila: Ataliba e a dívida do pai")
	_ok(m.pilas == pilas, "perdoar a dívida não paga")
	_ok(not h.tentar("chegar", "vila"), "a chegada não repete")
	m.dia = 8
	_ok(not h.tentar("loja", "armazem"), "reação do Ataliba espera 6 dias")
	m.dia = 20
	_ok(await _cena("loja", "armazem") and h.vistas.has("ataliba_perdoou"), "Ataliba reage à escolha de perdoar")
	# salvar e carregar
	var volta: Dictionary = JSON.parse_string(JSON.stringify(h.coletar()))
	var f0: Dictionary = h.fatos.duplicate()
	var v0: Dictionary = h.vistas.duplicate()
	h.restaurar(volta)
	_ok(h.fatos == f0 and h.vistas == v0, "salvar e carregar mantém escolhas e cenas")
	h.restaurar({})
	_ok(h.fatos.is_empty() and h.vistas.is_empty(), "save antigo (sem história) abre vazio")
	h.restaurar(volta)
	_ok(m.salvar(), "o jogo salva com a história dentro")
	# Pingo no fim do ano 1
	m.dia = 105
	_ok(await _cena("manha") and h.vistas.has("pingo_cansado") and h.fatos.has("pingo_velho"), "dia 105: o Pingo amanhece cansado")
	var tinha: bool = m.caes.caes.any(func(c): return c.id == "pingo")
	m.dia = 113
	_ok(await _cena("manha") and h.vistas.has("pingo_adeus"), "dia 113: despedida do Pingo encenada")
	_ok(tinha and not m.caes.caes.any(func(c): return c.id == "pingo"), "o Pingo parte e some do sítio")
	_ok(h.fatos.get("pingo") == "umbu", "onde descansa fica guardado")
	_ok(m.get_node_or_null("Memoriais") != null and m.get_node("Memoriais").get_child_count() == 1, "a cruzinha com flores fica no sítio")
	m.caes.restaurar(m.caes.coletar())
	_ok(not m.caes.caes.any(func(c): return c.id == "pingo"), "carregando o save o Pingo não volta")
	# a vila lembra e a mãe espera uma estação
	m.dia = 124
	_ok(await _cena("manha") and h.vistas.has("pingo_vila"), "a vila lembra do Pingo")
	m.dia = 135
	_ok(not h.tentar("manha"), "uma estação entre o Pingo e a mãe")
	m.dia = 141
	_ok(await _cena("manha") and h.vistas.has("mae_cansada") and h.fatos.get("passeio") == "levar", "dia 141: a mãe cansa e pede o pôr do sol")
	m.dia = 150
	_ok(not h.tentar("manha"), "com o passeio combinado a mãe espera")
	m.clock_m = 17.5 * 60.0
	_ok(await _cena("chegar", "lagoa") and h.fatos.get("passeio") == "levou", "o pôr do sol na lagoa com a mãe")
	_ok(m.clock_m >= 19.5 * 60.0, "o passeio gasta o fim da tarde")
	m.dia = 152
	_ok(await _cena("manha") and h.vistas.has("mae_adeus") and h.fatos.has("mae_foi"), "despedida da mãe encenada")
	m._npcs(.1, 10.0)
	_ok(not m.npcs.filter(func(n): return n.kind == "mae")[0].o.visible, "a mãe não aparece mais na horta")
	_ok(m.get_node("Memoriais").get_child_count() == 2, "duas cruzes no sítio, a dela e a do Pingo")
	m.dia = 153
	_ok(await _cena("manha") and h.vistas.has("funeral"), "no dia seguinte, o enterro sob o umbu")
	m.dia = 160
	_ok(await _cena("manha") and h.vistas.has("luto_vila"), "a vila cuida do Juca")
	# as moças e a Isadora
	m.dia = 170
	_ok(await _cena("falar", "Dra. Helena"), "Dra. Helena conta do pai")
	_ok(await _cena("loja", "farmacia"), "Dona Lúcia conversa no balcão")
	_ok(await _cena("falar", "Delegado Peixoto"), "a cabo Isadora se apresenta")
	h.vistas["mae_adeus"] = m.dia
	_ok(h.luto_festa("saco") != "" and h.luto_festa("saco") == h.luto_festa("saco"), "festa logo depois da perda tem fala de luto")
	m.dia += 200
	_ok(h.luto_festa("saco") == "", "um ano depois a fala de luto sai")
	print("\nFALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
