extends Node3D
## Pampa Days: laço principal do sítio.
## Jogador, câmera, colisão, relógio e ciclo de dia/noite, NPCs, animais,
## o quadrado marcado na lavoura e os pequenos movimentos do cenário (água, fumaça, roupas no varal).

const PITCH := deg_to_rad(50.0)
var dist_montado := 1.0     # a câmera se afasta um pouco enquanto o Juca está montado
var pitch := PITCH          # nas cenas a câmera desce (cena.pitch_graus) para mostrar o rosto
const YAW := deg_to_rad(18.0)
## Distância da câmera ao alvo. Ortográfica: não muda o tamanho na tela,
## mas quanto mais perto, mais justa a caixa da sombra (e mais nítida).
const DIST := 40.0
const CY := cos(YAW)
const SY := sin(YAW)
## Conversão das intensidades do three.js para a energia de luz do Godot
## (calibrada comparando capturas das duas versões).
const K_LUZ := 0.046
const K_AMB := 0.084

@onready var mundo: Node3D = $Mundo
@onready var cam: Camera3D = $Camera
@onready var sol_luz: DirectionalLight3D = $Sol
@onready var amb: WorldEnvironment = $Ambiente
@onready var hud: CanvasLayer = $HUD

var mapa: Dictionary
var MW := 64
var MH := 36
var CW := 128
var CH := 72
var colisao := PackedByteArray()

var rng := RandomNumberGenerator.new()
var tm := 0.0
var zoom_u := 1.0
var zoom_conversa := 1.0   # 1 normal; sobe a 1,55 durante conversa e loja
var foco := 0.0
var clock_m := 8.0 * 60.0
var dia := 1
var alvo := Vector3.ZERO
var sol: Node   # sol.gd: o sol anda com a hora e as sombras acompanham
const SOL := preload("res://scripts/sol.gd")

var keys := {}
var joy := {"on": false, "sx": 0.0, "sy": 0.0, "dx": 0.0, "dy": 0.0}

# jogador
var pl := {"x": 33.0, "z": 9.2, "f": -PI / 2, "mv": false}
var jogador: Node3D
var anim_jogador: AnimationPlayer
var correndo := false
var mov := JucaMov.new()   # embalo, freada, virada e ritmo das pernas (juca_mov.gd)

# NPCs, animais e bichos soltos
var npcs: Array = []
var animais: Array = []
var familia: Node     # esposa, filhos e as cenas do casamento (familia.gd)
var amizade: Amizade   # presentes e amizade com os moradores (amizade.gd)
var caes: Node   # Pingo e o pastor alemão (scripts/caes.gd)
var fumacas: Array = []
var folhas: Array = []
var gato_patos: Node3D    # gato_patos.gd: gato do avôol, ratos e patos do açude
var abelhas: Node3D     # abelhas.gd: colmeias, mel e abelhas voando entre as flores
var borboletas: Node3D   # borboletas.gd: monarcas entre as flores, por estação e hora
var silvestres: Node3D   # silvestres.gd: quero-quero, capivara, tatu e ema, só perto da câmera
var roupas: Array = []
var boia: Node3D
var linha: Node3D
# quadrado da lavoura na frente do Juca (grade de 1 m; um saco de semente cobre 3 × 3)
var cursor: Node3D
var barras_cursor: Array = []
var tam_cursor := 1
var quadrado_sel := Vector2i(-1, -1)

# roça, mochila, caixa de remessa e tempo
const ROCA := preload("res://scripts/roca.gd")
const LIMPEZA := preload("res://scripts/limpeza.gd")
const OBRAS := preload("res://scripts/obras.gd")
const IRRIGACAO := preload("res://scripts/irrigacao.gd")
const DECORACAO := preload("res://scripts/decoracao.gd")
const GRAFICOS := preload("res://scripts/graficos.gd")
const PESSOAIS := preload("res://scripts/modelos_pessoais.gd")
const BICHOS := preload("res://scripts/bichos.gd")
const FAMILIA := preload("res://scripts/familia.gd")
const CAVALGADA := preload("res://scripts/cavalgada.gd")
const CAES := preload("res://scripts/caes.gd")
const BORBOLETAS := preload("res://scripts/borboletas.gd")
const SILVESTRES := preload("res://scripts/silvestres.gd")
const ABELHAS := preload("res://scripts/abelhas.gd")
const GATO_PATOS := preload("res://scripts/gato_patos.gd")
const INTERIORES := preload("res://scripts/interiores.gd")
const PORTA_CASA := Vector2(26.5, 10.3)
const POCO := Vector2(32.25, 9.75)
const CAIXA := Vector2(51.5, 16.3)
const HORA_DESMAIO := 26.0 * 60.0   # 2h da madrugada do dia seguinte
const VAGAS := 10
var roca: Node3D
var limpeza: Node3D   # tocos e pedras da lavoura (limpeza.gd)
var irrigacao: Node3D   # valas, roda d'água e cata-vento (irrigacao.gd)
var decoracao: Node3D   # peças de enfeite da casa e do pátio (decoracao.gd)
var obras: Node3D     # bancada do avô, ponte e consertos (obras.gd)
var graficos: Node    # qualidade dos gráficos: alto ou leve (graficos.gd)
var bichos: Node3D    # galinhas, porcos, vacas e ovelhas (bichos.gd)
var cavalgada: Node   # o cavalo do Juca: comprar, montar e descer (cavalgada.gd)
var vaga_cavalo: Dictionary = {}   # entrada do cavalo no mapa (ele só aparece quando alguém o oferece)
var interiores: Node3D   # dentro da casa e das construções (interiores.gd)
const LUGARES := preload("res://scripts/lugares.gd")
const METAS := preload("res://scripts/metas.gd")
const HISTORIA := preload("res://scripts/historia.gd")
const CENA := preload("res://scripts/cena.gd")
const ATIVIDADES := preload("res://scripts/atividades.gd")
const PAINEIS := preload("res://scripts/paineis.gd")
var lugares: Node3D      # Vila, CTG, mata, lagoa e Missões (lugares.gd)
var atividades: Node     # lojas, encomendas, delegado, laço, baile... (atividades.gd)
var cena: Node           # base de cena: gente, câmera, vinheta, música e falas (cena.gd)
var historia: Node       # escolhas e cenas da história (historia.gd, roteiro em HISTORIA.md)
var metas: Node          # metas do dia, caderno do avô e álbum (metas.gd, tecla N)
var paineis: Node        # as janelas dos lugares (paineis.gd)
var clique: Node      # andar clicando com o mouse, opção do menu Jogo (clique_mov.gd)
const CLIQUE := preload("res://scripts/clique_mov.gd")
var niveis := {"machado": 1, "picareta": 1}
## Lenha, pedra, tábua, prego e corda não ocupam a barra: ficam no "paiol"
## (placa embaixo das pilas).
var materiais := {}
var pilas := 200
var mochila: Array = []      # VAGAS posições: {"id", "n"} ou null
var sel := 0
var balde_agua := Itens.BALDE_MAX
var caixa := {}              # item -> quantidade (paga na manhã seguinte)
var chuva := false
var choveu_ontem := false
var geada := 0.0           # força da geada desta manhã (0 = sem geada); derrete com o sol
var geada_agora := 0.0     # quanto dela ainda está no chão nesta hora
var acude_gelado := false  # geada forte: lâmina de gelo no açude de manhã
var dormindo := false
# energia do Juca: cada trabalho gasta (Itens.ENERGIA), dormir recupera, comer a colheita repõe um pouco
## Sobe com a reforma da casa (Itens.AMPLIACOES: 120 e 140).
var ENERGIA_MAX := 100.0
const HORA_ACORDA := 6.0 * 60.0
const HORA_ACORDA_DESMAIO := 9.0 * 60.0
var energia := ENERGIA_MAX
var mates := 0             # mates tomados hoje na cuia (Itens.MATE); zera ao acordar
# salvar: sozinho a cada hora do jogo, ao dormir e quando a página fecha ou some
var ultimo_salvo := ""
var _hora_salva := -1
var _js_salvar: JavaScriptObject
var sorteio := RandomNumberGenerator.new()
var chuva_fx: CPUParticles3D

# luzes da noite e materiais animados
var mats_janela: Array = []
var lampioes: Array = []
var luz_casa: OmniLight3D
var mat_arroio: ShaderMaterial   # agua.gdshader: anima sozinho; "gelo" congela
var mat_acude: ShaderMaterial    # açude do campo do sul: mesma água, quase parada; congela junto
var predios: Array = []   # {x,z,w,d,h,mats:[]}
var ceu: ProceduralSkyMaterial

const SPEED := {"vaca": .5, "porco": .6, "ovelha": .5, "galinha": 1.0, "pinto": .9, "cavalo": .9}
const CENAS_ANIMAIS := {"vaca": "Vaca", "porco": "Porco", "ovelha": "Ovelha", "galinha": "Galinha", "pinto": "Pintinho", "cavalo": "Cavalo"}
const CENAS_NPC := {"vendedor": "SeuBento", "colhedor": "DonaCida", "tratador": "Tonho", "pescador": "SeuLauro", "mae": "DonaCida"}
const FALAS := {
	"mae": "A avó do Juca. Cuida da horta como dá e fica feliz cada vez que vê um pedaço do sítio voltar a funcionar.",
	"esposa": "A esposa do Juca. Cuida do sítio com ele, ajuda numa tarefa por dia e conversa conforme a estação.",
	"vendedor": "O Seu Bento cuida da banca de feira das 7h às 18h e vende o que você deixar com ele.",
	"colhedor": "A Dona Cida colhe as frutas do pomar com a escada e enche as caixas.",
	"tratador": "O Tonho trata as galinhas: abre a porteira cedo e joga milho para elas.",
	"pescador": "O Seu Lauro pesca no trapiche quase todo dia. Diz que o lambari morde mais no fim da tarde."}

func _ready() -> void:
	rng.seed = 1987
	_registrar_teclas()
	mapa = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mapa.json"))
	MW = int(mapa.largura); MH = int(mapa.altura); CW = MW * 2; CH = MH * 2
	colisao = mapa.colisao.to_ascii_buffer()
	for i in colisao.size():
		colisao[i] -= 48
	pl.x = mapa.player.x; pl.z = mapa.player.z; pl.f = mapa.player.f
	alvo = Vector3(pl.x, 0, pl.z)
	_preparar_cenario()
	_criar_personagens()
	sol = SOL.new()
	sol.name = "Ceu"
	add_child(sol)
	sol.iniciar(sol_luz, amb.environment, jogador, K_LUZ, K_AMB)
	_criar_efeitos()
	roca = ROCA.new()
	roca.name = "Roca"
	add_child(roca)
	limpeza = LIMPEZA.new()
	limpeza.name = "Limpeza"
	add_child(limpeza)
	limpeza.iniciar(self)
	roca.iniciar(self)
	marcar_solido(LUGARES.PLACA.x - .25, LUGARES.PLACA.y - .25, LUGARES.PLACA.x + .2, LUGARES.PLACA.y + .2)   # antes das obras: elas guardam a colisão
	obras = OBRAS.new()
	obras.name = "Obras"
	add_child(obras)
	obras.iniciar(self)
	irrigacao = IRRIGACAO.new()
	irrigacao.name = "Irrigacao"
	add_child(irrigacao)
	irrigacao.iniciar(self)
	bichos = BICHOS.new()
	bichos.name = "Bichos"
	add_child(bichos)
	bichos.iniciar(self)
	amizade = Amizade.new()
	familia = FAMILIA.new()
	familia.name = "Familia"
	add_child(familia)
	familia.iniciar(self)
	cavalgada = CAVALGADA.new()
	cavalgada.name = "Cavalgada"
	add_child(cavalgada)
	cavalgada.iniciar(self)
	caes = CAES.new()
	caes.name = "Caes"
	add_child(caes)
	caes.iniciar(self)
	interiores = INTERIORES.new()
	interiores.name = "Interiores"
	add_child(interiores)
	interiores.iniciar(self)
	decoracao = DECORACAO.new()
	decoracao.name = "Decoracao"
	add_child(decoracao)
	decoracao.iniciar(self)
	graficos = GRAFICOS.new()
	graficos.name = "Graficos"
	add_child(graficos)
	graficos.iniciar(self)
	var pessoais := PESSOAIS.new()   # modelos do Tripo de uso pessoal, só se existirem em ../modelos_pessoais
	pessoais.name = "Pessoais"
	add_child(pessoais)
	pessoais.iniciar(self)
	atividades = ATIVIDADES.new()
	atividades.name = "Atividades"
	add_child(atividades)
	atividades.iniciar(self)
	lugares = LUGARES.new()
	lugares.name = "Lugares"
	add_child(lugares)
	lugares.iniciar(self)
	_visual_novo_mae()
	metas = METAS.new()
	metas.name = "Metas"
	add_child(metas)
	metas.iniciar(self)
	historia = HISTORIA.new()
	historia.name = "Historia"
	add_child(historia)
	historia.iniciar(self)
	cena = CENA.new()
	cena.name = "Cena"
	add_child(cena)
	cena.iniciar(self)
	paineis = PAINEIS.new()
	paineis.name = "Paineis"
	add_child(paineis)
	paineis.iniciar(self)
	clique = CLIQUE.new()
	clique.name = "CliqueMov"
	add_child(clique)
	clique.iniciar(self)
	sorteio.randomize()
	mochila.resize(VAGAS)
	var salvo := Salvar.ler()
	if salvo.is_empty():
		# jogo novo: a mochila começa vazia; as ferramentas estão no baú da casa (interiores "Baú do avô").
		# Nos testes sem tela o kit já vem na mochila (os testes contam com ele), a não ser que peçam set_meta("vazio", true).
		if DisplayServer.get_name() == "headless" and not has_meta("vazio"):
			for it in KIT_TESTE:
				guardar(it[0], it[1])
	else:
		Salvar.aplicar(self, salvo)
		if not historia.fatos.has("bau_pego"):
			historia.fatos["bau_pego"] = true   # jogo salvo antes do baú: já tem as ferramentas, não ganha de novo
		if bichos.quantos("ovelha") > 0:
			dar_tesoura()   # e antes da tesoura: quem já tem ovelha ganha
	aplicar_estacao()
	_criar_chuva()
	chuva_fx.emitting = chuva
	# na versão web, ?hora=18.5 no endereço começa o dia nessa hora (bom para testar a luz)
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('hora')")
		if q != null and str(q).is_valid_float():
			clock_m = clampf(float(str(q)), 0.0, 25.9) * 60.0
	get_viewport().size_changed.connect(_ajustar_camera)
	_ajustar_camera()
	hud.iniciar(self)
	if salvo.is_empty() and DisplayServer.get_name() != "headless":
		_abertura_do_jogo()
	if OS.has_feature("web"):   # ?cena=mae_horta no endereço mostra essa cena da história (para captura)
		var qc = JavaScriptBridge.eval("new URLSearchParams(location.search).get('cena')")
		if qc != null and str(qc) != "":
			get_tree().create_timer(2.0).timeout.connect(func():
				while hud.tela_inicial_aberta:   # espera sair do menu inicial (Continuar ou Novo jogo)
					await get_tree().create_timer(0.5).timeout
				if str(qc).begins_with("fala:"):   # ?cena=fala:medica|Dra. Helena abre uma conversa comum (e um aviso)
					var par := str(qc).substr(5).split("|")   # ?cena=fala:medica|Dra. Helena
					atividades._fala(par[0], par[1], "Buenas, Juca! Faz tempo que eu queria conversar contigo sobre o posto e sobre como anda a saúde da tua avó. Se precisar de algo, é só chamar, tá?", [["Mais uma pergunta, por favor", func(): pass], ["Dar presente", func(): pass]])
					await get_tree().create_timer(1.0).timeout
					hud.aviso("Aviso de teste: o texto quebra em linhas e não cobre o relógio.")   # só para conferir o aviso nas capturas
				else:
					historia.ver_cena(str(qc)))
	lugares.retomar(salvo.get("lugar", []))
	atividades.mina.retomar()
	_hora_salva = int(clock_m / 60.0)
	_ligar_salvar_web()
	if not salvo.is_empty():
		ultimo_salvo = _quando()
		hud.aviso("Bem-vindo de volta! O jogo continua de onde parou.")

# ---------------------------------------------------------------- salvar
func salvar() -> bool:
	if dormindo or hud.tela_inicial_aberta:   # na tela inicial nada é gravado
		return false
	var ok := Salvar.gravar(self)
	if ok:
		ultimo_salvo = _quando()
	return ok

## Salva no meio de uma troca de lugar, com a cortina fechada (dormindo = true).
func salvar_logo() -> void:
	if Salvar.gravar(self):
		ultimo_salvo = _quando()

func _quando() -> String:
	return "%s, %02d:%02d" % [Calendario.titulo(dia), int(clock_m / 60.0) % 24, int(fmod(clock_m, 60.0))]

## No navegador: salva quando a aba some ou a página fecha (o localStorage grava na hora).
func _ligar_salvar_web() -> void:
	if not OS.has_feature("web"):
		return
	_js_salvar = JavaScriptBridge.create_callback(func(_a):
		if is_inside_tree():
			salvar())
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _js_salvar)
	JavaScriptBridge.get_interface("window").addEventListener("pagehide", _js_salvar)

func _exit_tree() -> void:
	if _js_salvar:
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _js_salvar)
		JavaScriptBridge.get_interface("window").removeEventListener("pagehide", _js_salvar)
		_js_salvar = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		salvar()

func comecar_de_novo() -> void:
	Salvar.apagar()
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- energia
## Gasta a energia de um trabalho. Chegando a zero, o Juca desmaia.
func cansar(trabalho: String, vezes: int = 1) -> void:
	var antes := energia
	energia = maxf(0.0, energia - float(Itens.ENERGIA[trabalho]) * vezes * atividades.esforco())
	if energia <= 0.0:
		hud.aviso("O Juca não aguenta mais...")
		get_tree().create_timer(.9).timeout.connect(func(): dormir(true, true))
	elif antes > 10.0 and energia <= 10.0:
		hud.aviso("O Juca mal se aguenta em pé. Vá dormir ou coma alguma coisa.")
	elif antes > 30.0 and energia <= 30.0:
		hud.aviso("O Juca está ficando cansado.")

## O que o avô deixou no baú da casa: enxada, regador, machado e picareta nível 1, a cuia e uma semente.
const KIT_DO_BAU := [["pa", 1], ["balde", 1], ["machado", 1], ["sem_cenoura", 1]]
## Nos testes sem tela a mochila já vem com tudo (picareta e cuia também, que o jogador compra na caixa de remessa).
const KIT_TESTE := [["pa", 1], ["balde", 1], ["machado", 1], ["picareta", 1], ["cuia", 1], ["sem_cenoura", 4]]

## Pega o que está no baú (uma vez só). Devolve false se já pegou.
func pegar_bau() -> bool:
	if historia.fatos.has("bau_pego"):
		return false
	historia.fatos["bau_pego"] = true
	for it in KIT_DO_BAU:
		guardar(it[0], it[1])
	return true

## Jogo novo: depois do menu inicial passa a historinha de abertura (Esc pula).
func _abertura_do_jogo() -> void:
	if has_meta("sem_abertura"):   # capturas e testes que não querem a historinha
		return
	while hud.tela_inicial_aberta:
		await get_tree().create_timer(0.4).timeout
	await get_tree().create_timer(0.6).timeout
	historia.ver_cena("abertura_jogo")

## A cuia de chimarrão vem com o Juca. Jogo salvo de antes dela: entra na primeira vaga livre.
## Dá um item que o Juca tem um só (ferramenta), se ainda não tem e se cabe.
func dar(id: String) -> bool:
	return contar(id) == 0 and guardar(id, 1)

func dar_cuia() -> bool:
	return contar("cuia") == 0 and guardar("cuia", 1)

## A tesoura de tosquia vem com a primeira ovelha (bichos.comprar) e só ela tira a lã.
func dar_tesoura() -> bool:
	return contar("tesoura") == 0 and guardar("tesoura", 1)

## Id do item escolhido na barra ("" se a vaga está vazia).
func item_na_mao() -> String:
	return mochila[sel].id if mochila[sel] != null else ""

## Foice: colhe os pés prontos do quadrado e dos 8 em volta, num golpe só.
func ceifar(q: Vector2i) -> void:
	var prontos: Array = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var v := q + Vector2i(dx, dz)
			if roca.pronta(v):
				prontos.append(v)
	if prontos.is_empty():
		hud.aviso(_estado_planta(q) if roca.tem_planta(q) else "Nada pronto para colher aqui em volta.")
		return
	_acao("cortando", "Foice", func():
		var ganhos := {}
		var cheia := false
		for v in prontos:
			var item: String = Itens.CULTURAS[roca.plantas[v].cultura].item
			if not cabe(item):
				cheia = true
				continue
			var r: String = roca.colher(v)
			if r != "":
				guardar(r, 1)
				ganhos[r] = int(ganhos.get(r, 0)) + 1
		cansar("ceifar")
		var p: Array = []
		for it in ganhos:
			p.append(Itens.plural(it, ganhos[it]))
		hud.aviso(("Colheu " + Itens.juntar(p) + "." if not p.is_empty() else "") + (" A mochila encheu." if cheia else "")), 1.4)

## Vara de pesca: uma lançada. O peixe sai do sorteio de Itens.PEIXES (fim da tarde morde mais).
func pescar() -> void:
	var peixes: Array = atividades.peixes()   # a lagoa e a mata têm os seus
	if peixes.is_empty():
		peixes = Itens.PEIXES
	if not peixes.any(func(p): return cabe(p[0])):
		hud.aviso("A mochila está cheia.")
		return
	_acao("pescar_esperar", "Vara", func():
		cansar("pescar")
		var peixe := sortear_peixe(sorteio.randf(), fmod(clock_m / 60.0, 24.0), peixes)
		if peixe == "" or not cabe(peixe):
			hud.aviso("Só beliscou... o peixe levou a isca." if peixe == "" else "Fisgou, mas não tem lugar na mochila.")
			return
		guardar(peixe, 1)
		hud.aviso("Fisgou %s!" % Itens.plural(peixe, 1)), 2.6)

## Sorteio da pesca: r de 0 a 1 e a hora do dia. Vazio = não pegou nada.
static func sortear_peixe(r: float, hora: float, peixes: Array = Itens.PEIXES) -> String:
	var mult: float = Itens.PESCA_TARDE if hora >= 16.0 and hora < 19.0 else 1.0
	var soma := 0.0
	for p in peixes:
		soma += float(p[1]) * mult
		if r < soma:
			return p[0]
	return ""

## Tomar um mate na cuia (F com a cuia na mão): repõe energia, uns mates por dia.
func tomar_mate() -> void:
	if mates >= int(Itens.MATE.por_dia):
		hud.aviso("A erva já lavou: amanhã cedo o Juca ceva um mate novo.")
		return
	if energia >= ENERGIA_MAX:
		hud.aviso("Energia cheia. O mate fica para quando bater o cansaço.")
		return
	var ganho := float(Itens.MATE.energia)
	_acao("usar_item", "Cuia", func():
		mates += 1
		energia = minf(ENERGIA_MAX, energia + ganho)
		hud.atualizar_barra()
		var resta: int = int(Itens.MATE.por_dia) - mates
		hud.aviso("Tomou um mate. +%d de energia. %s" % [int(ganho),
			"A erva lavou: só amanhã de novo." if resta == 0 else "A erva ainda rende %d mate%s hoje." % [resta, "" if resta == 1 else "s"]]))

## Comer uma colheita da mão: repõe energia.
func _oferecer_comer(id: String) -> void:
	var ganho: int = int(Itens.ITENS[id].get("energia", 0))
	if energia >= ENERGIA_MAX:
		hud.aviso("O Juca está sem fome: a energia está cheia.")
		return
	var nome := Itens.plural(id, 1)
	var v := "Beber" if id in ["leite", "cha", "fortificante"] else "Comer"
	hud.perguntar(v + "?", "%s %s? Devolve %d de energia (você está com %d de %d)." % [v, nome, ganho, int(energia), int(ENERGIA_MAX)],
		[[v, func():
			tirar(sel, 1)
			energia = minf(ENERGIA_MAX, energia + ganho)
			_acao("interagir", "")
			hud.aviso("%s %s. +%d de energia." % ["Bebeu" if v == "Beber" else "Comeu", nome, ganho])], ["Agora não", func(): pass]])

# ---------------------------------------------------------------- teclado
func _registrar_teclas() -> void:
	var mapa_teclas := {
		"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
		"correr": [KEY_SHIFT], "ver_area": [KEY_E, KEY_SPACE, KEY_ENTER], "mapa": [KEY_M], "hora": [KEY_H], "calendario": [KEY_C], "caderno": [KEY_N],
		"fechar": [KEY_ESCAPE], "usar": [KEY_F], "proximo": [KEY_Q, KEY_TAB], "aproximar": [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD], "afastar": [KEY_MINUS, KEY_KP_SUBTRACT]}
	for acao in mapa_teclas:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
			for k in mapa_teclas[acao]:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(acao, ev)
	for i in VAGAS:
		var a := "vaga%d" % i
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_1 + i if i < 9 else KEY_0
			InputMap.action_add_event(a, ev)

func _unhandled_input(ev: InputEvent) -> void:
	if hud.painel_aberto or dormindo:
		if ev.is_action_pressed("fechar") and hud.painel_aberto:
			hud.fechar_painel()
		return
	for i in VAGAS:
		if ev.is_action_pressed("vaga%d" % i):
			escolher(i)
			return
	if clique.entrada(ev):
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and _tecla_teste(ev.physical_keycode):
		return
	if ev.is_action_pressed("proximo"):
		escolher((sel + 1) % VAGAS)
	elif ev.is_action_pressed("ver_area"):
		hud.alternar_ficha()
	elif ev.is_action_pressed("mapa"):
		hud.alternar_mapa()
	elif ev.is_action_pressed("calendario"):
		hud.abrir_calendario()
	elif ev.is_action_pressed("caderno"):
		metas.abrir()
	elif ev.is_action_pressed("hora"):
		if hud.modo_teste():   # pular o tempo é de bastidor
			avancar_hora()
	elif ev.is_action_pressed("usar"):
		usar()
	elif ev.is_action_pressed("fechar"):
		hud.fechar_ficha()
		if hud.mapa_aberto:
			hud.alternar_mapa()
	elif ev.is_action_pressed("aproximar"):
		set_zoom(zoom_u * 1.15)
	elif ev.is_action_pressed("afastar"):
		set_zoom(zoom_u / 1.15)
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			set_zoom(zoom_u * 1.1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			set_zoom(zoom_u / 1.1)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			# arrastar na tela funciona como um joystick (toque ou mouse)
			joy.on = ev.pressed
			joy.sx = ev.position.x; joy.sy = ev.position.y; joy.dx = 0.0; joy.dy = 0.0
	elif ev is InputEventMouseMotion and joy.on:
		joy.dx = ev.position.x - joy.sx
		joy.dy = ev.position.y - joy.sy

func avancar_hora() -> void:
	clock_m += 180.0

func set_zoom(z: float) -> void:
	zoom_u = clampf(z, 0.5, 2.4)
	_ajustar_camera()

func _ajustar_camera() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.x / s.y < 1.2:
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = 16.0 / (zoom_u * zoom_conversa)
	else:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.size = 26.0 / (zoom_u * zoom_conversa)
	# a sombra cobre só o que a câmera vê: de um pouco antes do chão mais próximo
	# (topo das árvores e casas) até o chão mais distante
	var prof := _meia_altura() / tan(pitch)
	cam.near = maxf(1.0, DIST - prof - 10.0)
	sol_luz.directional_shadow_max_distance = DIST + prof + 5.0

func _meia_largura() -> float:
	var s := get_viewport().get_visible_rect().size
	return cam.size / 2 if cam.keep_aspect == Camera3D.KEEP_WIDTH else cam.size / 2 * s.x / s.y

func _meia_altura() -> float:
	var s := get_viewport().get_visible_rect().size
	return cam.size / 2 if cam.keep_aspect == Camera3D.KEEP_HEIGHT else cam.size / 2 * s.y / s.x

# ---------------------------------------------------------------- cenário
func _preparar_cenario() -> void:
	ceu = amb.environment.sky.sky_material
	for i in 5:
		var r := mundo.find_child("Roupa%d" % i, true, false)
		if r:
			roupas.append(r)
	mat_arroio = (mundo.find_child("Arroio", true, false) as GeometryInstance3D).material_override
	var acude := mundo.find_child("Acude", true, false) as GeometryInstance3D
	if acude:
		mat_acude = acude.material_override as ShaderMaterial
	_preparar_barranco()
	_pedras_no_arroio()
	_dividir_instancias()
	# na câmera ortogonal o nível de detalhe das malhas nunca baixava (tudo parece "perto"):
	# 3 corta ~16% dos triângulos sem diferença visível (conferido contra captura de controle)
	get_viewport().mesh_lod_threshold = 3.0
	# ponte: as tábuas novas só aparecem depois do conserto
	var conserto := mundo.find_child("Conserto", true, false)
	if conserto:
		conserto.visible = not _ponte_quebrada()
	# prédios: cada um ganha materiais próprios para ficar transparente
	for b in mapa.buildings:
		predios.append({"x": b.x, "z": b.z, "w": b.w, "d": b.d, "h": b.h, "mats": [], "fade": 1.0})
	var vistos := {}
	# modelos do Blender (.glb): o nó raiz tem o meta "predio"; cada superfície
	# ganha uma cópia própria do material para poder ficar transparente
	for n in mundo.find_children("*", "Node3D", true, false):
		if n is GeometryInstance3D or not n.has_meta("predio"):
			continue
		registrar_predio(n)
	for mi in mundo.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override or not (mi as MeshInstance3D).mesh:
			continue
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var sm := (mi as MeshInstance3D).get_surface_override_material(i)
			if sm == null:
				sm = (mi as MeshInstance3D).mesh.surface_get_material(i)
			if sm and sm.get_meta("janela", false) and not vistos.has(sm) and not mats_janela.has(sm):
				vistos[sm] = true
				mats_janela.append(sm)
	for n in mundo.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var m := gi.material_override as StandardMaterial3D
		if gi.has_meta("predio"):
			var p: Dictionary = predios[int(gi.get_meta("predio"))]
			var nm: StandardMaterial3D = m.duplicate()
			gi.material_override = nm
			p.mats.append(nm)
		elif m and m.get_meta("janela", false) and not vistos.has(m):
			vistos[m] = true
			mats_janela.append(m)
	for l in mapa.lamps:
		var o := OmniLight3D.new()
		o.light_color = Color("#ffd36b"); o.omni_range = 7.0; o.omni_attenuation = 1.6; o.light_energy = 0.0
		o.position = Vector3(l[0], l[1], l[2])
		add_child(o)
		lampioes.append(o)
	luz_casa = OmniLight3D.new()
	luz_casa.light_color = Color("#ffd36b"); luz_casa.omni_range = 9.0; luz_casa.omni_attenuation = 1.6
	luz_casa.position = Vector3(26.5, 1.9, 9.4)
	add_child(luz_casa)

## Materiais próprios de um prédio (.glb com meta "predio"), para ficar transparente
## quando o Juca passa atrás. Usado também quando um prédio consertado troca de modelo.
# ---------------------------------------------------------------- barranco do arroio
## O leito do arroio fica abaixo do chão: o shader do terreno afunda o chão onde a
## máscara marca o barranco. Aqui: mais vértices no chão, o chão de fora vira uma
## moldura (senão cobriria o leito), e tudo o que está no barranco desce junto.
const FUNDO_ARROIO := 0.75
const RELEVO_CAMPO := 0.14
var _mascara: Image
var _ruido: Image
var _mapa_tam := Vector2(56, 76)

## Lê uma imagem com filtro linear (uv de 0 a 1), presa na borda ou repetindo.
static func _amostra(img: Image, u: float, v: float, repete: bool) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var px := u * w - .5
	var pz := v * h - .5
	if not repete:
		px = clampf(px, 0, w - 1.001); pz = clampf(pz, 0, h - 1.001)
	var x0 := int(floor(px)); var z0 := int(floor(pz))
	var fx := px - x0; var fz := pz - z0
	var x1 := x0 + 1; var z1 := z0 + 1
	if repete:
		x0 = posmod(x0, w); x1 = posmod(x1, w); z0 = posmod(z0, h); z1 = posmod(z1, h)
	return img.get_pixel(x0, z0).lerp(img.get_pixel(x1, z0), fx).lerp(img.get_pixel(x0, z1).lerp(img.get_pixel(x1, z1), fx), fz)

## Mesma conta do terreno.gdshader (afundar): leito do arroio e ondulação do campo.
func altura_chao(x: float, z: float) -> float:
	if lugares != null and lugares.contem(x):
		return lugares.altura(x, z)
	if _mascara == null:
		return 0.0
	var m := _amostra(_mascara, x / _mapa_tam.x, z / _mapa_tam.y, false)
	var borda := smoothstep(0.0, 1.2, x) * smoothstep(_mapa_tam.x, _mapa_tam.x - 1.2, x) \
		* smoothstep(0.0, 1.2, z) * smoothstep(_mapa_tam.y, _mapa_tam.y - 1.2, z)
	var leito := -FUNDO_ARROIO * smoothstep(0.15, 0.8, m.a)
	var livre := (1.0 - smoothstep(0.15, 0.45, m.r)) * (1.0 - smoothstep(0.1, 0.3, m.g)) \
		* (1.0 - smoothstep(0.1, 0.35, m.b)) * (1.0 - smoothstep(0.0, 0.2, m.a))
	var onda := 0.0
	if _ruido and livre > 0.0:
		onda = (_amostra(_ruido, x / 46.0, z / 46.0, true).r - .5) + (_amostra(_ruido, x / 11.0, z / 11.0, true).g - .5) * .5
	return (leito + RELEVO_CAMPO * onda * livre) * borda

## Capim, flores e árvores vêm num MultiMesh por peça, do tamanho do mapa: a câmera
## desenhava todas as cópias mesmo fora da tela. Divididos em pedaços de 8 m, só
## os pedaços visíveis vão para a placa de vídeo (e para a sombra).
const PEDACO := 14.0
const MIN_TRIS_PEDACO := 12000   ## média mínima de triângulos por pedaço (senão o pedaço dobra de lado)
func _dividir_instancias() -> void:
	for grupo in ["Vegetacao", "Arvores", "Horta", "Cercas"]:
		var g := mundo.find_child(grupo, false, false)
		if g == null:
			continue
		for n in g.get_children():
			if n is InstanciasFixas:
				(n as InstanciasFixas).dividir(PEDACO, grupo != "Cercas", MIN_TRIS_PEDACO)

## O chão tem um vértice a cada 25 cm (para o barranco ter forma): 136 mil triângulos num
## nó só, que a placa de vídeo desenhava inteiro mesmo fora da tela. Vira uma grade de
## pedaços de ~14 m, com os mesmos vértices e o mesmo material (o shader usa a posição
## do mundo), e só os pedaços que aparecem na câmera são desenhados. O nó "Chao" original
## fica escondido e sem triângulos, só como referência.
const PEDACO_CHAO := 14.0
func _chao_em_pedacos(chao: MeshInstance3D, pm: PlaneMesh) -> void:
	var nx := maxi(1, ceili(pm.size.x / PEDACO_CHAO))
	var nz := maxi(1, ceili(pm.size.y / PEDACO_CHAO))
	var cw := pm.size.x / nx
	var ch := pm.size.y / nz
	for j in nz:
		for i in nx:
			var p := PlaneMesh.new()
			p.size = Vector2(cw, ch)
			p.subdivide_width = int(cw * 4) - 1
			p.subdivide_depth = int(ch * 4) - 1
			var mi := MeshInstance3D.new()
			mi.name = "Chao_%d_%d" % [i, j]
			mi.mesh = p
			mi.material_override = chao.material_override
			mi.cast_shadow = chao.cast_shadow
			mi.layers = chao.layers
			mi.transform = chao.transform
			mi.position += Vector3((i + .5) * cw - pm.size.x / 2.0, 0.0, (j + .5) * ch - pm.size.y / 2.0)
			mi.custom_aabb = AABB(Vector3(-cw / 2.0, -FUNDO_ARROIO - .2, -ch / 2.0), Vector3(cw, FUNDO_ARROIO + .4, ch))
			chao.get_parent().add_child(mi)
	chao.visible = false

func _preparar_barranco() -> void:
	var chao := mundo.find_child("Chao", true, false) as MeshInstance3D
	if chao == null or not (chao.material_override is ShaderMaterial):
		return
	var mat := chao.material_override as ShaderMaterial
	var tex := mat.get_shader_parameter("mascara") as Texture2D
	if tex == null:
		return
	_mascara = tex.get_image()
	if _mascara.is_compressed():
		_mascara.decompress()
	# tamanho do sítio vem do mapa.json (cresceu para o sul com o campo do vizinho)
	_mapa_tam = Vector2(MW, MH)
	mat.set_shader_parameter("tamanho", _mapa_tam)
	var tr := mat.get_shader_parameter("ruido") as Texture2D
	if tr:
		_ruido = tr.get_image()
		if _ruido.is_compressed():
			_ruido.decompress()
	mat.set_shader_parameter("fundo_arroio", FUNDO_ARROIO)
	mat.set_shader_parameter("relevo_campo", RELEVO_CAMPO)
	# chão com um vértice a cada 25 cm, para o barranco ter forma
	var pm := chao.mesh as PlaneMesh
	if pm:
		_chao_em_pedacos(chao, pm)
	# o chão de fora vira uma moldura em volta do sítio (não passa mais por baixo do leito)
	var fora := mundo.find_child("ChaoFora", true, false) as MeshInstance3D
	if fora and fora.mesh is PlaneMesh:
		var t := (fora.mesh as PlaneMesh).size / 2.0
		var c := Vector2(chao.global_position.x - fora.global_position.x, chao.global_position.z - fora.global_position.z)
		var r0 := c - _mapa_tam / 2.0
		var r1 := c + _mapa_tam / 2.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		for q in [[-t.x, -t.y, t.x, r0.y], [-t.x, r1.y, t.x, t.y], [-t.x, r0.y, r0.x, r1.y], [r1.x, r0.y, t.x, r1.y]]:
			var a := Vector3(q[0], 0, q[1]); var b := Vector3(q[2], 0, q[1])
			var cc := Vector3(q[2], 0, q[3]); var d := Vector3(q[0], 0, q[3])
			for v in [a, b, cc, a, cc, d]:
				st.set_uv(Vector2((v.x + t.x) / (2 * t.x), (v.z + t.y) / (2 * t.y)))
				st.add_vertex(v)
		fora.mesh = st.commit()
	# o que está no chão acompanha o relevo (pedras, capim, flores, árvores...)
	for n in mundo.find_children("*", "MultiMeshInstance3D", true, false):
		if not ("dados" in n) or (n.dados as PackedFloat32Array).is_empty():
			continue
		var d: PackedFloat32Array = n.dados
		var passo := 16 if n.usa_cor else 12
		var mudou := false
		var gt: Transform3D = (n as Node3D).global_transform
		for i in range(0, d.size() - 11, passo):
			var p := gt * Vector3(d[i + 3], d[i + 7], d[i + 11])
			var y := altura_chao(p.x, p.z)
			if absf(y) > 0.005:
				d[i + 7] += y
				mudou = true
		if mudou:
			n.dados = d

## A água contorna o que está dentro ou na beira do arroio: acha as pedras e os
## pilares da ponte e passa para o shader (agua.gdshader) em coordenadas da malha
## do arroio: u de margem a margem (0 a 1) e v ao longo da correnteza.
const ARROIO_LARG := 2.4
const ARROIO_MAX_PEDRAS := 40
## Pedras no meio do arroio: [x, u (0 margem norte, 1 margem sul), escala]. Longe da ponte (x 26,5).
const PEDRAS_NA_AGUA := [[7.5, .38, 1.05], [14.2, .64, 1.25], [20.6, .45, .9], [33.8, .6, 1.15], [40.5, .36, 1.0], [47.3, .55, 1.3]]
func _pedras_no_arroio() -> void:
	var rio: Array = mapa.river
	# comprimento acumulado do eixo do arroio (a malha tem v proporcional a ele)
	var acum: Array = [0.0]
	for i in range(1, rio.size()):
		acum.append(acum[i - 1] + Vector2(rio[i][0] - rio[i - 1][0], rio[i][1] - rio[i - 1][1]).length())
	var v_por_m := 15.0431 / float(acum[-1])
	var achadas: Array = []   # [u, v, raio em metros]
	var ponto_uv := func(x: float, z: float) -> Vector2:
		var melhor := Vector3(1e9, 0, 0)   # dist, u, v
		for i in range(rio.size() - 1):
			var a := Vector2(rio[i][0], rio[i][1])
			var b := Vector2(rio[i + 1][0], rio[i + 1][1])
			var ab := b - a
			var t := clampf((Vector2(x, z) - a).dot(ab) / ab.length_squared(), 0, 1)
			var c := a + ab * t
			var d := Vector2(x, z).distance_to(c)
			if d < melhor.x:
				# lado: a malha tem u = 0 do lado norte (z menor)
				var lado := signf(ab.x * (z - c.y) - ab.y * (x - c.x))
				melhor = Vector3(d, .5 + lado * d / ARROIO_LARG, (float(acum[i]) + ab.length() * t) * v_por_m)
		return Vector2(melhor.y, melhor.z)
	for grupo in ["Arroio", "Vegetacao", "Natureza"]:
		for g in mundo.find_children(grupo, "Node3D", false, false):
			for n in g.get_children():
				# InstanciasFixas: lê as cópias de "dados" (o MultiMesh do headless não guarda o buffer)
				if not (n is MultiMeshInstance3D) or not ("dados" in n) or n.malha == null:
					continue
				var nome := String(n.name).to_lower()
				if not (nome.contains("pebble") or nome.contains("pedra") or nome.contains("rock")):
					continue
				var d: PackedFloat32Array = n.dados
				var passo := 16 if n.usa_cor else 12
				var tam: Vector3 = (n.malha as Mesh).get_aabb().size
				for i in range(0, d.size() - 11, passo):
					var p: Vector3 = (n as Node3D).global_transform * Vector3(d[i + 3], d[i + 7], d[i + 11])
					if p.z < 28.0 or p.z > 35.0:
						continue
					var uv: Vector2 = ponto_uv.call(p.x, p.z)
					if uv.x < -0.15 or uv.x > 1.15:
						continue
					var esc := Vector3(d[i], d[i + 4], d[i + 8]).length()
					achadas.append([uv.x, uv.y, clampf(maxf(tam.x, tam.z) * esc * .5, .08, .6)])
	# algumas pedras dentro da água, para a correnteza ter onde bater
	var modelo_pedra := mundo.find_child("Pedra2", true, false) as MultiMeshInstance3D
	for pd in PEDRAS_NA_AGUA:
		var i0 := clampi(int(pd[0] + 2.0), 0, rio.size() - 1)
		var cx := float(pd[0])
		var cz: float = float(rio[i0][1]) + (float(pd[1]) - .5) * ARROIO_LARG
		var mi := MeshInstance3D.new()
		mi.name = "PedraNoArroio"
		mi.mesh = load("res://assets/malhas/malha_natureza_pedra2.res")
		if modelo_pedra:
			mi.material_override = modelo_pedra.material_override
		mi.position = Vector3(cx, altura_chao(cx, cz) + .05, cz)
		mi.rotation.y = float(pd[0]) * 1.7
		mi.scale = Vector3.ONE * float(pd[2])
		mundo.add_child(mi)
		var uvp: Vector2 = ponto_uv.call(cx, cz)
		var tam_p: Vector3 = mi.mesh.get_aabb().size
		achadas.append([uvp.x, uvp.y, clampf(maxf(tam_p.x, tam_p.z) * float(pd[2]) * .45, .1, .6)])
	# pilares da ponte, nas duas beiras
	for br in mapa.get("bridges", []):
		for dx in [-.7, .7]:
			for lado in [.08, .92]:
				var uv0: Vector2 = ponto_uv.call(float(br.x) + dx, float(br.z))
				achadas.append([lado, uv0.y, .12])
	# as mais dentro da água primeiro
	achadas.sort_custom(func(a, b): return absf(a[0] - .5) < absf(b[0] - .5))
	var lista := PackedVector4Array()
	for k in mini(achadas.size(), ARROIO_MAX_PEDRAS):
		lista.append(Vector4(achadas[k][0], achadas[k][1], achadas[k][2], 0))
	mat_arroio.set_shader_parameter("pedras", lista)
	mat_arroio.set_shader_parameter("n_pedras", lista.size())

func registrar_predio(n: Node) -> void:
	var p: Dictionary = predios[int(n.get_meta("predio"))]
	p.mats.clear()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var base: Material = (mi as MeshInstance3D).mesh.surface_get_material(i)
			if n.has_meta("estilo_vila"):   # celeiro no kit da Vila: materiais do lugares.gd
				base = lugares.material(String(base.resource_name))
			var nm: Material = base.duplicate()
			(mi as MeshInstance3D).set_surface_override_material(i, nm)
			p.mats.append(nm)
			if nm.get_meta("janela", false):
				mats_janela.append(nm)

## Prédio ampliado: a área que fica transparente quando o Juca passa atrás cresce junto.
## r: [x0, z0, x1, z1] da parte nova. A casa com sobrado também fica mais alta.
func aumentar_predio(no: String, r: Array) -> void:
	var i: int = ["Casa", "Galinheiro", "Chiqueiro", "Celeiro", "Estabulo"].find(no)
	if i < 0 or i >= predios.size():
		return
	var p: Dictionary = predios[i]
	var x0: float = minf(p.x, r[0]); var z0: float = minf(p.z, r[1])
	var x1: float = maxf(p.x + p.w, r[2]); var z1: float = maxf(p.z + p.d, r[3])
	p.x = x0; p.z = z0; p.w = x1 - x0; p.d = z1 - z0
	if no == "Casa":
		p.h = [4.8, 5.0, 5.2][clampi(obras.nivel("casa") - 1, 0, 2)]

## Libera células de colisão (cerca ou muro que saiu numa ampliação).
func marcar_livre(x0: float, z0: float, x1: float, z1: float) -> void:
	for j in range(int(floor(z0 * 2)), int(ceil(z1 * 2))):
		for i in range(int(floor(x0 * 2)), int(ceil(x1 * 2))):
			if i >= 0 and j >= 0 and i < CW and j < CH:
				colisao[j * CW + i] = 0

## Marca células de colisão como sólidas (retângulo em metros).
func marcar_solido(x0: float, z0: float, x1: float, z1: float) -> void:
	for j in range(int(floor(z0 * 2)), int(ceil(z1 * 2))):
		for i in range(int(floor(x0 * 2)), int(ceil(x1 * 2))):
			if i >= 0 and j >= 0 and i < CW and j < CH:
				colisao[j * CW + i] = 1

func _cena(nome: String) -> Node3D:
	var o := (load("res://cenas/personagens/%s.tscn" % nome) as PackedScene).instantiate() as Node3D
	VidaBicho.instalar(o, nome)
	if nome != "Jogador" and not o.find_children("*", "Skeleton3D", true, false).is_empty():
		Contorno.aplicar(o, 0.5, Color(0.22, 0.15, 0.11))
	GRAFICOS.sombra_contato(o, {"Pintinho": 0.3, "Pingo": 0.35, "Galinha": 0.4, "Pato": 0.4, "Vaca": 1.0, "Cavalo": 1.0, "Porco": 0.7, "Ovelha": 0.6, "Mimosa": 1.0}.get(nome, 0.55), 0.55)
	return o

func _criar_personagens() -> void:
	jogador = _cena("Jogador")
	add_child(jogador)
	Vida.juca = jogador
	Vida.instalar(jogador, false, 1.25)      # igual a lugares.CABECA
	Acessorios.equipar_juca(jogador)
	Rostos.aplicar(jogador.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D, "juca")
	Contorno.tamanho(jogador, 1.3)      # o protagonista aparece mais (a câmera é alta)
	Contorno.aplicar(jogador, 1.2, Color(0.22, 0.15, 0.11), true)
	for n in mapa.npcs:
		var o := _cena(CENAS_NPC[n.kind])
		add_child(o)
		npcs.append({"n": n.n, "kind": n.kind, "o": o, "x": n.x, "z": n.z, "f": n.f, "t": 0.0, "i": 0})
	boia = _cena("Boia"); add_child(boia)
	linha = _cena("LinhaDePesca"); add_child(linha)
	boia.visible = false; linha.visible = false
	var cores_galinha := ["#fbf7ee", "#b8612f", "#c97a3c"]
	for a in mapa.animals:
		if a.type == "cavalo":
			vaga_cavalo = a   # o cavalo só aparece depois que alguém oferece (cavalgada.dar)
			continue
		var o := _cena(CENAS_ANIMAIS[a.type])
		if a.type == "galinha":
			_pintar(o, Color("#fbf7ee"), Color(cores_galinha[rng.randi() % 3]))
		add_child(o)
		o.rotation.y = a.face
		animais.append(criar_animal(a, o))

func criar_animal(a: Dictionary, o: Node3D) -> Dictionary:
	return {"o": o, "type": a.type, "b": a.b, "x": a.x, "z": a.z, "tx": 0.0, "tz": 0.0, "w": a.w, "ph": a.ph, "face": a.face, "isca": null, "pernas": _pernas(o), "anim": o.find_child("AnimationPlayer", true, false)}

## Troca uma cor do modelo (usado para variar a cor das galinhas).
func _pintar(o: Node, de: Color, para: Color) -> void:
	for n in o.find_children("*", "GeometryInstance3D", true, false):
		var m := (n as GeometryInstance3D).material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(de):
			var nm: StandardMaterial3D = m.duplicate()
			nm.albedo_color = para
			n.material_override = nm

func _pernas(o: Node) -> Array:
	var r := []
	for i in 4:
		var p := o.find_child("Pata%d" % i, true, false)
		if p:
			r.append(p)
	return r

func _criar_efeitos() -> void:
	for i in 14:
		var f := _cena("Fumaca")
		var gi := f as GeometryInstance3D
		gi.material_override = gi.material_override.duplicate()
		add_child(f)
		fumacas.append({"m": f, "l": float(i) / 14.0 * 4.0})
	_criar_cursor()
	var atlas: Texture2D = load("res://assets/texturas/leaf_atlas.png")
	for l in mapa.leaves:
		var sp := Sprite3D.new()
		sp.texture = atlas
		sp.region_enabled = true
		var fw := atlas.get_width() / 4.0
		sp.region_rect = Rect2(fw * int(l.idx), 0, fw, atlas.get_height())
		sp.pixel_size = .24 / fw
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = .2
		sp.shaded = false
		sp.modulate = Color("#" + l.color)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)
		folhas.append({"sp": sp, "t": l.t, "src": l.src, "o": l.o})
	borboletas = BORBOLETAS.new()
	borboletas.name = "Borboletas"
	add_child(borboletas)
	borboletas.iniciar(self)
	silvestres = SILVESTRES.new()
	silvestres.name = "Silvestres"
	add_child(silvestres)
	silvestres.iniciar(self)
	abelhas = ABELHAS.new()
	abelhas.name = "Abelhas"
	add_child(abelhas)
	abelhas.iniciar(self)
	gato_patos = GATO_PATOS.new()
	gato_patos.name = "GatoPatos"
	add_child(gato_patos)
	gato_patos.iniciar(self)

# ---------------------------------------------------------------- colisão
func cell_of(x: float, z: float) -> int:
	return int(floor(z * 2)) * CW + int(floor(x * 2))

func celula(x: float, z: float) -> int:
	if lugares != null and lugares.contem(x):
		return lugares.celula(x, z)
	var i := int(floor(x * 2)); var j := int(floor(z * 2))
	if i < 0 or j < 0 or i >= CW or j >= CH:
		return 0
	return colisao[j * CW + i]

func hit(x: float, z: float) -> bool:
	if interiores != null and interiores.dentro != "":
		return interiores.hit(x, z)
	if lugares != null and lugares.contem(x):
		return lugares.hit(x, z)
	if x < .3 or z < .3 or x > MW - .3 or z > MH - .3:
		return true
	var c := celula(x, z)
	if c == 0:
		return limpeza != null and limpeza.bloqueia(x, z)
	return not (c == 2 and _na_ponte(x, z))

## Em cima de uma ponte inteira (a água embaixo não bloqueia).
func _na_ponte(x: float, z: float) -> bool:
	for b in mapa.bridges:
		if b.get("quebrada", false):
			continue
		var dx: float = x - b.x
		var dz: float = z - b.z
		var s := dx * cos(b.a) + dz * sin(b.a)
		var q := -dx * sin(b.a) + dz * cos(b.a)
		if absf(s) < b.l / 2 and absf(q) < b.w / 2 - .12:
			return true
	return false

func _ponte_quebrada() -> bool:
	for b in mapa.bridges:
		if b.get("quebrada", false):
			return true
	return false

## Altura do piso das pontes (0 fora delas). Ponte quebrada não tem piso.
func deck_y(x: float, z: float) -> float:
	if interiores != null and interiores.dentro != "":
		return 0.0
	if lugares != null and lugares.contem(x):
		return lugares.piso(x, z)
	for b in mapa.bridges:
		if b.get("quebrada", false):
			continue
		var dx: float = x - b.x
		var dz: float = z - b.z
		var s := dx * cos(b.a) + dz * sin(b.a)
		var q := -dx * sin(b.a) + dz * cos(b.a)
		if absf(s) < b.l / 2 and absf(q) < b.w / 2:
			return (.32 if b.has("deck") else .12 + .38 * cos(s / b.l * PI)) + .05
	return altura_chao(x, z)

func _mover(dt: float) -> void:
	if acao_t > 0:
		mov.parar()
		pl.mv = false
		return
	# Teclado anda nas linhas da grade (as trilhas, cercas e lavouras seguem a
	# grade; a câmera é que está girada 18°). Arrastar na tela segue a tela,
	# mas gruda na grade quando passa perto de uma das 8 direções.
	var mx := signf(Input.get_axis("esquerda", "direita"))
	var mz := signf(Input.get_axis("cima", "baixo"))
	var dir := Vector2(mx, mz)
	var jl := Vector2(joy.dx, joy.dy).length()
	if joy.on and jl > 10:
		var t := Vector2(joy.dx, joy.dy) / jl
		dir = JucaMov.imantar(Vector2(t.x * CY + t.y * SY, -t.x * SY + t.y * CY))
	if dir != Vector2.ZERO:
		if clique.ativo:
			clique.cancelar()   # o teclado (ou o joystick) manda mais que o clique
	else:
		dir = clique.direcao(dt)
	var L := dir.length()
	if L > 0:
		if hud.ficha_aberta:
			hud.fechar_ficha()
		dir /= L
		pl.f = atan2(-dir.y, dir.x)
	elif not mov.movendo():
		pl.f = mov.angulo_mira()   # parado, vira para o quadrado marcado
	var quer_correr := Input.is_action_pressed("correr") or jl > 90
	mov.montaria = cavalgada.fator(quer_correr) if cavalgada.montado else 1.0
	var d := mov.passo(dir, quer_correr, energia <= 10.0, dt)   # cansado arrasta os pés
	var nx: float = pl.x + d.x
	var nz: float = pl.z + d.y
	if _livre(nx, pl.z) and not esbarra_em_alguem(pl.x, pl.z, nx, pl.z):
		pl.x = nx
	else:
		mov.v.x = 0.0
	if _livre(pl.x, nz) and not esbarra_em_alguem(pl.x, pl.z, pl.x, nz):
		pl.z = nz
	else:
		mov.v.y = 0.0
	pl.mv = mov.movendo()
	correndo = mov.correndo

func _livre(x: float, z: float) -> bool:
	var r := .28
	return not hit(x - r, z - r * .6) and not hit(x + r, z - r * .6) and not hit(x - r, z + r * .6) and not hit(x + r, z + r * .6)

## Bichos, cães e pessoas são corpos que andam: o Juca esbarra neles e eles nele.
## Cada corpo é uma cápsula deitada na direção em que o modelo olha:
## [meio comprimento, raio] em metros, na escala 1 do modelo.
## Menor que o modelo de propósito (só o miolo do corpo): o Juca passa raspando sem
## ficar esbarrando. Galinha e pintinho não entram: são pequenos e saem da frente.
const R_JUCA := .2
const CORPO := {"vaca": [.45, .28], "cavalo": [.7, .24], "ovelha": [.2, .24], "porco": [.2, .2],
	"cao": [.12, .12], "pessoa": [0.0, .2]}

## Distância do ponto até a borda do corpo (negativa dentro dele).
static func dist_corpo(tipo: String, escala: float, ang: float, cx: float, cz: float, x: float, z: float) -> float:
	var c: Array = CORPO[tipo]
	var meio: float = c[0] * escala
	var eixo := Vector2(cos(ang), -sin(ang)) * meio
	var p := Vector2(x - cx, z - cz)
	var t := clampf(p.dot(eixo) / maxf(eixo.length_squared(), .0001), -1.0, 1.0)
	return (p - eixo * t).length() - float(c[1]) * escala

## Tudo o que anda e está à vista: [tipo do corpo, escala, ângulo, x, z, dono].
func corpos() -> Array:
	var r: Array = []
	for a in animais:
		var o: Node3D = a.o
		if o.is_visible_in_tree() and CORPO.has(a.type) and not a.get("montado", false):
			r.append([a.type, o.scale.x, o.rotation.y, a.x, a.z, a])
	if caes != null:
		for c in caes.caes:
			r.append(["cao", (c.o as Node3D).scale.x, (c.o as Node3D).rotation.y, c.x, c.z, c])
	for n in npcs:
		if (n.o as Node3D).visible:
			r.append(["pessoa", 1.0, 0.0, n.x, n.z, n])
	if lugares != null:
		r.append_array(lugares.corpos())
	return r

## O Juca indo de (x0, z0) para (x1, z1) entra em algum bicho ou pessoa?
## Só barra o passo que aproxima: quem já está encostado sempre consegue sair.
func esbarra_em_alguem(x0: float, z0: float, x1: float, z1: float) -> bool:
	for c in corpos():
		var d1 := dist_corpo(c[0], c[1], c[2], c[3], c[4], x1, z1)
		if d1 < R_JUCA and d1 < dist_corpo(c[0], c[1], c[2], c[3], c[4], x0, z0) - .0001:
			return true
	return false

## Um corpo (bicho, cão, pessoa) indo de (x0, z0) para (x1, z1) entra no Juca?
func esbarra_no_juca(tipo: String, escala: float, ang: float, x0: float, z0: float, x1: float, z1: float) -> bool:
	var d1 := dist_corpo(tipo, escala, ang, x1, z1, pl.x, pl.z)
	return d1 < R_JUCA and d1 < dist_corpo(tipo, escala, ang, x0, z0, pl.x, pl.z) - .0001

# ---------------------------------------------------------------- zonas
## Área onde o jogador está: [nome, descrição, "no jogo"] ou vazio.
func zona_em(x: float, z: float) -> Array:
	if interiores != null and interiores.dentro != "":
		return interiores.zona(x, z)
	if lugares != null and lugares.contem(x):
		return lugares.zona(x, z)
	var best: Array = []
	var ba := 1e9
	for q in mapa.zones:
		var r: Array = q.ret
		var m := .7
		if x > r[0] - m and x < r[0] + r[2] + m and z > r[1] - m and z < r[1] + r[3] + m and r[2] * r[3] < ba:
			ba = r[2] * r[3]
			best = [q.nome, q.descricao, q.no_jogo]
	for n in npcs:
		if n.o.visible and Vector2(n.x - x, n.z - z).length() < 1.6:
			return [n.n, FALAS[n.kind], "Conversar e fazer amizade"]
	if bichos != null:
		var b: Dictionary = bichos.bicho_perto(x, z)
		if not b.is_empty():
			return bichos.ficha(b)
	if caes != null:
		var c: Dictionary = caes.cao_perto(x, z)
		if not c.is_empty():
			return caes.ficha(c)
	if best.is_empty():
		for dd in [Vector2(0, .7), Vector2(.7, 0), Vector2(-.7, 0), Vector2(0, -.7)]:
			if celula(x + dd.x, z + dd.y) == 2:
				return ["Arroio", "O arroio corta a lavoura no meio. Com a ponte quebrada, o lado de lá fica fora de alcance." if _ponte_quebrada() else "O arroio corta a lavoura no meio. A ponte leva para o lado de lá.", "Encher o balde na beira"]
	return best

# ---------------------------------------------------------------- dia e noite
func _luz_do_dia(h: float) -> void:
	# sol, lua, céu, ambiente e sombras ficam em sol.gd
	sol.atualizar(h, alvo, chuva)
	var g := Calendario.geada_na_hora(dia, geada, h)
	if absf(g - geada_agora) > 0.01 or (g == 0.0 and geada_agora > 0.0):
		geada_agora = g
		_aplicar_geada()
	var n: float = sol.noite
	for m in mats_janela:
		m.emission_energy_multiplier = n * 1.6
	for l in lampioes:
		l.light_energy = n * 6.0 * K_LUZ
		l.visible = n > 0
	luz_casa.light_energy = n * 5.0 * K_LUZ
	luz_casa.visible = n > 0
	var env := amb.environment
	env.background_color = Color("#3f571a").lerp(Color("#141c2e"), n * .8)
	env.fog_light_color = (ceu.sky_horizon_color if ceu != null else Color("#cfe6ff")).lerp(Color("#cfe6ff"), 0.25 * (1.0 - n)).lerp(Color("#1B2A4A"), n * 0.5)

# ---------------------------------------------------------------- laço
func _process(delta: float) -> void:
	var dt := minf(.05, delta)
	tm += dt
	var hora := fmod(clock_m / 60.0, 24.0)
	var parado: bool = hud.mapa_aberto or hud.painel_aberto or dormindo
	if not parado:
		clock_m += dt * (3.0 if (hora >= 21 or hora < 5) else 1.0)
		if clock_m >= HORA_DESMAIO:
			dormir(true)
		elif int(clock_m / 60.0) != _hora_salva:
			_hora_salva = int(clock_m / 60.0)
			salvar()
	if not parado:
		_mover(dt)
		lugares.vigiar_saidas()   # chegou na beirada: passa para o mapa vizinho
		_animais(dt)
		_npcs(dt, fmod(clock_m / 60.0, 24.0))
	else:
		mov.parar()
		pl.mv = false
	_luz_do_dia(fmod(clock_m / 60.0, 24.0))
	Som.atualizar(dt, hora, Calendario.estacao_idx(dia), chuva, interiores.dentro != "", pl.mv and not parado, correndo, _tipos_bichos(), _agua_perto(), _musica_festa())
	jogador.position = Vector3(pl.x, deck_y(pl.x, pl.z), pl.z)
	mov.corpo(jogador, pl.f, energia <= 10.0, dt)
	cavalgada.atualizar(dt)
	if acao_t > 0:
		acao_t -= dt
		if acao_meio >= 0 and acao_t <= acao_meio:
			acao_meio = -1.0
			acao_efeito.call()
		if acao_t <= 0:
			for n in mao_ferr:
				mao_ferr[n].visible = false
			_fechar_mao(false)
	_animar_jogador(pl.mv, correndo)
	caes.atualizar(dt)
	interiores.atualizar(dt)
	if not parado:
		lugares.atualizar(dt)
	for i in roupas.size():
		roupas[i].rotation.x = sin(tm * 2 + i) * .18
	for i in fumacas.size():
		var s: Dictionary = fumacas[i]
		s.l += dt
		if s.l > 4:
			s.l -= 4
		var t: float = s.l / 4
		s.m.position = Vector3(28.4 + t * 1.2 + sin(tm + i) * .1, 5.0 + t * 3, 5.4 - t * .6)
		s.m.scale = Vector3.ONE * (.3 + t * .8)
		(s.m.material_override as StandardMaterial3D).albedo_color.a = .55 * (1 - t)
	var spots: Array = mapa.leafSpots
	for l in folhas:
		l.t += dt
		if l.t > 9:
			l.t = 0.0; l.src = spots[rng.randi() % spots.size()]; l.o = rng.randf() * 6
		var q: float = l.t / 9
		l.sp.position = Vector3(l.src[0] + sin(l.t * 1.4 + l.o) * .5 + q * 1.6, .05 + 3.3 * (1 - q) * (1 - q * .15), l.src[1] + .3 + q * .5)
		l.sp.modulate.a = (1 - q) / .15 if q > .85 else minf(1, l.t * 2)
	borboletas.atualizar(dt, tm)
	silvestres.atualizar(dt, tm)
	abelhas.atualizar(dt, tm)
	gato_patos.atualizar(dt, tm)
	_atualizar_cursor()
	if chuva_fx.emitting:
		chuva_fx.position = Vector3(alvo.x, 9.0, alvo.z + 2.0)
	hud.atualizar(zona_em(pl.x, pl.z))
	# câmera e sol seguem o jogador
	# conversa e loja: a câmera chega perto (zoom e ponto entre o Juca e a pessoa) para o rosto aparecer; solta no fim
	var foco_alvo := 1.0 if (hud.painel_aberto and hud.painel_com_pessoa) else 0.0
	if cena.ativa:
		# numa cena a câmera é da cena (cena.gd): ponto e zoom próprios
		if absf(zoom_conversa - cena.zoom) > .001:
			zoom_conversa = cena.zoom
			_ajustar_camera()
	elif absf(foco_alvo - foco) > .002:
		foco = move_toward(foco, foco_alvo, dt * 1.6)
		zoom_conversa = 1.0 + .55 * smoothstep(0.0, 1.0, foco)
		_ajustar_camera()
	var pitch_alvo := deg_to_rad(cena.pitch_graus) if cena.ativa else (PITCH - .24 if cavalgada.montado else PITCH)
	if absf(pitch_alvo - pitch) > .0005:
		pitch = move_toward(pitch, pitch_alvo, dt * .5)
		_ajustar_camera()
	var seguir := Vector2(pl.x, pl.z)
	if cena.ativa:
		seguir = cena.foco
	elif foco > 0.0:
		var p := _pessoa_perto()
		if p != Vector2.INF:
			seguir = seguir.lerp(p, .5 * smoothstep(0.0, 1.0, foco))
	alvo.x += (seguir.x - alvo.x) * minf(1, dt * 6)
	alvo.z += (seguir.y - alvo.z) * minf(1, dt * 6)
	var hw := _meia_largura()
	var hd := _meia_altura() / sin(pitch)
	if interiores.dentro != "":
		alvo = interiores.alvo_camera(alvo)
	elif lugares.ativo != "":
		alvo = lugares.alvo_camera(alvo, hw, hd)
	else:
		alvo.x = MW / 2.0 if hw * 2 >= MW else clampf(alvo.x, hw, MW - hw)
		alvo.z = MH / 2.0 if hd * 2 >= MH else clampf(alvo.z, hd - 2, MH - hd)
	dist_montado = move_toward(dist_montado, 1.18 if cavalgada.montado else 1.0, dt * .6)
	var dist := DIST * dist_montado
	cam.position = alvo + Vector3(SY * cos(pitch) * dist, sin(pitch) * dist, CY * cos(pitch) * dist)
	cam.look_at(alvo)
	_transparencia_predios()

func _ang(d: float) -> float:
	return fmod(d + PI * 3, PI * 2) - PI

## Juca: parado, andar e correr; o ritmo das pernas segue a velocidade (juca_mov.gd)
func _animar_jogador(mv: bool, corre: bool) -> void:
	if anim_jogador == null:
		anim_jogador = jogador.find_child("AnimationPlayer", true, false)
		if anim_jogador == null:
			return
		_preparar_ferramentas()
	if acao_t > 0:
		return
	if cavalgada.montado:
		if anim_jogador.current_animation != "sentado_cadeira":
			anim_jogador.play("sentado_cadeira", .2)
		return
	if cena.vel_juca > 0.0:   # a cena leva o Juca andando
		if anim_jogador.current_animation != "andar":
			anim_jogador.play("andar", .2)
		anim_jogador.speed_scale = clampf(cena.vel_juca / float(mov.PASSO["andar"]), .55, 2.0)
		return
	mov.animar(anim_jogador, minf(.05, get_process_delta_time()))

func _andar(o: Node3D, mv: bool, sp: float = 10.0) -> void:
	var s := sin(tm * sp) if mv else 0.0
	o.get_node("PernaE").rotation.z = s * .6
	o.get_node("PernaD").rotation.z = -s * .6
	o.get_node("BracoE").rotation.z = -s * .5
	o.get_node("BracoD").rotation.z = s * .5

func _animais(dt: float) -> void:
	for a in animais:
		if a.get("montado", false):
			continue   # o Juca está montado: cavalgada.gd leva o cavalo
		var moving := false
		var b: Array = a.b
		if a.w > 0:
			a.w -= dt
			if a.w <= 0 and a.get("pasto", false):
				_passeio_no_pasto(a)
			elif a.w <= 0:
				a.tx = rng.randf_range(b[0] + .8, b[2] - .8)
				a.tz = rng.randf_range(b[1] + .8, b[3] - .6)
				if a.isca != null and rng.randf() < .7:
					a.tx = a.isca[0] + rng.randf_range(-1, 1)
					a.tz = a.isca[1] + rng.randf_range(-.8, .2)
		else:
			var dx: float = a.tx - a.x
			var dz: float = a.tz - a.z
			var d := Vector2(dx, dz).length()
			if d < .08:
				a.w = rng.randf_range(1, 6 if a.type == "vaca" else 3)
				if a.get("pasto", false):
					a.w = rng.randf_range(3, 9)   # no pasto: para e fica pastando
			else:
				var s := minf(d, SPEED[a.type] * dt)
				var nx: float = a.x + dx / d * s
				var nz: float = a.z + dz / d * s
				a.face = atan2(-dz, dx)
				if CORPO.has(a.type) and esbarra_no_juca(a.type, a.o.scale.x, a.o.rotation.y, a.x, a.z, nx, nz):
					# o Juca está no caminho: espera um pouco e escolhe outro canto
					a.w = rng.randf_range(.5, 1.5)
				else:
					a.x = nx; a.z = nz
					moving = true
		var o: Node3D = a.o
		o.position = Vector3(a.x, deck_y(a.x, a.z) if a.type == "cavalo" else altura_chao(a.x, a.z), a.z)
		o.rotation.y += _ang(a.face - o.rotation.y) * minf(1, dt * 6)
		for i in a.pernas.size():
			a.pernas[i].rotation.z = sin(tm * 10 + i * PI) * .4 if moving else 0.0
		if a.anim != null:
			# bicho com esqueleto (cavalo): anda, fica parado ou pasta
			# no pasto aberto, parado é quase sempre pastando
			var pastando: bool = sin(tm * .25 + a.ph) > (-.7 if a.get("pasto", false) else 0.0)
			var nome_a := "andar" if moving else ("pastar" if pastando else "parado")
			# de vez em quando, parado, vira a cabeça e olha em volta (se o modelo tiver)
			var ot: float = a.get("ot", 0.0)
			if ot > 0:
				a["ot"] = ot - dt
				if not moving:
					nome_a = "olhar"
			elif nome_a == "parado" and rng.randf() < dt * .08 and a.anim.has_animation("olhar"):
				a["ot"] = a.anim.get_animation("olhar").length
				nome_a = "olhar"
			if a.anim.current_animation != nome_a:
				a.anim.play(nome_a, 0.3)
		if not moving and a.anim == null and (a.type == "galinha" or a.type == "pinto"):
			o.rotation.z = maxf(0, sin(tm * 3 + a.ph)) * -.3

## Bicho solto no pasto: anda uns passos para um lado (sem voltar de repente),
## às vezes vai para perto de outro bicho da tropa, e para de novo para pastar.
## Anda pelo campo do sul todo, mas só por onde o caminho está livre: nada de água,
## cerca, moita ou lavoura.
func _passeio_no_pasto(a: Dictionary) -> void:
	var b: Array = a.b
	var outros := animais.filter(func(o): return o != a and o.get("pasto", false))
	for tentativa in 10:
		var tx: float
		var tz: float
		if not outros.is_empty() and rng.randf() < .3:
			var o: Dictionary = outros[rng.randi() % outros.size()]
			tx = o.x + rng.randf_range(-1.6, 1.6)
			tz = o.z + rng.randf_range(-1.6, 1.6)
		else:
			# face = atan2(-dz, dx); depois de umas tentativas vale qualquer rumo
			var rumo: float = -a.face + rng.randf_range(-1.2, 1.2) if tentativa < 5 else rng.randf() * TAU
			var passo := rng.randf_range(1.2, 4.0)
			tx = a.x + cos(rumo) * passo
			tz = a.z + sin(rumo) * passo
		tx = clampf(tx, b[0] + .8, b[2] - .8)
		tz = clampf(tz, b[1] + .8, b[3] - .8)
		if caminho_de_bicho(a.x, a.z, tx, tz):
			a.tx = tx; a.tz = tz
			return
	a.tx = a.x; a.tz = a.z   # cercado de tudo: fica pastando ali mesmo

## Chão onde um bicho solto pode pisar: sem colisão (água, cerca, moita) e fora das lavouras.
func chao_de_bicho(x: float, z: float) -> bool:
	for d in [Vector2(-.35, 0), Vector2(.35, 0), Vector2(0, -.35), Vector2(0, .35)]:
		if celula(x + d.x, z + d.y) != 0:
			return false
	for l in mapa.lavouras:
		var r: Array = l.r
		if x > r[0] - .6 and x < r[0] + r[2] + .6 and z > r[1] - .6 and z < r[1] + r[3] + .6:
			return false
	return true

func caminho_de_bicho(x0: float, z0: float, x1: float, z1: float) -> bool:
	var n := int(Vector2(x1 - x0, z1 - z0).length() / .4) + 1
	for k in range(1, n + 1):
		var t := float(k) / n
		if not chao_de_bicho(lerpf(x0, x1, t), lerpf(z0, z1, t)):
			return false
	return true

func _passo(n: Dictionary, tx: float, tz: float, dt: float, sp: float) -> bool:
	var dx: float = tx - n.x
	var dz: float = tz - n.z
	var d := Vector2(dx, dz).length()
	if d < .05:
		return true
	var s := minf(d, sp * dt)
	n.f = atan2(-dz, dx)
	var nx: float = n.x + dx / d * s
	var nz: float = n.z + dz / d * s
	if not esbarra_no_juca("pessoa", 1.0, 0.0, n.x, n.z, nx, nz):
		n.x = nx; n.z = nz
	else:   # o Juca no caminho: espera virada para ele e segue quando ele sai
		n.f = atan2(-(pl.z - n.z), pl.x - n.x)
	return false

func _npcs(dt: float, hora: float) -> void:
	var paradas: Array = mapa.orchardStops
	for n in npcs:
		var mv := false
		var trabalho := hora >= 7 and hora < 18.5
		var o: Node3D = n.o
		match n.kind:
			"mae":
				# de dia passeia pela horta e para para cuidar das plantas; de noite dentro de casa
				o.visible = (hora >= 6.5 and hora < 19 and not historia.fatos.has("mae_foi")) or cena.ativa
				if cena.ativa:
					pass   # numa cena a avó fica onde a cena pôs
				elif n.t > 0:
					n.t -= dt
				else:
					var s: Vector2 = MAE_PARADAS[n.i]
					mv = true
					if _passo(n, s.x, s.y, dt, .9):
						n.t = rng.randf_range(5, 9)
						n.i = (n.i + 1) % MAE_PARADAS.size()
						n.f = PI / 2
			"esposa":
				o.visible = (hora >= 6.5 and hora < 20.5) or cena.ativa
				if not cena.ativa:
					var rr: Array = familia.rotina(n, dt, hora)
					mv = rr[0]
			"vendedor":
				o.visible = trabalho
				n.f = PI + sin(tm * .5) * .5
				o.get_node("BracoD").rotation.x = maxf(0, sin(tm * 2)) * -.8
			"colhedor":
				o.visible = trabalho
				if n.t > 0:
					n.t -= dt
					var r := sin(tm * 4) * .4 - 1.2
					o.get_node("BracoE").rotation.x = r; o.get_node("BracoD").rotation.x = r
				else:
					var s: Array = paradas[n.i]
					mv = true
					o.get_node("BracoE").rotation.x = 0; o.get_node("BracoD").rotation.x = 0
					if _passo(n, s[0], s[1], dt, 1.4):
						n.t = rng.randf_range(6, 10)
						n.i = (n.i + 1 + rng.randi() % 2) % paradas.size()
						n.f = PI / 2
			"tratador":
				o.visible = trabalho
				var tx := 55.0 + (int(floor(tm / 9)) % 3) * 2.0
				mv = not _passo(n, tx, 21.1, dt, 1.2)
				if not mv:
					n.f = PI / 2
					o.get_node("BracoD").rotation.x = -1.4 if sin(tm * 5) > 0 else 0.0
				for a in animais:
					if a.type == "galinha" or a.type == "pinto":
						a.isca = null if mv else [n.x, 20.0]
			"pescador":
				o.visible = hora >= 6 and hora < 20
				var cyc := fmod(tm, 20.0)
				var by := .05 + sin(tm * 3) * .03 - (.08 if cyc > 18 else 0.0)
				boia.position = Vector3(n.x - 2.3, by, n.z + .2)
				boia.visible = o.visible
				var topo := Vector3(n.x - 1.25, 2.1, n.z)
				var dir := boia.position - topo
				var q := Quaternion(Vector3.UP, dir.normalized())
				linha.transform = Transform3D(Basis(q) * Basis.from_scale(Vector3(.012, dir.length(), .012)), (topo + boia.position) / 2)
				linha.visible = o.visible
		if n.kind == "mae" or n.kind == "esposa":
			_anim_mae(o, mv, n.t > 0)
		else:
			_andar(o, mv)
		o.position = Vector3(n.x, .2 if n.kind == "pescador" else deck_y(n.x, n.z), n.z)
		o.rotation.y = n.f

func _transparencia_predios() -> void:
	for b in predios:
		var cx: float = b.x + b.w / 2
		var cz: float = b.z + b.d / 2
		var rx: float = (pl.x - cx) * CY - (pl.z - cz) * SY
		var rz: float = (pl.x - cx) * SY + (pl.z - cz) * CY
		var hw: float = (b.w * CY + b.d * SY) / 2
		var top: float = -b.d / 2 - b.h * .84
		var atras: bool = absf(rx) < hw + .6 and rz < -b.d / 2 + .6 and rz > top + .3
		var f := .35 if atras else 1.0
		if f != b.fade:
			b.fade = f
			for m in b.mats:
				if m is ShaderMaterial:   # telha: some aos pontinhos (sem passar para o modo transparente)
					m.set_shader_parameter("fade", f)
					continue
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if f < 1 else BaseMaterial3D.TRANSPARENCY_DISABLED
				m.albedo_color.a = f

# ---------------------------------------------------------------- grade da lavoura
## Contorno de 1 × 1 m que marca o quadrado na frente do Juca.
func _criar_cursor() -> void:
	cursor = Node3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#fbefd5")
	for i in 4:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, .03, .07) if i < 2 else Vector3(.07, .03, 1.0)
		b.mesh = bm
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.position = [Vector3(0, 0, -.465), Vector3(0, 0, .465), Vector3(-.465, 0, 0), Vector3(.465, 0, 0)][i]
		cursor.add_child(b)
		barras_cursor.append(b)
	cursor.visible = false
	add_child(cursor)

## Lavoura (não bloqueada) que contém o ponto, ou vazio.
func lavoura_em(x: float, z: float) -> Dictionary:
	for l in mapa.get("lavouras", []):
		var r: Array = l.r
		if not l.bloqueada and x >= r[0] and x < r[0] + r[2] and z >= r[1] and z < r[1] + r[3]:
			return l
	return {}

func _atualizar_cursor() -> void:
	# o quadrado marcado é sempre o vizinho do quadrado onde o Juca pisa, do
	# lado da grade para onde ele está virado (frente, trás ou um dos lados)
	mov.mira_de(float(pl.f))
	var q := Vector2i(int(floor(pl.x)), int(floor(pl.z))) + mov.mira
	# toco ou pedra grande que pega esse quadrado: o contorno marca o dele
	var ob: Dictionary = limpeza.perto(q.x + .5, q.y + .5, .6)
	if not ob.is_empty():
		q = ob.q
	if lavoura_em(q.x + .5, q.y + .5).is_empty():
		quadrado_sel = Vector2i(-1, -1)
		cursor.visible = false
		return
	quadrado_sel = q
	cursor.visible = acao_t <= 0
	cursor.position = Vector3(q.x + .5, .07, q.y + .5)
	cursor.scale = Vector3.ONE * (1.0 + sin(tm * 5) * .03)
	_rotulo_planta(q)
	var it = mochila[sel]
	_tamanho_cursor(3 if it != null and Itens.ITENS[it.id].tipo == "semente" and not limpeza.tem(q) else 1)

## Letreirinho sobre o pé que o Juca está mirando: quantos dias regados faltam.
var _rotulo: Label3D
func _rotulo_planta(q: Vector2i) -> void:
	if _rotulo == null:
		_rotulo = Label3D.new()
		_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_rotulo.no_depth_test = true
		_rotulo.pixel_size = .011
		_rotulo.font_size = 34
		_rotulo.outline_size = 10
		_rotulo.outline_modulate = Color("3b2416")
		add_child(_rotulo)
	var p = roca.plantas.get(q)
	if p == null or p.estagio == 2 or acao_t > 0:
		_rotulo.visible = false
		return
	var c: Dictionary = Itens.CULTURAS[p.cultura]
	var falta: int = (int(c.rebrota) if p.estagio == 3 else int(c.dias)) - int(p.dias)
	_rotulo.text = "%s: %s em %d dia%s" % [c.nome, "dá de novo" if p.estagio == 3 else "pronto", falta, "" if falta == 1 else "s"]
	_rotulo.position = Vector3(q.x + .5, 1.7, q.y + .5)
	_rotulo.visible = true

## O contorno cobre 1 quadrado (ferramentas) ou 3 × 3 (saco de semente).
func _tamanho_cursor(n: int) -> void:
	if n == tam_cursor:
		return
	tam_cursor = n
	var h := n / 2.0 - .035
	for i in 4:
		var b: MeshInstance3D = barras_cursor[i]
		(b.mesh as BoxMesh).size = Vector3(float(n), .03, .07) if i < 2 else Vector3(.07, .03, float(n))
		b.position = [Vector3(0, 0, -h), Vector3(0, 0, h), Vector3(-h, 0, 0), Vector3(h, 0, 0)][i]

# ---------------------------------------------------------------- ferramentas
## Ferramentas na mão do Juca (KayKit RPG Tools Bits, CC0; blender/scripts/ferramentas.py).
## Ficam presas no osso handslot.r e só aparecem durante a ação (tecla F).
const FERRAMENTAS_GLB := "res://assets/modelos/ferramentas/ferramentas.glb"
## Cuia de chimarrão (blender/scripts/cuia/cuia.py): de pé na mão, como um copo.
const CUIA_GLB := "res://assets/modelos/ferramentas/cuia.glb"
## Tesoura de tosquia (blender/scripts/tesoura/tesoura.py): no punho como as outras ferramentas.
const TESOURA_GLB := "res://assets/modelos/ferramentas/tesoura.glb"
## Balde (troca o da KayKit), foice e vara do Gabriel: blender/scripts/itens_gabriel/itens_gabriel.py.
const BALDE_GLB := "res://assets/modelos/ferramentas/balde.glb"
const FOICE_GLB := "res://assets/modelos/ferramentas/foice.glb"
const VARA_GLB := "res://assets/modelos/ferramentas/vara.glb"
## Enxada e regador (blender/scripts/enxada_regador/enxada_regador.py). O balde do Gabriel fica só para ordenhar.
const ENXADA_GLB := "res://assets/modelos/ferramentas/enxada.glb"
const REGADOR_GLB := "res://assets/modelos/ferramentas/regador.glb"
## Modelo de cada item que não vem do kit da KayKit (mão do Juca e ícone da barra).
const GLB_ITEM := {"cuia": CUIA_GLB, "tesoura": TESOURA_GLB, "pa": ENXADA_GLB, "balde": REGADOR_GLB, "foice": FOICE_GLB, "vara": VARA_GLB}
var mao_ferr := {}
## O osso handslot.r fica no punho, na beira da mão: o cabo vai no eixo da mão fechada (scripts/punho.gd).
var ENCAIXE := Punho.eixo()
const FINO := .7
var malha_mao_aberta: Mesh
var malha_mao_fechada: Mesh      # só a direita (segura o item)
var malha_maos_fechadas: Mesh    # as duas (golpe, cavando e martelar: a esquerda segura o cabo ou o prego)
var corpo_juca: MeshInstance3D
## Ajuste de cada item em cima do ENCAIXE (mesmos eixos), conferido com ferramentas/captura_ferramentas.gd.
## Z é o eixo do cabo: + desce a mão para longe da cabeça da ferramenta. A cuia fica de pé no Y (palma).
const AJUSTE_MAO := {"Martelo": Vector3(0, 0, .08), "Machado": Vector3(0, 0, .06), "Picareta": Vector3(0, 0, .04),
	"Tesoura": Vector3(0, 0, .06), "Cuia": Vector3(0, .045, 0)}
var acao_t := 0.0
var acao_meio := -1.0
var acao_efeito := Callable()

func _preparar_ferramentas() -> void:
	var esq := jogador.find_children("*", "Skeleton3D", true, false)
	if esq.is_empty():
		return
	corpo_juca = jogador.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	malha_mao_aberta = corpo_juca.mesh
	malha_mao_fechada = Punho.fechar(corpo_juca, esq[0], false)
	malha_maos_fechadas = Punho.fechar(corpo_juca, esq[0], true)
	var mao := BoneAttachment3D.new()
	mao.name = "MaoDireita"
	mao.bone_name = "handslot.r"
	esq[0].add_child(mao)
	for glb in [FERRAMENTAS_GLB, CUIA_GLB, TESOURA_GLB, BALDE_GLB, FOICE_GLB, VARA_GLB, ENXADA_GLB, REGADOR_GLB]:
		var kit := (load(glb) as PackedScene).instantiate()
		for mi in kit.find_children("*", "MeshInstance3D", true, false):
			if glb == FERRAMENTAS_GLB and mi.name == "Balde":
				continue   # o balde do Gabriel substitui o da KayKit
			var t: Transform3D = (mi as Node3D).global_transform if mi.is_inside_tree() else (mi as Node3D).transform
			mi.get_parent().remove_child(mi)
			mi.owner = null
			mao.add_child(mi)
			# O Godot mantém os eixos locais do osso como no Blender, mas a malha vem
			# convertida para Y para cima: o cabo (Y do glTF) tem que ir no Z do osso.
			# A cuia não: fica de pé no Y do osso, que aponta para cima no gesto usar_item.
			# a cuia fica no Y do osso (para cima no usar_item); a vara girada 45° do Y (de pé, a boia para a frente)
			var base: Transform3D = t if glb == CUIA_GLB else Transform3D(Basis(Vector3.RIGHT, -PI / 4 if glb == VARA_GLB else PI / 2), Vector3.ZERO) * t
			if glb == FERRAMENTAS_GLB:
				# cabos da KayKit mais finos (o comprimento fica): cabem no punho do Juca
				base = Transform3D(Basis().scaled(Vector3(FINO, FINO, 1)), Vector3.ZERO) * base
			(mi as Node3D).transform = Transform3D(Basis(), ENCAIXE + AJUSTE_MAO.get(String(mi.name), Vector3.ZERO)) * base
			mi.visible = false
			mao_ferr[String(mi.name)] = mi
		kit.free()
	sol.marcar_juca(mao)

## Mão direita fechada no cabo durante o gesto com item (a esquerda também nos gestos de duas mãos); aberta no resto.
func _fechar_mao(fechada: bool, as_duas := false) -> void:
	if corpo_juca != null and malha_mao_fechada != null:
		corpo_juca.mesh = (malha_maos_fechadas if as_duas else malha_mao_fechada) if fechada else malha_mao_aberta

## Toca um gesto com a ferramenta na mão; o efeito acontece no meio do gesto.
func _acao(anim: String, ferramenta: String, efeito: Callable = Callable(), duracao: float = 0.0) -> bool:
	if acao_t > 0 or anim_jogador == null or not anim_jogador.has_animation(anim):
		if efeito.is_valid():
			efeito.call()
		return false
	for n in mao_ferr:
		mao_ferr[n].visible = n == ferramenta
	_fechar_mao(ferramenta != "", anim in ["golpe", "martelar", "cavando"])
	var a := anim_jogador.get_animation(anim)
	acao_t = duracao if duracao > 0 else (a.length if a.loop_mode == Animation.LOOP_NONE else a.length * maxf(1.0, ceil(1.8 / a.length)))
	acao_efeito = efeito
	acao_meio = acao_t * .45 if efeito.is_valid() else -1.0
	mov.parar()
	anim_jogador.speed_scale = 1.0
	anim_jogador.play(anim, 0.15)
	Som.acao(anim, acao_meio if acao_meio >= 0 else acao_t * .4)
	return true

## Música da festa de hoje ("festa_churrasco", "festa_rodeio"...) ou "" fora de festa. Vem de metas.cena.musica();
## sem essa função (antes das festas entrarem no jogo) devolve "" e nada muda.
func _musica_festa() -> String:
	var cena = metas.get("cena") if metas != null else null
	if cena != null and cena.has_method("musica"):
		var m = cena.musica()
		if m is String and Som.tema_festa(m) != "":
			return m
	if atividades != null and atividades.acampamento.tem_show():
		return "festa_farroupilha"
	return ""

## 0 a 1: quão perto o Juca está de água corrente (arroio no sítio; cascata e lagoa nos lugares).
func _agua_perto() -> float:
	if interiores.dentro != "":
		return 0.0
	if lugares.ativo != "":
		return lugares.agua_perto(pl.x, pl.z)
	var rio: Array = mapa.river
	var p := Vector2(pl.x, pl.z)
	var dmin := 1e9
	for i in range(rio.size() - 1):
		var a := Vector2(rio[i][0], rio[i][1])
		var ab := Vector2(rio[i + 1][0], rio[i + 1][1]) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0, 1)
		dmin = minf(dmin, p.distance_to(a + ab * t))
	return clampf(1.0 - (dmin - 2.0) / 10.0, 0.0, 1.0)

## Tipos de bicho que o jogador tem (para o som da roça).
func _tipos_bichos() -> Array:
	var r: Array = []
	for b in bichos.lista:
		if b.tipo in Som.BICHOS and not r.has(b.tipo):
			r.append(b.tipo)
	return r

## Tecla F (ou botão Usar): faz o que cabe no lugar, com o item escolhido na barra.
func usar() -> void:
	if acao_t > 0 or dormindo or hud.painel_aberto:
		return
	var it = mochila[sel]
	var id: String = it.id if it != null else ""
	var tipo: String = Itens.ITENS[id].tipo if id != "" else ""
	var pos := Vector2(pl.x, pl.z)
	if interiores.dentro != "" and interiores.usar():
		return
	if interiores.dentro == "" and lugares.ativo != "" and lugares.usar():
		return
	if interiores.dentro == "" and lugares.ativo == "":
		for n in npcs:
			if n.kind == "mae" and n.o.visible and Vector2(n.x - pl.x, n.z - pl.z).length() < 1.8:
				historia.falar_mae()
				return
			if n.kind == "esposa" and n.o.visible and Vector2(n.x - pl.x, n.z - pl.z).length() < 1.8:
				familia.conversar()
				return
	if id == "cuia":
		tomar_mate()
		return
	# caixa de remessa: vende o que está na mão, ou abre o pedido de sementes
	if pos.distance_to(CAIXA) < 1.8:
		if tipo == "colheita" or tipo == "produto":
			var n: int = it.n
			caixa[id] = caixa.get(id, 0) + n
			mochila[sel] = null
			hud.atualizar_barra()
			Som.tocar("bau_abre", -4.0)
			_acao("interagir", "")
			hud.aviso("Pôs %s na caixa. Amanhã cedo chegam %d pilas." % [Itens.plural(id, n), n * int(Itens.ITENS[id].venda)])
		else:
			hud.abrir_loja()
		return
	# porta de casa: entra (a cama para dormir fica lá dentro)
	if pos.distance_to(PORTA_CASA) < 1.4:
		interiores.entrar("casa")
		return
	# vara de pesca: na beira do arroio ou do açude
	if id == "vara":
		if _perto_da_agua():
			pescar()
		else:
			hud.aviso("Chegue na beira da água para pescar.")
		return
	# balde: enche no poço ou no arroio
	if id == "balde" and (pos.distance_to(POCO) < 1.8 or _perto_da_agua()):
		if acude_gelado and pos.distance_to(POCO) >= 1.8 and Vector2((pl.x - 12.5) / 7.5, (pl.z - 59.5) / 5.5).length() < 1.0:
			hud.aviso("A geada deixou uma lâmina de gelo no açude. Espere o sol derreter ou encha no arroio.")
			return
		if balde_agua >= agua_max():
			hud.aviso("O regador já está cheio.")
			return
		_acao("usar_item", "Regador", func():
			balde_agua = agua_max()
			hud.atualizar_barra()
			hud.aviso("Regador cheio: dá para regar %d quadrados." % agua_max()))
		return
	# cavalo: F montado desce (e entra na porta, se houver); F perto do cavalo seu monta
	if cavalgada.usar():
		return
	if gato_patos.usar():
		return
	if abelhas.usar():
		return
	# bichos: produto pronto ou carinho (o cocho fica dentro da construção)
	var fx := cos(float(pl.f)) * .45
	var fz := -sin(float(pl.f)) * .45
	var cao: Dictionary = caes.cao_perto(pl.x + fx, pl.z + fz)
	if not cao.is_empty():
		caes.carinho(cao)
		return
	var bicho: Dictionary = bichos.bicho_perto(pl.x + fx, pl.z + fz)
	if not bicho.is_empty():
		bichos.tratar(bicho)
		return
	# depósito de trato: porções do dia para a mochila
	if bichos.deposito_perto(pl.x + fx, pl.z + fz):
		bichos.pegar_trato()
		return
	# porta de uma construção consertada: entra
	var porta: String = interiores.porta_perto(pl.x, pl.z)
	if porta != "":
		interiores.entrar(porta)
		return
	# bancada do avô e consertos (ponte e construções)
	var zn := zona_em(pl.x, pl.z)
	if not zn.is_empty() and lugares.ativo == "" and interiores.dentro == "":
		# porteiras: cada lado leva a um lugar vizinho
		if lugares.PORTEIRAS.has(zn[0]):
			lugares.sair_por(lugares.PORTEIRAS[zn[0]])
			return
		if zn[0] == obras.ZONA_BANCADA.nome:
			hud.abrir_bancada()
			return
		var cid: String = obras.conserto_da_zona(zn[0])
		if cid != "":
			hud.abrir_conserto(cid)
			return
		var oid: String = obras.obra_da_zona(zn[0])
		if oid != "":
			hud.abrir_obra(oid)
			return
		if zn[0] == "Potreiro" and obras.campo_sul:
			bichos.potreiro_ligado = not bichos.potreiro_ligado
			hud.aviso("As vacas e as ovelhas vão passar o dia no potreiro (comem o pasto, sem trato, fora do inverno)." if bichos.potreiro_ligado \
				else "As vacas e as ovelhas ficam na mangueira, perto do celeiro.")
			bichos._soltar()
			return
	var q := quadrado_sel
	if q.x < 0:
		if Itens.ITENS.get(id, {}).has("energia"):
			_oferecer_comer(id)
		elif id == "pa" or id == "balde" or tipo == "semente":
			hud.aviso("Chegue perto da lavoura: o quadrado da frente fica marcado.")
		elif id == "machado" or id == "picareta":
			hud.aviso("Chegue perto de um toco ou de uma pedra da lavoura.")
		elif id == "tesoura":
			hud.aviso("Chegue perto de uma ovelha com a lã pronta (a cada 3 dias de trato).")
		elif id == "foice":
			hud.aviso("Chegue perto da lavoura: a foice colhe de uma vez os pés prontos em volta.")
		return
	# toco ou pedra: machado ou picareta
	if limpeza.tem(q):
		_golpear(limpeza.em(q), id)
		return
	# foice: colhe de uma vez os pés prontos em volta (3 × 3)
	if id == "foice":
		ceifar(q)
		return
	# colher vem antes de tudo
	if roca.pronta(q):
		var cult: String = roca.plantas[q].cultura
		var item: String = Itens.CULTURAS[cult].item
		if not cabe(item):
			hud.aviso("A mochila está cheia.")
			return
		_acao("colher", "", func():
			var r: String = roca.colher(q)
			if r != "":
				guardar(r, 1)
				hud.aviso("+1 %s" % Itens.nome(r).to_lower()))
		return
	match id:
		"pa":
			if roca.tem_planta(q):
				hud.aviso(_estado_planta(q))
				return
			var erro: String = roca.erro_arar(q)
			if erro != "":
				hud.aviso(erro)
				return
			_acao("cavando", "Enxada", func():
				for v in quadrados_da_pa(q):
					roca.arar(v)
				cansar("arar"))
		"balde":
			if balde_agua <= 0:
				hud.aviso("O regador está vazio. Encha no poço ou no arroio.")
			elif not roca.esta_arado(q):
				hud.aviso("Primeiro afofe a terra com a enxada.")
			elif roca.esta_molhado(q):
				hud.aviso("Esta terra já está molhada hoje.")
			else:
				_acao("regar", "Regador", func():
					var regou := false
					for v in quadrados_do_regador(q):
						if balde_agua <= 0:
							break
						if roca.regar(v):
							balde_agua -= 1
							regou = true
					if regou:
						hud.atualizar_barra()
						cansar("regar"))
		_:
			if tipo == "semente":
				var vagas: int = roca.vagas_saco(q)
				if vagas == 0:
					hud.aviso("O saco cobre 3 × 3: precisa de terra afofada e livre em volta do quadrado.")
					return
				var cult: String = Itens.ITENS[id].cultura
				var fora: String = Calendario.erro_plantar(cult, dia)
				if fora != "":
					hud.aviso(fora)
					return
				_acao("jogar", "", func():
					var n: int = roca.plantar_saco(q, cult)
					if n > 0:
						tirar(sel, 1)
						var tarde: String = Calendario.aviso_tarde(cult, dia)
						hud.aviso("Plantou %d pés de %s.%s" % [n, Itens.CULTURAS[cult].nome.to_lower(), (" " + tarde) if tarde != "" else ""])
						cansar("plantar"))
			elif Itens.ITENS[id].has("energia"):
				_oferecer_comer(id)
			elif roca.tem_planta(q):
				hud.aviso(_estado_planta(q))
			elif not roca.esta_arado(q):
				hud.aviso("Escolha a enxada na barra (tecla 1) para afofar a terra.")
			else:
				hud.aviso("Escolha um saco de semente na barra para plantar aqui.")

func _estado_planta(q: Vector2i) -> String:
	var p: Dictionary = roca.plantas[q]
	var c: Dictionary = Itens.CULTURAS[p.cultura]
	var falta: int = int(c.dias) - int(p.dias)
	if p.estagio == 3:
		falta = int(c.rebrota) - int(p.dias)
	var agua := "Já foi regada hoje." if roca.esta_molhado(q) else "Precisa de água hoje."
	var prox := (Calendario.estacao_idx(dia) + 1) % 4
	if not Calendario.cultura_serve(p.cultura, prox):
		var r := Calendario.dias_restantes(dia)
		agua += " Murcha %s (%s)." % [Calendario.com("no", Calendario.proxima(dia)), "amanhã" if r == 1 else "em %d dias" % r]
	if p.estagio == 3:
		return "%s: o pé já deu fruto e vai dar de novo. Faltam %d dia%s regado%s. %s" % [c.nome, falta, "" if falta == 1 else "s", "" if falta == 1 else "s", agua]
	return "%s: falta%s %d dia%s regado%s. %s" % [c.nome, "" if falta == 1 else "m", falta, "" if falta == 1 else "s", "" if falta == 1 else "s", agua]

func _perto_da_agua() -> bool:
	for dd in [Vector2(0, .9), Vector2(.9, 0), Vector2(-.9, 0), Vector2(0, -.9), Vector2(0, 1.4)]:
		if celula(pl.x + dd.x, pl.z + dd.y) == 2:
			return true
	return false

## Um golpe de machado ou picareta num toco ou pedra. Nível 2 só com ferramenta de aço.
func _golpear(ob: Dictionary, id: String) -> void:
	var info: Dictionary = Itens.OBSTACULOS[ob.tipo]
	var ferr: String = info.ferramenta
	var nm: String = info.nome.to_lower()
	if id != ferr:
		var vaga := _vaga_de(ferr)
		hud.aviso("Para tirar %s use %s%s." % [("esta " if ob.tipo == "tora" or ob.tipo == "pedra" else "este ") + nm,
			"o machado" if ferr == "machado" else "a picareta", (" (tecla %d)" % ((vaga + 1) % 10)) if vaga >= 0 else ""])
		return
	var nv := nivel_ferr(ferr)
	if int(info.nivel) > nv:
		hud.aviso("%s é dur%s demais para %s. Só sai com %s de aço, que o Germano faz na ferraria da vila (saia pela porteira leste)." % [
			info.nome, "a" if ob.tipo == "tora" else "o", "o machado velho" if ferr == "machado" else "a picareta velha",
			"o machado" if ferr == "machado" else "a picareta"])
		return
	if not cabe(info.item):
		hud.aviso("A mochila está cheia.")
		return
	_acao("golpe", "Machado" if ferr == "machado" else "Picareta", func():
		var quebrou: bool = limpeza.golpear(ob, nv)
		if quebrou:
			guardar(info.item, int(info.n))
			hud.aviso("+%s" % Itens.plural(info.item, int(info.n)))
		else:
			var f: int = limpeza.golpes_total(ob, nv) - int(ob.golpes)
			hud.aviso("%s: mais %d golpe%s." % [info.nome, f, "" if f == 1 else "s"])
		cansar("golpe"))

## Conserto pago no painel: o Juca martela e a construção volta.
func fazer_conserto(cid: String) -> void:
	var c: Dictionary = Itens.CONSERTOS[cid]
	obras.pagar(c.custo)
	hud.atualizar_barra()
	_acao("martelar", "Martelo", func():
		obras.consertar(cid)
		hud.aviso(c.feito)
		cansar("conserto")
		salvar(), 2.6)

## Reforma paga no painel: o Juca martela e a construção cresce.
func fazer_obra(id: String) -> void:
	var p: Dictionary = obras.proxima(id)
	obras.pagar(p.custo, int(p.pilas))
	hud.atualizar_barra()
	_acao("martelar", "Martelo", func():
		obras.ampliar(id)
		hud.aviso(p.feito)
		cansar("obra")
		salvar(), 2.6)

## Compra do campo do vizinho (aba Obras da caixa de remessa).
func comprar_campo() -> String:
	var b: String = obras.bloqueio_campo()
	if b != "":
		return b
	if pilas < int(Itens.CAMPO_SUL.pilas):
		return "Faltam %d pilas." % (int(Itens.CAMPO_SUL.pilas) - pilas)
	pilas -= int(Itens.CAMPO_SUL.pilas)
	obras.abrir_campo_sul()
	hud.atualizar_barra()
	salvar()
	return Itens.CAMPO_SUL.feito

func serrar_tabuas(n: int) -> String:
	var erro: String = obras.serrar(n)
	if erro == "":
		_acao("serrar", "Serrote")
		hud.aviso("Serrou %s." % Itens.plural("tabua", n * Itens.TABUAS_POR_LENHA))
		cansar("serrar", n)
	return erro

## Melhoria para aço. Sem botão por enquanto: vai ser usada pelo ferreiro da cidade.
func melhorar_ferramenta(ferr: String) -> String:
	var erro: String = obras.melhorar(ferr)
	if erro == "":
		_acao("martelar", "Martelo")
		if ferr == "pa":
			hud.aviso("Enxada reforçada pronta! Afofa 3 × 3 quadrados de uma vez." if nivel_ferr(ferr) >= 3 else "Enxada de aço pronta! Afofa 3 quadrados em linha.")
		elif ferr == "balde":
			hud.aviso("Regador reforçado pronto! Rega 3 × 3 quadrados de uma vez." if nivel_ferr(ferr) >= 3 else "Regador de aço pronto! Rega 3 quadrados em linha.")
		elif nivel_ferr(ferr) >= 3:
			hud.aviso("Picareta reforçada pronta! Dá para descer ao fundo da terra.")
		else:
			hud.aviso("Machado de aço pronto! Agora corta tocos grandes e toras." if ferr == "machado" else "Picareta de aço pronta! Agora quebra pedregulhos.")
	return erro

## Opção do menu Jogo: libera de graça tudo o que o jogo já tem (para testar e mostrar):
## consertos (ponte e construções), reformas até o fim, campo do sul, ferramentas de aço,
## cercados cheios de bichos e o filhote de pastor. Devolve o resumo do que mudou.
func liberar_tudo() -> String:
	var feito: Array = []
	for cid in Itens.CONSERTOS:
		if not obras.feitos.has(cid):
			obras.consertar(cid)
			feito.append(Itens.CONSERTOS[cid].nome.to_lower())
	var reformas := 0
	for id in Itens.AMPLIACOES:
		while not obras.proxima(id).is_empty() and obras.bloqueio(id) == "":
			obras.ampliar(id)
			reformas += 1
	if not obras.campo_sul:
		obras.abrir_campo_sul()
		feito.append("campo do sul")
	if irrigacao.nivel < irrigacao.ETAPAS.size():
		irrigacao.subir(irrigacao.ETAPAS.size())
		feito.append("irrigação")
	for ferr in Itens.MELHORIA:
		if nivel_ferr(ferr) < 2:
			niveis[ferr] = 2
			feito.append(Itens.NIVEIS[ferr][1].to_lower() if Itens.NIVEIS.has(ferr) else ferr)
	if nivel_ferr("picareta") < 3:
		niveis["picareta"] = 3
		feito.append("picareta reforçada")
	for ferr in ["pa", "balde"]:
		if nivel_ferr(ferr) < 3:
			niveis[ferr] = 3
			feito.append(Itens.NIVEIS[ferr][2].to_lower())
	var novos := 0
	for tipo in Itens.BICHOS_LOJA:
		while bichos.quantos(tipo) < bichos.cota(tipo):
			bichos._criar(tipo, bichos._nome_livre(tipo), {})
			novos += 1
	while abelhas.comprados < abelhas.MAX:
		abelhas._nova()
		feito.append("colmeia")
	if gato_patos.gato.is_empty():
		gato_patos._criar_gato()
		feito.append("gato")
	while gato_patos.patos.size() < gato_patos.MAX_PATOS:
		gato_patos._criar_pato()
		feito.append("pato")
	if not cavalgada.meu:
		cavalgada.dar("baio")
		feito.append("cavalo")
	if caes.pastor().is_empty():
		caes._criar("pastor", "", "PastorFilhote", {})
		feito.append("filhote de pastor")
	if reformas > 0:
		feito.append("%d reforma%s" % [reformas, "" if reformas == 1 else "s"])
	if novos > 0:
		feito.append("%d bicho%s" % [novos, "" if novos == 1 else "s"])
	if dar_cuia():
		feito.append("cuia de chimarrão")
	if dar_tesoura():
		feito.append("tesoura de tosquia")
	for it in ["foice", "vara"]:
		if dar(it):
			feito.append(Itens.nome(it).to_lower())
	feito.append_array(atividades.liberar())
	decoracao.dar_amostra()
	energia = ENERGIA_MAX
	hud.atualizar_barra()
	salvar()
	if feito.is_empty():
		return "Já estava tudo liberado."
	return "Liberado: %s." % Itens.juntar(feito)

## Nome do item com o nível da ferramenta ("Machado de aço").
func nome_item(id: String) -> String:
	if Itens.NIVEIS.has(id):
		return Itens.NIVEIS[id][nivel_ferr(id) - 1]
	return Itens.nome(id)

## Quadrados que a pá afofa de uma vez: nível 1 só o escolhido, nível 2 três em linha
## (leste-oeste), nível 3 nove (3 × 3). Pula os que não dá para afofar (fora da lavoura, com obstáculo, já afofados, com planta).
func quadrados_da_pa(q: Vector2i) -> Array:
	return _quadrados_do_nivel(q, nivel_ferr("pa"), func(v: Vector2i) -> bool: return not roca.tem_planta(v) and roca.erro_arar(v) == "")

## Quadrados que o regador molha de uma vez (mesmo desenho da enxada): só os já afofados e ainda secos.
func quadrados_do_regador(q: Vector2i) -> Array:
	return _quadrados_do_nivel(q, nivel_ferr("balde"), func(v: Vector2i) -> bool: return roca.esta_arado(v) and not roca.esta_molhado(v))

## Água que o regador leva (cresce com o nível).
func agua_max() -> int:
	return int(Itens.REGADOR_AGUA[clampi(nivel_ferr("balde"), 1, 3) - 1])

func _quadrados_do_nivel(q: Vector2i, nv: int, vale: Callable) -> Array:
	var lista: Array = [q]
	if nv >= 2:
		var dzs: Array = [0] if nv == 2 else [-1, 0, 1]
		for dz in dzs:
			for dx in [-1, 0, 1]:
				var v := q + Vector2i(dx, dz)
				if v != q and vale.call(v):
					lista.append(v)
	return lista

func nivel_ferr(ferr: String) -> int:
	return int(niveis.get(ferr, 1))

func _vaga_de(id: String) -> int:
	for i in VAGAS:
		if mochila[i] != null and mochila[i].id == id:
			return i
	return -1

## Quanto do item há na mochila (somando as vagas).
func contar(id: String) -> int:
	if _material(id):
		return int(materiais.get(id, 0))
	var n := 0
	for v in mochila:
		if v != null and v.id == id:
			n += int(v.n)
	return n

## Tira n unidades do item da mochila (de quantas vagas precisar).
func gastar(id: String, n: int) -> void:
	if _material(id):
		materiais[id] = maxi(0, int(materiais.get(id, 0)) - n)
		hud.atualizar_materiais()
		return
	for i in VAGAS:
		if n <= 0:
			break
		var v = mochila[i]
		if v != null and v.id == id:
			var t: int = mini(n, int(v.n))
			v.n -= t
			n -= t
			if v.n <= 0:
				mochila[i] = null
	hud.atualizar_barra()

# ---------------------------------------------------------------- mochila
func escolher(i: int) -> void:
	sel = clampi(i, 0, VAGAS - 1)
	hud.atualizar_barra()

static func _material(id: String) -> bool:
	return Itens.ITENS.get(id, {}).get("tipo", "") == "material"

func cabe(id: String) -> bool:
	if _material(id):
		return true
	for v in mochila:
		if v == null or (v.id == id and v.n < 99):
			return true
	return false

## Guarda na mochila (ou nos materiais). Só conta para as metas e o álbum se coube.
func guardar(id: String, n: int) -> bool:
	var coube := _guardar_item(id, n)
	if coube and metas != null:
		metas.ganhou(id, n)
	return coube

func _guardar_item(id: String, n: int) -> bool:
	if _material(id):
		materiais[id] = int(materiais.get(id, 0)) + n
		if hud.has_method("atualizar_materiais"):
			hud.atualizar_materiais()
		return true
	for v in mochila:
		if v != null and v.id == id and Itens.ITENS[id].tipo != "ferramenta":
			v.n += n
			if hud.has_method("atualizar_barra"):
				hud.atualizar_barra()
			return true
	for i in VAGAS:
		if mochila[i] == null:
			mochila[i] = {"id": id, "n": n}
			if hud.has_method("atualizar_barra"):
				hud.atualizar_barra()
			return true
	return false

func tirar(i: int, n: int) -> void:
	if mochila[i] == null:
		return
	mochila[i].n -= n
	if mochila[i].n <= 0:
		mochila[i] = null
	hud.atualizar_barra()

func comprar(id: String) -> String:
	var preco: int = Itens.ITENS[id].preco
	if Itens.ITENS[id].tipo == "ferramenta" and contar(id) > 0:
		return "Você já tem %s." % Itens.nome(id).to_lower()
	if pilas < preco:
		return "Faltam %d pilas." % (preco - pilas)
	if not cabe(id):
		return "A mochila está cheia."
	pilas -= preco
	guardar(id, int(Itens.ITENS[id].get("lote", 1)))
	Som.tocar("moeda")
	return ""

func na_caixa() -> int:
	var t := 0
	for id in caixa:
		t += int(caixa[id]) * int(Itens.ITENS[id].venda)
	return t

# ---------------------------------------------------------------- dormir e virar o dia
## desmaiou: passou das 2h na rua ou (por_cansaco) a energia acabou.
## Teclas de teste da lavoura: F6 pula para o próximo dia (como dormir), F7 rega tudo, F8 troca a estação, F9 enche a mochila de sementes (5 de cada).
func _tecla_teste(tecla: int) -> bool:
	if tecla == KEY_F6:
		dormir(false)
	elif tecla == KEY_F7:
		var n := 0
		for q in roca.arado:
			if roca.regar(q):
				n += 1
		hud.aviso("Teste: %d quadrados regados." % n)
	elif tecla == KEY_F8:
		dia += Calendario.DIAS_ESTACAO - Calendario.dia_estacao(dia) + 1
		aplicar_estacao()
		hud.aviso("Teste: agora é %s (dia 1). Aperte F6 para o dia virar." % estacao().to_lower())
	elif tecla == KEY_F9:
		var falta := false
		for id in Itens.ITENS:
			if Itens.ITENS[id].get("tipo", "") == "semente" and contar(id) < 5 and not guardar(id, 5 - contar(id)):
				falta = true
		hud.aviso("Teste: sementes na mochila." if not falta else "Teste: a mochila encheu, faltaram sementes.")
	else:
		return false
	return true

func dormir(desmaiou: bool, por_cansaco: bool = false) -> void:
	if dormindo:
		return
	dormindo = true
	pl.mv = false
	mov.parar()
	Som.tocar("cama")
	hud.escurecer(func(): _virar_dia(desmaiou, por_cansaco))

func _virar_dia(desmaiou: bool, por_cansaco: bool = false) -> void:
	var linhas: Array = []
	var acorda := HORA_ACORDA
	if desmaiou:
		# o custo do desmaio: acorda tarde, às 9h, e só com metade da energia
		var quem := "Os vizinhos acharam ele" if historia.fatos.has("mae_foi") else "A avó achou ele"
		if por_cansaco:
			linhas.append("O Juca trabalhou até cair de cansaço. %s e levou para casa." % quem)
		else:
			linhas.append("O Juca ficou na rua até as 2h e caiu no sono. %s e ajudou a chegar em casa." % quem)
		linhas.append("Acordou só às 9h, ainda moído: metade da energia.")
		energia = ENERGIA_MAX * .5
		acorda = HORA_ACORDA_DESMAIO
	elif clock_m > 24.0 * 60.0:
		# dormiu depois da meia-noite: descansa menos
		energia = ENERGIA_MAX - 25.0 * (clock_m - 24.0 * 60.0) / 120.0
		linhas.append("Foi dormir tarde: acordou com %d de energia." % int(energia))
	else:
		energia = ENERGIA_MAX
	mates = 0
	var total := na_caixa()
	if total > 0:
		var itens: Array = []
		for id in caixa:
			itens.append(Itens.plural(id, int(caixa[id])))
		linhas.append("Caixa de remessa: %s vendidos por %d pilas." % [", ".join(itens), total])
		pilas += total
		caixa.clear()
		Som.tocar("moeda", -2.0)
	dia += 1
	Som.tocar("sino_dia", -6.0)
	var est := Calendario.estacao_idx(dia)
	var virou := est if Calendario.dia_estacao(dia) == 1 else -1
	var tempo := Calendario.sortear_tempo(dia, sorteio.randf()) if dia > 2 else "sol"
	choveu_ontem = chuva
	chuva = tempo == "chuva"
	geada = Calendario.sortear_geada(dia, chuva, choveu_ontem, sorteio.randf(), sorteio.randf()) if dia > 2 else 0.0
	var forte := geada >= Calendario.GEADA_FORTE
	if virou >= 0:
		linhas.append(_chegou_estacao(virou))
	linhas.append_array(bichos.nova_manha())
	linhas.append_array(abelhas.nova_manha())
	linhas.append_array(gato_patos.nova_manha())
	cavalgada.nova_manha()
	linhas.append_array(caes.nova_manha(dia))
	linhas.append_array(amizade.nova_manha(dia))
	linhas.append_array(familia.manha())
	var r: Dictionary = roca.nova_manha(chuva, virou, forte)
	var regados: int = irrigacao.regar_manha()
	if regados > 0 and not chuva:
		linhas.append("A irrigação regou %d quadrado%s de madrugada." % [regados, "" if regados == 1 else "s"])
	for cult in r.murchas:
		var n: int = r.murchas[cult]
		linhas.append("%d pé%s de %s murch%s com a chegada %s." % [n, "" if n == 1 else "s", Itens.CULTURAS[cult].nome.to_lower(),
			"ou" if n == 1 else "aram", Calendario.com("do", Calendario.estacao(dia))])
	if r.prontas > 0:
		linhas.append("%d pé%s pronto%s para colher." % [r.prontas, "" if r.prontas == 1 else "s", "" if r.prontas == 1 else "s"])
	if r.secas > 0:
		linhas.append("1 pé ficou sem água ontem e não cresceu." if r.secas == 1 else "%d pés ficaram sem água ontem e não cresceram." % r.secas)
	if r.queimadas > 0:
		linhas.append("A geada queimou as folhas de %d pé%s de milho ou abóbora: não cresce%s esta noite." % [r.queimadas, "" if r.queimadas == 1 else "s", "u" if r.queimadas == 1 else "ram"])
	if chuva:
		linhas.append("Hoje chove: a roça já amanhece molhada.")
	elif forte:
		linhas.append("Geada forte! O campo amanheceu branco e o açude tem uma lâmina de gelo. Some com o sol, lá pelas %s. Lembre de regar." % _hm_hora(Calendario.nascer_por(dia).x + 3.5))
	elif geada > 0.0:
		linhas.append("Geada de manhã: o capim amanheceu branquinho. Derrete com o sol. Lembre de regar.")
	elif choveu_ontem and Calendario.chance_geada(dia, false) > 0.0:
		linhas.append("Dia de sol: lembre de regar. Céu limpo depois da chuva: amanhã cedo pode gear.")
	else:
		linhas.append("Dia de sol: lembre de regar.")
	var aviso_fim := _aviso_fim_estacao()
	if aviso_fim != "":
		linhas.append(aviso_fim)
	atividades.nova_manha()
	linhas.append_array(metas.nova_manha())
	linhas.append_array(atividades.festas.linhas_manha())
	if lugares.ativo != "":
		# caiu no sono longe de casa: alguém da estrada traz o Juca de volta
		interiores.sair(true)
		lugares.voltar_para_casa()
	aplicar_estacao()
	clock_m = acorda
	pl.x = PORTA_CASA.x; pl.z = PORTA_CASA.y + .9; pl.f = -PI / 2
	jogador.rotation.y = pl.f
	alvo = Vector3(pl.x, 0, pl.z)
	if interiores.dentro == "":
		interiores._parar_juca()   # veio de outro lugar: sol, chuva e borboletas de fora
	interiores.ao_acordar(desmaiou)   # dormiu na cama: acorda dentro de casa
	chuva_fx.emitting = chuva
	_hora_salva = int(clock_m / 60.0)
	dormindo = false
	salvar()   # o dia novo fica salvo antes do resumo da manhã
	dormindo = true
	hud.resumo_manha(linhas, func():
		dormindo = false
		historia.depois_do_resumo())

func estacao() -> String:
	return Calendario.estacao(dia)

## Luz do dia (nascer e pôr) e cor do campo da estação de hoje.
func aplicar_estacao() -> void:
	var np := Calendario.nascer_por(dia)
	sol.definir_dia(np.x, np.y)
	var c: Array = Calendario.CAMPO[Calendario.estacao_idx(dia)]
	var terreno := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	if terreno:
		terreno.set_shader_parameter("grama_quente", Color("#" + c[0]))
		terreno.set_shader_parameter("grama", Color("#" + c[1]))
		terreno.set_shader_parameter("grama_fechada", Color("#" + c[2]))
		terreno.set_shader_parameter("mato", Color("#" + c[3]))
	var capim := load("res://assets/materiais/mat_capim_vento.tres") as ShaderMaterial
	if capim:
		capim.set_shader_parameter("tinta", Color("#" + c[4]))
	for m in ["mat_vegetacao_grass_common_short", "mat_vegetacao_clover_1"]:
		var sm := load("res://assets/materiais/%s.tres" % m) as StandardMaterial3D
		if sm:
			sm.albedo_color = Color("#" + c[4])
	geada_agora = Calendario.geada_na_hora(dia, geada, fmod(clock_m / 60.0, 24.0))
	_aplicar_geada()

## Geada no chão, no capim e na grama; lâmina de gelo no açude se a geada é forte.
## O arroio corre sempre: água corrente não congela.
func _aplicar_geada() -> void:
	var c: Array = Calendario.CAMPO[Calendario.estacao_idx(dia)]
	var fora := load("res://assets/materiais/mat_terreno_chaofora.tres") as StandardMaterial3D
	if fora:
		fora.albedo_color = Color("#" + c[5]).lerp(Color("#b9c4cc"), geada_agora * .6)
	var terreno := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	if terreno:
		terreno.set_shader_parameter("geada", geada_agora)
	var capim := load("res://assets/materiais/mat_capim_vento.tres") as ShaderMaterial
	if capim:
		capim.set_shader_parameter("geada", geada_agora)
	for m in ["mat_vegetacao_grass_common_short", "mat_vegetacao_clover_1"]:
		var sm := load("res://assets/materiais/%s.tres" % m) as StandardMaterial3D
		if sm:
			sm.albedo_color = Color("#" + c[4]).lerp(Color("#dfe6ec"), geada_agora * .55)
	acude_gelado = geada >= Calendario.GEADA_FORTE and geada_agora > 0.15
	if mat_arroio:
		mat_arroio.set_shader_parameter("gelo", 0.0)
		mat_arroio.set_shader_parameter("geada", 0.0)
	if mat_acude:
		mat_acude.set_shader_parameter("gelo", clampf(geada_agora / geada * 1.6, 0.0, 1.0) if geada >= Calendario.GEADA_FORTE else 0.0)
		mat_acude.set_shader_parameter("geada", geada_agora)
	if lugares != null:
		lugares.aplicar_estacao()

static func _hm_hora(h: float) -> String:
	var m := int(round(h * 4.0)) * 15
	return "%dh%02d" % [m / 60, m % 60]

func _chegou_estacao(est: int) -> String:
	var plantar: Array = []
	for cult in Itens.CULTURAS:
		if Calendario.cultura_serve(cult, est):
			plantar.append(Itens.CULTURAS[cult].nome.to_lower())
	var frase: String = ["Chegou o verão: dias longos e quentes.", "Chegou o outono: o campo amarela e os dias encurtam.",
		"Chegou o inverno: dias curtos e manhãs de geada, mais ainda depois de uma chuva. Geada forte queima milho e abóbora.", "Chegou a primavera: o campo rebrota verde."][est]
	if est == 0 and dia > 1:
		frase = "Ano %d! %s" % [Calendario.ano(dia), frase]
	return frase + " Dá para plantar: %s." % Itens.juntar(plantar)

## Na última semana da estação, avisa o que vai murchar na virada.
func _aviso_fim_estacao() -> String:
	var restam := Calendario.dias_restantes(dia)
	if restam > 3:
		return ""
	var prox := (Calendario.estacao_idx(dia) + 1) % 4
	var vai: Dictionary = {}
	for q in roca.plantas:
		var cult: String = roca.plantas[q].cultura
		if not Calendario.cultura_serve(cult, prox):
			vai[cult] = int(vai.get(cult, 0)) + 1
	var quando := ("Hoje é o último dia %s." % Calendario.com("do", estacao())) if restam == 1 else ("Faltam %d dias %s." % [restam, Calendario.com("para o", Calendario.proxima(dia))])
	if vai.is_empty():
		return quando
	var p: Array = []
	for cult in vai:
		p.append("%d pé%s de %s" % [vai[cult], "" if vai[cult] == 1 else "s", Itens.CULTURAS[cult].nome.to_lower()])
	return quando + " Na virada murcham: %s. Colha antes!" % Itens.juntar(p)

func _criar_chuva() -> void:
	chuva_fx = CPUParticles3D.new()
	chuva_fx.amount = 900
	chuva_fx.lifetime = .8
	chuva_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	chuva_fx.emission_box_extents = Vector3(22, .5, 18)
	chuva_fx.direction = Vector3(.15, -1, 0)
	chuva_fx.spread = 2.0
	chuva_fx.gravity = Vector3.ZERO
	chuva_fx.initial_velocity_min = 14.0
	chuva_fx.initial_velocity_max = 16.0
	var q := QuadMesh.new()
	q.size = Vector2(.025, .45)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(.8, .88, 1.0, .45)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	chuva_fx.mesh = q
	chuva_fx.emitting = false
	add_child(chuva_fx)

## Posição (x, z) da pessoa mais perto do Juca, até 5 m (sítio ou lugar de fora); Vector2.INF se não houver.
func _pessoa_perto() -> Vector2:
	var melhor := Vector2.INF
	var dmin := 25.0
	var lista: Array = lugares.gente if lugares.ativo != "" else npcs
	for g in lista:
		var d: float = (g.x - pl.x) * (g.x - pl.x) + (g.z - pl.z) * (g.z - pl.z)
		if d < dmin:
			dmin = d
			melhor = Vector2(g.x, g.z)
	return melhor

## Dona Cida (a Mãe) passeia pela horta: lugares onde ela para e cuida das plantas.
const MAE_PARADAS := [Vector2(21.4, 13.75), Vector2(23.2, 14.6), Vector2(22.4, 16.2), Vector2(20.2, 15.2)]
func _anim_mae(o: Node3D, andando: bool, parada: bool) -> void:
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var nome := "andar" if andando else ("cavando" if parada and int(tm / 3.0) % 2 == 0 else "parado")
	if an != null and an.current_animation != nome:
		an.play(nome, .25)

## A Mãe (Dona Cida) usa o mesmo corpo, rosto e esqueleto dos moradores da Vila (o modelo quadradão antigo saiu).
func _visual_novo_mae() -> void:
	for n in npcs:
		if n.kind == "mae":
			(n.o as Node3D).queue_free()
			n.o = lugares.pessoa("erveira", "Dona Cida")
			add_child(n.o)
