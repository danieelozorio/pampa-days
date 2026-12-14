extends SceneTree
## Teste sem tela da tesoura de tosquia (só ela tira a lã da ovelha):
## godot --headless --path projeto --script res://ferramentas/teste_tesoura.gd
var m: Node
var quadros := 0
var falhas := 0
var passo := 0
var ovelha: Dictionary
var la_antes := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _escolher(id: String) -> void:
	for i in m.VAGAS:
		if m.mochila[i] != null and m.mochila[i].id == id:
			m.sel = i
			return
	m.sel = m.mochila.find(null)

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5:
		return false
	if passo == 0:
		_ok(m.contar("tesoura") == 0, "jogo novo começa sem tesoura")
		m.obras.consertar("celeiro")
		m.pilas = 5000
		print(m.bichos.comprar("ovelha"))
		_ok(m.contar("tesoura") == 1 and m.mao_ferr.has("Tesoura"), "a primeira ovelha traz a tesoura")
		m.bichos.comprar("ovelha")
		_ok(m.contar("tesoura") == 1, "a segunda ovelha não traz outra")
		for b in m.bichos.lista:
			if b.tipo == "ovelha":
				ovelha = b
		ovelha.pronto = 1
		la_antes = m.contar("la")
		_escolher("pa")
		m.bichos.tratar(ovelha)
		_ok(m.acao_t <= 0 and int(ovelha.pronto) == 1, "sem a tesoura na mão a lã fica")
		_escolher("tesoura")
		m.bichos.tratar(ovelha)
		_ok(m.mao_ferr["Tesoura"].visible, "a tesoura aparece na mão ao tosquiar")
		passo = 1
		return false
	if passo == 1:
		if m.acao_t > 0:
			return false
		_ok(m.contar("la") == la_antes + 1 and int(ovelha.pronto) == 0, "com a tesoura sai 1 novelo de lã")
		# save antigo com ovelha e sem tesoura: ganha ao carregar
		for i in m.VAGAS:
			if m.mochila[i] != null and m.mochila[i].id == "tesoura":
				m.mochila[i] = null
		m.salvar()
		var d := Salvar.ler()
		Salvar.aplicar(m, d)
		if m.bichos.quantos("ovelha") > 0:
			m.dar_tesoura()
		_ok(m.contar("tesoura") == 1, "save antigo com ovelha ganha a tesoura")
		print("FALHAS: %d" % falhas)
		Salvar.apagar()
		quit(1 if falhas > 0 else 0)
	return false
