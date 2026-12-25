class_name Amizade
extends RefCounted
## Presentes e amizade com os moradores (dados em dados/amizade.json).
## Cada pessoa tem pontos de carisma: conversa (1 por dia) e presente (gosto da pessoa) sobem os pontos.
## Nunca caem por ficar dias sem visitar; só um presente que ela odeia ou não gosta tira um pouco.
## Os corações liberam coisas do jogo (campo "liberar": uma marca por nível, que o resto do jogo consulta com liberado()).
## As candidatas (candidata = true) vão até 10 corações; as comuns, até 5. Namoro e casamento entram em outra etapa.

const ARQUIVO := "res://dados/amizade.json"

var cfg: Dictionary = {}
var por_nome: Dictionary = {}
var pontos: Dictionary = {}       ## id -> pontos de carisma
var falou_hoje: Dictionary = {}   ## id -> true (conversa do dia já contou)
var deu_hoje: Dictionary = {}     ## id -> true (presente do dia já foi dado)
var semana: Dictionary = {}       ## id -> [número da semana, presentes dados nela]
var descobertos: Dictionary = {}  ## id -> {item: gosto} o que o Juca já sabe dos gostos (por presente ou dica)
var dicas_dadas: Dictionary = {}  ## "quem|sobre|item" -> true
## Namoro, casamento e filhos (regras em "romance" do json).
var par := ""                     ## id de quem o Juca namora ou com quem casou
var fase := ""                    ## "", "namoro" ou "casado"
var desde := 0                    ## dia em que começou o namoro
var pedido_dia := 0               ## dia do pedido de casamento (0 = ainda não pediu)
var casou_dia := 0
var filhos: Array = []            ## {"nome", "nasceu"}
var anuncio_dia := 0              ## dia em que ela contou que espera filho (0 = nada a caminho)
var fatos: Array = []             ## acontecimentos ainda não entregues ao roteiro ("namoro:id", "casamento:id", "filho:n")

func _init() -> void:
	var f := FileAccess.open(ARQUIVO, FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			cfg = d
	for p in cfg.get("pessoas", []):
		por_nome[p.nome] = p

# ---------------------------------------------------------------- consulta
func pessoa(nome: String) -> Dictionary:
	return por_nome.get(nome, {})

func por_id(id: String) -> Dictionary:
	for p in cfg.get("pessoas", []):
		if p.id == id:
			return p
	return {}

func candidatas(so_existentes := true) -> Array:
	return cfg.get("pessoas", []).filter(func(p): return p.candidata and (not so_existentes or p.get("existe", true)))

func ritmo() -> Dictionary:
	return cfg.get("ritmo", {})

func pts(id: String) -> int:
	return int(pontos.get(id, 0))

func coracoes_max(p: Dictionary) -> int:
	return int(ritmo().coracoes_max_candidata if p.candidata else ritmo().coracoes_max_comum)

## Corações cheios (0 até o máximo da pessoa).
func coracoes(id: String) -> int:
	var p := por_id(id)
	if p.is_empty():
		return 0
	return mini(pts(id) / int(ritmo().pontos_por_coracao), coracoes_max(p))

func liberado(flag: String) -> bool:
	for p in cfg.get("pessoas", []):
		for l in p.liberar:
			if l.flag == flag and coracoes(p.id) >= int(l.nivel):
				return true
	return false

## "adora", "gosta", "neutro", "nao_gosta" ou "odeia".
func gosto(p: Dictionary, item: String) -> String:
	for g in ["adora", "gosta", "nao_gosta", "odeia"]:
		if (p.get(g, []) as Array).has(item):
			return g
	return "neutro"

func aniversario(p: Dictionary, dia: int) -> bool:
	var a: Array = p.aniversario
	return Calendario.estacao_idx(dia) == int(a[0]) and Calendario.dia_estacao(dia) == int(a[1])

func _num_semana(dia: int) -> int:
	return (dia - 1) / int(ritmo().dias_semana)

func presentes_na_semana(id: String, dia: int) -> int:
	var s: Array = semana.get(id, [-1, 0])
	return int(s[1]) if int(s[0]) == _num_semana(dia) else 0

## Por que não dá para presentear agora ("" se dá).
func motivo_sem_presente(id: String, dia: int) -> String:
	if deu_hoje.has(id):
		return "Já ganhou um presente hoje."
	var p := por_id(id)
	if presentes_na_semana(id, dia) >= int(ritmo().presentes_por_semana) and not aniversario(p, dia):
		return "Já ganhou presente demais esta semana. Deixa para outro dia."
	return ""

# ---------------------------------------------------------------- ações
func _somar(id: String, n: int) -> Array:
	var antes := coracoes(id)
	var teto := coracoes_max(por_id(id)) * int(ritmo().pontos_por_coracao)
	pontos[id] = clampi(pts(id) + n, 0, teto)
	var avisos: Array = []
	var p := por_id(id)
	for l in p.liberar:
		if antes < int(l.nivel) and coracoes(id) >= int(l.nivel):
			avisos.append(l.texto)
	return avisos

## Primeira conversa do dia: soma pontos. Devolve os avisos de nível novo.
func conversou(nome: String) -> Array:
	var p := pessoa(nome)
	if p.is_empty() or falou_hoje.has(p.id):
		return []
	falou_hoje[p.id] = true
	return _somar(p.id, int(ritmo().conversa))

## Dá um item. Devolve {"ok", "motivo", "gosto", "ganho", "avisos"}; quem chama tira o item da mochila se ok.
func presentear(nome: String, item: String, dia: int) -> Dictionary:
	var p := pessoa(nome)
	if p.is_empty():
		return {"ok": false, "motivo": "Não quer presente."}
	var m := motivo_sem_presente(p.id, dia)
	if m != "":
		return {"ok": false, "motivo": m}
	var g := gosto(p, item)
	var ganho := int(ritmo().presente[g])
	var niver := aniversario(p, dia)
	if niver and ganho > 0:
		ganho *= int(ritmo().aniversario_multiplicador)
	deu_hoje[p.id] = true
	_saber(p.id, item, g)
	if not niver:
		var s: Array = semana.get(p.id, [-1, 0])
		var n := _num_semana(dia)
		semana[p.id] = [n, (int(s[1]) if int(s[0]) == n else 0) + 1]
	return {"ok": true, "motivo": "", "gosto": g, "ganho": ganho, "niver": niver, "avisos": _somar(p.id, ganho)}

func _saber(id: String, item: String, g: String) -> void:
	if not descobertos.has(id):
		descobertos[id] = {}
	descobertos[id][item] = g

## O que o Juca já sabe do item para essa pessoa: "" se ainda não descobriu.
func sabe(id: String, item: String) -> String:
	return str(descobertos.get(id, {}).get(item, ""))

## Uma dica que quem conversa conta sobre o gosto de outra pessoa (uma por conversa, só do que ainda não se sabe).
func dica_de(nome: String) -> String:
	for d in cfg.get("dicas", []):
		var chave := "%s|%s|%s" % [d.quem, d.sobre, d.item]
		if d.quem != nome or dicas_dadas.has(chave):
			continue
		var p := por_id(d.sobre)
		if p.is_empty():
			continue
		dicas_dadas[chave] = true
		if sabe(d.sobre, d.item) != "":
			continue
		_saber(d.sobre, d.item, gosto(p, d.item))
		return d.texto
	return ""

# ---------------------------------------------------------------- namoro, casamento e filhos
func romance() -> Dictionary:
	return cfg.get("romance", {})

func _frase(k: String) -> String:
	return str(romance().frases[k])

## Pode pedir namoro? Devolve "" se sim, ou a fala de recusa.
func motivo_sem_namoro(id: String, dia: int) -> String:
	var p := por_id(id)
	if p.is_empty() or not p.candidata:
		return "nao"
	if par != "":
		return _frase("recusa_ocupado") if par != id else "nao"
	var r: Dictionary = romance().namoro
	if coracoes(id) < int(r.coracoes) or dia < int(r.dia_minimo):
		return _frase("recusa_cedo")
	return ""

func pedir_namoro(id: String, dia: int) -> String:
	var m := motivo_sem_namoro(id, dia)
	if m != "":
		return m
	par = id
	fase = "namoro"
	desde = dia
	fatos.append("namoro:" + id)
	return _frase("pedir_namoro")

## Falta algo para pedir em casamento? "" se pode (o valor da aliança quem cobra é quem chama).
func motivo_sem_pedido(dia: int) -> String:
	var r: Dictionary = romance().casamento
	if fase != "namoro" or pedido_dia > 0:
		return "nao"
	if coracoes(par) < int(r.coracoes):
		return "Ainda falta carisma. Dê mais atenção (%d corações)." % int(r.coracoes)
	if dia < int(r.dia_minimo):
		return "Ainda é cedo para casar. Espere o terceiro ano."
	if dia - desde < int(r.namoro_dias):
		return "Faz pouco tempo que namoram. Espere mais %d dias." % (int(r.namoro_dias) - (dia - desde))
	return ""

func pedir_casamento(dia: int) -> String:
	if motivo_sem_pedido(dia) != "":
		return ""
	pedido_dia = dia
	return _frase("pedir_casamento")

func dia_do_casamento() -> int:
	return pedido_dia + int(romance().casamento.espera_dias) if pedido_dia > 0 and fase == "namoro" else 0

## "bebê", "criança pequena" ou "criança".
func fase_filho(f: Dictionary, dia: int) -> String:
	var idade := dia - int(f.nasceu)
	var out := "bebê"
	for fa in romance().filhos.fases:
		if idade >= int(fa[1]):
			out = str(fa[0])
	return out

func resumo_familia(dia: int) -> String:
	if fase == "" or par == "":
		return ""
	var nome: String = por_id(par).nome
	if fase == "namoro":
		return "Namorando %s." % nome + (" Casamento no dia %d." % dia_do_casamento() if pedido_dia > 0 else "")
	var t := "Casado com %s." % nome
	if filhos.is_empty() and anuncio_dia > 0:
		t += " Esperando o primeiro filho."
	for f in filhos:
		t += " %s (%s)." % [f.nome, fase_filho(f, dia)]
	return t

## Escolhe o nome do filho que chega (índice de "nomes": 0 menina, 1 menino).
func nome_filho(sexo: int) -> String:
	var par_nomes: Array = romance().filhos.nomes[mini(filhos.size(), romance().filhos.nomes.size() - 1)]
	return str(par_nomes[clampi(sexo, 0, 1)])

## O jogador escolheu o nome do filho n (1 ou 2): 0 menina, 1 menino.
func nomear(n: int, nome: String, sexo: int) -> void:
	if n >= 1 and n <= filhos.size():
		filhos[n - 1].nome = nome
		filhos[n - 1].sexo = sexo

## O que ficou pendente do roteiro e já pode ser entregue (zera a fila).
func pegar_fatos() -> Array:
	var f := fatos.duplicate()
	fatos.clear()
	return f

## Manhã seguinte: libera conversa e presente do dia. Devolve avisos de aniversário (de quem existe no jogo).
func nova_manha(dia: int) -> Array:
	falou_hoje.clear()
	deu_hoje.clear()
	var linhas: Array = []
	for p in cfg.get("pessoas", []):
		if p.get("existe", true) and aniversario(p, dia):
			linhas.append("Hoje é aniversário de %s. Um presente vale em dobro e mais!" % p.nome)
	linhas.append_array(_manha_romance(dia))
	return linhas

func _manha_romance(dia: int) -> Array:
	var linhas: Array = []
	if par == "":
		return linhas
	var nome: String = por_id(par).nome
	if fase == "namoro" and pedido_dia > 0 and dia >= dia_do_casamento():
		fase = "casado"
		casou_dia = dia
		fatos.append("casamento:" + par)
		linhas.append("Hoje o Juca casou com %s! A vila toda veio festejar." % nome)
	elif fase == "casado":
		var fr: Dictionary = romance().filhos
		if anuncio_dia == 0 and filhos.size() < int(fr.max):
			var base := casou_dia if filhos.is_empty() else int(filhos.back().nasceu)
			var espera := int(fr.anuncio_apos_dias) if filhos.is_empty() else int(fr.segundo_apos_dias)
			if dia - base >= espera:
				anuncio_dia = dia
				linhas.append("%s contou ao Juca: vem uma criança por aí!" % nome)
		elif anuncio_dia > 0 and dia - anuncio_dia >= int(fr.chegada_apos_anuncio):
			var n := filhos.size() + 1
			var sx := (dia + n) % 2
			filhos.append({"nome": nome_filho(sx), "nasceu": dia, "sexo": sx})
			anuncio_dia = 0
			fatos.append("filho:%d" % n)
			linhas.append("Chegou %s, filho do Juca e de %s!" % [filhos.back().nome, nome])
	return linhas

## Frase de reação ao presente, para a pessoa dizer.
static func frase(g: String) -> String:
	match g:
		"adora": return "Mas isso é tudo o que eu queria! Obrigada, Juca!"
		"gosta": return "Que bonito! Gostei muito, obrigada."
		"nao_gosta": return "Ah... obrigada, mas não é bem do meu gosto."
		"odeia": return "Tu sabia que eu não suporto isso, não sabia?"
	return "Ah, obrigada pela lembrança."

# ---------------------------------------------------------------- salvar
func coletar() -> Dictionary:
	return {"pontos": pontos, "falou": falou_hoje.keys(), "deu": deu_hoje.keys(), "semana": semana, "descobertos": descobertos, "dicas": dicas_dadas.keys(),
		"romance": {"par": par, "fase": fase, "desde": desde, "pedido": pedido_dia, "casou": casou_dia, "filhos": filhos, "anuncio": anuncio_dia, "fatos": fatos}}

func restaurar(d: Dictionary) -> void:
	pontos.clear()
	for k in d.get("pontos", {}):
		if not por_id(str(k)).is_empty():
			pontos[str(k)] = maxi(0, int(d.pontos[k]))
	falou_hoje.clear()
	for k in d.get("falou", []):
		falou_hoje[str(k)] = true
	deu_hoje.clear()
	for k in d.get("deu", []):
		deu_hoje[str(k)] = true
	descobertos.clear()
	var dc = d.get("descobertos", {})
	if dc is Dictionary:
		for k in dc:
			if dc[k] is Dictionary and not por_id(str(k)).is_empty():
				descobertos[str(k)] = {}
				for it in dc[k]:
					descobertos[str(k)][str(it)] = str(dc[k][it])
	var ro = d.get("romance", {})
	par = ""; fase = ""; desde = 0; pedido_dia = 0; casou_dia = 0; filhos = []; anuncio_dia = 0; fatos = []
	if ro is Dictionary and not por_id(str(ro.get("par", ""))).is_empty() and str(ro.get("fase", "")) in ["namoro", "casado"]:
		par = str(ro.par); fase = str(ro.fase)
		desde = int(ro.get("desde", 0)); pedido_dia = int(ro.get("pedido", 0)); casou_dia = int(ro.get("casou", 0)); anuncio_dia = int(ro.get("anuncio", 0))
		for f in ro.get("filhos", []):
			if f is Dictionary:
				filhos.append({"nome": str(f.get("nome", "")), "nasceu": int(f.get("nasceu", 0)), "sexo": int(f.get("sexo", 0))})
		for k in ro.get("fatos", []):
			fatos.append(str(k))
	dicas_dadas.clear()
	for k in d.get("dicas", []):
		dicas_dadas[str(k)] = true
	semana.clear()
	for k in d.get("semana", {}):
		var s = d.semana[k]
		if s is Array and s.size() == 2:
			semana[str(k)] = [int(s[0]), int(s[1])]
