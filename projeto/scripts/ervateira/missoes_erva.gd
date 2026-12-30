class_name MissoesErva
extends RefCounted
## "O segredo do mate": dez missões da Dona Iara. Cada uma abre quando as de "pre" estão feitas, então mais de uma pode
## andar junto: quem começa no verão, sem poder plantar erva, segue pelo barbaquá enquanto o frio não vem.
## Ganchos: conversar com a Dona Iara (atividades), falar com a Dona Cida (historia), podar, vender, criar a marca e
## conferir(), que roda duas vezes por segundo e fecha o que já aconteceu.

const MISSOES := [
	{"id": "conselho", "nome": "Um conselho da Dona Iara", "pre": [], "faz": "Converse com a Dona Iara, na Mata da Cascata.", "rep": 5},
	{"id": "tesouro", "nome": "Tesouro da mata", "pre": ["conselho"], "faz": "Leve 6 maços de erva-mate nativa da mata para a Dona Iara.", "rep": 10, "pilas": 150},
	{"id": "mudas", "nome": "As primeiras mudas", "pre": ["tesouro"], "faz": "Plante um saco de mudas de erva-mate na lavoura (inverno ou primavera).", "rep": 10, "item": ["tesoura_poda", 1],
		"recado": "Me contaram que tem erva nova no teu chão. Teu avô plantava na lua minguante e pedia licença para a terra.\n\nTe mandei a minha tesoura de poda: cabo de guajuvira, lâmina do Germano. Erva não se arranca, guri. Erva se poda."},
	{"id": "poda", "nome": "Hora da poda", "pre": ["mudas"], "faz": "Pode 9 pés de erva-mate com a tesoura de poda.", "rep": 15, "pilas": 200,
		"recado": "Vi teus ramos daqui: corte limpo, pé respirando. Deixa a terça parte da folha e ele rebrota mais forte.\n\nRamo fresco não espera muito. Leva logo para o fogo!"},
	{"id": "barbaqua", "nome": "O velho barbaquá", "pre": ["tesouro"], "faz": "Levante o barbaquá do avô, na tapera a leste da lavoura.", "rep": 20, "item": ["ramo_erva", 12],
		"recado": "Senti o cheiro da fumaça e quase chorei. Faz vinte anos que esse barbaquá não respirava.\n\nMandei doze ramos do meu erval para o primeiro fogo. Sapeca ligeiro, seca devagar. O segredo do mate é esse: pressa numa hora, paciência na outra."},
	{"id": "lote", "nome": "O primeiro lote", "pre": ["barbaqua"], "faz": "Faça na ervateira um lote completo: sapeco, secagem, cancheamento e moagem.", "rep": 20, "pilas": 250,
		"recado": "A primeira erva de um erveiro não se vende toda. Guarda um punhado e ceva para quem te ensinou a gostar de mate.\n\nTu sabes de quem eu estou falando."},
	{"id": "avo", "nome": "Um mate para a avó", "pre": ["lote"], "faz": "Ceve a cuia com a tua erva e leve um mate para a Dona Cida.", "rep": 25},
	{"id": "venda", "nome": "A primeira venda", "pre": ["lote"], "faz": "Venda 5 ervas da tua ervateira (na caixa de remessa, na vila ou por encomenda).", "rep": 20, "pilas": 300,
		"recado": "O Ataliba veio me perguntar de quem era aquela erva. Enchi a boca: é do neto do Olavo!\n\nErva boa pede nome, Juca. Aumenta esse galpão e dá uma marca para ela."},
	{"id": "marca", "nome": "Uma marca da família", "pre": ["venda"], "faz": "Erga a pequena ervateira (nível 2) e crie a tua marca.", "rep": 30, "item": ["embalagem", 20],
		"recado": "Um rótulo com o nosso chão desenhado... O Olavo vendia a dele em saco de pano, sem nome nenhum. Dizia que o nome era a palavra dele.\n\nAgora o nome está no papel. Honra ele. Na primavera tem o Festival do Chimarrão, na praça da Vila. Quero te ver no concurso."},
	{"id": "orgulho", "nome": "Orgulho do Pampa", "pre": ["marca"], "faz": "Participe do concurso no Festival do Chimarrão (primavera, dia 10, na praça da Vila).", "rep": 60, "pilas": 1000,
		"recado": "Quando te vi lá em cima do palco, com a cuia na mão, vi teu avô do teu lado. Juro que vi.\n\nEu não tenho mais o que te ensinar, Juca. O segredo do mate? É que ele nunca foi da erva. É de quem está na roda."},
]
const NATIVAS := 6

var jogo: Node
var dona: Node
var feitas := {}
var podados := 0
var recados: Array = []     # ids com recado da Dona Iara para mostrar
var devendo: Array = []     # [item, n] que não coube na mochila

func dados(id: String) -> Dictionary:
	for m in MISSOES:
		if m.id == id:
			return m
	return {}

func comecou(id: String) -> bool:
	return feitas.has(id) or (dados(id).pre as Array).all(func(p): return feitas.has(p))

func ativas() -> Array:
	return MISSOES.filter(func(m): return not feitas.has(m.id) and comecou(m.id))

func dica() -> String:
	var a := ativas()
	return "" if a.is_empty() else "%s: %s" % [a[0].nome, a[0].faz]

func progresso(id: String) -> String:
	match id:
		"tesouro": return "%d de %d maços" % [mini(NATIVAS, jogo.contar("erva")), NATIVAS]
		"poda": return "%d de 9 pés" % mini(9, podados)
		"venda": return "%d de 5 vendidas" % mini(5, dona.total_vendido())
		"mudas": return "%d de 9 pés plantados" % mini(9, _pes())
	return ""

func _pes() -> int:
	var n := 0
	for q in jogo.roca.plantas:
		n += 1 if jogo.roca.plantas[q].cultura == "erva_mate" else 0
	return n

func podou(n: int) -> void:
	podados += n

func _livre() -> bool:
	return jogo.hud != null and jogo.hud.painel != null and not jogo.hud.painel_aberto and not jogo.hud.tela_inicial_aberta and not jogo.dormindo \
		and not jogo.cena.ativa and jogo.acao_t <= 0

## Fecha as missões que já aconteceram e entrega recados e presentes quando a tela está livre.
func conferir() -> void:
	if jogo.hud == null or jogo.hud.painel == null:
		return   # o jogo ainda está abrindo (o save está sendo aplicado)
	for m in ativas():
		var ok := false
		match m.id:
			"mudas": ok = _pes() >= 9
			"poda": ok = podados >= 9
			"barbaqua": ok = dona.nivel() >= 1
			"lote": ok = dona.producao.feito_de.keys().any(func(k): return String(k).begins_with("erva_") and k != "erva_cancheada")
			"venda": ok = dona.total_vendido() >= 5
			"marca": ok = dona.nivel() >= 2 and dona.marca.dados.criada
			"orgulho": ok = not dona.trofeus.is_empty() or dona.festival.participou
		if ok:
			concluir(m.id)
	if not _livre():
		return
	for d in devendo.duplicate():
		if jogo.cabe(d[0]):
			devendo.erase(d)
			jogo.guardar(d[0], int(d[1]))
			jogo.hud.aviso("Da Dona Iara: %s." % Itens.plural(d[0], int(d[1])))
	if not recados.is_empty():
		var id: String = recados.pop_front()
		_mostrar_recado(dados(id))

func concluir(id: String) -> void:
	if feitas.has(id):
		return
	feitas[id] = true
	var m := dados(id)
	dona.ganhar_rep(float(m.rep))
	jogo.pilas += int(m.get("pilas", 0))
	if m.has("item"):
		var it: String = m.item[0]
		if Itens.ITENS[it].tipo == "ferramenta" and jogo.contar(it) > 0:
			jogo.pilas += 200   # já comprou a tesoura: a Dona Iara manda o valor de um pão e meio
		elif not jogo.guardar(it, int(m.item[1])):
			devendo.append([it, int(m.item[1])])
	if m.has("recado"):
		recados.append(id)

func _premio(m: Dictionary) -> String:
	var p: Array = ["+%d de reputação" % int(m.rep)]
	if m.has("pilas"):
		p.append("+%d pilas" % int(m.pilas))
	if m.has("item"):
		p.append(Itens.plural(m.item[0], int(m.item[1])) if Itens.ITENS[m.item[0]].tipo != "ferramenta" else Itens.nome(m.item[0]).to_lower())
	return Itens.juntar(p)

func _mostrar_recado(m: Dictionary) -> void:
	Som.tocar("comemorar", -6.0)
	var prox := ativas()
	var fim := "" if prox.is_empty() else "\n\nAgora: %s" % prox[0].faz
	jogo.paineis.conversa("erveira", "Recado da Dona Iara", "“%s” cumprida: %s.\n\n%s%s" % [m.nome, _premio(m), m.recado, fim], [["Obrigado, Dona Iara", func(): pass]])

# ---------------------------------------------------------------- na mata, com a Dona Iara
## F na Dona Iara. true se a missão falou no lugar da conversa comum.
func falar_iara(n: Dictionary) -> bool:
	var falar := func(t: String, bts: Array): jogo.paineis.conversa(n.id, n.nome, t, bts)
	if not feitas.has("conselho"):
		falar.call("Tu tens as mãos do Olavo, sabia? Grandes e teimosas.\n\nNaquela tapera a leste da tua lavoura, eu e ele sapecávamos erva a noite toda, na brasa do barbaquá. Tua avó trazia o pão e o violão. Depois ele se foi, o forno caiu, e ninguém mais fez erva por aqui.", [
			["E a senhora me ensina?", func():
				concluir("conselho")
				falar.call("Ensino. Mas começa pelo começo: vai conhecer a erva onde ela nasceu, antes de querer mandar nela.\n\nAnda pela mata e me traz seis maços da nativa. Com respeito: um pouco de cada pé, que a mata também é da cutia e do sabiá.", [["Já volto, Dona Iara", func():
					jogo.hud.aviso("Missão nova: Tesouro da mata. Veja as missões na aba Reputação do quadro da ervateira ou aqui, com a Dona Iara.")]])],
			["Outra hora", func(): pass]])
		return true
	if not feitas.has("tesouro"):
		if jogo.contar("erva") < NATIVAS:
			return false
		falar.call("Deixa eu ver... Folha inteira, escura, sem talo grosso. Tu não arrancaste nenhum pé, não é? Muito bem.\n\nEssa aqui tem duzentos anos de mata dentro dela.", [["Entregar 6 maços", func():
			jogo.gastar("erva", NATIVAS)
			concluir("tesouro")
			falar.call("Agora são duas empreitadas. Quando fizer frio, planta um saco de mudas na tua lavoura: a erva gosta do inverno.\n\nE vai na tapera. O chão do barbaquá ainda é bom. Levanta aquilo, Juca, que o resto a gente aprende fazendo.\n\n(+150 pilas)", [["Combinado!", func():
				jogo.hud.aviso("A obra do barbaquá está liberada: F na tapera, a leste da lavoura.")]])], ["Ainda não", func(): pass]])
		return true
	return false

## Uma linha a mais na conversa comum dela: o que falta fazer.
func lembrete() -> String:
	var a := ativas()
	if a.is_empty():
		return "Todas as missões do Segredo do Mate cumpridas."
	var t: Array = []
	for m in a:
		var p := progresso(m.id)
		t.append("%s: %s%s" % [m.nome, m.faz, " (%s)" % p if p != "" else ""])
	return "\n".join(t)

# ---------------------------------------------------------------- um mate para a avó
const BANCO := Vector2(24.7, 12.1)
func _pode_mate_avo() -> bool:
	if feitas.has("avo") or not comecou("avo") or jogo.contar("cuia") < 1:
		return false
	if _e_pronta(dona.chimarrao.na_cuia):
		return true
	return dona.chimarrao.disponiveis().any(func(e): return _e_pronta(e[0]))

static func _e_pronta(id: String) -> bool:
	return id != "" and ItensErva.pronta(id)

## F na avó. true se a cena começou.
func falar_mae() -> bool:
	if not _pode_mate_avo() or not _livre():
		return false
	if not _e_pronta(dona.chimarrao.na_cuia):
		for e in dona.chimarrao.disponiveis():
			if _e_pronta(e[0]):
				dona.chimarrao._gastar_um(e[0])
				dona.chimarrao.na_cuia = e[0]
				break
	concluir("avo")
	jogo.cena.rodar(cena_avo(), func(): _depois_da_avo())
	return true

## Depois que a Dona Cida parte, o mate é debaixo do umbu, onde ela descansa ao lado do Olavo.
func no_umbu() -> bool:
	if not jogo.historia.fatos.has("mae_foi") or not _pode_mate_avo() or not _livre():
		return false
	if Vector2(jogo.pl.x, jogo.pl.z).distance_to(jogo.historia.UMBU + Vector2(-.5, 2.3)) > 2.6:
		return false
	concluir("avo")
	jogo.cena.rodar([
		{"t": "vinheta", "a": .8, "s": .8}, {"t": "musica", "faixa": "musica_casa"}, {"t": "hora", "h": 18.4},
		{"t": "camera", "foco": jogo.historia.UMBU + Vector2(-.4, 2.6), "zoom": 1.9, "s": 2.0},
		{"t": "fala", "nome": "", "texto": "O Juca cevou devagar, do jeito que ela ensinou. O primeiro mate, amargo, é de quem ceva. O segundo ele derramou na terra, aos pés do umbu."},
		{"t": "gesto", "quem": "juca", "anim": "usar_item"},
		{"t": "fala", "nome": "Juca", "texto": "É do nosso erval, vó. Do barbaquá do vô. Ficou pronto."},
		{"t": "fala", "nome": "", "texto": "O vento passou na copa e ficou um tempo por ali, feito visita que não tem pressa."},
		{"t": "vinheta", "a": 0.0, "s": 1.0}, {"t": "musica", "faixa": ""}], func(): _depois_da_avo())
	return true

func cena_avo() -> Array:
	var b := BANCO
	return [
		{"t": "preto", "a": 1.0, "s": .8}, {"t": "vinheta", "a": .75, "s": 0.0}, {"t": "musica", "faixa": "musica_casa"},
		{"t": "hora", "h": 17.6}, {"t": "caes", "on": false},
		{"t": "banco", "x": b.x, "z": b.y},
		{"t": "por", "quem": "mae", "x": b.x - .45, "z": b.y, "f": -1.35, "pose": "sentada"},
		{"t": "por", "quem": "juca", "x": b.x + .95, "z": b.y + .15, "f": -2.2},
		{"t": "camera", "foco": b + Vector2(.2, .3), "zoom": 2.1, "s": 0.0},
		{"t": "tom", "r": 1.0, "g": .62, "b": .3, "a": .1, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 1.6},
		{"t": "fala", "nome": "", "texto": "O sol já vinha baixo quando o Juca chegou com a térmica debaixo do braço e a cuia cevada."},
		{"t": "gesto", "quem": "juca", "anim": "usar_item"},
		{"t": "fala", "nome": "Juca", "texto": "Prova, vó. Fui eu que fiz."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "(segura a cuia com as duas mãos e fica um tempo só no cheiro)"},
		{"t": "camera", "foco": b + Vector2(-.2, .2), "zoom": 2.6, "s": 2.5, "espera": false},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "É o barbaquá do Olavo. Eu conheço essa fumaça. Tu acendeste o barbaquá do teu avô."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "No nosso primeiro inverno aqui não tinha dinheiro para nada. Ele me trouxe uma cuia de erva quente do forno e disse: “Cida, é o que eu tenho, mas fui eu que fiz.” Igualzinho a ti, agora."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Eu casei com ele por causa daquele mate. Nunca contei isso para ninguém."},
		{"t": "espera", "s": .8},
		{"t": "fala", "nome": "", "texto": "Ela tomou até a cuia roncar, devolveu com a bomba virada para ele e não disse obrigada. Na roda, quem agradece é porque não quer mais."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Ceva outro, meu neto. Ainda tem sol."},
		{"t": "preto", "a": 1.0, "s": 1.6}, {"t": "tom", "r": 1.0, "g": 1.0, "b": 1.0, "a": 0.0, "s": 0.0}, {"t": "vinheta", "a": 0.0, "s": 0.0}, {"t": "musica", "faixa": ""},
		{"t": "camera", "foco": "juca", "zoom": 1.55, "s": 0.0}, {"t": "preto", "a": 0.0, "s": 1.2},
	]

func _depois_da_avo() -> void:
	jogo.energia = jogo.ENERGIA_MAX
	jogo.hud.aviso("“Um mate para a avó” cumprida: energia cheia e +25 de reputação.")

# ---------------------------------------------------------------- liberar e save
func liberar() -> bool:
	var novo := false
	for m in MISSOES:
		if not feitas.has(m.id):
			feitas[m.id] = true
			novo = true
	return novo

func coletar() -> Dictionary:
	return {"feitas": feitas.keys(), "podados": podados, "recados": recados, "devendo": devendo}

func restaurar(d: Dictionary) -> void:
	feitas = {}
	recados = []
	devendo = []
	podados = int(d.podados) if (d.get("podados") is int or d.get("podados") is float) else 0
	if d.get("feitas") is Array:
		for id in d.feitas:
			if not dados(str(id)).is_empty():
				feitas[str(id)] = true
	if d.get("recados") is Array:
		for id in d.recados:
			if dados(str(id)).has("recado"):
				recados.append(str(id))
	if d.get("devendo") is Array:
		for x in d.devendo:
			if x is Array and x.size() == 2 and Itens.ITENS.has(x[0]):
				devendo.append([str(x[0]), int(x[1])])
