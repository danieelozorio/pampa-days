extends SceneTree
## Teste sem tela da etapa de limpar e consertar:
## godot --headless --path projeto --script res://ferramentas/teste_limpeza.gd
var m: Node
var passo := 0

func _initialize() -> void:
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _fim_acao() -> void:
	if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
		m.acao_meio = -1.0
		m.acao_efeito.call()
	m.acao_t = 0.0

func _olhar(ob: Dictionary) -> void:
	# fica ao norte do obstáculo, olhando para ele
	m.pl.x = ob.x; m.pl.z = ob.z - 1.0; m.pl.f = -PI / 2
	m._atualizar_cursor()

func _process(_dt: float) -> bool:
	passo += 1
	if passo > 300:
		quit(1)
		return true
	if passo < 3:
		return false
	var L = m.limpeza
	var conta := {}
	for ob in L.lista:
		conta[ob.tipo] = conta.get(ob.tipo, 0) + 1
	var conta_ca := {}
	for ob in L.lista:
		if ob.z < 31: conta_ca[ob.tipo] = conta_ca.get(ob.tipo, 0) + 1
	print("cá: ", conta_ca)
	print("obstáculos: ", L.lista.size(), " ", conta, " cá=", L.restantes(false), " lá=", L.restantes(true))
	# 1) toco nível 1 com machado
	var toco: Dictionary = {}
	var grande: Dictionary = {}
	for ob in L.lista:
		if ob.z < 31 and ob.tipo == "toco" and toco.is_empty(): toco = ob
		if ob.z < 31 and ob.tipo == "pedregulho" and grande.is_empty(): grande = ob
	_olhar(toco)
	print("cursor em ", m.quadrado_sel, " toco em ", toco.q, " bloqueia=", L.bloqueia(toco.x, toco.z))
	m.escolher(m._vaga_de("pa")); m.usar(); print("pá no toco: ", m.hud.lbl_aviso.text); _fim_acao()
	m.escolher(m._vaga_de("machado"))
	for i in 3:
		m.usar(); _fim_acao(); print("  golpe: ", m.hud.lbl_aviso.text)
	print("lenha=", m.contar("lenha"), " toco ainda lá? ", L.tem(toco.q))
	# 2) pedregulho com picareta velha
	_olhar(grande)
	m.escolher(m._vaga_de("picareta")); m.usar(); _fim_acao(); print("pedregulho: ", m.hud.lbl_aviso.text)
	# 3) melhorar picareta na bancada (dá material e pilas)
	m.guardar("lenha", 30); m.guardar("pedra", 20); m.pilas = 1000
	print("melhorar: '", m.melhorar_ferramenta("picareta"), "' nível=", m.nivel_ferr("picareta"), " pilas=", m.pilas, " lenha=", m.contar("lenha"))
	_fim_acao()
	_olhar(grande)
	for i in 4:
		m.usar(); _fim_acao(); print("  golpe: ", m.hud.lbl_aviso.text)
	print("pedra=", m.contar("pedra"))
	# 4) serrar e consertar a ponte
	print("serrar: '", m.serrar_tabuas(12), "' tábuas=", m.contar("tabua"))
	_fim_acao()
	m.guardar("prego", 20); m.guardar("corda", 2)
	print("falta ponte: '", m.obras.falta(Itens.CONSERTOS.ponte.custo), "'")
	m.pl.x = 26.5; m.pl.z = 28.6
	print("zona: ", m.zona_em(m.pl.x, m.pl.z)[0], " conserto=", m.obras.conserto_da_zona(m.zona_em(m.pl.x, m.pl.z)[0]))
	print("antes: hit na ponte=", m.hit(26.5, 31.5))
	m.fazer_conserto("ponte"); _fim_acao()
	print("depois: hit na ponte=", m.hit(26.5, 31.5), " aviso=", m.hud.lbl_aviso.text, " lavoura lá=", m.lavoura_em(10.5, 40.5).get("nome", "-"))
	# 5) galinheiro
	m.guardar("tabua", 10); m.guardar("prego", 15); m.guardar("corda", 1)
	m.fazer_conserto("galinheiro"); _fim_acao()
	print("galinheiro: ", m.hud.lbl_aviso.text, " predio mats=", m.predios[1].mats.size())
	print("zona galinheiro agora: ", m.zona_em(15.7, 9.9))
	print("paiol: ", m.materiais)
	print("bancada zona: ", m.zona_em(20.9, 9.4)[0], " hit bancada=", m.hit(20.9, 8.45))
	quit()
	return true
