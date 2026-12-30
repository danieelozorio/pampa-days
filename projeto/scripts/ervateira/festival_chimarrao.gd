class_name FestivalChimarrao
extends Node
## Festival do Chimarrão: primavera, dia 10, na praça da Vila (a data fica em festas.FESTAS, id "chimarrao"; o cenário
## em festa_cena.gd). Quatro coisas para fazer: o concurso da melhor erva, a cevadura (minijogo), a roda de mate e a
## feira dos produtores. Tudo opcional, e a fita e os troféus ficam guardados.

const W := 560.0
const H := 330.0
## Concorrentes: [nome, ervateira, nota base]. Cada ano a nota balança um pouco.
const RIVAIS := [["Seu Aparício", "Erva Boa Vista", 44.0], ["Dona Honorina", "Ervateira Três Capões", 62.0], ["Irmãos Dal Molin", "Mate da Serra", 80.0]]
const PREMIO := [80, 300, 700, 1500]
const REP := [6, 14, 26, 45]
const MEDALHAS := ["Participação", "Bronze", "Prata", "Ouro"]
const RODA := [
	["erveira", "Dona Iara", "Teu avô dizia que erva é que nem gente: não adianta puxar para crescer. Só não deixar faltar água nem companhia."],
	["vovo", "Vô Zeca", "Em mil novecentos e antigamente, uma cuia atravessou a enchente boiando e chegou aqui cevada. Juro! A bomba até veio do lado certo."],
	["padeira", "Dona Neusa", "Eu e o meu finado nos conhecemos numa roda dessas. Ele errou a vez três vezes só para sentar do meu lado."],
	["professora", "Professora Marlene", "Os guaranis chamavam de caá. Quando a gente toma um mate, bebe uma história mais velha que a estrada."],
	["patrao", "Patrão Valdomiro", "Mate não se agradece no meio da roda, guri. Quem diz obrigado está dizendo que não quer mais."],
	["bolicheiro", "Seu Ataliba", "Viajante que passa no bolicho sempre pergunta de onde é a erva. Agora eu aponto para o teu lado."],
]
## A feira: decoração que só se acha aqui e material mais em conta.
const FEIRA_DECOR := ["cuia_gigante", "barrica_erva", "pilao_antigo", "bandeira_mate"]

## A cevadura, passo a passo: [nome, o que fazer, alvo (0 a 1), folga, velocidade].
const PASSOS := [
	["A erva", "Encha a cuia de erva até dois terços.", .66, .30, .55],
	["O barranco", "Tape com a mão, deite a cuia e acomode a erva de um lado.", .5, .28, .75],
	["A água morna", "Um pouco de água morna no vão, para a erva inchar.", .38, .24, .85],
	["A bomba", "Tape o bocal e desça a bomba rente ao barranco, até o fundo.", .82, .22, .95],
	["A água quente", "Setenta graus, chiando, sem ferver. Complete sem molhar o topete.", .74, .18, 1.1],
]

var jogo: Node
var dona: Node
var participou := false
var preparo := {}          # dia -> melhor nota da cevadura naquele dia
var concurso := {}         # ano -> nota
var roda := {}             # "dia|nome" -> true
var _c := {}               # cevadura rolando: {passo, t, notas, no, valores, espera}

func iniciar(j: Node, d: Node) -> void:
	jogo = j
	dona = d

func ano() -> int:
	return (int(jogo.dia) - 1) / Calendario.DIAS_ANO + 1

func _nota_preparo() -> float:
	return float(preparo.get(str(jogo.dia), -1.0))

# ---------------------------------------------------------------- a entrada
func abrir(aviso := "") -> void:
	var hud: Node = jogo.hud
	hud._limpar_painel("Festival do Chimarrão")
	hud._texto("A praça cheira a erva nova. Tem palco, tem gaita e tem uma cuia de três metros que ninguém sabe como veio parar aqui.", 15)
	var ja: bool = concurso.has(str(ano()))
	hud._linha_item("pac_tradicional", "Concurso da melhor erva", "Sua nota este ano: %d. %s." % [int(concurso[str(ano())]), MEDALHAS[int(dona.trofeus.get(str(ano()), 0))]] if ja
		else "Os jurados provam a sua erva: qualidade, variedade, preparo e apresentação.", "Já foi" if ja else "Inscrever", func(_l): _escolher_erva()).disabled = ja
	var np := _nota_preparo()
	hud._linha_item("cuia", "Cevar o mate perfeito", "Cinco passos, mão firme. A nota conta na apresentação do concurso." + (" Melhor de hoje: %d." % int(np) if np >= 0 else ""), "Cevar", func(_l): cevar())
	hud._linha_item("ramo_erva", "Roda de mate", "Sente com os vizinhos, ouça uma história e passe a cuia. Faz amizade.", "Sentar", func(_l): _roda(0))
	hud._linha_item("embalagem", "Feira dos produtores", "Venda sua erva 35% acima da caixa de remessa e leve enfeites que só tem aqui.", "Ver a feira", func(_l): feira())
	if aviso != "":
		var l: Label = hud._texto(aviso, 15)
		l.add_theme_color_override("font_color", Color("#ffd98a"))
	hud._botao(jogo.paineis._linha_botoes(), "Fechar", "Fechar (Esc)", func(): hud.fechar_painel())
	hud._centralizar()

# ---------------------------------------------------------------- concurso
func _minhas() -> Array:
	var r := {}
	for v in jogo.mochila:
		if v != null and ItensErva.pronta(v.id):
			r[v.id] = true
	for id in dona.producao.estoque:
		if ItensErva.pronta(id):
			r[id] = true
	var l: Array = r.keys()
	l.sort_custom(func(a, b): return nota_erva(a) > nota_erva(b))
	return l

## Pontos da erva sozinha (até 75): qualidade até 45, variedade até 15 e o cuidado do pacote com marca até 15.
func nota_erva(id: String) -> float:
	return [12.0, 21.0, 30.0, 38.0, 45.0][ItensErva.qualidade(id) - 1] + float(ItensErva.VARIEDADES[ItensErva.variedade(id)].forca) \
		+ (15.0 if Itens.ITENS[id].has("pacote") and dona.marca.dados.criada else (8.0 if Itens.ITENS[id].has("pacote") else 3.0))

func nota(id: String) -> float:
	var np := _nota_preparo()
	return minf(100.0, nota_erva(id) + (np / 4.0 if np >= 0 else 6.0))

func _escolher_erva() -> void:
	var hud: Node = jogo.hud
	hud._limpar_painel("Concurso da melhor erva")
	var l := _minhas()
	if l.is_empty():
		hud._texto("Para concorrer, é preciso uma erva pronta da sua ervateira, na mochila ou no estoque. Os jurados mandam lembranças e dizem que esperam no ano que vem.", 16)
	else:
		hud._texto("Qual erva vai para a mesa dos jurados? Eles ficam com uma amostra.%s" % ("" if _nota_preparo() >= 0 else " Cevar o mate antes melhora a apresentação."), 15)
		for id in l.slice(0, 6):
			hud._linha_item(id, Itens.nome(id), "Até agora: %d de 100 pontos" % int(nota(id)), "Concorrer", func(_x): concorrer(id))
	hud._botao(jogo.paineis._linha_botoes(), "Voltar", "Voltar ao festival", func(): abrir())
	hud._centralizar()

## Classificação deste ano com a nota dada: [[nome, ervateira, nota]], da maior para a menor.
func classificacao(minha: float) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = ano() * 7919
	var l: Array = [["Juca", dona.marca.dados.nome if dona.marca.dados.criada else "Barbaquá do avô", minha]]
	for q in RIVAIS:
		l.append([q[0], q[1], float(q[2]) + r.randf_range(-4.0, 4.0)])
	l.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	return l

func concorrer(id: String) -> void:
	if concurso.has(str(ano())):
		return
	var n := nota(id)
	if jogo.contar(id) > 0:
		jogo.gastar(id, 1)
	elif dona.producao.tem(id) > 0:
		dona.producao.gastar(id, 1)
	else:
		return
	concurso[str(ano())] = n
	participou = true
	var l := classificacao(n)
	var lugar := 0
	for k in l.size():
		if l[k][0] == "Juca":
			lugar = k
	var med := clampi(3 - lugar, 0, 3)
	if med > 0:
		dona.trofeus[str(ano())] = med
		var peca: String = ["", "trofeu_bronze", "trofeu_prata", "trofeu_ouro"][med]
		jogo.decoracao.tem[peca] = int(jogo.decoracao.tem.get(peca, 0)) + 1
	jogo.pilas += PREMIO[med]
	dona.ganhar_rep(REP[med])
	var fitas: Dictionary = jogo.atividades.festas.fitas
	fitas["chimarrao"] = maxi(int(fitas.get("chimarrao", 0)), med)
	if med >= 2:
		jogo.materiais["embalagem"] = int(jogo.materiais.get("embalagem", 0)) + 20
		jogo.hud.atualizar_materiais()
	dona.marca.mudou()   # o selo de ouro no rótulo
	jogo.salvar()
	jogo.cena.rodar(_cena_premio(id, n, l, med), func(): _resultado(l, med))

func _comentario(id: String) -> String:
	var q := ItensErva.qualidade(id)
	return ["Erva honesta, de quem está começando. Tem futuro nesse barbaquá.", "Boa cor, bom cheiro. A secagem ficou no ponto certo.", "Bah! Espuma firme e amargo limpo. Isso é mão de erveiro.",
		"Faz tempo que essa mesa não prova uma erva assim.", "Eu fecho os olhos e estou no erval do seu Olavo, em sessenta e dois."][q - 1]

func _cena_premio(id: String, n: float, l: Array, med: int) -> Array:
	var o: Vector2 = jogo.lugares.INFO["vila"].origem
	var c := o + PALCO
	return [
		{"t": "preto", "a": 1.0, "s": .6}, {"t": "vinheta", "a": .5, "s": 0.0},
		{"t": "por", "quem": "juca", "x": c.x + [0.0, 1.1, -1.1, 0.0][med], "z": c.y + (.28 if med > 0 else 2.6), "f": PI / 2 if med == 0 else -PI / 2, "y": [0.0, .72, .86, 1.06][med]},
		{"t": "camera", "foco": c + Vector2(0, .4), "zoom": 1.7, "s": 0.0}, {"t": "preto", "a": 0.0, "s": .8},
		{"t": "fala", "nome": "Patrão Valdomiro", "texto": "Silêncio na praça, gauchada! Os jurados provaram, conversaram, provaram de novo. E de novo. Só para ter certeza."},
		{"t": "fala", "nome": "Dona Iara, jurada", "texto": "Sobre a %s do Juca: %s" % [Itens.nome(ItensErva.base(id)).to_lower(), _comentario(id)]},
		{"t": "fala", "nome": "Patrão Valdomiro", "texto": "Com %d pontos, em primeiro lugar... %s, da %s!" % [int(l[0][2]), "o Juca" if l[0][0] == "Juca" else str(l[0][0]), l[0][1]]},
		{"t": "gesto", "quem": "juca", "anim": "comemorar"},
		{"t": "fala", "nome": "Patrão Valdomiro", "texto": ["E uma salva de palmas para o Juca, que fez %d pontos na estreia da mesa. Volta ano que vem, tchê!", "E o troféu de bronze vai para o Juca, com %d pontos!", "O troféu de prata é do Juca, com %d pontos! Foi por pouco, hein?",
			"Sobe aqui, Juca! %d pontos, troféu de ouro e a praça inteira querendo um pacote!"][med] % int(n)},
		{"t": "vinheta", "a": 0.0, "s": .5},
	]
const PALCO := Vector2(34.4, 40.3)   # onde festa_cena põe o palco (x, z da Vila)

func _resultado(l: Array, med: int) -> void:
	Som.tocar("comemorar" if med > 0 else "moeda")
	var t := ""
	for k in l.size():
		t += "%dº  %s, %s: %d pontos\n" % [k + 1, l[k][0], l[k][1], int(l[k][2])]
	t += "\n+%d pilas e +%d de reputação." % [PREMIO[med], REP[med]]
	if med > 0:
		t += " O troféu de %s já está na mesa do mate da ervateira, e uma cópia foi para a decoração (V)." % MEDALHAS[med].to_lower()
	if med >= 2:
		t += " Ganhou também 20 embalagens da gráfica da cooperativa."
	if med == 3:
		t += " E o rótulo da sua marca agora leva o selo de ouro do festival."
	jogo.hud.perguntar("Resultado do concurso", t, [["Que dia!", func(): dona.missoes.conferir()]])

func ouro() -> bool:
	return dona.trofeus.values().any(func(m): return int(m) == 3)

# ---------------------------------------------------------------- roda de mate
func _roda(k: int) -> void:
	var gente: Array = RODA.duplicate()
	var r := RandomNumberGenerator.new()
	r.seed = int(jogo.dia) * 31
	for i in range(gente.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x = gente[i]
		gente[i] = gente[j]
		gente[j] = x
	if k >= 4:
		participou_da_roda()
		return
	var p: Array = gente[k]
	var ch := "%d|%s" % [int(jogo.dia), p[1]]
	var extra := ""
	if not roda.has(ch):
		roda[ch] = true
		var pe: Dictionary = jogo.amizade.pessoa(p[1])
		if not pe.is_empty():
			for a in jogo.amizade._somar(pe.id, 12):
				jogo.hud.aviso(a)
			extra = "\n\n(A amizade cresceu na roda.)"
		jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + 6.0)
	jogo.paineis.conversa(p[0], p[1], p[2] + extra, [["Passar a cuia", func(): _roda(k + 1)], ["Levantar da roda", func(): abrir()]])

func participou_da_roda() -> void:
	jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + 10.0)
	abrir("A cuia roncou e deu a volta inteira. O Juca levantou mais leve do que sentou.")

# ---------------------------------------------------------------- feira
func feira(aviso := "") -> void:
	var hud: Node = jogo.hud
	hud._limpar_painel("Feira dos produtores")
	hud._botoes_preco.clear()
	hud._texto("Você tem %d pilas." % jogo.pilas, 15)
	for id in _minhas().slice(0, 6):
		var tem: int = jogo.contar(id) + dona.producao.tem(id)
		var preco := int(round(float(Itens.ITENS[id].venda) * 1.35))
		hud._linha_item(id, Itens.nome(id), "%d pilas cada · você tem %d" % [preco, tem], "Vender 5" if tem > 5 else "Vender", func(_l):
			var n := mini(5, tem)
			var da_mochila := mini(n, jogo.contar(id))
			if da_mochila > 0:
				jogo.gastar(id, da_mochila)
			dona.producao.gastar(id, n - da_mochila)
			jogo.pilas += preco * n
			dona.vendeu(id, n)
			Som.tocar("moeda")
			feira("Vendeu %d por %d pilas." % [n, preco * n]))
	for d in FEIRA_DECOR:
		var c: Dictionary = jogo.decoracao.CATALOGO[d]
		hud._linha_item("decor_" + d, c.nome, "Só na feira do festival. Você tem %d." % jogo.decoracao.quantas(d), "Comprar", func(_l):
			feira(jogo.decoracao.comprar(d)), int(c.preco))
	hud._atualizar_precos()
	if aviso != "":
		var l: Label = hud._texto(aviso, 15)
		l.add_theme_color_override("font_color", Color("#ffd98a"))
	hud._botao(jogo.paineis._linha_botoes(), "Voltar", "Voltar ao festival", func(): abrir())
	hud._centralizar()

# ---------------------------------------------------------------- a cevadura
func cevar() -> void:
	var hud: Node = jogo.hud
	hud._limpar_painel("Cevar o mate perfeito")
	_c = {"passo": 0, "t": 0.0, "notas": [], "valores": [], "espera": 0.0, "recado": ""}
	var no := Control.new()
	no.custom_minimum_size = Vector2(minf(W, hud.raiz.size.x - 70.0), H)
	no.mouse_filter = Control.MOUSE_FILTER_STOP
	no.draw.connect(_desenhar)
	no.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			firmar())
	hud.p_corpo.add_child(no)
	_c.no = no
	hud._botao(jogo.paineis._linha_botoes(), "Desistir", "Voltar ao festival", func():
		_c = {}
		abrir())
	hud._centralizar()

func _marca_agora() -> float:
	var p: Array = PASSOS[_c.passo]
	var x := fposmod(float(_c.t) * float(p[4]), 2.0)
	return x if x <= 1.0 else 2.0 - x

## Para a marca neste passo (F, Espaço ou clique).
func firmar(valor := -1.0) -> void:
	if _c.is_empty() or float(_c.espera) > 0 or int(_c.passo) >= PASSOS.size():
		return
	var p: Array = PASSOS[_c.passo]
	var v := valor if valor >= 0 else _marca_agora()
	var n := clampf(1.0 - maxf(0.0, absf(v - float(p[2])) - .03) / float(p[3]), 0.0, 1.0) * 100.0
	_c.notas.append(n)
	_c.valores.append(v)
	_c.recado = "Perfeito!" if n >= 92 else ("Muito bem." if n >= 70 else ("Dá para o gasto." if n >= 40 else "Passou do ponto."))
	_c.espera = 1.0
	Som.tocar("mate" if n >= 70 else "clique", -6.0)

func nota_da_cevadura() -> float:
	var s := 0.0
	for n in _c.notas:
		s += float(n)
	return s / PASSOS.size()

func _process(dt: float) -> void:
	if _c.is_empty():
		return
	if not is_instance_valid(_c.get("no")) or not (_c.no as Control).is_inside_tree() or not jogo.hud.painel_aberto:
		_c = {}
		return
	_c.t += dt
	if float(_c.espera) > 0:
		_c.espera = float(_c.espera) - dt
		if float(_c.espera) <= 0:
			_c.passo = int(_c.passo) + 1
			_c.t = 0.0
			if int(_c.passo) >= PASSOS.size():
				_fim_cevadura()
				return
	(_c.no as Control).queue_redraw()

func _input(ev: InputEvent) -> void:
	if _c.is_empty() or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	if ev.physical_keycode in [KEY_SPACE, KEY_F, KEY_ENTER]:
		firmar()
		get_viewport().set_input_as_handled()

func _fim_cevadura() -> void:
	var n := nota_da_cevadura()
	_c = {}
	participou = true
	var ch := str(jogo.dia)
	var primeira := not preparo.has(ch)
	preparo[ch] = maxf(float(preparo.get(ch, 0.0)), n)
	var fitas: Dictionary = jogo.atividades.festas.fitas
	if not fitas.has("chimarrao"):
		fitas["chimarrao"] = 0
	jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + 15.0)
	var pago := 0
	if primeira:
		pago = 40 + int(n * 1.2)
		jogo.pilas += pago
	abrir("Nota %d: %s%s" % [int(n), "mate de cartaz de festa! " if n >= 88 else ("a bomba nem entupiu. " if n >= 60 else "um mate com personalidade. "), "+%d pilas." % pago if pago > 0 else ""])

func _txt(c: Control, p: Vector2, s: String, tam: int, cor: Color, larg := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, negrito := false) -> void:
	c.draw_string(jogo.hud.fonte_b if negrito else jogo.hud.fonte, p, s, al, larg, jogo.hud._tam(tam), cor)

## A cuia em corte: erva, barranco, água, bomba e vapor conforme os passos já feitos (e o passo de agora ao vivo).
func _desenhar() -> void:
	var c: Control = _c.no
	var k := int(_c.passo)
	var larg := c.size.x
	c.draw_style_box(dona.painel._estilo(Color("#15291d"), Color("#2f5640"), 14), Rect2(Vector2.ZERO, c.size))
	if k >= PASSOS.size():
		return
	var p: Array = PASSOS[k]
	var creme: Color = jogo.hud.CREME
	_txt(c, Vector2(0, 30), "%d de %d · %s" % [k + 1, PASSOS.size(), p[0]], 19, jogo.hud.OURO, larg, HORIZONTAL_ALIGNMENT_CENTER, true)
	_txt(c, Vector2(0, 52), p[1], 15, creme, larg, HORIZONTAL_ALIGNMENT_CENTER)
	var val := func(i: int) -> float:   # valor do passo i: o que ficou, o de agora ou nada
		if i < _c.valores.size():
			return float(_c.valores[i])
		return _marca_agora() if i == k else 0.0
	var ervas: float = val.call(0)
	var barranco: float = val.call(1)
	var morna: float = val.call(2)
	var bomba: float = val.call(3)
	var quente: float = val.call(4)
	# --- cuia
	var o := Vector2(larg * .36, 272)
	var raio := 82.0
	var giro := 0.0
	if k == 1:
		giro = -.75 * barranco
	c.draw_set_transform(o, giro)
	var fora := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 33:
		var a := lerpf(-.42, PI + .42, i / 32.0)
		var pt := Vector2(cos(a) * raio * 1.02, sin(a) * raio * .92 - 40.0)
		fora.append(pt)
		dentro.append(Vector2(cos(a) * (raio - 9.0), sin(a) * (raio * .92 - 9.0) - 40.0))
	c.draw_colored_polygon(fora, Color("#8a5a2f"))
	c.draw_colored_polygon(dentro, Color("#2a1a10"))
	var fundo := raio * .92 - 49.0          # y do fundo por dentro
	var boca: float = dentro[0].y            # y da borda
	var meia := func(y: float) -> float:     # meia largura por dentro na altura y
		var q := clampf((y + 40.0) / (raio * .92 - 9.0), -1.0, 1.0)
		return (raio - 9.0) * sqrt(maxf(0.0, 1.0 - q * q))
	# água no vão da direita (morna e depois quente)
	var topo := lerpf(fundo, boca, ervas)
	var feito_b: bool = k > 1 or _c.valores.size() > 1
	var agua := 0.0
	if k >= 2:
		agua = morna * .55
	if k >= 4:
		agua = maxf(agua, quente)
	if agua > 0.02:
		var ya := lerpf(fundo, boca + 2.0, agua)
		_faixa(c, meia, ya, fundo, func(_y): return -9999.0, func(_y): return 9999.0, Color("#9fc36a", .92) if k >= 4 else Color("#86a86a", .8))
	# erva: reta no começo; com o barranco, sobe à esquerda e desce à direita
	var inc := barranco if feito_b else 0.0
	var q2 := clampf(1.0 - absf(inc - .5) * 1.4, .2, 1.0) if feito_b else 0.0
	if ervas > .02:
		var pts := PackedVector2Array()
		var n := 22
		for i in n + 1:
			var x := lerpf(-1.0, 1.0, i / float(n))
			var y := topo
			if feito_b:
				y = topo - 26.0 * q2 * (1.0 - smoothstep(-.35, .35, x)) + (fundo - topo) * .8 * q2 * smoothstep(-.1, .55, x)
			y = clampf(y, boca - 12.0, fundo)
			pts.append(Vector2(x * minf(float(meia.call(maxf(y, boca))), raio - 9.0), y + sin(i * 2.1) * 1.4))
		for i in range(n, -1, -1):
			var x := lerpf(-1.0, 1.0, i / float(n))
			var a := acos(clampf(x, -1, 1))
			pts.append(Vector2(cos(a) * (raio - 9.5), sin(a) * (raio * .92 - 9.5) - 40.0))
		if Geometry2D.triangulate_polygon(pts).size() > 0:
			c.draw_colored_polygon(pts, Color("#6f9a35"))
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in 70:
			var x := r.randf_range(-.9, .9)
			var ty := topo
			if feito_b:
				ty = topo - 26.0 * q2 * (1.0 - smoothstep(-.35, .35, x)) + (fundo - topo) * .8 * q2 * smoothstep(-.1, .55, x)
			var y := r.randf_range(ty + 4.0, fundo)
			if ty + 4.0 < fundo and absf(x * (raio - 14.0)) < float(meia.call(y)) - 3.0:
				c.draw_rect(Rect2(x * (raio - 14.0), y, r.randf_range(3, 7), 2), Color("#4f7a2a") if i % 3 != 0 else Color("#a4cc59"))
	# bomba
	if k >= 3:
		var desce := bomba
		var pe := Vector2(18.0, lerpf(boca - 40.0, fundo - 5.0, desce))
		var cima := pe + Vector2(50.0, -132.0)
		c.draw_line(pe, cima, Color("#aeb6bd"), 7.0, true)
		c.draw_line(pe + Vector2(-1.5, 0), cima + Vector2(-1.5, 0), Color("#eef2f5"), 2.0, true)
		c.draw_circle(pe, 10.0, Color("#cfd6dd"))
		c.draw_line(cima - Vector2(9, -23), cima, Color("#e2b23c"), 8.0, true)
	c.draw_polyline(fora, Color("#5a3718"), 4.0, true)
	c.draw_line(fora[0], dentro[0], Color("#cfd6dd"), 7.0, true)
	c.draw_line(fora[32], dentro[32], Color("#cfd6dd"), 7.0, true)
	c.draw_set_transform(Vector2.ZERO)
	if k >= 4:   # vapor
		for i in 3:
			var base := o + Vector2(12 + i * 16, boca - 8)
			var v := PackedVector2Array()
			for j in 12:
				v.append(base + Vector2(sin(j * .8 + _c.t * 3.0 + i) * 5.0, -j * 6.0))
			c.draw_polyline(v, Color(1, 1, 1, .22), 4.0, true)
	# --- régua à direita, com a faixa certa em verde
	var bx := larg * .76
	var by := 84.0
	var bh := 200.0
	c.draw_style_box(dona.painel._estilo(Color(0, 0, 0, .45), Color(1, 1, 1, .15), 10), Rect2(bx, by, 34, bh))
	var a0 := float(p[2]) - float(p[3]) * .3 - .03
	var a1 := float(p[2]) + float(p[3]) * .3 + .03
	c.draw_rect(Rect2(bx + 3, by + bh * (1.0 - minf(a1, 1.0)), 28, bh * (minf(a1, 1.0) - a0)), Color("#6fae3f"))
	c.draw_rect(Rect2(bx + 3, by + bh * (1.0 - float(p[2]) - .03), 28, bh * .06), Color("#d8f08a"))
	var m: float = val.call(k)
	var y := by + bh * (1.0 - m)
	c.draw_colored_polygon(PackedVector2Array([Vector2(bx - 14, y - 9), Vector2(bx + 2, y), Vector2(bx - 14, y + 9)]), jogo.hud.OURO)
	c.draw_line(Vector2(bx, y), Vector2(bx + 34, y), Color.WHITE, 3.0)
	if float(_c.espera) > 0:
		_txt(c, Vector2(larg * .5, 312), _c.recado, 20, jogo.hud.OURO, larg * .5 - 10, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		_txt(c, Vector2(larg * .5, 312), "F, Espaço ou clique", 15, Color(creme, .8), larg * .5 - 10, HORIZONTAL_ALIGNMENT_CENTER)

func _faixa(c: Control, meia: Callable, y0: float, y1: float, esq: Callable, dir: Callable, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var y := lerpf(y0, y1, i / 12.0)
		pts.append(Vector2(minf(float(meia.call(y)), float(dir.call(y))), y))
	for i in range(12, -1, -1):
		var y := lerpf(y0, y1, i / 12.0)
		pts.append(Vector2(maxf(-float(meia.call(y)), float(esq.call(y))), y))
	if y1 - y0 > 2.0 and Geometry2D.triangulate_polygon(pts).size() > 0:
		c.draw_colored_polygon(pts, cor)

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	return {"participou": participou, "preparo": preparo, "concurso": concurso, "roda": roda.keys().slice(-24)}

func restaurar(d: Dictionary) -> void:
	participou = d.get("participou") == true
	preparo = {}
	concurso = {}
	roda = {}
	for par in [["preparo", preparo], ["concurso", concurso]]:
		if d.get(par[0]) is Dictionary:
			for k in d[par[0]]:
				if d[par[0]][k] is int or d[par[0]][k] is float:
					par[1][str(k)] = float(d[par[0]][k])
	if d.get("roda") is Array:
		for k in d.roda:
			roda[str(k)] = true
