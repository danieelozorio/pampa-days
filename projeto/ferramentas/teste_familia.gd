extends SceneTree
## Teste sem tela da família no sítio (scripts/familia.gd): esposa, filhos nas três fases e as três cenas.
## godot --headless --path projeto --script res://ferramentas/teste_familia.gd
var m: Node
var quadros := 0
var passo := 0
var falhas := 0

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
	var A: Amizade = m.amizade
	match passo:
		0:
			_ok(m.familia.esposa.is_empty(), "solteiro: sem esposa no sítio")
			m.dia = 400
			A.par = "anita"; A.fase = "casado"; A.casou_dia = 258
			A.filhos = [{"nome": "Aurora", "nasceu": 395, "sexo": 0}, {"nome": "Olavo", "nasceu": 280, "sexo": 1}]
			m.familia._sincronizar()
			_ok(not m.familia.esposa.is_empty() and m.npcs.any(func(n): return n.kind == "esposa"), "casada: a esposa aparece no sítio")
			_ok(m.familia.filhos.size() == 2, "dois filhos no mundo")
			_ok(m.familia.filhos[0].fase == "bebê" and m.familia.filhos[1].fase == "criança", "fases: bebê e criança")
			m.dia = 330
			m.familia._sincronizar()
			_ok(m.familia._achar_filho(2).fase == "criança pequena", "o filho muda de fase com os dias")
			m.dia = 400
			m.familia._sincronizar()
			var linhas: Array = m.familia.manha()
			_ok(linhas.size() > 0 and int(m.caixa.get("ovo", 0)) == 4, "tarefa do dia: ovos na caixa (%s)" % str(m.caixa))
			passo = 1
		1:
			m.familia.conversar()
			_ok(m.hud.painel_aberto, "conversa com a esposa abre o painel")
			m.hud.fechar_painel()
			m.cena.auto = .05
			m.familia._rodar(m.familia.cena_pedido(A.por_id("anita"), 430))
			passo = 2
		2:
			if m.cena.ativa:
				return false
			_ok(true, "cena do pedido terminou")
			m.familia._rodar(m.familia.cena_casamento(A.por_id("anita")))
			passo = 3
		3:
			if m.cena.ativa:
				return false
			_ok(m.historia.fatos.get("ultima_carta", false) == true, "o casamento liga a última carta do pai")
			_ok(m.get_node_or_null("FestaCasamento") == null, "a festa some no fim")
			m.familia._rodar(m.familia.cena_filho(1))
			passo = 4
		4:
			if m.cena.ativa:
				return false
			_ok(A.filhos[0].nome in ["Aurora", "Iracema", "Olavo", "Antônio"], "a cena do filho termina com nome (%s)" % A.filhos[0].nome)
			# salvar e voltar: a família volta com o save
			var d := Salvar.coletar(m)
			_ok(d.amizade.romance.par == "anita" and d.amizade.romance.filhos.size() == 2, "família no save")
			print("FALHAS: %d" % falhas)
			Salvar.apagar()
			quit(1 if falhas > 0 else 0)
	return false
