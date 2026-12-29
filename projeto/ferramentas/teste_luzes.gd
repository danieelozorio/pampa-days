extends SceneTree
## Teste sem tela das luzes práticas (scripts/graficos/luzes.gd): noite e dia, tremor, orçamento, poças e salas.
## godot --headless --path projeto --script res://ferramentas/teste_luzes.gd
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _passa(hora: float, quadros := 40) -> void:
	for i in quadros:
		m._luz_do_dia(hora)
		m.graficos.modulos.luzes.atualizar(.05)

func _ligadas(L: Node) -> int:
	return L._todas.filter(func(e): return is_instance_valid(e.l) and e.l.is_visible_in_tree()).size()

func _process(_dt: float) -> bool:
	n += 1
	if n < 6:
		return false
	var L: Node = m.graficos.modulos.luzes
	m.graficos.aplicar("alto")
	m.graficos._medindo = false
	m.clock_m = 22.0 * 60.0
	_passa(12.0)
	_ok(_ligadas(L) == 0, "meio-dia: nenhuma luz ligada no sítio")
	_passa(22.0)
	_ok(_ligadas(L) >= 1, "noite: o lampião da varanda acende")
	_ok(m.mats_janela.any(func(x): return x.emission_energy_multiplier > 1.0), "noite: janelas acesas")
	var casa: Node = m.mundo.get_node("Construcoes/Casa/Modelo")
	_ok(m.predios[int(casa.get_meta("predio"))].mats.any(func(x): return x.get_meta("janela", false)), "a casa do nível 1 tem vidraça que acende")
	_ok(L._pocas.has("") and L._pocas[""].no.multimesh.instance_count >= 6, "clarão das janelas no chão do sítio")
	var e: Dictionary = L._todas.filter(func(q): return is_instance_valid(q.l) and q.l.is_visible_in_tree())[0]
	var vistos := {}
	for i in 30:
		L.atualizar(.03)
		vistos[snappedf(e.l.light_energy, .001)] = true
	_ok(vistos.size() > 10, "a chama treme")
	var antes: int = L._lampioes.size()
	m.obras.mostrar_nivel(2)
	_passa(22.0, 2)
	_ok(L._lampioes.size() > antes, "construção consertada ganha lampião")
	m.obras.mostrar_nivel(0)
	_passa(22.0, 2)
	for id in ["vila", "ctg", "acampamento", "missoes"]:
		m.lugares.viajar(id, true)
		for p in ["muito_baixo", "alto", "cinema"]:
			m.graficos.aplicar(p)
			_passa(22.0)
			_ok(L.acesas <= L.maximo and _ligadas(L) <= L.maximo and _ligadas(L) > 0, "%s, %s: %d luzes (até %d)" % [id, p, _ligadas(L), L.maximo])
	m.lugares.voltar_para_casa()
	for id in ["casa", "galinheiro", "celeiro"]:
		m.interiores.entrar(id, true)
		_passa(22.0)
		_ok(_ligadas(L) >= 1 and _ligadas(L) <= L.maximo, "sala %s: %d luzes" % [id, _ligadas(L)])
		_ok(not (L._pocas.has("") and L._pocas[""].no.visible), "sala %s: sem poças" % id)
		m.interiores.sair(true)
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
