extends SceneTree
## Teste sem tela das quatro festas (scripts/festas.gd e festa_cena.gd):
## godot --headless --path projeto --script res://ferramentas/teste_festas.gd
var m: Node
var quadros := 0
var falhas := 0
var passo := 0
var espera := 0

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
	var fe: Object = m.metas.festas
	var cena: Node = m.metas.cena
	match passo:
		0:
			# calendário: cada estação tem a sua, e fora dos dias não tem
			var esperado := {14: "churrasco", 15: "churrasco", 16: "churrasco", 17: "", 13: "", 42: "rodeio", 70: "pinhao", 92: "farroupilha", 98: "farroupilha", 99: "", 91: ""}
			for d in esperado:
				_ok(fe.ativa(d) == esperado[d], "dia %d: festa '%s'" % [d, esperado[d]])
			# fita: uma por festa e ano
			m.dia = 14
			m.energia = 100.0
			m.guardar("milho", 4)
			fe._provar("churrasco"); fe._entregar("churrasco")
			_ok(fe.fitas.size() == 1, "prova e entrega dão a fita")
			m.dia = 15
			m.guardar("milho", 2)
			fe._provar("churrasco"); fe._entregar("churrasco")
			_ok(fe.fitas.size() == 1, "a mesma festa no mesmo ano não dá outra fita")
			m.dia = 14 + 112
			m.guardar("milho", 2)
			fe._provar("churrasco"); fe._entregar("churrasco")
			_ok(fe.fitas.size() == 2, "no ano seguinte dá fita de novo")
			# atividade de cada festa
			m.dia = 42; m.pilas = 100; m.energia = 80.0
			var p0: int = m.pilas
			fe._atividade("rodeio")
			_ok(m.pilas == p0 - 20 or m.pilas == p0 + 40, "aposta do rodeio paga ou perde 20")
			m.dia = 70; m.guardar("pinhao", 2); m.energia = 50.0
			fe._atividade("pinhao")
			_ok(m.energia >= 90.0 and m.contar("pinhao") == 0, "sapecar pinhão gasta 2 e dá energia")
			m.dia = 92; var p1: int = m.pilas
			fe._atividade("farroupilha")
			_ok(m.pilas == p1 + 90, "desfile da Farroupilha paga 90")
			m.dia = 14; var p2: int = m.pilas
			fe._atividade("churrasco")
			_ok(m.pilas == p2 + 70, "ajudar o assador paga 70")
			m.dia = 42
			_ok(fe.laco_dobro(), "rodeio dobra o laço")
			m.dia = 14
			_ok(not fe.laco_dobro(), "churrasco não dobra o laço")
			m.dia = 14
			m.atividades.visitados["ctg"] = true
			m.lugares.viajar("vila", true)
			passo = 1
			espera = 30
		1:
			cena.atualizar()
			_ok(cena.montado("vila"), "Vila montada em dia de festa")
			_ok(cena.gente_extra("vila") >= 6, "Vila com 6 ou mais pessoas extras (%d)" % cena.gente_extra("vila"))
			_ok(cena.musica() == "festa_churrasco", "música pedida: %s" % cena.musica())
			m.lugares.viajar("ctg", true)
			passo = 2
			espera = 30
		2:
			cena.atualizar()
			_ok(cena.montado("ctg"), "CTG montado em dia de festa")
			_ok(cena.gente_extra("ctg") >= 5, "CTG com 5 ou mais pessoas extras (%d)" % cena.gente_extra("ctg"))
			# vai para o dia 17: a festa acabou e tudo some, de todos os lugares
			var antes: int = m.lugares._prontos["ctg"].gente.size()
			m.dia = 17
			cena.atualizar()
			_ok(not cena.montado("ctg") and not cena.montado("vila"), "no dia seguinte tudo é desmontado")
			_ok(m.lugares._prontos["ctg"].gente.size() < antes and m.lugares._prontos["vila"].gente.size() <= 8, "gente extra sai da lista")
			_ok(cena.musica() == "", "sem festa, sem música de festa")
			m.dia = 92   # Farroupilha
			cena.atualizar()
			_ok(cena.montado("ctg"), "Farroupilha monta o CTG")
			print("FALHAS: %d" % falhas)
			quit(1 if falhas > 0 else 0)
			return true
	return false
