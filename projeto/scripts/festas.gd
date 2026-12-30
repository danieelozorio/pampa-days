extends Node
## Festas do ano: 3 por estação (a primavera termina com o Natal e a virada do ano), cada uma
## com um jogo para participar: corrida de saco, natação, guerra de tomate, corrida de cavalos,
## pinhão, rodeio de laço, concurso do churrasco, fandango, torneio de pesca, chula, ceia de
## Natal (amigo secreto) e fogos da virada. O Juca vai até o "Largada das festas" do lugar
## (aparece em lugares.gd) e participa; o prêmio vem pela medalha. Estado: fitas e tentativas (salvar.gd).
## Janela e regras ficam em FESTAS; os seis jogos (corrida, alvo, pegar, barra, ritmo, presentes) abaixo.

var jogo: Node
var hud: CanvasLayer
var fitas := {}        # id -> melhor medalha já ganha (0 participou, 1 bronze, 2 prata, 3 ouro)
var _tent_dia := 0     # dia das tentativas guardadas
var _tent := {}        # id -> tentativas feitas hoje
var _pago := {}        # id -> pilas já pagos hoje (a 2ª tentativa só paga a diferença)
var g := {}            # o jogo que está rolando

const MUNDO := preload("res://scripts/festa_mundo.gd")
const CENAS := preload("res://scripts/festa_cenas.gd")   # cenários dos outros dez jogos
const TENTATIVAS := 2
const TEMPO_PRESENTE := 30.0   # segundos para escolher cada presente
const TEMPO_ARMADA := 12.0     # segundos para soltar o laço
const MEDALHAS := ["Participação", "Bronze", "Prata", "Ouro"]
const PREMIO := [20, 50, 100, 160]
const NOTA_MEDALHA := [30.0, 55.0, 80.0]   # a partir de que nota vale bronze, prata, ouro
const W := 640.0
const H := 340.0

## est: estação (0 verão ... 3 primavera); dia: dia da estação; h: abre e fecha (depois da meia-noite conta 24+).
const FESTAS := [
	{"id": "saco", "nome": "Corrida de saco", "est": 0, "dia": 7, "lugar": "vila", "onde": "na praça da Vila", "h": [14, 20], "jogo": "corrida", "modo": "saco",
		"regra": "Aperte ← e → um depois do outro (ou A e D, ou clique) para pular de saco até a linha. Quem repete a mesma tecla não anda.",
		"riv": ["Piazinho", "Vô Zeca", "Dona Neusa"], "vel": [11.0, 13.5, 15.5]},
	{"id": "natacao", "nome": "Torneio de natação", "est": 0, "dia": 14, "lugar": "lagoa", "onde": "na Lagoa", "h": [14, 19], "jogo": "corrida", "modo": "natacao",
		"regra": "Braçadas: ← e → um depois do outro. A barra de fôlego cai: aperte Espaço (ou F) para respirar, mas respirar custa meio segundo parado.",
		"riv": ["Seu Lauro Filho", "Enfermeira Cléo", "Guarda Moacir"], "vel": [10.0, 12.0, 14.0]},
	{"id": "tomate", "nome": "Guerra de tomate", "est": 0, "dia": 21, "lugar": "vila", "onde": "na praça da Vila", "h": [15, 20], "jogo": "alvo",
		"regra": "3 contra 3! Mexa-se com ← e → (ou A e D) e jogue tomate com Espaço (ou F, ou clique) no time do Tio Nestor. Os barris seguram qualquer tomate: se esconda atrás de um para não levar, mas saia de lado para poder acertar.",
		"riv": ["Tio Nestor"]},
	{"id": "cavalo", "nome": "Corrida de cavalos", "est": 1, "dia": 7, "lugar": "ctg", "onde": "no CTG", "h": [14, 19], "jogo": "corrida", "modo": "galope",
		"regra": "Cada toque de Espaço (ou F, ou clique) é uma esporeada. Cavalo cansado empaca: poupe a barra de energia e arranque no fim.",
		"riv": ["Patrão Valdomiro", "Laurindo", "Anita"], "vel": [8.5, 10.0, 11.0]},
	{"id": "pinhao", "nome": "Festa do pinhão", "est": 1, "dia": 14, "lugar": "mata", "onde": "na Mata da Cascata", "h": [14, 19], "jogo": "pegar",
		"regra": "Pegue na cesta os pinhões que caem: ← e → (ou o mouse). Cuidado com os ouriços das araucárias, que furam a cesta!",
		"riv": []},
	{"id": "rodeio", "nome": "Rodeio de laço", "est": 1, "dia": 21, "lugar": "ctg", "onde": "no CTG", "h": [14, 19], "jogo": "barra", "modo": "vaivem",
		"regra": "Cinco armadas, cada uma mais rápida e com o verde mais estreito. Solte o laço com Espaço, F ou clique quando a marca passar no verde.",
		"riv": []},
	{"id": "churrasco", "nome": "Concurso do churrasco", "est": 2, "dia": 7, "lugar": "ctg", "onde": "no CTG", "h": [12, 19], "jogo": "barra", "modo": "esquenta",
		"regra": "Três espetos. A carne vai do cru ao queimado e o fogo oscila. Tire do fogo (Espaço, F ou clique) quando estiver no ponto, a faixa verde.",
		"riv": []},
	{"id": "fandango", "nome": "Fandango da gaita", "est": 2, "dia": 14, "lugar": "vila", "onde": "no coreto da Vila", "h": [18, 24], "jogo": "ritmo", "modo": "fandango",
		"regra": "O Tio Nestor puxa a gaita. Quando a bolinha chegar na linha, aperte a tecla da coluna: ←  ↓  ↑  → (ou A S W D, ou clique na coluna).",
		"riv": []},
	{"id": "pesca", "nome": "Torneio de pesca", "est": 2, "dia": 21, "lugar": "lagoa", "onde": "na Lagoa", "h": [7, 18], "jogo": "barra", "modo": "reacao",
		"regra": "Cinco peixes. Espere a boia afundar e só então puxe (Espaço, F ou clique). Puxar cedo espanta o peixe; puxar tarde, ele escapa.",
		"riv": []},
	{"id": "chimarrao", "nome": "Festival do Chimarrão", "est": 3, "dia": 10, "lugar": "vila", "onde": "na praça da Vila", "h": [10, 20], "jogo": "chimarrao",
		"regra": "Concurso da melhor erva, cevadura, roda de mate e feira dos produtores (ervateira/festival_chimarrao.gd).",
		"riv": []},
	{"id": "chula", "nome": "Semana Farroupilha: chula", "est": 3, "dia": 20, "lugar": "ctg", "onde": "no CTG", "h": [18, 24], "jogo": "ritmo", "modo": "chula",
		"regra": "Vinte de setembro! A chula é rápida: bata o pé na coluna certa quando a bolinha chegar na linha. ←  ↓  ↑  → (ou A S W D).",
		"riv": []},
	{"id": "natal", "nome": "Ceia de Natal", "est": 3, "dia": 25, "lugar": "vila", "onde": "na praça da Vila", "h": [18, 24], "jogo": "presentes",
		"regra": "Amigo secreto da Vila: você tirou três vizinhos. Escolha o presente que combina com cada um, pelas pistas.",
		"riv": []},
	{"id": "virada", "nome": "Virada do ano", "est": 3, "dia": 28, "lugar": "lagoa", "onde": "na beira da Lagoa", "h": [21, 27], "jogo": "ritmo", "modo": "fogos",
		"regra": "Todo mundo na beira da lagoa esperando a meia-noite! Acenda cada fogo quando o rojão chegar na linha: ←  ↑  → (ou A W D, ou clique).",
		"riv": []},
]

## Ritmo: colunas, quantas notas, intervalo entre elas, tempo de queda e as teclas de cada coluna.
const RITMOS := {
	"fandango": {"col": 4, "n": 26, "iv": .62, "queda": 1.6, "cores": ["#d9534f", "#f0ad4e", "#5cb85c", "#5bc0de"]},
	"chula": {"col": 4, "n": 36, "iv": .46, "queda": 1.3, "cores": ["#d9534f", "#f0ad4e", "#5cb85c", "#5bc0de"]},
	"fogos": {"col": 3, "n": 22, "iv": .7, "queda": 1.5, "cores": ["#ff5c8a", "#ffd23f", "#5ce1e6"]},
}
const TECLAS_COL := {4: ["esq", "baixo", "cima", "dir"], 3: ["esq", "cima", "dir"]}

## Amigo secreto do Natal: o vizinho tirado, a pista, o presente certo e dois errados.
const PRESENTES := [
	{"quem": "Vô Zeca", "pista": "Não larga o mate: a cuia dele está rachada de velha.", "certo": "Uma cuia de porongo nova", "erro": ["Um relógio de pulso", "Uma bola de futebol"]},
	{"quem": "Dona Neusa", "pista": "Faz pão e cuca de madrugada e vive atrás do avental.", "certo": "Um avental bordado", "erro": ["Uma gaita de boca", "Um laço de couro"]},
	{"quem": "Tio Nestor", "pista": "Toca todo sábado no CTG e o fole está remendado.", "certo": "Um fole novo para a gaita", "erro": ["Uma vara de pescar", "Um pote de erva-mate"]},
	{"quem": "Seu Ataliba", "pista": "Tem o bolicho cheio de coisa, mas não acerta uma conta de cabeça.", "certo": "Uma caderneta de contas", "erro": ["Um apito de guarda", "Um vaso de samambaia"]},
	{"quem": "Professora Marlene", "pista": "Ensina o Rio Grande inteiro às crianças e vive atrás de histórias.", "certo": "Um livro de causos gaúchos", "erro": ["Um par de esporas", "Uma lata de graxa"]},
	{"quem": "Piazinho", "pista": "Tem oito anos, quer ser peão e só pensa em cavalo.", "certo": "Um cavalinho de pau", "erro": ["Um par de óculos", "Um saco de cimento"]},
]

const COR_MEDALHA := [Color("#b8a58a"), Color("#c98a4b"), Color("#cfd6dd"), Color("#ffd36b")]

func iniciar(j: Node) -> void:
	jogo = j
	hud = j.hud

# ---------------------------------------------------------------- calendário
## A festa daquele dia ({} se não tem).
static func de_dia(dia: int) -> Dictionary:
	var e := Calendario.estacao_idx(dia)
	var d := Calendario.dia_estacao(dia)
	for f in FESTAS:
		if int(f.est) == e and int(f.dia) == d:
			return f
	return {}

## A próxima festa a partir de hoje (inclusive): {"f": festa, "dia": n}.
static func proxima(dia: int) -> Dictionary:
	for i in Calendario.DIAS_ANO:
		var f := de_dia(dia + i)
		if not f.is_empty():
			return {"f": f, "dia": dia + i}
	return {}

static func nome_dia(dia: int) -> String:
	return "%s, dia %d (%s)" % [Calendario.estacao(dia), Calendario.dia_estacao(dia), Calendario.semana(dia).to_lower()]

func _h24() -> float:
	return jogo.atividades._h24()

static func hora_txt(h: float) -> String:
	return "%dh" % (int(h) % 24)

## Onde fica a "Largada das festas" de cada lugar (x, z do mapa do lugar; lugares.gd põe no mapa).
func ponto(id: String) -> Dictionary:
	const P := {"vila": [34.6, 33.2], "ctg": [30.0, 31.2], "mata": [35.0, 50.0], "lagoa": [36.5, 21.6]}
	if not P.has(id):
		return {}
	var p: Array = P[id]
	return {"nome": "Largada das festas", "x": p[0], "z": p[1], "raio": 2.4, "acao": "festa", "marco": [p[0], p[1], 2.6],
		"desc": "Onde a vizinhança se junta nos dias de festa: faixa, bandeirinhas e prêmio para quem participa.", "jogo": "Ver a festa (F)"}

## Tem festa de hoje aberta neste lugar agora (a seta amarela aparece).
func ativa_aqui() -> bool:
	var f := de_dia(jogo.dia)
	if f.is_empty() or f.lugar != jogo.lugares.ativo:
		return false
	return _h24() < float(f.h[1])

## Linhas do resumo da manhã: festa de hoje e aviso de 2 dias antes.
func linhas_manha() -> Array:
	var r: Array = []
	var f := de_dia(jogo.dia)
	if not f.is_empty():
		r.append("Hoje tem festa! %s, %s, a partir das %s. Participe e leve prêmio." % [f.nome, f.onde, hora_txt(f.h[0])])
	else:
		var p := proxima(jogo.dia)
		if not p.is_empty() and int(p.dia) - int(jogo.dia) <= 2:
			r.append("Festa chegando: %s %s, daqui a %d dia%s." % [p.f.nome, p.f.onde, int(p.dia) - int(jogo.dia), "" if int(p.dia) - int(jogo.dia) == 1 else "s"])
	return r

func ao_chegar(id: String) -> void:
	var f := de_dia(jogo.dia)
	if not f.is_empty() and f.lugar == id:
		jogo.hud.aviso("Dia de festa: %s! Procure a seta amarela (a partir das %s)." % [f.nome, hora_txt(f.h[0])])

func _tentativas(id: String) -> int:
	if _tent_dia != jogo.dia:
		_tent_dia = jogo.dia
		_tent.clear()
		_pago.clear()
	return int(_tent.get(id, 0))

# ---------------------------------------------------------------- a largada
func abrir() -> void:
	var f := de_dia(jogo.dia)
	var h := _h24()
	if f.is_empty() or f.lugar != jogo.lugares.ativo:
		_info(f)
	elif h < float(f.h[0]):
		jogo.hud.aviso("%s começa às %s. O povo ainda está chegando." % [f.nome, hora_txt(f.h[0])])
	elif h >= float(f.h[1]):
		jogo.hud.aviso("A festa acabou por hoje. Só sobrou serpentina no chão.")
	else:
		_intro(f)

func _info(f: Dictionary) -> void:
	var t := ""
	if not f.is_empty():
		t += "Hoje tem %s, %s, a partir das %s.\n\n" % [f.nome, f.onde, hora_txt(f.h[0])]
	else:
		t += "Hoje não tem festa por aqui.\n\n"
	var p := proxima(jogo.dia + (1 if not f.is_empty() else 0))
	if not p.is_empty():
		t += "Próxima: %s, %s. %s, a partir das %s.\n\n" % [p.f.nome, p.f.onde, nome_dia(p.dia), hora_txt(p.f.h[0])]
	var ouros := 0
	for k in fitas:
		ouros += 1 if int(fitas[k]) == 3 else 0
	t += "Fitas: %d de %d festas. Ouros: %d." % [fitas.size(), FESTAS.size(), ouros]
	hud.perguntar("Festas do ano", t, [["Fechar", func(): pass]])

func _intro(f: Dictionary) -> void:
	if f.jogo == "chimarrao":   # tem painel próprio, com várias coisas para fazer
		jogo.ervateira.festival.abrir()
		return
	var n := _tentativas(f.id)
	hud._limpar_painel(f.nome)
	hud._texto(String(f.regra), 16)
	var m: String = "Sem fita ainda." if not fitas.has(f.id) else "Sua melhor fita: %s." % MEDALHAS[int(fitas[f.id])]
	hud._texto("%s Prêmio: %d pilas (participação) até %d (ouro). Tentativas hoje: %d de %d." % [m, PREMIO[0], PREMIO[3], n, TENTATIVAS], 14)
	var luto: String = jogo.historia.luto_festa(f.id)
	if luto != "":
		hud._texto(luto, 14)
	var hb: Container = jogo.paineis._linha_botoes()
	if n < TENTATIVAS:
		hud._botao(hb, "Participar", "Entrar na festa", func(): _comecar(f))
	hud._botao(hb, "Agora não", "Voltar", func(): hud.fechar_painel())
	jogo.paineis._embaixo()

# ---------------------------------------------------------------- o jogo rolando
func _comecar(f: Dictionary) -> void:
	if f.jogo == "chimarrao":
		jogo.ervateira.festival.abrir()
		return
	_tentativas(f.id)
	_tent[f.id] = int(_tent.get(f.id, 0)) + 1
	hud._limpar_painel(f.nome)
	var txt: Label = hud._texto("", 18)
	txt.custom_minimum_size.x = W
	g = {"f": f, "t": 0.0, "fase": "contagem", "txt": txt, "no": null, "nota": -1.0, "fx": []}
	# todo jogo é uma cena 3D em tela quase cheia, sem o painel de madeira em volta;
	# em cima vai só a interface leve (título, tempo, pontos e as teclas)
	hud.painel.visible = false
	var tela := Control.new()
	hud.raiz.add_child(tela)
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.offset_left = 20; tela.offset_top = 20; tela.offset_right = -20; tela.offset_bottom = -20
	var mundo := MUNDO.new()
	tela.add_child(mundo)
	g.mundo = mundo
	g.tela = tela
	g.m3 = {}
	_montar_3d(f, tela, mundo)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	tela.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(_desenhar)
	c.gui_input.connect(_mouse)
	g.no = c
	var b := Button.new()
	b.text = "Desistir (Esc)"
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = -170; b.offset_top = -50; b.offset_right = -12; b.offset_bottom = -12
	b.pressed.connect(func(): _desistir())
	tela.add_child(b)
	if f.jogo == "presentes":
		g.fase = "jogando"
		_ini_presentes()
	else:
		_ini_jogo(f)

func _ini_jogo(f: Dictionary) -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	match f.jogo:
		"corrida":
			g.pos = [0.0, 0.0, 0.0, 0.0]
			g.esp = 0           # próxima tecla da braçada: 0 esquerda, 1 direita
			g.folego = 1.0
			g.pausa = 0.0
			g.est = 1.0
			g.chegou = []
			g.txt.text = "Largada! Pronto..."
		"alvo":
			g.px = W / 2; g.ox = W / 2; g.dir = 1.0; g.tom = []; g.cool = 0.0; g.joga = 1.2; g.acertos = 0; g.levou = 0; g.dur = 24.0; g.flash = 0.0
			# 3 contra 3: o jogador e dois aliados do lado de cá, o Tio Nestor e dois amigos do lado de lá; três barris de cada lado
			g.barA = BARRIS_A.duplicate()
			g.barB = BARRIS_B.duplicate()
			g.alia = [_ator_tomate(W * .22, 0.6), _ator_tomate(W * .78, 1.1)]
			g.inim = [_ator_tomate(W * .5, .5), _ator_tomate(W * .2, 1.0), _ator_tomate(W * .8, 1.5)]
			g.pt_a = 0; g.pt_b = 0; g.escondido = false
			g.txt.text = "Tomates!"
		"pegar":
			g.cx = W / 2; g.itens = []; g.next = .6; g.pts = 0; g.furou = 0; g.dur = 24.0; g.flash = 0.0
			g.txt.text = "Pinhões!"
		"barra":
			g.rodada = 0; g.acertos = 0.0; g.espera = 0.0; g.fim_rodada = 0.0; g.marcas = []; g.pos = 0.0; g.alvo = .5; g.larg = .2; g.vel = .6; g.estado = ""
			var n: int = 3 if f.modo == "esquenta" else 5
			g.n = n
			_armar_barra(r)
		"ritmo":
			var c: Dictionary = RITMOS[f.modo]
			var notas: Array = []
			var ult := -1
			var rep := 0
			for i in int(c.n):
				var l := r.randi_range(0, int(c.col) - 1)
				if l == ult:
					rep += 1
					if rep >= 2:
						l = (l + 1 + r.randi_range(0, int(c.col) - 2)) % int(c.col)
						rep = 0
				else:
					rep = 0
				ult = l
				notas.append({"t": 2.2 + i * float(c.iv), "l": l, "e": 0})
			g.notas = notas; g.soma = 0.0; g.fim_t = 2.2 + int(c.n) * float(c.iv) + 1.0
			g.txt.text = "Prepare os dedos..."

func _tecla(k: String) -> void:
	if g.is_empty() or g.fase != "jogando":
		return
	match g.f.jogo:
		"corrida":
			_tecla_corrida(k)
		"alvo":
			if k == "acao" and float(g.cool) <= 0.0:
				g.cool = .45
				g.tom.append({"x": g.px, "y": H - 70.0, "vx": 0.0, "vy": -500.0, "meu": true, "id": _novo_id()})
				jogo._acao("jogar", "")
				_ev("jogou_meu")
		"barra":
			if k == "acao":
				_soltar_barra()
		"ritmo":
			var cols: Array = TECLAS_COL[int(RITMOS[g.f.modo].col)]
			if k in cols:
				_bater(cols.find(k))

func _tecla_corrida(k: String) -> void:
	if float(g.pos[0]) >= 100.0:
		return
	match g.f.modo:
		"saco", "natacao":
			if k == "acao" and g.f.modo == "natacao":
				g.folego = 1.0
				g.pausa = .5
			elif (k == "esq" and int(g.esp) == 0) or (k == "dir" and int(g.esp) == 1):
				if float(g.pausa) <= 0.0 and (g.f.modo == "saco" or float(g.folego) > 0.0):
					g.pos[0] += 2.6 if g.f.modo == "saco" else 2.4
					g.esp = 1 - int(g.esp)
		"galope":
			if k == "acao" or k == "cima":
				if float(g.est) >= .15:
					g.pos[0] += 2.6 * (.25 + float(g.est) * .9)
					g.est -= .06
				else:
					g.pos[0] += .15   # cavalo cansado só trota
					g.est = maxf(0.0, float(g.est) - .03)

## Clique: vale como a tecla que está esperando.
func _mouse(ev: InputEvent) -> void:
	if g.is_empty():
		return
	if ev is InputEventMouseMotion and g.f.jogo == "pegar":
		g.cx = clampf((ev as InputEventMouseMotion).position.x / _tam(g.no).x * W, 35, W - 35)
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		match g.f.jogo:
			"corrida":
				if g.f.modo == "galope":
					_tecla("acao")
				else:
					_tecla("esq" if int(g.esp) == 0 else "dir")
			"ritmo":
				var col := int(RITMOS[g.f.modo].col)
				var pr: Rect2 = g.get("pista", Rect2(0, 0, W, H))
				var l := clampi(int(((ev as InputEventMouseButton).position.x - pr.position.x) / (pr.size.x / col)), 0, col - 1)
				_tecla(TECLAS_COL[col][l])
			_:
				_tecla("acao")

func _input(ev: InputEvent) -> void:
	if g.is_empty() or not hud.painel_aberto or g.f.jogo == "presentes":
		return
	if not (ev is InputEventKey) or not (ev as InputEventKey).pressed or (ev as InputEventKey).echo:
		return
	var k := ""
	match (ev as InputEventKey).keycode:
		KEY_LEFT, KEY_A:
			k = "esq"
		KEY_RIGHT, KEY_D:
			k = "dir"
		KEY_UP, KEY_W:
			k = "cima"
		KEY_DOWN, KEY_S:
			k = "baixo"
		KEY_SPACE, KEY_F:
			k = "acao"
	if k != "":
		_tecla(k)
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if g.is_empty():
		return
	if g.f.jogo == "presentes":
		if not hud.painel_aberto:
			_desistir()
			return
		g.tr = float(g.tr) + dt
		if float(g.tr) > TEMPO_PRESENTE:
			_responder_presente(false, "Passou o tempo e o amigo secreto ficou sem presente.")
		if not g.is_empty():
			_atualizar_3d(dt)
			(g.no as Control).queue_redraw()
		return
	if not hud.painel_aberto or not is_instance_valid(g.no) or not (g.no as Node).is_inside_tree():
		if g.fase == "acabou":
			_fim(float(g.nota))   # fechou na faixa "Fim!": vale a nota
		else:
			_desistir()
		return
	_passo(dt)
	if g.is_empty():
		return
	if g.has("mundo"):
		_atualizar_3d(dt)
	(g.no as Control).queue_redraw()

## Quem desiste no meio não ganha prêmio nem comida (a tentativa já foi gasta).
func _desistir() -> void:
	if g.is_empty():
		return
	_soltar_tela()
	g = {}
	hud.fechar_painel()
	jogo.hud.aviso("Saiu da festa no meio do jogo: sem prêmio.")

## Um passo do jogo (separado do _process para o teste sem tela).
func _passo(dt: float) -> void:
	if g.fase == "contagem":
		g.t += dt
		(g.txt as Label).text = ("Preparar... %d" % (3 - int(float(g.t) / .8))) if float(g.t) < 2.4 else "VAI!"
		if float(g.t) >= 2.4:
			g.fase = "jogando"
			g.t = 0.0
		return
	if g.fase == "acabou":
		g.t += dt
		if float(g.t) > 1.6:
			_fim(float(g.nota))
		return
	g.t += dt
	match g.f.jogo:
		"corrida":
			_passo_corrida(dt)
		"alvo":
			_passo_alvo(dt)
		"pegar":
			_passo_pegar(dt)
		"barra":
			_passo_barra(dt)
		"ritmo":
			_passo_ritmo(dt)

func _terminou(nota: float, msg: String) -> void:
	g.nota = nota
	g.fase = "acabou"
	g.t = 0.0
	(g.txt as Label).text = msg

## Nota de 0 a 100 do que foi feito até agora.
func _nota() -> float:
	if g.is_empty():
		return 0.0
	if g.fase == "acabou":
		return float(g.nota)
	match g.f.jogo:
		"corrida":
			return _nota_corrida()
		"alvo":
			return clampf(int(g.acertos) * 10.0 - int(g.levou) * 7.0, 0, 100)
		"pegar":
			return clampf(int(g.pts) * 100.0 / 18.0, 0, 100)
		"barra":
			return clampf(float(g.acertos) * 100.0 / int(g.n), 0, 100)
		"ritmo":
			return clampf(float(g.soma) * 100.0 / (g.notas as Array).size(), 0, 100)
	return 0.0

# ---------------------------------------------------------------- corrida
func _passo_corrida(dt: float) -> void:
	var f: Dictionary = g.f
	g.pausa = maxf(0.0, float(g.pausa) - dt)
	if f.modo == "natacao":
		g.folego = maxf(0.0, float(g.folego) - dt * .16)
	if f.modo == "galope":
		g.est = minf(1.0, float(g.est) + dt * .35)
	for i in 3:
		g.pos[i + 1] += float(f.vel[i]) * dt * (1.0 + .25 * sin(float(g.t) * 2.0 + i * 3.0))
	for i in 4:
		if float(g.pos[i]) >= 100.0 and not (g.chegou as Array).has(i):
			g.chegou.append(i)
	if (g.chegou as Array).has(0) or float(g.t) > 40.0:
		var lugar := _lugar_corrida()
		_terminou(_nota_corrida(), ["Primeiro lugar! Que disparada!", "Segundo lugar. Quase!", "Terceiro lugar.", "Último, mas chegou. O que vale é participar."][lugar])

func _lugar_corrida() -> int:
	var l := 0
	var ch: Array = g.chegou
	for i in range(1, 4):
		var a: bool
		if ch.has(0):
			a = ch.has(i) and ch.find(i) < ch.find(0)
		else:
			a = float(g.pos[i]) >= float(g.pos[0])
		if a:
			l += 1
	return l

func _nota_corrida() -> float:
	var l := _lugar_corrida()
	if l == 3:
		return 30.0 * minf(float(g.pos[0]), 100.0) / 100.0   # último: só vale o que andou
	return [100.0, 70.0, 45.0][l]

# ---------------------------------------------------------------- guerra de tomate
const BARRIS_A := [W * .18, W * .5, W * .82]     # x dos barris do nosso lado
const BARRIS_B := [W * .26, W * .5, W * .74]     # e do lado deles
const BARRIL_R := 38.0      # meia largura do barril (px do 2D)
const Y_INIMIGO := 130.0
const Y_NOSSA := H - 60.0
const Y_BARRIL_A := H - 105.0    # barris do nosso lado
const Y_BARRIL_B := 175.0        # barris do lado deles

func _ator_tomate(x: float, atraso: float) -> Dictionary:
	return {"x": x, "est": "esconde", "t": atraso, "ax": x, "jogou": false, "esp": 0.0, "oculto": false, "mancha": 0.0}

func _barril_perto(x: float, bars: Array) -> float:
	var m: float = bars[0]
	for b in bars:
		if absf(float(b) - x) < absf(m - x):
			m = float(b)
	return m

## Um jogador de IA (aliado ou inimigo): esconde atrás do barril mais perto, sai de lado, joga e volta.
func _ia_tomate(p: Dictionary, dt: float, nosso: bool) -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	var bars: Array = g.barA if nosso else g.barB
	p.t = float(p.t) - dt
	p.mancha = maxf(0.0, float(p.mancha) - dt)
	var bx := _barril_perto(float(p.x), bars)
	if p.est == "esconde":
		p.ax = bx
		p.x = move_toward(float(p.x), float(p.ax), 120.0 * dt)
		if float(p.t) <= 0.0 and absf(float(p.x) - bx) < 5.0:
			var lado := 1.0 if r.randf() < .5 else -1.0
			var lado_x := bx + lado * (BARRIL_R + 34.0)
			if lado_x < 40.0 or lado_x > W - 40.0:
				lado_x = bx - lado * (BARRIL_R + 34.0)
			p.ax = lado_x
			p.est = "ataca"
			p.jogou = false
			p.esp = .3
	else:
		p.x = move_toward(float(p.x), float(p.ax), 140.0 * dt)
		if absf(float(p.x) - float(p.ax)) < 4.0:
			if not bool(p.jogou):
				p.esp = float(p.esp) - dt
				if float(p.esp) <= 0.0:
					p.jogou = true
					p.esp = .35
					_jogar_tomate(p, nosso)
			else:
				p.esp = float(p.esp) - dt
				if float(p.esp) <= 0.0:
					p.est = "esconde"
					p.t = r.randf_range(.9, 1.7)
	p.oculto = p.est == "esconde" and absf(float(p.x) - bx) < BARRIL_R

## Um jogador de IA joga: o inimigo mira no Juca (metade das vezes) ou nos aliados; o aliado, em quem está de pé.
func _jogar_tomate(p: Dictionary, nosso: bool) -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	var alvo_x := W / 2.0
	if nosso:
		var vivos: Array = []
		for e in g.inim:
			if not bool(e.oculto):
				vivos.append(e)
		if vivos.is_empty():
			vivos = g.inim
		alvo_x = float((vivos[r.randi() % vivos.size()] as Dictionary).x)
		g.tom.append({"x": p.x, "y": Y_NOSSA - 12.0, "py": Y_NOSSA - 12.0, "vx": (alvo_x - float(p.x)) / .95, "vy": (Y_INIMIGO + 6.0 - (Y_NOSSA - 12.0)) / .95,
			"meu": true, "de": "a", "id": _novo_id()})
		_ev("jogou_aliado", {"x": p.x})
		return
	var q := r.randf()
	if q < .5:
		alvo_x = float(g.px)
	else:
		alvo_x = float((g.alia[0] if q < .75 else g.alia[1]).x)
	g.tom.append({"x": p.x, "y": Y_INIMIGO, "py": Y_INIMIGO, "vx": (alvo_x - float(p.x)) / .95, "vy": (Y_NOSSA - Y_INIMIGO) / .95,
		"meu": false, "de": "i", "id": _novo_id()})
	_ev("jogou_dele", {"i": g.inim.find(p)})

func _passo_alvo(dt: float) -> void:
	g.cool = maxf(0.0, float(g.cool) - dt)
	g.flash = maxf(0.0, float(g.flash) - dt)
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		g.px = maxf(30.0, float(g.px) - 250.0 * dt)
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		g.px = minf(W - 30.0, float(g.px) + 250.0 * dt)
	g.escondido = absf(float(g.px) - _barril_perto(float(g.px), g.barA)) < BARRIL_R - 4.0
	for a in g.alia:
		_ia_tomate(a, dt, true)
	for e in g.inim:
		_ia_tomate(e, dt, false)
	g.ox = (g.inim[0] as Dictionary).x
	for t in (g.tom as Array).duplicate():
		t.py = t.y
		t.x += float(t.vx) * dt
		t.y += float(t.vy) * dt
		# barris: o tomate que passa pela linha de um barril, dentro da largura dele, estoura nele
		var barrado := false
		for linha in [[Y_BARRIL_A, g.barA], [Y_BARRIL_B, g.barB]]:
			var ly: float = linha[0]
			if (float(t.py) - ly) * (float(t.y) - ly) <= 0.0 and float(t.py) != float(t.y):
				for b in linha[1]:
					if absf(float(t.x) - float(b)) < BARRIL_R:
						barrado = true
		if barrado:
			g.tom.erase(t)
			_ev("bloqueou", {"x": (float(t.x) - W / 2.0) / CENAS.TX, "z": -1.3 if float(t.vy) < 0.0 else 1.3, "de_mim": t.get("de", "") == "j"})
			continue
		if bool(t.meu) and float(t.y) <= Y_INIMIGO + 5.0:
			g.tom.erase(t)
			var alvo_i := -1
			for k in g.inim.size():
				if absf(float((g.inim[k] as Dictionary).x) - float(t.x)) < 27.0:
					alvo_i = k
			if alvo_i >= 0:
				(g.inim[alvo_i] as Dictionary).mancha = 1.0
				if t.get("de", "j") == "j":
					g.acertos += 1
					g.fx.append({"x": g.ox, "y": 50.0, "t": 0.0})
				g.pt_a += 1
				_ev("acerto", {"i": alvo_i, "meu": t.get("de", "j") == "j"})
			else:
				_ev("caiu", {"x": (float(t.x) - W / 2.0) / CENAS.TX, "z": -2.9})
		elif not bool(t.meu) and float(t.y) >= Y_NOSSA:
			g.tom.erase(t)
			if absf(float(t.x) - float(g.px)) < 26.0:
				g.levou += 1
				g.pt_b += 1
				g.flash = .4
				_ev("levou")
			else:
				var ia := -1
				for k in g.alia.size():
					if absf(float((g.alia[k] as Dictionary).x) - float(t.x)) < 26.0:
						ia = k
				if ia >= 0:
					(g.alia[ia] as Dictionary).mancha = 1.0
					g.pt_b += 1
					_ev("levou_aliado", {"i": ia})
				else:
					_ev("caiu", {"x": (float(t.x) - W / 2.0) / CENAS.TX, "z": 2.9})
		elif float(t.y) < -20.0 or float(t.y) > H + 20.0:
			g.tom.erase(t)
	for q in (g.fx as Array).duplicate():
		q.t += dt
		if float(q.t) > .5:
			g.fx.erase(q)
	(g.txt as Label).text = "Acertou %d. Levou %d. Faltam %d s." % [g.acertos, g.levou, maxi(0, int(ceil(float(g.dur) - float(g.t))))]
	if float(g.t) >= float(g.dur):
		_terminou(_nota(), "Fim da guerra! Todo mundo vermelho de tomate.")

# ---------------------------------------------------------------- festa do pinhão
func _passo_pegar(dt: float) -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	g.flash = maxf(0.0, float(g.flash) - dt)
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		g.cx = maxf(35.0, float(g.cx) - 300.0 * dt)
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		g.cx = minf(W - 35.0, float(g.cx) + 300.0 * dt)
	g.next = float(g.next) - dt
	if float(g.next) <= 0.0 and float(g.t) < float(g.dur) - 2.0:
		g.next = r.randf_range(.4, .7)
		g.itens.append({"x": r.randf_range(30, W - 30), "y": -10.0, "v": r.randf_range(130, 200), "ouri": r.randf() < .3, "id": _novo_id()})
	for it in (g.itens as Array).duplicate():
		it.y += float(it.v) * dt
		if float(it.y) >= H - 62.0 and float(it.y) < H - 30.0 and absf(float(it.x) - float(g.cx)) < 40.0:
			g.itens.erase(it)
			if bool(it.ouri):
				g.pts = maxi(0, int(g.pts) - 2)
				g.furou += 1
				g.flash = .4
				_ev("furou", {"x": (float(it.x) - W / 2.0) / 45.0})
			else:
				g.pts += 1
				_ev("pegou", {"x": (float(it.x) - W / 2.0) / 45.0})
		elif float(it.y) > H:
			g.itens.erase(it)
	(g.txt as Label).text = "Pinhões: %d. Faltam %d s." % [g.pts, maxi(0, int(ceil(float(g.dur) - float(g.t))))]
	if float(g.t) >= float(g.dur):
		_terminou(_nota(), "A cesta está pesada! %d pinhões." % g.pts)

# ---------------------------------------------------------------- barra: rodeio, churrasco e pesca
func _armar_barra(r: RandomNumberGenerator) -> void:
	var k: int = g.rodada
	g.t = 0.0
	g.estado = ""
	match g.f.modo:
		"vaivem":
			g.vel = [.55, .65, .75, .88, 1.0][k]
			g.larg = [.22, .2, .18, .15, .12][k]
			g.alvo = r.randf_range(.25, .85)
			(g.txt as Label).text = "Armada %d de 5. Solte o laço quando a marca passar no verde." % (k + 1)
		"esquenta":
			g.vel = [.2, .24, .28][k]
			g.larg = [.16, .13, .1][k]
			g.alvo = r.randf_range(.55, .72)
			g.pos = 0.0
			(g.txt as Label).text = "Espeto %d de 3. Tire quando a carne estiver no ponto!" % (k + 1)
		"reacao":
			g.espera = r.randf_range(1.4, 3.4)   # tempo até o peixe beliscar
			g.estado = "espera"
			(g.txt as Label).text = "Peixe %d de 5. Espere a boia afundar..." % (k + 1)

func _pos_barra() -> float:
	if g.f.modo == "vaivem":
		return pingpong(float(g.t) * float(g.vel), 1.0)
	return float(g.pos)

func _passo_barra(dt: float) -> void:
	if float(g.fim_rodada) > 0.0:
		g.fim_rodada -= dt
		if float(g.fim_rodada) <= 0.0:
			g.rodada += 1
			if int(g.rodada) >= int(g.n):
				_terminou(_nota(), "Fim da prova!")
			else:
				_armar_barra(jogo.sorteio)
		return
	match g.f.modo:
		"vaivem":
			if float(g.t) > TEMPO_ARMADA:
				(g.marcas as Array).append(false)
				(g.txt as Label).text = "Demorou: a vaquinha saiu da cancha."
				g.estado = "fim"
				g.fim_rodada = 1.0
		"esquenta":
			g.pos += float(g.vel) * dt * (1.0 + .5 * sin(float(g.t) * 3.0))
			if float(g.pos) >= 1.0:
				g.pos = 1.0
				(g.marcas as Array).append(false)
				(g.txt as Label).text = "Queimou! Virou carvão."
				g.fim_rodada = 1.0
		"reacao":
			if g.estado == "espera" and float(g.t) >= float(g.espera):
				g.estado = "fisgou"
				g.t = 0.0
				(g.txt as Label).text = "A BOIA AFUNDOU! Puxa!"
			elif g.estado == "fisgou" and float(g.t) > .75:
				(g.marcas as Array).append(false)
				(g.txt as Label).text = "O peixe escapou..."
				g.estado = "fim"
				g.fim_rodada = 1.0

func _soltar_barra() -> void:
	if float(g.fim_rodada) > 0.0:
		return
	var ponto := 0.0
	match g.f.modo:
		"reacao":
			if g.estado == "espera":
				(g.txt as Label).text = "Puxou cedo: o peixe se assustou."
			elif g.estado == "fisgou":
				ponto = 1.0 - .5 * float(g.t) / .75
				(g.txt as Label).text = "Fisgou! Peixão." if ponto > .75 else "Fisgou, mas por pouco."
			else:
				return
		_:
			var dist := absf(_pos_barra() - float(g.alvo))
			if dist <= float(g.larg) / 2.0:
				ponto = 1.0 - .4 * dist / (float(g.larg) / 2.0)
			(g.txt as Label).text = ("No ponto!" if g.f.modo == "esquenta" else "Laçou! Armada bonita.") if ponto > 0.0 else ("Cru ou passado..." if g.f.modo == "esquenta" else "Passou raspando...")
	g.acertos += ponto
	if g.has("mundo") and g.f.id == "rodeio":
		_laco_3d(ponto > 0.0)
	elif g.f.modo == "esquenta":
		_ev("tirou", {"ok": ponto > 0.0})
	elif g.f.modo == "reacao":
		_ev("pescou", {"ok": ponto > 0.0, "msg": String(g.txt.text)})
	(g.marcas as Array).append(ponto > 0.0)
	g.estado = "fim"
	g.fim_rodada = 1.0
	jogo._acao("jogar", "")

# ---------------------------------------------------------------- ritmo: fandango, chula e fogos
func _bater(col: int) -> void:
	var c: Dictionary = RITMOS[g.f.modo]
	var melhor: Dictionary = {}
	for n in g.notas:
		if int(n.e) == 0 and int(n.l) == col and absf(float(n.t) - float(g.t)) <= .18:
			if melhor.is_empty() or absf(float(n.t) - float(g.t)) < absf(float(melhor.t) - float(g.t)):
				melhor = n
	if melhor.is_empty():
		g.soma = maxf(0.0, float(g.soma) - .08)   # bater sem nota desafina
		return
	var d := absf(float(melhor.t) - float(g.t))
	melhor.e = 1
	g.soma += 1.0 if d <= .08 else .6
	g.nota_txt = "Perfeito!" if d <= .08 else "Bom!"
	(g.fx as Array).append({"x": (col + .5) * W / int(c.col), "y": H - 64.0, "t": 0.0, "cor": c.cores[col]})
	_ev("bateu", {"col": col, "cor": c.cores[col], "perfeito": d <= .08})

func _passo_ritmo(dt: float) -> void:
	var feitas := 0
	for n in g.notas:
		if int(n.e) == 0 and float(g.t) - float(n.t) > .18:
			n.e = 2
			_ev("perdeu")
		feitas += 1 if int(n.e) != 0 else 0
	for q in (g.fx as Array).duplicate():
		q.t += dt
		if float(q.t) > .7:
			g.fx.erase(q)
	(g.txt as Label).text = String(g.get("nota_txt", "Siga o ritmo!"))
	if float(g.t) >= float(g.fim_t):
		_terminou(_nota(), "A última nota ecoou. Que festa!")

# ---------------------------------------------------------------- Natal: amigo secreto
func _ini_presentes() -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	var idx: Array = range(PRESENTES.size())
	for i in range(idx.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = idx[i]; idx[i] = idx[j]; idx[j] = t
	g.ordem = idx.slice(0, 3)
	g.rodada = 0
	g.acertos = 0
	g.tr = 0.0
	_pergunta_presente()

func _pergunta_presente() -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	var p: Dictionary = PRESENTES[g.ordem[g.rodada]]
	if g.has("ui") and is_instance_valid(g.ui):
		(g.ui as Node).queue_free()
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", jogo.paineis._fundo(Color(.14, .08, .04, .86), hud.OURO))
	var mg := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + k, 14)
	caixa.add_child(mg)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	mg.add_child(vb)
	var l: Label = hud._lbl("Amigo secreto %d de 3. Tirei %s.\n%s\nO que eu dou de presente?" % [int(g.rodada) + 1, p.quem, p.pista], 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 620
	vb.add_child(l)
	var opc: Array = [[p.certo, true], [p.erro[0], false], [p.erro[1], false]]
	for i in range(2, 0, -1):
		var j := r.randi_range(0, i)
		var t = opc[i]; opc[i] = opc[j]; opc[j] = t
	for o in opc:
		var certo: bool = o[1]
		hud._botao(vb, o[0], "Dar de presente", func(): _responder_presente(certo, "%s adorou! Chorou até." % p.quem if certo else "%s agradeceu com educação... e guardou no fundo do armário." % p.quem))
	g.tela.add_child(caixa)
	caixa.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 18)
	g.ui = caixa
	CENAS.natal_vizinho(self, String(p.quem))

func _responder_presente(certo: bool, msg: String) -> void:
	if g.is_empty():
		return
	if certo:
		g.acertos += 1
	jogo.hud.aviso(msg)
	g.rodada += 1
	g.tr = 0.0
	if int(g.rodada) >= 3:
		_fim(_nota_presentes())
	else:
		_pergunta_presente()

func _nota_presentes() -> float:
	return clampf(float(g.acertos) / 3.0 * 100.0, 0, 100)

# ---------------------------------------------------------------- resultado e prêmio
## Aviso para a cena 3D (acertou, errou, bateu...). Não muda regra nenhuma.
func _ev(nome: String, d := {}) -> void:
	if not g.is_empty() and g.has("mundo"):
		CENAS.evento(self, nome, d)

func _novo_id() -> int:
	g.seq = int(g.get("seq", 0)) + 1
	return g.seq

## Tira a tela cheia dos jogos em 3D.
func _soltar_tela() -> void:
	if g.has("tela") and is_instance_valid(g.tela):
		(g.tela as Node).queue_free()

func _fim(nota: float) -> void:
	if g.is_empty():
		return
	var f: Dictionary = g.f
	_soltar_tela()
	g = {}
	var med := 0
	for i in 3:
		if nota >= NOTA_MEDALHA[i]:
			med = i + 1
	var devido: int = PREMIO[med] - int(_pago.get(f.id, 0))
	devido = maxi(0, devido)
	_pago[f.id] = maxi(int(_pago.get(f.id, 0)), int(PREMIO[med]))
	jogo.pilas += devido
	var primeira := not fitas.has(f.id)
	fitas[f.id] = maxi(int(fitas.get(f.id, 0)), med)
	jogo.energia = minf(jogo.ENERGIA_MAX, jogo.energia + 25.0)
	if med >= 2:
		jogo._acao("comemorar", "")
	var t := "%s: nota %d. Medalha: %s.\n+%d pilas e +25 de energia da comida da festa." % [f.nome, int(round(nota)), MEDALHAS[med], devido]
	if primeira:
		t += "\nPrimeira fita da festa guardada no caderno!"
	hud.perguntar("Resultado", t, [["Beleza!", func(): pass]])

# ---------------------------------------------------------------- cenas 3D (festa_mundo.gd)
const XA := -2.4    # rodeio: de onde a vaca parte
const XB := 4.6     # e até onde vai
const X0 := -5.2    # saco: largada
const X1 := 24.8    # e chegada (pos 0 a 100): 30 m de pista, a câmera acompanha
const LANES := [2.7, .95, -.8, -2.55]   # z de cada pista: o Juca na da frente
const PLATEIA := ["vovo", "padeira", "guri", "gaiteiro", "bolicheiro", "professora", "guria", "peao", "padre", "prenda_azul", "pescador", "prenda_rosa"]

## Cor do chão: o verde do campo da estação (o mesmo do mapa), puxado para a terra batida no rodeio.
func _cor_chao(terra := 0.0) -> Color:
	var est := Calendario.estacao_idx(jogo.dia)
	return Color(Calendario.CAMPO[est][1]).lerp(Color("#d8b98a"), terra)

func _montar_3d(f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = g.m3
	m3.pop = {}
	m3.poeira = 0.0
	m3.vibra = 0.0
	m3.plateia = []
	if not (f.id in ["rodeio", "saco"]):
		CENAS.montar(self, f, tela, mundo)
		return
	if f.id == "rodeio":
		mundo.montar(jogo, tela, Vector2(W, H), _cor_chao(.8))
		mundo.camera(Vector3(-.2, 3.3, 7.6), Vector3(-.2, 1.0, 0.0), 46.0)
		for x in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
			mundo.peca("cerca_rodeio", Vector3(x, 0, -3.6))
		mundo.peca("arquibancada", Vector3(-3.6, 0, -5.6))
		mundo.peca("arquibancada", Vector3(3.6, 0, -5.6))
		mundo.peca("araucaria_a", Vector3(-9.0, 0, -4.8))
		mundo.peca("araucaria_b", Vector3(9.6, 0, -6.5), 40.0)
		mundo.peca("bandeirinhas", Vector3(-3.0, 0, -3.3))
		mundo.peca("bandeirinhas", Vector3(3.0, 0, -3.3))
		mundo.caixa(Vector3(0, .3, -4.5), Vector3(17.0, .6, 1.4), Color("#7a5a3a"))   # palanque da torcida
		m3.plateia = mundo.plateia(PLATEIA, Vector3(-7.4, .6, -4.5), Vector3(7.4, .6, -4.5), -PI / 2.0)
		# o Juca laça montado no cavalo
		var cav: Node3D = mundo.bicho("Cavalo")
		cav.position = Vector3(-5.2, 0, 1.0)
		var ap := cav.find_child("AnimationPlayer", true, false) as AnimationPlayer
		jogo.cavalgada.preparar(ap)
		m3.cav = cav
		mundo.selar(cav)
		var ju: Node3D = mundo.juca()
		ju.position = cav.position
		m3.juca = ju
		var vaca: Node3D = mundo.bicho("Vaca", "avermelhada")
		vaca.position = Vector3(XA, 0, .9)
		m3.vaca = vaca
		m3.zona = mundo.disco(Vector3(0, .02, .9), 1.0, Color(.35, .85, .2, .5))
		# a corda girando sobre a cabeça: laço grande e fino preso à mão, inclinado, rodando em volta dela
		var pivo := Node3D.new()
		mundo.raiz.add_child(pivo)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("#c9a463")
		mt.roughness = .9
		var fio := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = .018; cm.bottom_radius = .018; cm.height = .65
		fio.mesh = cm
		fio.rotation.z = PI / 2.0 - .12
		fio.position = Vector3(.32, .04, 0)
		fio.material_override = mt
		pivo.add_child(fio)
		var arg := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = .56; tm.outer_radius = .6
		tm.rings = 32; tm.ring_segments = 6
		arg.mesh = tm
		arg.material_override = mt
		arg.position = Vector3(1.22, .12, 0)
		arg.rotation.x = .3
		arg.rotation.z = .12
		pivo.add_child(arg)
		m3.pivo = pivo
		m3.dir = 1.0
		m3.xant = XA
	elif f.id == "saco":
		mundo.montar(jogo, tela, Vector2(W, H), _cor_chao(.0))
		mundo.camera_seguindo(Vector3(-.2, 3.8, 8.6), Vector3(-.2, .4, .7), 40.0, X0 + 2.0)
		mundo.caixa(Vector3(X0 - .5, .015, 0), Vector3(.18, .03, 6.2), Color("#fbefd5"))     # largada
		for z in [1.82, .08, -1.67]:
			mundo.caixa(Vector3((X0 + X1) / 2, .012, z), Vector3(X1 - X0 + 1.4, .02, .07), Color(1, 1, 1, .9))   # divisórias
		for z in [-2.75, 2.75]:
			mundo.caixa(Vector3(X1 + .6, 1.3, z), Vector3(.14, 2.6, .14), Color("#5a3b22"))
		mundo.caixa(Vector3(X1 + .6, 2.45, 0), Vector3(.12, .5, 5.6), Color("#e8584a"))       # faixa de chegada
		mundo.caixa(Vector3(X1 + .6, .012, 0), Vector3(.5, .02, 5.4), Color("#fbefd5"))
		m3.plateia = CENAS.decorar(self, mundo, "grama")
		var ids := ["guri", "padeira", "vovo"]
		var corr: Array = []
		for i in 4:
			var o: Node3D = mundo.juca() if i == 0 else mundo.morador(ids[i - 1], String(f.riv[i - 1]))
			var w := Node3D.new()
			mundo.raiz.add_child(w)
			o.get_parent().remove_child(o)
			w.add_child(o)
			w.add_child(mundo.saco_estopa())
			w.position = Vector3(X0, 0, LANES[i])
			w.rotation.y = 0.0
			corr.append({"w": w, "o": o, "ant": 0.0, "voo": false, "fim": false})
		m3.corr = corr

func _atualizar_3d(dt: float) -> void:
	var m3: Dictionary = g.m3
	# a torcida: parada e acenando; vibra quando alguém acerta ou chega
	m3.vibra = maxf(0.0, float(m3.vibra) - dt)
	for o in m3.plateia:
		MUNDO.tocar(o, "comemorar" if float(m3.vibra) > 0.0 else "acenar", 1.2 if float(m3.vibra) > 0.0 else .8)
	if m3.pop.has("t"):
		m3.pop.t = float(m3.pop.t) - dt
		if float(m3.pop.t) <= 0.0:
			m3.pop = {}
	match String(g.f.id):
		"rodeio":
			_cena_rodeio(dt)
		"saco":
			_cena_saco(dt)
		_:
			CENAS.atualizar(self, dt)

## Letreiro que sobe e some no meio da tela ("Laçou!", "Passou raspando...").
func _letreiro(texto: String, ok: bool) -> void:
	g.m3.pop = {"t": 1.3, "txt": texto, "ok": ok}

func _cena_rodeio(dt: float) -> void:
	var m3: Dictionary = g.m3
	var mundo: Node = g.mundo
	var vaca: Node3D = m3.vaca
	var cav: Node3D = m3.cav
	var ju: Node3D = m3.juca
	var pos: float = _pos_barra()
	var x := lerpf(XA, XB, pos)
	var anim_ok: bool = float(g.fim_rodada) <= 0.0 and g.fase == "jogando"
	if anim_ok:
		var dx := x - float(m3.xant)
		if absf(dx) > .001:
			m3.dir = signf(dx)
		vaca.position.x = x
		MUNDO.tocar(vaca, "galope", .6 + float(g.vel) * .9)
		m3.poeira = float(m3.poeira) - dt
		if float(m3.poeira) <= 0.0:
			m3.poeira = .16
			mundo.poeira(Vector3(x - float(m3.dir) * .5, .1, vaca.position.z), Color(.8, .7, .5, .6), 5, .8, .5)
	else:
		MUNDO.tocar(vaca, "parado" if g.fase != "jogando" or float(g.fim_rodada) > 0.0 else "andar")
	m3.xant = x
	vaca.rotation.y = lerp_angle(vaca.rotation.y, (0.0 if float(m3.dir) > 0 else PI), minf(1.0, dt * 10.0))
	var z: MeshInstance3D = m3.zona
	var larg: float = float(g.larg) * (XB - XA)
	z.position.x = lerpf(XA, XB, float(g.alvo))
	z.scale = Vector3(larg / 2.0, 1.0, larg / 2.0)
	(z.material_override as StandardMaterial3D).albedo_color.a = .42 + .12 * sin(float(g.t) * 6.0)
	# cavalo e Juca em cima: o cavalo bufa de leve, o Juca gira o laço até soltar
	var girando: bool = g.fase == "jogando" and float(g.fim_rodada) <= 0.0
	MUNDO.tocar(cav, "parado")
	mundo.sentar(ju, cav, dt, .1, girando, float(m3.get("lance", 0.0)) > 0.0)
	var pivo: Node3D = m3.pivo
	pivo.visible = girando
	pivo.position = mundo.mao_direita(ju) + Vector3(0, .08, 0)
	pivo.rotation.y -= dt * 7.0
	m3.lance = maxf(0.0, float(m3.get("lance", 0.0)) - dt)

## O laço sai da mão do Juca e cai na vaca (acerto) ou na frente dela (erro).
func _laco_3d(acertou: bool) -> void:
	var m3: Dictionary = g.m3
	var mundo: Node = g.mundo
	var vaca: Node3D = m3.vaca
	var ju: Node3D = m3.juca
	m3.lance = .45
	mundo.poeira(m3.cav.position + Vector3(0, .1, 0), Color(.8, .7, .5, .7), 10, 1.2, .6)
	if m3.has("anel") and is_instance_valid(m3.anel):
		(m3.anel as Node).queue_free()
	var anel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .5; tm.outer_radius = .545
	tm.rings = 32; tm.ring_segments = 6
	anel.mesh = tm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#c9a463")
	mt.roughness = .9
	anel.material_override = mt
	anel.position = mundo.mao_direita(ju) + Vector3(.7, .3, 0)
	anel.rotation.x = .35
	mundo.raiz.add_child(anel)
	m3.anel = anel
	var alvo := Vector3(vaca.position.x, 1.05 if acertou else .06, vaca.position.z)
	if not acertou:
		alvo.x -= float(m3.dir) * 1.5
	# a corda: segmentos que seguem da mão até o laço, frouxa no começo e esticando
	var segs: Array = []
	for k in 14:
		segs.append(mundo.caixa(anel.position, Vector3(.035, .035, .2), Color("#c9a463")))
	anel.tree_exiting.connect(func():
		for sg in segs:
			if is_instance_valid(sg):
				sg.queue_free())
	var fica := func(v: float):
		if not is_instance_valid(anel):
			return
		var de: Vector3 = mundo.mao_direita(ju)
		var ate: Vector3 = anel.position
		var folga := lerpf(1.0, .12, clampf(v * 1.6, 0.0, 1.0))
		var prev := de
		for k in segs.size():
			var u := float(k + 1) / segs.size()
			var p := de.lerp(ate, u) + Vector3.DOWN * folga * 4.0 * u * (1.0 - u)
			var sg: MeshInstance3D = segs[k]
			if is_instance_valid(sg) and prev.distance_to(p) > .002:
				var dir := (p - prev).normalized()
				var cima := Vector3.UP if absf(dir.y) < .98 else Vector3.RIGHT
				sg.look_at_from_position((prev + p) * .5, p, cima)
				(sg.mesh as BoxMesh).size = Vector3(.035, .035, prev.distance_to(p) + .012)
			prev = p
	anel.create_tween().tween_method(fica, 0.0, 1.0, 2.0)
	var tw := anel.create_tween()
	tw.tween_property(anel, "position", alvo + Vector3(0, 1.4 if acertou else .7, 0), .4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(anel, "position", alvo, .18)
	if acertou:
		tw.parallel().tween_property(anel, "scale", Vector3(.62, .62, .62), .18)
	tw.tween_callback(func():
		if g.is_empty() or not g.has("mundo"):
			return
		if acertou:
			mundo.fogos(alvo + Vector3(0, .8, 0), Color("#ffd36b"), .04)
			vaca.scale = Vector3.ONE * 1.12
			vaca.create_tween().tween_property(vaca, "scale", Vector3.ONE, .3)
		else:
			mundo.poeira(alvo, Color(.75, .65, .5, .8), 14, 1.4, .6)
	)
	_letreiro("Laçou!" if acertou else "Passou raspando...", acertou)
	if acertou:
		m3.vibra = 1.6

func _cena_saco(dt: float) -> void:
	var m3: Dictionary = g.m3
	var mundo: Node = g.mundo
	var corr: Array = m3.corr
	for i in 4:
		var c: Dictionary = corr[i]
		var pos: float = minf(float(g.pos[i]), 100.0)
		var w: Node3D = c.w
		var x := lerpf(X0, X1, pos / 100.0)
		var anda := pos > float(c.ant) + .001 and pos < 100.0
		var pulo := 0.0
		if anda:
			pulo = absf(sin(float(g.t) * 7.0 + i * 1.7)) * .6
		c.ant = lerpf(float(c.ant), pos, minf(1.0, dt * 8.0)) if anda else pos
		if i == 0 and not anda:
			c.ant = pos
		# poeira a cada aterrissagem
		var no_ar := pulo > .2
		if c.voo and not no_ar:
			mundo.poeira(Vector3(x, .05, LANES[i]), Color(.8, .72, .52, .7), 6, .9, .5)
		c.voo = no_ar
		w.position = Vector3(x, pulo, LANES[i])
		if i == 0:
			mundo.seguir(x + 2.0, dt)
		MUNDO.tocar(c.o, "pular" if (anda or pos >= 100.0) else "parado", 1.0)
		if pos >= 100.0:
			MUNDO.tocar(c.o, "comemorar")
		mundo.pose_saco(c.o, dt, .45 * pulo / .6, pos >= 100.0)
		if pos >= 100.0:
			if not c.fim:
				c.fim = true
				m3.vibra = 1.5
				mundo.fogos(Vector3(x, 2.0, LANES[i]), Color("#ffd36b") if i == 0 else Color("#8fd0ff"))

## Interface leve por cima da cena 3D: título, tempo, pontos e as teclas escritas na tela.
func _chip(c: Control, pos: Vector2, texto: String, tam := 18, direita := false, alfa := 1.0) -> void:
	var tw: float = hud.fonte_b.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var r := Rect2(pos.x - (tw + 24 if direita else 0.0), pos.y, tw + 24, tam + 14)
	c.draw_style_box(jogo.paineis._fundo(Color(.14, .08, .04, .78 * alfa), Color(hud.OURO, alfa)), r)
	c.draw_string(hud.fonte_b, r.position + Vector2(12, tam + 3), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(.98, .94, .84, alfa))

func _tecla_cap(c: Control, centro: Vector2, rotulo: String, ativa: bool, larg := 54.0) -> void:
	var r := Rect2(centro - Vector2(larg / 2, 20), Vector2(larg, 40))
	if ativa:
		r.position.y -= 3.0 + sin(float(g.t) * 12.0) * 2.0
	c.draw_style_box(jogo.paineis._fundo(hud.OURO if ativa else Color(.2, .12, .07, .9), hud.OURO if ativa else hud.LUZ_MADEIRA), r)
	c.draw_string(hud.fonte_b, r.position + Vector2(0, 28), rotulo, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, hud.BORDA if ativa else hud.CREME)

## Tamanho da tela de jogo (a tela cheia dos jogos em 3D).
func _tam(c: Control) -> Vector2:
	return c.size if c.size.x > 200.0 else Vector2(W, H)

func _hud_3d(c: Control) -> void:
	var S := _tam(c)
	var seg := maxf(0.0, float(g.t)) if g.fase != "contagem" else 0.0
	_chip(c, Vector2(14, 14), String(g.f.nome), 22)
	var ajuda := ""
	var ativa: bool = g.fase == "jogando"
	match g.f.id:
		"rodeio":
			_chip(c, Vector2(S.x - 14, 14), "Laços: %d" % int(round(float(g.acertos))), 20, true)
			_chip(c, Vector2(S.x - 14, 58), "Armada %d de 5" % mini(int(g.rodada) + 1, 5), 18, true)
			ajuda = "Solte o laço com a vaca dentro do verde"
			_tecla_cap(c, Vector2(S.x / 2, S.y - 44), "ESPAÇO", ativa and float(g.fim_rodada) <= 0.0, 150.0)
		"saco":
			_chip(c, Vector2(S.x - 14, 14), "Tempo: %.1f s" % seg, 20, true)
			_chip(c, Vector2(S.x - 14, 58), "%dº lugar de 4" % (_lugar_corrida() + 1), 18, true)
			ajuda = "Alterne as teclas para pular de saco"
			_tecla_cap(c, Vector2(S.x / 2 - 40, S.y - 44), "←", int(g.esp) == 0 and ativa)
			_tecla_cap(c, Vector2(S.x / 2 + 40, S.y - 44), "→", int(g.esp) == 1 and ativa)
		_:
			ajuda = CENAS.hud(self, c, S)
	# a dica fica no alto e some depois da contagem
	var a := 1.0
	if g.fase != "contagem":
		a = clampf(3.2 - float(g.t), 0.0, 1.0) if int(g.get("rodada", 0)) == 0 and g.fase == "jogando" else 0.0
	if ajuda != "" and a > 0.0:
		var tw: float = hud.fonte_b.get_string_size(ajuda, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var ay := S.y - 104.0 if g.f.jogo == "ritmo" else 14.0      # nas danças a dica fica embaixo, longe do letreiro
		var ax := (S.x - 220.0) / 2 if g.f.jogo == "ritmo" else S.x / 2
		_chip(c, Vector2(ax - (tw + 24) / 2, ay), ajuda, 20, false, a)
	if g.has("m3") and (g.m3 as Dictionary).has("pop") and (g.m3.pop as Dictionary).has("t"):
		var p: Dictionary = g.m3.pop
		var k := 1.0 - float(p.t) / 1.3
		var al := clampf(float(p.t) / .4, 0.0, 1.0)
		var cor := Color("#ffd36b") if p.ok else Color("#f0d0b0")
		var ty := S.y * .3 - k * 40.0
		var tam := 54 + int(10 * minf(k * 4.0, 1.0))
		_txt(c, Vector2(3, ty + 3), String(p.txt), tam, Color(.1, .05, .02, al * .8), S.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(c, Vector2(0, ty), String(p.txt), tam, Color(cor, al), S.x, HORIZONTAL_ALIGNMENT_CENTER)

# ---------------------------------------------------------------- desenho
func _txt(c: Control, p: Vector2, s: String, tam := 16, cor := Color("#fbefd5"), larg := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(hud.fonte_b, p + Vector2(1, 1), s, al, larg, tam, Color(0, 0, 0, .55))
	c.draw_string(hud.fonte_b, p, s, al, larg, tam, cor)

func _desenhar() -> void:
	if g.is_empty() or not is_instance_valid(g.no):
		return
	var c: Control = g.no
	_hud_3d(c)
	var S := _tam(c)
	if g.fase == "contagem":
		c.draw_circle(Vector2(S.x / 2, S.y / 2 - 20), 64, Color(0, 0, 0, .45))
		_txt(c, Vector2(0, S.y / 2 + 10), str(3 - int(float(g.t) / .8)) if float(g.t) < 2.4 else "VAI!", 90, hud.OURO, S.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif g.fase == "acabou":
		c.draw_style_box(jogo.paineis._fundo(Color(.14, .08, .04, .8), hud.OURO), Rect2(S.x / 2 - 60, 62, 120, 44))
		_txt(c, Vector2(0, 96), "Fim!", 34, hud.OURO, S.x, HORIZONTAL_ALIGNMENT_CENTER)

# ---------------------------------------------------------------- salvar
func coletar() -> Dictionary:
	return {"fitas": fitas, "dia": _tent_dia, "tent": _tent, "pago": _pago}

func restaurar(d: Dictionary) -> void:
	fitas.clear()
	var f = d.get("fitas", {})
	if f is Dictionary:
		for k in f:
			fitas[str(k)] = clampi(int(f[k]), 0, 3)
	_tent_dia = int(d.get("dia", 0))
	_tent = d.get("tent", {}) if d.get("tent") is Dictionary else {}
	_pago = d.get("pago", {}) if d.get("pago") is Dictionary else {}

## Botão Jogo → Liberar tudo: uma fita de ouro em cada festa.
func liberar() -> Array:
	var novo := false
	for f in FESTAS:
		novo = novo or int(fitas.get(f.id, -1)) != 3
		fitas[f.id] = 3
	return ["fitas de todas as festas"] if novo else []
