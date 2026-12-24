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
const COM_3D := ["rodeio", "saco"]   # jogos já montados como cena 3D (festa_mundo.gd)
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
		"regra": "Mexa-se com ← e → (ou A e D) e jogue tomate com Espaço (ou F, ou clique) no Tio Nestor lá em cima. Desvie dos tomates dele!",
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
	var n := _tentativas(f.id)
	hud._limpar_painel(f.nome)
	hud._texto(String(f.regra), 16)
	var m: String = "Sem fita ainda." if not fitas.has(f.id) else "Sua melhor fita: %s." % MEDALHAS[int(fitas[f.id])]
	hud._texto("%s Prêmio: %d pilas (participação) até %d (ouro). Tentativas hoje: %d de %d." % [m, PREMIO[0], PREMIO[3], n, TENTATIVAS], 14)
	var hb: HBoxContainer = jogo.paineis._linha_botoes()
	if n < TENTATIVAS:
		hud._botao(hb, "Participar", "Entrar na festa", func(): _comecar(f))
	hud._botao(hb, "Agora não", "Voltar", func(): hud.fechar_painel())
	jogo.paineis._embaixo()

# ---------------------------------------------------------------- o jogo rolando
func _comecar(f: Dictionary) -> void:
	_tentativas(f.id)
	_tent[f.id] = int(_tent.get(f.id, 0)) + 1
	hud._limpar_painel(f.nome)
	var txt: Label = hud._texto("", 18)
	txt.custom_minimum_size.x = W
	g = {"f": f, "t": 0.0, "fase": "contagem", "txt": txt, "no": null, "nota": -1.0, "fx": []}
	if f.jogo == "presentes":
		g.fase = "jogando"
		_ini_presentes()
	else:
		var tela := Control.new()   # a cena 3D (se tiver) fica embaixo e o desenho leve da interface em cima
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		if f.id in COM_3D:
			# jogo em 3D: ocupa quase a tela toda, sem o painel de madeira em volta
			hud.painel.visible = false
			hud.raiz.add_child(tela)
			tela.set_anchors_preset(Control.PRESET_FULL_RECT)
			tela.offset_left = 20; tela.offset_top = 20; tela.offset_right = -20; tela.offset_bottom = -20
			c.set_anchors_preset(Control.PRESET_FULL_RECT)
			var mundo := MUNDO.new()
			tela.add_child(mundo)
			g.mundo = mundo
			g.tela = tela
			g.m3 = {}
			_montar_3d(f, tela, mundo)
		else:
			tela.custom_minimum_size = Vector2(W, H)
			hud.p_corpo.add_child(tela)
			c.custom_minimum_size = Vector2(W, H)
			c.size = Vector2(W, H)
		tela.add_child(c)
		c.draw.connect(_desenhar)
		c.gui_input.connect(_mouse)
		g.no = c
		_ini_jogo(f)
		if f.id in COM_3D:
			var b := Button.new()
			b.text = "Desistir (Esc)"
			b.focus_mode = Control.FOCUS_NONE
			b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			b.offset_left = -170; b.offset_top = -50; b.offset_right = -12; b.offset_bottom = -12
			b.pressed.connect(func(): _desistir())
			tela.add_child(b)
			return
		var hb: HBoxContainer = jogo.paineis._linha_botoes()
		hud._botao(hb, "Desistir", "Sair da festa sem prêmio", func(): _desistir())
	jogo.paineis._embaixo()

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
				g.tom.append({"x": g.px, "y": H - 70.0, "vx": 0.0, "vy": -500.0, "meu": true})
				jogo._acao("jogar", "")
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
		g.cx = clampf((ev as InputEventMouseMotion).position.x, 35, W - 35)
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		match g.f.jogo:
			"corrida":
				if g.f.modo == "galope":
					_tecla("acao")
				else:
					_tecla("esq" if int(g.esp) == 0 else "dir")
			"ritmo":
				var col := int(RITMOS[g.f.modo].col)
				var l := clampi(int((ev as InputEventMouseButton).position.x / (W / col)), 0, col - 1)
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
			return clampf(int(g.acertos) * 10.0 - int(g.levou) * 8.0, 0, 100)
		"pegar":
			return clampf(int(g.pts) * 100.0 / 24.0, 0, 100)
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
func _passo_alvo(dt: float) -> void:
	var r := jogo.sorteio as RandomNumberGenerator
	g.cool = maxf(0.0, float(g.cool) - dt)
	g.flash = maxf(0.0, float(g.flash) - dt)
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		g.px = maxf(30.0, float(g.px) - 250.0 * dt)
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		g.px = minf(W - 30.0, float(g.px) + 250.0 * dt)
	g.ox += float(g.dir) * 120.0 * dt
	if float(g.ox) < 50.0 or float(g.ox) > W - 50.0:
		g.dir = -float(g.dir)
		g.ox = clampf(float(g.ox), 50.0, W - 50.0)
	elif r.randf() < dt * .7:
		g.dir = -float(g.dir)
	g.joga = float(g.joga) - dt
	if float(g.joga) <= 0.0:
		g.joga = r.randf_range(.8, 1.3)
		var v := Vector2(float(g.px) - float(g.ox), H - 60.0 - 130.0) / .95
		g.tom.append({"x": g.ox, "y": 130.0, "vx": v.x, "vy": v.y, "meu": false})
	for t in (g.tom as Array).duplicate():
		t.x += float(t.vx) * dt
		t.y += float(t.vy) * dt
		if bool(t.meu) and float(t.y) <= 135.0:
			g.tom.erase(t)
			if absf(float(t.x) - float(g.ox)) < 27.0:
				g.acertos += 1
				g.fx.append({"x": g.ox, "y": 50.0, "t": 0.0})
		elif not bool(t.meu) and float(t.y) >= H - 60.0:
			g.tom.erase(t)
			if absf(float(t.x) - float(g.px)) < 26.0:
				g.levou += 1
				g.flash = .4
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
		g.itens.append({"x": r.randf_range(30, W - 30), "y": -10.0, "v": r.randf_range(130, 200), "ouri": r.randf() < .3})
	for it in (g.itens as Array).duplicate():
		it.y += float(it.v) * dt
		if float(it.y) >= H - 62.0 and float(it.y) < H - 30.0 and absf(float(it.x) - float(g.cx)) < 40.0:
			g.itens.erase(it)
			if bool(it.ouri):
				g.pts = maxi(0, int(g.pts) - 2)
				g.furou += 1
				g.flash = .4
			else:
				g.pts += 1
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

func _passo_ritmo(dt: float) -> void:
	var feitas := 0
	for n in g.notas:
		if int(n.e) == 0 and float(g.t) - float(n.t) > .18:
			n.e = 2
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
	hud._limpar_painel(g.f.nome)
	var cena := Control.new()
	cena.custom_minimum_size = Vector2(W, 190)
	hud.p_corpo.add_child(cena)
	cena.draw.connect(func(): _desenho_natal(cena))
	hud._texto("Amigo secreto %d de 3. Tirei %s.\n%s\nO que eu dou de presente?" % [int(g.rodada) + 1, p.quem, p.pista], 16)
	var opc: Array = [[p.certo, true], [p.erro[0], false], [p.erro[1], false]]
	for i in range(2, 0, -1):
		var j := r.randi_range(0, i)
		var t = opc[i]; opc[i] = opc[j]; opc[j] = t
	for o in opc:
		var certo: bool = o[1]
		hud._botao(hud.p_corpo, o[0], "Dar de presente", func(): _responder_presente(certo, "%s adorou! Chorou até." % p.quem if certo else "%s agradeceu com educação... e guardou no fundo do armário." % p.quem))
	var hb: HBoxContainer = jogo.paineis._linha_botoes()
	hud._botao(hb, "Desistir", "Sair da ceia sem prêmio", func(): _desistir())
	jogo.paineis._embaixo()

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

## A sala da ceia: janela com neve, árvore com luzes, mesa posta e o vizinho tirado no amigo secreto.
func _desenho_natal(c: Control) -> void:
	if g.is_empty() or not g.has("ordem"):
		return
	c.draw_rect(Rect2(0, 0, W, 190), Color("#3a2416"))
	c.draw_rect(Rect2(0, 0, W, 120), Color("#7a4a2c"))
	for k in 16:
		c.draw_rect(Rect2(k * 40, 0, 2, 120), Color(0, 0, 0, .15))
	c.draw_rect(Rect2(220, 14, 150, 86), Color("#2e1c10"))
	c.draw_rect(Rect2(226, 20, 138, 74), Color("#16224a"))
	for k in 18:
		c.draw_circle(Vector2(232 + fmod(k * 37.0, 126), 26 + fmod(k * 23.0, 62)), 1.8, Color(1, 1, 1, .85))
	c.draw_line(Vector2(295, 20), Vector2(295, 94), Color("#2e1c10"), 3)
	# árvore de Natal
	for k in 3:
		var y := 40.0 + k * 34.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(70 - 44 + k * 8, y + 50), Vector2(70 + 44 - k * 8, y + 50), Vector2(70, y - 8)]), Color("#2d6a35").lightened(k * .06))
	c.draw_rect(Rect2(64, 150, 12, 16), Color("#5a3b22"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(70, 2), Vector2(76, 16), Vector2(64, 16)]), Color("#ffd36b"))
	var luzes := [Vector2(70, 36), Vector2(52, 66), Vector2(88, 70), Vector2(40, 102), Vector2(70, 98), Vector2(100, 104), Vector2(58, 130), Vector2(84, 132)]
	for i in luzes.size():
		c.draw_circle(luzes[i], 4.5, [Color("#e8584a"), Color("#ffd36b"), Color("#5bc0de")][i % 3])
	# presentes debaixo da árvore: um a cada acerto
	for i in int(g.acertos):
		var b := Vector2(112 + i * 30, 158)
		c.draw_rect(Rect2(b, Vector2(24, 20)), [Color("#c9473a"), Color("#4f8fc9"), Color("#e8b73a")][i % 3])
		c.draw_rect(Rect2(b + Vector2(10, 0), Vector2(4, 20)), Color("#fbefd5"))
	# mesa posta
	c.draw_rect(Rect2(170, 128, 450, 12), Color("#fbefd5"))
	c.draw_rect(Rect2(176, 140, 438, 44), Color("#8a5a32"))
	for x in [200.0, 300.0, 400.0, 500.0, 580.0]:
		c.draw_circle(Vector2(x, 126), 11, Color("#fbefd5"))
		c.draw_arc(Vector2(x, 126), 11, 0, TAU, 16, Color("#bba98c"), 2)
	c.draw_circle(Vector2(350, 118), 18, Color("#b5683a"))   # o peru
	c.draw_circle(Vector2(350, 108), 7, Color("#d9a066"))
	c.draw_rect(Rect2(440, 104, 30, 22), Color("#e8c26a"))   # panetone
	c.draw_rect(Rect2(438, 124, 34, 4), Color("#fbefd5"))
	c.draw_rect(Rect2(540, 98, 8, 28), Color("#c9473a"))      # vela
	c.draw_circle(Vector2(544, 94), 5, Color("#ffd36b"))
	# o vizinho tirado
	var quem: String = PRESENTES[g.ordem[g.rodada]].quem
	var pos := Vector2(560, 92)
	c.draw_circle(pos + Vector2(0, -26), 14, Color("#e0b27e"))
	c.draw_rect(Rect2(pos + Vector2(-14, -12), Vector2(28, 36)), [Color("#7a2c24"), Color("#2a5d8a"), Color("#4f9a5a")][int(g.rodada) % 3])
	c.draw_rect(Rect2(pos + Vector2(-17, -43), Vector2(34, 8)), Color("#c9473a"))   # gorro de Natal
	c.draw_circle(pos + Vector2(17, -40), 4, Color("#fbefd5"))
	_txt(c, Vector2(430, 38), quem, 18, hud.OURO, 190, HORIZONTAL_ALIGNMENT_RIGHT)
	_txt(c, Vector2(176, 180), "Amigo secreto %d de 3" % (int(g.rodada) + 1), 15)

func _nota_presentes() -> float:
	return clampf(float(g.acertos) / 3.0 * 100.0, 0, 100)

# ---------------------------------------------------------------- resultado e prêmio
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
const X1 := 4.8     # e chegada (pos 0 a 100)
const LANES := [2.7, .95, -.8, -2.55]   # z de cada pista: o Juca na da frente
const PLATEIA := ["vovo", "padeira", "guri", "gaiteiro", "bolicheiro", "professora", "guria", "peao", "padre", "prenda_azul", "pescador", "prenda_rosa"]

## Cor do chão: o verde do campo da estação (o mesmo do mapa), puxado para a terra batida no rodeio.
func _cor_chao(terra := 0.0) -> Color:
	var est := Calendario.estacao_idx(jogo.dia)
	return (Color(Calendario.CAMPO[est][1]) * 1.2).lerp(Color("#d8b98a"), terra)

func _montar_3d(f: Dictionary, tela: Control, mundo: Node) -> void:
	var m3: Dictionary = g.m3
	m3.pop = {}
	m3.poeira = 0.0
	m3.vibra = 0.0
	if f.id == "rodeio":
		mundo.montar(jogo, tela, Vector2(W, H), _cor_chao(.8))
		mundo.camera(Vector3(-.4, 3.7, 8.4), Vector3(-.4, .9, -.1), 46.0)
		for x in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
			mundo.peca("cerca_rodeio", Vector3(x, 0, -3.6))
		mundo.peca("arquibancada", Vector3(-3.6, 0, -5.6))
		mundo.peca("arquibancada", Vector3(3.6, 0, -5.6))
		mundo.peca("araucaria_a", Vector3(-9.0, 0, -4.8))
		mundo.peca("araucaria_b", Vector3(9.6, 0, -6.5), 40.0)
		mundo.peca("bandeirinhas", Vector3(-3.0, 0, -3.3))
		mundo.peca("bandeirinhas", Vector3(3.0, 0, -3.3))
		m3.plateia = mundo.plateia(PLATEIA, Vector3(-7.4, 0, -4.4), Vector3(7.4, 0, -4.4), -PI / 2.0)
		# o Juca laça montado no cavalo
		var cav: Node3D = mundo.bicho("Cavalo")
		cav.position = Vector3(-5.2, 0, 1.0)
		var ap := cav.find_child("AnimationPlayer", true, false) as AnimationPlayer
		jogo.cavalgada.preparar(ap)
		m3.cav = cav
		var ju: Node3D = mundo.juca()
		ju.position = cav.position
		m3.juca = ju
		var vaca: Node3D = mundo.bicho("Vaca", "avermelhada")
		vaca.position = Vector3(XA, 0, .9)
		m3.vaca = vaca
		m3.zona = mundo.disco(Vector3(0, .02, .9), 1.0, Color(.35, .85, .2, .5))
		# a corda girando sobre a cabeça: uma argola presa à mão por um fio
		var pivo := Node3D.new()
		mundo.raiz.add_child(pivo)
		var fio := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = .02; cm.bottom_radius = .02; cm.height = .7
		fio.mesh = cm
		fio.rotation.z = PI / 2.0
		fio.position = Vector3(.35, 0, 0)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("#d8b45a")
		fio.material_override = mt
		pivo.add_child(fio)
		var arg := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = .36; tm.outer_radius = .42
		arg.mesh = tm
		arg.material_override = mt
		arg.position = Vector3(.95, 0, 0)
		arg.rotation.x = .25
		pivo.add_child(arg)
		m3.pivo = pivo
		m3.dir = 1.0
		m3.xant = XA
	elif f.id == "saco":
		mundo.montar(jogo, tela, Vector2(W, H), _cor_chao(.0))
		mundo.camera(Vector3(-.2, 4.9, 11.0), Vector3(-.2, .6, .7), 40.0)
		mundo.caixa(Vector3(X0 - .5, .015, 0), Vector3(.18, .03, 6.2), Color("#fbefd5"))     # largada
		for z in [1.82, .08, -1.67]:
			mundo.caixa(Vector3((X0 + X1) / 2, .012, z), Vector3(X1 - X0 + 1.4, .02, .07), Color(1, 1, 1, .9))   # divisórias
		for z in [-2.75, 2.75]:
			mundo.caixa(Vector3(X1 + .6, 1.3, z), Vector3(.14, 2.6, .14), Color("#5a3b22"))
		mundo.caixa(Vector3(X1 + .6, 2.45, 0), Vector3(.12, .5, 5.6), Color("#e8584a"))       # faixa de chegada
		mundo.caixa(Vector3(X1 + .6, .012, 0), Vector3(.5, .02, 5.4), Color("#fbefd5"))
		for x in [-7.0, -4.0, -1.0, 2.0, 5.0, 8.0]:
			mundo.peca("cerca", Vector3(x, 0, -3.7))
		mundo.peca("arquibancada", Vector3(0, 0, -5.8))
		mundo.peca("araucaria_a", Vector3(-8.0, 0, -4.6))
		mundo.peca("araucaria_b", Vector3(8.8, 0, -5.0), 70.0)
		mundo.peca("bandeirinhas", Vector3(-4.5, 0, -3.2))
		mundo.peca("bandeirinhas", Vector3(1.5, 0, -3.2))
		m3.plateia = mundo.plateia(PLATEIA, Vector3(-7.4, 0, -4.5), Vector3(7.4, 0, -4.5), -PI / 2.0)
		var ids := ["guri", "padeira", "vovo"]
		var corr: Array = []
		for i in 4:
			var o: Node3D = mundo.juca() if i == 0 else mundo.morador(ids[i - 1], String(f.riv[i - 1]))
			var w := Node3D.new()
			mundo.raiz.add_child(w)
			o.get_parent().remove_child(o)
			w.add_child(o)
			var saco := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = .27; cm.bottom_radius = .31; cm.height = .8
			saco.mesh = cm
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color("#a8814a")
			mt.roughness = 1.0
			saco.material_override = mt
			saco.position = Vector3(0, .4, 0)
			w.add_child(saco)
			var faixa := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = .25; tm.outer_radius = .33
			faixa.mesh = tm
			faixa.material_override = mt
			faixa.position = Vector3(0, .8, 0)
			w.add_child(faixa)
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
	if g.f.id == "rodeio":
		_cena_rodeio(dt)
	elif g.f.id == "saco":
		_cena_saco(dt)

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
	MUNDO.tocar(cav, "parado")
	MUNDO.tocar(ju, "sentado_cadeira")
	mundo.sentar(ju, cav)
	var pivo: Node3D = m3.pivo
	var girando: bool = g.fase == "jogando" and float(g.fim_rodada) <= 0.0
	pivo.visible = girando
	pivo.position = ju.position + Vector3(.1, 2.35, 0)
	pivo.rotation.y -= dt * 9.0

## O laço sai da mão do Juca e cai na vaca (acerto) ou na frente dela (erro).
func _laco_3d(acertou: bool) -> void:
	var m3: Dictionary = g.m3
	var mundo: Node = g.mundo
	var vaca: Node3D = m3.vaca
	var ju: Node3D = m3.juca
	MUNDO.uma_vez(ju, "jogar")
	mundo.poeira(m3.cav.position + Vector3(0, .1, 0), Color(.8, .7, .5, .7), 10, 1.2, .6)
	if m3.has("anel") and is_instance_valid(m3.anel):
		(m3.anel as Node).queue_free()
	var anel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .42; tm.outer_radius = .5
	anel.mesh = tm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#d8b45a")
	anel.material_override = mt
	anel.position = ju.position + Vector3(.9, 2.7, 0)
	mundo.raiz.add_child(anel)
	m3.anel = anel
	var alvo := Vector3(vaca.position.x, 1.05 if acertou else .06, vaca.position.z)
	if not acertou:
		alvo.x -= float(m3.dir) * 1.5
	var tw := anel.create_tween()
	tw.tween_property(anel, "position", alvo + Vector3(0, 1.4 if acertou else .7, 0), .4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(anel, "position", alvo, .18)
	if acertou:
		tw.parallel().tween_property(anel, "scale", Vector3(.62, .62, .62), .18)
	tw.tween_callback(func():
		if g.is_empty() or not g.has("mundo"):
			return
		if acertou:
			mundo.fogos(alvo + Vector3(0, .6, 0), Color("#ffd36b"))
			mundo.poeira(alvo, Color(1, .9, .4, .9), 16, 2.0, .7)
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
			pulo = absf(sin(float(g.t) * 11.0 + i * 1.7)) * .3
		c.ant = lerpf(float(c.ant), pos, minf(1.0, dt * 8.0)) if anda else pos
		if i == 0 and not anda:
			c.ant = pos
		# poeira a cada aterrissagem
		var no_ar := pulo > .12
		if c.voo and not no_ar:
			mundo.poeira(Vector3(x, .05, LANES[i]), Color(.8, .72, .52, .7), 6, .9, .5)
		c.voo = no_ar
		w.position = Vector3(x, pulo, LANES[i])
		MUNDO.tocar(c.o, "pular" if (anda or pos >= 100.0) else "parado", 1.0)
		if pos >= 100.0:
			MUNDO.tocar(c.o, "comemorar")
			if not c.fim:
				c.fim = true
				m3.vibra = 1.5
				mundo.fogos(Vector3(x, 2.0, LANES[i]), Color("#ffd36b") if i == 0 else Color("#8fd0ff"))
				if i == 0:
					_letreiro("Chegou!", true)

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
	# a dica fica no alto e some depois da contagem
	var a := 1.0
	if g.fase != "contagem":
		a = clampf(3.2 - float(g.t), 0.0, 1.0) if int(g.get("rodada", 0)) == 0 and g.fase == "jogando" else 0.0
	if ajuda != "" and a > 0.0:
		var tw: float = hud.fonte_b.get_string_size(ajuda, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_chip(c, Vector2(S.x / 2 - (tw + 24) / 2, 14), ajuda, 20, false, a)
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

## Sombra no chão, corpo e cabeça: o jogador e os rivais.
func _boneco(c: Control, p: Vector2, cor: Color, esc := 1.0, chapeu := true) -> void:
	c.draw_set_transform(p + Vector2(0, 17 * esc), 0, Vector2(1, .35))
	c.draw_circle(Vector2.ZERO, 14 * esc, Color(0, 0, 0, .3))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	c.draw_rect(Rect2(p + Vector2(-8, -3) * esc, Vector2(16, 20) * esc), cor)
	c.draw_circle(p + Vector2(0, -10) * esc, 8 * esc, Color("#e0b27e"))
	if chapeu:
		c.draw_rect(Rect2(p + Vector2(-12, -17) * esc, Vector2(24, 4) * esc), Color("#4a3320"))
		c.draw_rect(Rect2(p + Vector2(-7, -23) * esc, Vector2(14, 7) * esc), Color("#4a3320"))

func _bandeirinhas(c: Control, y: float) -> void:
	var cores := [Color("#e8584a"), Color("#f2c14e"), Color("#7fb069"), Color("#5bc0de")]
	c.draw_line(Vector2(0, y), Vector2(W, y + 8), Color("#2e1c10"), 2)
	for k in 16:
		var x := 20.0 + k * 38.0
		var yy := y + x / W * 8.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, yy), Vector2(x + 8, yy), Vector2(x, yy + 18)]), cores[k % 4])

func _arvore(c: Control, p: Vector2, esc := 1.0, cor := Color("#3f6b2c")) -> void:
	c.draw_rect(Rect2(p + Vector2(-4, 0) * esc, Vector2(8, 28) * esc), Color("#5a3b22"))
	c.draw_circle(p + Vector2(0, -6) * esc, 22 * esc, cor)
	c.draw_circle(p + Vector2(-14, 6) * esc, 16 * esc, cor.darkened(.1))
	c.draw_circle(p + Vector2(14, 6) * esc, 16 * esc, cor.lightened(.08))

func _desenhar() -> void:
	if g.is_empty() or not is_instance_valid(g.no):
		return
	var c: Control = g.no
	if g.has("mundo"):
		_hud_3d(c)
		var S := _tam(c)
		if g.fase == "contagem":
			c.draw_circle(Vector2(S.x / 2, S.y / 2 - 20), 64, Color(0, 0, 0, .45))
			_txt(c, Vector2(0, S.y / 2 + 10), str(3 - int(float(g.t) / .8)) if float(g.t) < 2.4 else "VAI!", 90, hud.OURO, S.x, HORIZONTAL_ALIGNMENT_CENTER)
		elif g.fase == "acabou":
			c.draw_rect(Rect2(0, S.y / 2 - 64, S.x, 78), Color(0, 0, 0, .55))
			_txt(c, Vector2(0, S.y / 2 - 2), "Fim!", 64, hud.OURO, S.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	match g.f.jogo:
		"corrida":
			_desenho_corrida(c)
		"alvo":
			_desenho_alvo(c)
		"pegar":
			_desenho_pegar(c)
		"barra":
			_desenho_barra(c)
		"ritmo":
			_desenho_ritmo(c)
	c.draw_rect(Rect2(0, 0, W, H), hud.LUZ_MADEIRA, false, 4)
	if g.fase == "contagem":
		c.draw_circle(Vector2(W / 2, H / 2), 54, Color(0, 0, 0, .45))
		_txt(c, Vector2(0, H / 2 + 26), str(3 - int(float(g.t) / .8)) if float(g.t) < 2.4 else "VAI!", 80, hud.OURO, W, HORIZONTAL_ALIGNMENT_CENTER)
	elif g.fase == "acabou":
		c.draw_rect(Rect2(0, H / 2 - 44, W, 78), Color(0, 0, 0, .55))
		_txt(c, Vector2(0, H / 2 + 20), "Fim!", 64, hud.OURO, W, HORIZONTAL_ALIGNMENT_CENTER)

func _desenho_corrida(c: Control) -> void:
	var modo: String = g.f.modo
	var fundo: Color = {"saco": Color("#a8935a"), "natacao": Color("#3f87a6"), "galope": Color("#6f9a45")}[modo]
	c.draw_rect(Rect2(0, 0, W, H), fundo)
	var nomes: Array = ["Juca"] + g.f.riv
	var cores := [Color("#e8584a"), Color("#f2c14e"), Color("#4f9a5a"), Color("#8a6bc2")]
	var x0 := 120.0
	var comp := 440.0
	var alt := (H - 30.0) / 4.0
	_bandeirinhas(c, 2)
	for i in 4:
		var y := 26.0 + i * alt
		c.draw_rect(Rect2(0, y, W, alt - 3), fundo.lightened(.06 if i % 2 == 0 else -.04))
		if modo == "natacao":
			for k in 16:
				var xx := fmod(k * 40.0 + float(g.t) * 25.0, W)
				c.draw_arc(Vector2(xx, y + alt - 12), 8, PI + .4, TAU - .4, 8, fundo.lightened(.35), 2)
			for k in 12:
				c.draw_circle(Vector2(x0 + k * 40, y), 4, Color("#f2c14e") if k % 2 == 0 else Color("#e8584a"))
		var x := minf(x0 + float(g.pos[i]) / 100.0 * comp, x0 + comp)
		var pe := Vector2(x, y + alt * .5)
		if modo == "saco":
			c.draw_rect(Rect2(pe + Vector2(-13, 2), Vector2(26, 22)), Color("#8a6a3a"))
			c.draw_rect(Rect2(pe + Vector2(-13, 2), Vector2(26, 4)), Color("#5a3b22"))
			pe.y -= absf(sin(float(g.t) * 14.0 + i)) * 6.0 if float(g.t) > 0 else 0.0
		if modo == "galope":
			c.draw_rect(Rect2(pe + Vector2(-26, 2), Vector2(50, 18)), Color("#5a3b22"))
			c.draw_rect(Rect2(pe + Vector2(18, -8), Vector2(12, 16)), Color("#5a3b22"))
			for lx in [-22, -8, 8, 20]:
				c.draw_rect(Rect2(pe + Vector2(lx, 18), Vector2(4, 12)), Color("#3a2616"))
			pe.y -= 12
		if modo == "natacao":
			c.draw_circle(pe + Vector2(0, 6), 9, Color("#e0b27e"))
			c.draw_rect(Rect2(pe + Vector2(-9, 2), Vector2(18, 4)), cores[i])
			c.draw_arc(pe + Vector2(-10, 12), 8, 0, PI, 8, Color(1, 1, 1, .8), 2)
		else:
			_boneco(c, pe + Vector2(0, -2), cores[i], .9)
		_txt(c, Vector2(8, y + alt * .5 + 6), String(nomes[i]).left(14), 16, hud.OURO if i == 0 else hud.CREME)
	c.draw_rect(Rect2(x0 + comp + 26, 26, 8, H - 26), Color("#fbefd5"))
	for k in 8:
		c.draw_rect(Rect2(x0 + comp + 34, 26 + k * 38, 8, 19), Color("#2e1c10"))
	if modo == "natacao" or modo == "galope":
		var v: float = g.folego if modo == "natacao" else g.est
		c.draw_rect(Rect2(8, H - 22, 200, 14), Color("#2e1c10"))
		c.draw_rect(Rect2(10, H - 20, 196 * v, 10), Color("#7fd7ff") if modo == "natacao" else Color("#f2c14e"))
		_txt(c, Vector2(216, H - 10), "fôlego (Espaço)" if modo == "natacao" else "energia do cavalo", 14)

func _desenho_alvo(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("#8aa35a"))
	c.draw_rect(Rect2(0, 0, W, 60), Color("#bcd8e8"))
	for x in [60.0, 190.0, 330.0, 470.0, 590.0]:
		_arvore(c, Vector2(x, 44), 1.0)
	for k in 16:
		c.draw_rect(Rect2(k * 42 + 2, 70, 6, 24), Color("#7a5a30"))
	c.draw_rect(Rect2(0, 76, W, 5), Color("#9a7a48"))
	c.draw_rect(Rect2(0, H - 60, W, 60), Color("#7a9249"))
	var ox: float = g.ox
	_boneco(c, Vector2(ox, 122), Color("#2a5d8a"), 1.5)
	_txt(c, Vector2(ox - 42, 168), "Tio Nestor", 15)
	var px: float = g.px
	_boneco(c, Vector2(px, H - 44), Color("#d9423a") if float(g.flash) > 0.0 else Color("#7a2c24"), 1.5)
	_txt(c, Vector2(px - 18, H - 8), "Juca", 15)
	for t in g.tom:
		c.draw_circle(Vector2(float(t.x), float(t.y)), 10, Color("#d9301f"))
		c.draw_circle(Vector2(float(t.x) - 3, float(t.y) - 3), 3, Color("#f08a7e"))
		c.draw_rect(Rect2(float(t.x) - 3, float(t.y) - 12, 6, 3), Color("#3f7a2c"))
	for q in g.fx:
		c.draw_circle(Vector2(float(q.x), float(q.y) + 70), 14 + float(q.t) * 70, Color(.85, .1, .1, .6 - float(q.t)))

func _desenho_pegar(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("#5c8a40"))
	c.draw_rect(Rect2(0, H - 60, W, 60), Color("#7a6a3a"))
	for x in [70.0, 210.0, 350.0, 490.0, 600.0]:
		c.draw_rect(Rect2(x - 7, 0, 14, 90), Color("#4a3320"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 60, 40), Vector2(x, 0), Vector2(x + 60, 40)]), Color("#2d5a2a"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 48, 22), Vector2(x, -22), Vector2(x + 48, 22)]), Color("#2d5a2a").lightened(.08))
	for it in g.itens:
		var p := Vector2(float(it.x), float(it.y))
		if bool(it.ouri):
			c.draw_circle(p, 14, Color("#3a2a1c"))
			for k in 10:
				c.draw_line(p, p + Vector2.from_angle(k * TAU / 10) * 21, Color("#7b5a38"), 2)
		else:
			c.draw_circle(p, 10, Color("#7a4a26"))
			c.draw_circle(p + Vector2(-3, -4), 3, Color("#c28d5a"))
	var cx: float = g.cx
	var cor := Color("#d9423a") if float(g.flash) > 0.0 else Color("#c99a5a")
	c.draw_rect(Rect2(cx - 42, H - 56, 84, 36), cor)
	for k in 4:
		c.draw_line(Vector2(cx - 42 + k * 28, H - 56), Vector2(cx - 42 + k * 28, H - 20), cor.darkened(.35), 2)
	c.draw_rect(Rect2(cx - 48, H - 62, 96, 8), cor.darkened(.25))
	_boneco(c, Vector2(cx, H - 22), Color("#7a2c24"), .8)

func _desenho_barra(c: Control) -> void:
	var modo: String = g.f.modo
	if modo == "vaivem":
		c.draw_rect(Rect2(0, 0, W, H), Color("#b89b66"))
		c.draw_rect(Rect2(0, 0, W, 70), Color("#8a6a3a"))
		for k in 14:
			c.draw_rect(Rect2(k * 48 + 6, 20, 8, 50), Color("#5a3b22"))
		c.draw_rect(Rect2(0, 32, W, 6), Color("#6b4a2a"))
		c.draw_rect(Rect2(0, 52, W, 6), Color("#6b4a2a"))
		_bandeirinhas(c, 2)
	elif modo == "esquenta":
		c.draw_rect(Rect2(0, 0, W, H), Color("#5a2f18"))
		c.draw_rect(Rect2(0, 190, W, 70), Color("#2a1810"))
	else:
		c.draw_rect(Rect2(0, 0, W, 120), Color("#bcd8e8"))
		c.draw_rect(Rect2(0, 120, W, H - 120), Color("#4f93b3"))
		for k in 10:
			c.draw_arc(Vector2(30 + k * 62, 150 + (k % 3) * 28), 12, PI + .3, TAU - .3, 8, Color(1, 1, 1, .35), 2)
	var marcas: Array = g.marcas
	for k in int(g.n):
		var p := Vector2(W / 2 + (k - (int(g.n) - 1) / 2.0) * 36, H - 26)
		c.draw_circle(p, 11, Color("#6fae3e") if (k < marcas.size() and marcas[k]) else (Color("#b5523a") if k < marcas.size() else Color(0, 0, 0, .35)))
		c.draw_arc(p, 11, 0, TAU, 24, hud.OURO, 2, true)
	if modo == "reacao":
		var fisgou: bool = g.estado == "fisgou"
		var y := 170.0 + (36.0 if fisgou else sin(float(g.t) * 3.0) * 5.0)
		c.draw_line(Vector2(W / 2 + 90, 30), Vector2(W / 2, y), Color("#fbefd5"), 2)
		c.draw_circle(Vector2(W / 2, y), 11, Color("#d9423a"))
		c.draw_rect(Rect2(W / 2 - 11, y - 1, 22, 11), Color("#fbefd5"))
		c.draw_arc(Vector2(W / 2, 205 + (36 if fisgou else 0)), 26 + (sin(float(g.t) * 8) * 6 if fisgou else 0), 0, TAU, 20, Color(1, 1, 1, .5), 3)
		_boneco(c, Vector2(W / 2 + 100, 60), Color("#2a5d8a"), 1.4)
		if fisgou:
			_txt(c, Vector2(0, 96), "PUXA!", 64, hud.OURO, W, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var x0 := 40.0
	var w := W - 80.0
	var by := 130.0
	c.draw_style_box(jogo.paineis._fundo(hud.BORDA, hud.LUZ_MADEIRA), Rect2(x0 - 6, by - 6, w + 12, 56))
	if modo == "esquenta":
		for i in 40:
			var t := i / 40.0
			c.draw_rect(Rect2(x0 + t * w, by, w / 40 + 1, 44), Color("#e88f8f").lerp(Color("#8a4a28"), clampf(t * 1.6, 0, 1)).lerp(Color("#1c1410"), clampf((t - .75) * 4, 0, 1)))
		_txt(c, Vector2(x0, by + 72), "cru", 15)
		_txt(c, Vector2(x0 + w - 56, by + 72), "carvão", 15)
		for k in 9:
			var chama := 10.0 + sin(float(g.t) * 12.0 + k) * 5.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(36 + k * 68, 250), Vector2(54 + k * 68, 250), Vector2(45 + k * 68, 232 - chama)]), Color("#f2711c"))
	else:
		c.draw_rect(Rect2(x0, by, w, 44), Color("#2e1c10"))
	var a: float = g.alvo
	var l: float = g.larg
	c.draw_rect(Rect2(x0 + (a - l / 2) * w, by, l * w, 44), Color("#6fae3e", .92))
	c.draw_rect(Rect2(x0 + (a - l / 6) * w, by, l / 3 * w, 44), Color("#a5dc62"))
	var mx := x0 + clampf(_pos_barra(), 0, 1) * w
	c.draw_rect(Rect2(mx - 3, by - 14, 6, 72), hud.CREME)
	c.draw_colored_polygon(PackedVector2Array([Vector2(mx - 9, by - 22), Vector2(mx + 9, by - 22), Vector2(mx, by - 10)]), hud.OURO)

func _desenho_ritmo(c: Control) -> void:
	var cf: Dictionary = RITMOS[g.f.modo]
	var n := int(cf.col)
	var cw := W / n
	var noite: bool = g.f.modo == "fogos"
	var ylinha := H - 64.0
	if noite:
		c.draw_rect(Rect2(0, 0, W, H), Color("#0c1230"))
		for k in 40:
			c.draw_circle(Vector2(fmod(k * 97.0, W), fmod(k * 53.0, H - 90)), 1.3, Color(1, 1, 1, .6))
		c.draw_rect(Rect2(0, H - 52, W, 52), Color("#16224a"))
	else:
		c.draw_rect(Rect2(0, 0, W, H), Color("#3a2416"))
		for k in 10:
			c.draw_rect(Rect2(0, k * 36, W, 2), Color(0, 0, 0, .18))
		_bandeirinhas(c, 2)
	for i in n:
		c.draw_rect(Rect2(i * cw + 3, 24, cw - 6, H - 24), Color(1, 1, 1, .06))
		var rot: Array = {4: ["←", "↓", "↑", "→"], 3: ["←", "↑", "→"]}[n]
		c.draw_circle(Vector2((i + .5) * cw, ylinha), 28, Color(String(cf.cores[i]), .3))
		c.draw_arc(Vector2((i + .5) * cw, ylinha), 28, 0, TAU, 28, Color(String(cf.cores[i])), 4, true)
		_txt(c, Vector2(i * cw, H - 10), rot[i], 26, hud.CREME, cw, HORIZONTAL_ALIGNMENT_CENTER)
	for nt in g.notas:
		if int(nt.e) != 0:
			continue
		var y: float = ylinha - (float(nt.t) - float(g.t)) / float(cf.queda) * (ylinha - 40.0)
		if y > 10.0 and y < H:
			var p := Vector2((int(nt.l) + .5) * cw, y)
			if noite:
				c.draw_line(p, p + Vector2(0, 36), Color(1, 1, 1, .35), 3)
			c.draw_circle(p, 20, Color(String(cf.cores[int(nt.l)])))
			c.draw_circle(p + Vector2(-6, -6), 6, Color(1, 1, 1, .6))
	for q in g.fx:
		var cor := Color(String(q.cor), 1.0 - float(q.t) / .7)
		var rr := 24.0 + float(q.t) * (170.0 if noite else 60.0)
		var o := Vector2(float(q.x), ylinha - (120.0 * float(q.t) if noite else 0.0))
		if noite:
			for k in 14:
				c.draw_line(o + Vector2.from_angle(k * TAU / 14) * rr * .5, o + Vector2.from_angle(k * TAU / 14) * rr, cor, 4)
		else:
			c.draw_arc(o, rr, 0, TAU, 28, cor, 4, true)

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
