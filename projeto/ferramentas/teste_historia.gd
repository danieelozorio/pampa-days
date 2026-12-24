extends SceneTree
## Teste sem tela da história (scripts/historia.gd e historia_dados.gd):
## godot --headless --path projeto --script res://ferramentas/teste_historia.gd
const D := preload("res://scripts/historia_dados.gd")
var m: Node
var h: Node
var quadros := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _livre() -> void:
	h._ocupado = false
	m.hud.fechar_painel()

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5:
		return false
	h = m.historia
	# dados: todo nó citado existe, com retrato que existe
	var ruim := 0
	for c in D.CENAS:
		if not D.NOS.has(c.no):
			ruim += 1
	for id in D.NOS:
		var n: Dictionary = D.NOS[id]
		if str(n.quem) != "" and not ResourceLoader.exists("res://assets/modelos/pessoas/%s.glb" % n.quem):
			ruim += 1
		if n.has("vai") and not D.NOS.has(n.vai):
			ruim += 1
		for o in n.get("opcoes", []):
			if not D.NOS.has(o.vai):
				ruim += 1
	_ok(ruim == 0, "cenas, falas e retratos todos existem")
	_ok(h.fatos.is_empty() and h.vistas.is_empty(), "começa sem escolhas")
	# a mãe no primeiro dia: escolha da horta
	m.dia = 1
	_ok(h.tentar("mae"), "F na mãe abre a cena da horta")
	_ok(h.vistas.has("mae_horta"), "a cena fica marcada como vista")
	h._fazer(D.NOS.horta1.opcoes[0].faz)
	h._ir("horta_sim")
	_ok(h.fatos.get("horta") == "ajudou", "a escolha da horta fica guardada")
	_livre()
	_ok(not h.tentar("mae"), "a cena não repete (a mãe tem só 'pingo' depois de 2 dias)")
	m.dia = 4
	_ok(h.tentar("mae"), "dois dias depois a mãe fala do Pingo")
	_livre()
	# lugares: a cena de chegada passa uma vez
	_ok(h.tentar("chegar", "vila"), "chegada na Vila abre a cena do Ataliba")
	var pilas: int = m.pilas
	h._fazer(D.NOS.vila2.opcoes[1].faz)
	_ok(m.pilas == pilas + 400 and h.fatos.get("divida") == "cobrou", "cobrar a dívida paga 400 e guarda a escolha")
	_livre()
	_ok(not h.tentar("chegar", "vila"), "a chegada não repete")
	# as falas mudam com a escolha
	m.dia = 8
	_ok(not h.tentar("loja", "armazem"), "reação do Ataliba espera 6 dias")
	m.dia = 20
	_ok(h.tentar("loja", "armazem") and h.vistas.has("ataliba_cobrou"), "Ataliba reage à escolha de cobrar")
	_livre()
	# salvar e carregar
	var txt := JSON.stringify(h.coletar())
	var volta: Dictionary = JSON.parse_string(txt)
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
	_ok(h.tentar("manha") and h.vistas.has("pingo_cansado"), "dia 105: o Pingo amanhece cansado")
	_ok(h.fatos.has("pingo_velho"), "o Pingo fica velho no jogo")
	_livre()
	var tinha: bool = m.caes.caes.any(func(c): return c.id == "pingo")
	m.dia = 113
	_ok(h.tentar("manha") and h.vistas.has("pingo_adeus"), "dia 113: despedida do Pingo")
	h._fazer(D.NOS.pingo_escolha.opcoes[0].faz)
	_ok(tinha and not m.caes.caes.any(func(c): return c.id == "pingo"), "o Pingo parte e some do sítio")
	_ok(h.fatos.get("pingo") == "umbu", "onde descansa fica guardado")
	m.caes.restaurar(m.caes.coletar())
	_ok(not m.caes.caes.any(func(c): return c.id == "pingo"), "carregando o save o Pingo não volta")
	_livre()
	# a mãe
	m.dia = 124
	_ok(h.tentar("manha") and h.vistas.has("pingo_vila"), "a vila lembra do Pingo")
	_livre()
	m.dia = 135
	_ok(not h.tentar("manha"), "uma estação entre o Pingo e a mãe")
	m.dia = 141
	_ok(h.tentar("manha") and h.vistas.has("mae_cansada"), "dia 120: a mãe cansa")
	h._fazer(D.NOS.mae_cansada.opcoes[0].faz)
	_livre()
	m.dia = 150
	_ok(not h.tentar("manha"), "com o passeio combinado a mãe espera")
	m.clock_m = 17.5 * 60.0
	_ok(h.tentar("chegar", "lagoa") and h.fatos.get("passeio") == "levou", "o pôr do sol na lagoa com a mãe")
	_ok(m.clock_m >= 19.5 * 60.0, "o passeio gasta o fim da tarde")
	_livre()
	m.dia = 152
	_ok(h.tentar("manha") and h.vistas.has("mae_adeus"), "despedida da mãe")
	h._ir("mae_carta")
	_ok(h.fatos.has("mae_foi"), "a mãe se foi")
	_livre()
	m._npcs(.1, 10.0)
	_ok(not m.npcs.filter(func(n): return n.kind == "mae")[0].o.visible, "a mãe não aparece mais na horta")
	m.dia = 153
	_ok(h.tentar("manha") and h.vistas.has("funeral"), "no dia seguinte, o enterro sob o umbu")
	_livre()
	m.dia = 160
	_ok(h.tentar("manha") and h.vistas.has("luto_vila"), "a vila cuida do Juca")
	_livre()
	m.dia = 120
	_ok(h.tentar("falar", "Dra. Helena") and h.tentar("loja", "farmacia") == false, "Helena abre a cena (a loja espera o balcão livre)")
	_livre()
	_ok(h.tentar("loja", "farmacia"), "Dona Lúcia conversa no balcão")
	_livre()
	_ok(h.tentar("falar", "Delegado Peixoto"), "a cabo Isadora se apresenta")
	_livre()
	print("\nFALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
