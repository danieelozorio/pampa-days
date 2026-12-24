extends RefCounted
## Festas das estações na Vila e no CTG (dono: metas.gd, que guarda o estado; jogo.metas.festas).
## Cada estação tem a sua, com uns dias de duração. Durante a festa: o coreto da praça vira a
## Barraca da Festa (prova da comida e entrega do que a festa pede, pagando bem mais que a caixa),
## o churrasco do CTG sai de graça, o baile abre à noite e, no Rodeio e na Semana Farroupilha,
## o tiro de laço paga em dobro. Quem faz as duas coisas do dia ganha uma fita da festa (uma por ano).
## Perder a festa não custa nada: ela volta na mesma estação do ano seguinte.

const FESTAS := {
	"churrasco": {"nome": "Festa do Churrasco", "est": 0, "de": 14, "ate": 16, "pede": ["abobora", "milho", "ovo"],
		"prova": "Costela de fogo de chão, mandioca e farofa. A Vila inteira cheira a brasa.",
		"abre": "A Vila acendeu os fogos de chão: é a Festa do Churrasco!"},
	"rodeio": {"nome": "Rodeio Crioulo", "est": 1, "de": 14, "ate": 16, "pede": ["leite", "la", "trigo"], "laco_dobro": true,
		"prova": "Carreteiro bem tropeiro e um pastel de queijo na mão. Ao fundo, cavalo e gaita.",
		"abre": "Chegaram os peões de toda a região: é o Rodeio Crioulo!"},
	"pinhao": {"nome": "Festa do Pinhão", "est": 2, "de": 14, "ate": 16, "pede": ["pinhao", "erva", "cogumelo"],
		"prova": "Pinhão sapecado na chapa e quentão de vinho. Dá até para esquecer a geada.",
		"abre": "O pinhão está sapecando na praça: é a Festa do Pinhão!"},
	"farroupilha": {"nome": "Semana Farroupilha", "est": 3, "de": 8, "ate": 14, "pede": ["milho", "abobora", "erva", "cenoura"], "laco_dobro": true,
		"prova": "Churrasco, chimarrão e bolo de rolo, tudo ao som da gaita e de uma vaneira bem puxada.",
		"abre": "Os piquetes se enfeitaram de bandeira: é a Semana Farroupilha!"},
}
const PAGA_BARRACA := 2.2
const MAX_POR_ITEM := 6
const BONUS_FITA := 200
const ENERGIA_PROVA := 40.0

var jogo: Node
var fitas := {}        # "festa_ano" -> dia em que ganhou
var _flags := {}       # o que já fez hoje: prova, entrega
var _flags_dia := 0

## Festa de hoje ("" se não tem).
func ativa(dia := -1) -> String:
	if dia < 0:
		dia = int(jogo.dia)
	var est := Calendario.estacao_idx(dia)
	var d := Calendario.dia_estacao(dia)
	for id in FESTAS:
		var f: Dictionary = FESTAS[id]
		if f.est == est and d >= int(f.de) and d <= int(f.ate):
			return id
	return ""

func laco_dobro() -> bool:
	var id := ativa()
	return id != "" and bool(FESTAS[id].get("laco_dobro", false))

func _hoje() -> Dictionary:
	if _flags_dia != int(jogo.dia):
		_flags_dia = int(jogo.dia)
		_flags = {}
	return _flags

## Quantas das duas coisas da festa já fez hoje (0 a 2).
func feitas_hoje() -> int:
	var h := _hoje()
	return int(h.has("prova")) + int(h.has("entrega"))

## Linhas do resumo da manhã: aviso de véspera, abertura e último dia.
func linhas() -> Array:
	var r: Array = []
	var dia := int(jogo.dia)
	var id := ativa()
	if id != "":
		var f: Dictionary = FESTAS[id]
		var d := Calendario.dia_estacao(dia)
		if d == int(f.de):
			r.append("%s Vai ao coreto da Vila (F): tem prova, barraca e fita da festa." % f.abre)
		elif d == int(f.ate):
			r.append("Último dia da %s! Passa no coreto da Vila antes que acabe." % f.nome)
		else:
			r.append("Continua a %s: faltam %d dias. Coreto da Vila (F)." % [f.nome, int(f.ate) - d + 1])
	else:
		var amanha := ativa(dia + 1)
		if amanha != "":
			r.append("Amanhã começa a %s na Vila e no CTG!" % FESTAS[amanha].nome)
	return r

# ---------------------------------------------------------------- a Barraca da Festa
func abrir() -> void:
	var id := ativa()
	var hud: Node = jogo.hud
	if id == "":
		hud.aviso("O coreto está quieto. A banda toca no domingo, das 14h às 20h.")
		return
	var f: Dictionary = FESTAS[id]
	var h := _hoje()
	hud._limpar_painel(f.nome)
	hud._texto("A festa chamou o povo todo para a praça. Fazendo as duas coisas de hoje, ganhas uma fita da festa (uma por ano). No CTG, hoje o churrasco é por conta da casa e o baile abre de noite%s." % (", e o laço paga em dobro" if laco_dobro() else ""), 15)
	var pede: Array = f.pede
	var tem := 0
	var itens: Array = []
	for it in pede:
		var n := mini(int(jogo.contar(it)), MAX_POR_ITEM)
		if n > 0:
			tem += n
			itens.append(Itens.plural(it, n))
	var info: Label = hud._texto("A barraca pede: %s. Paga %d%% a mais que a caixa de remessa. Tens agora: %s." % [
		", ".join(pede.map(func(x): return Itens.ITENS[x].nome.to_lower())), int((PAGA_BARRACA - 1.0) * 100), Itens.juntar(itens) if not itens.is_empty() else "nada disso"], 15)
	var aviso_l: Label = hud._lbl("", 14)
	aviso_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_l.custom_minimum_size.x = 430
	hud.p_corpo.add_child(aviso_l)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_theme_constant_override("separation", 10)
	hud.p_corpo.add_child(hb)
	var b1: Button = hud._botao(hb, "Provar a comida da festa", "Uma vez por dia", func():
		_provar(id)
		abrir())
	b1.disabled = h.has("prova")
	var b2: Button = hud._botao(hb, "Entregar na barraca", "Entrega o que a festa pede", func():
		_entregar(id)
		abrir())
	b2.disabled = h.has("entrega") or tem == 0
	hud._botao(hb, "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

func _provar(id: String) -> void:
	_hoje()["prova"] = true
	jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + ENERGIA_PROVA)
	jogo._acao("usar_item", "")
	jogo.hud.aviso("%s +%d de energia." % [FESTAS[id].prova, int(ENERGIA_PROVA)])
	_fita(id)

func _entregar(id: String) -> void:
	var total := 0
	var partes: Array = []
	for it in FESTAS[id].pede:
		var n := mini(int(jogo.contar(it)), MAX_POR_ITEM)
		if n <= 0:
			continue
		jogo.gastar(it, n)
		total += int(ceil(n * int(Itens.ITENS[it].venda) * PAGA_BARRACA / 5.0)) * 5
		partes.append(Itens.plural(it, n))
	if total <= 0:
		return
	_hoje()["entrega"] = true
	jogo.pilas += total
	jogo.hud.aviso("A barraca levou %s e pagou %d pilas." % [Itens.juntar(partes), total])
	_fita(id)

func _fita(id: String) -> void:
	if feitas_hoje() < 2:
		return
	var chave := "%s_%d" % [id, Calendario.ano(int(jogo.dia))]
	if fitas.has(chave):
		return
	fitas[chave] = int(jogo.dia)
	jogo.pilas += BONUS_FITA
	jogo.get_tree().create_timer(2.5).timeout.connect(func():
		jogo.hud.aviso("Fita da %s no peito! +%d pilas" % [FESTAS[id].nome, BONUS_FITA]))

func coletar() -> Dictionary:
	return {"fitas": fitas}

func restaurar(d: Dictionary) -> void:
	fitas = {}
	for k in d.get("fitas", {}):
		fitas[str(k)] = int(d.fitas[k])
