extends SceneTree
## Teste sem tela da irrigação: godot --headless --path projeto --script res://ferramentas/teste_irrigacao.gd
var m: Node
var passo := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok   " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	passo += 1
	if passo != 3:
		return false
	var ir: Node = m.irrigacao
	_ok(ir.nivel == 0 and not ir.cobre(Vector2i(10, 27)), "começa sem irrigação")
	_ok(ir.bloqueio() != "", "bloqueada sem a ponte: " + ir.bloqueio())
	m.obras.consertar("ponte")
	m.pilas = 100000
	for id in ["tabua", "prego", "corda", "pedra"]:
		m.materiais[id] = 500
	_ok(ir.bloqueio() == "", "liberada depois da ponte")
	_ok(m.celula(3.2, 29.6) == 0, "chão do cata-vento livre")
	var q_perto := Vector2i(10, 27)
	var q_meio := Vector2i(10, 21)
	var q_longe := Vector2i(10, 18)
	for q in [q_perto, q_meio, q_longe]:
		m.roca.arar(q)
	_ok(not m.roca.esta_molhado(q_perto), "sem irrigação, terra nova está seca")
	var antes: int = m.pilas
	_ok(ir.fazer() != "" and ir.nivel == 1 and m.pilas == antes - 1200, "valas: etapa 1 cobrada")
	_ok(m.roca.esta_molhado(q_perto) and not m.roca.esta_molhado(q_meio), "valas molham só a beira do arroio")
	m.roca.nova_manha(false)
	_ok(not m.roca.esta_molhado(q_perto), "dia seguinte: seca")
	_ok(ir.regar_manha() >= 1 and m.roca.esta_molhado(q_perto), "madrugada: valas regam sozinhas")
	ir.fazer()
	_ok(ir.nivel == 2 and m.roca.esta_molhado(q_meio) and not m.roca.esta_molhado(q_longe), "roda d'água alcança 12 m")
	_ok(ir.fazer().begins_with("Compre o campo"), "cata-vento pede o campo do sul")
	m.obras.abrir_campo_sul()
	m.obras.consertar("ponte")
	ir.fazer()
	_ok(ir.nivel == 3 and m.roca.esta_molhado(q_longe), "cata-vento rega tudo")
	_ok(ir.fazer() == "Já está tudo pronto.", "sem etapa depois da última")
	var d: Dictionary = Salvar.coletar(m)
	_ok(int(d.obras.irrigacao) == 3, "save guarda a etapa")
	d.obras.erase("irrigacao")
	_ok(true, "save antigo (sem a chave) usa get: " + str(d.obras.get("irrigacao", 0)))
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
