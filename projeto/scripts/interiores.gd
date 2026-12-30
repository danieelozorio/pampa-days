extends Node3D
## Interiores: o Juca entra nas construções. Cada interior é uma sala montada longe do
## mapa (em "origem"), na mesma cena: o tempo, os bichos e o salvar continuam iguais lá fora.
## Entrar e sair passam por uma cortina escura; lá dentro a câmera fica parada no meio da
## sala, mais perto, e a parede da frente é baixinha (vista em corte).
## Casa: F na porta. Galinheiro, chiqueiro, celeiro e estábulo: F na porta, depois do conserto.
## De noite (20h às 6h) os bichos dormem lá dentro: com o Juca na sala eles aparecem ali,
## dá para fazer carinho. O cavalo dorme no estábulo.
## Trato: um cochinho separado para cada bicho que cabe (Itens.CAPACIDADE), em fileiras; F num
## cochinho põe 1 porção (bichos.por_na_caixa). A "Caixa de trato" de dentro dá as porções do
## estoque. De noite cada bicho dorme parado na frente do seu cochinho (o cavalo na sua baia).
## Por dentro a sala não segue o tamanho de fora; ampliada (nível 2), fica maior ("n2" em SALAS)
## e ganha os cochinhos a mais. A sala é refeita ao entrar quando o nível mudou.
## As salas da Vila, do CTG e do museu usam o mesmo sistema (salas_lugares.gd).
## Teste: ferramentas/teste_interiores.gd.

var jogo: Node
var dentro := ""          # "" = lá fora; senão o id do interior
var _zoom_fora := 1.0
var _salas := {}          # id -> Node3D
const LUZES := preload("res://scripts/graficos/luzes.gd")
var _fundos := {}         # sala -> material da terra em volta (escurece de noite)
var _vidros: Array = []
var _abrigados: Array = []   # bichos (entradas de jogo.animais) trazidos para a sala nesta noite
var _nivel_feito := {}    # id -> nível com que a sala foi montada
var _montes := {}         # id -> montinhos de trato, um por cochinho

## Cada sala: w × d m. Coordenadas locais em metros, (0, 0) no canto do fundo à esquerda;
## a porta fica na parede da frente (z = d), no vão "porta". "fora": onde fica a porta lá
## fora (o Juca aparece ali ao sair). "obra": conserto que abre a porta. "cercado": de quem
## são os bichos que dormem ali (bichos.CERCADOS); "bichos": onde eles ficam na sala.
## "solido": retângulos [x0, z0, x1, z1]; "coisas": [nome, x, z, raio, descrição, no jogo, (retângulo:
## o raio conta da borda dele)]. "caixa": [largura, fundo] de um cochinho; "fileiras": [x0, x1, z, quantos]
## (o bicho fica do lado da porta, olhando o cochinho). "n2": o que muda na construção ampliada.
const ORIGEM := Vector2(150.0, 20.0)
const SALAS := {
	"ervateira": SalaErvateira.DADOS,   # scripts/ervateira/sala_ervateira.gd
	"casa": {
		"nome": "Casa", "w": 7.0, "d": 5.0, "porta": [3.0, 4.0], "origem": Vector2(150.0, 20.0),
		"fora": Vector2(26.5, 11.2), "obra": "",
		"solido": [[0.0, 0.0, 1.35, 2.4], [0.2, 2.4, 1.3, 3.0], [0.25, 3.5, 1.2, 4.4], [0.1, 4.4, 0.7, 4.95], [2.25, 0.0, 3.55, 0.55],
			[5.3, 0.0, 7.0, 1.0], [6.2, 1.0, 7.0, 1.6], [4.05, 2.45, 5.75, 3.35],
			[4.2, 1.85, 4.65, 2.4], [5.9, 2.65, 6.35, 3.15], [6.3, 4.1, 6.95, 4.95], [1.75, 3.95, 2.3, 4.5]],
		"coisas": [
			["Cama do Juca", 0.8, 1.3, 1.0, "A cama de quando o Juca era guri. A avó guardou o cobertor xadrez do avô.", "Dormir e salvar o dia"],
			["Fogão a lenha", 6.0, 0.6, 1.1, "O fogão a lenha da família, sempre com a chaleira em cima para o chimarrão.", "Esquentar a água do mate"],
			["Mesa", 4.9, 2.9, 1.1, "A mesa de pinho do avô. A cuia e a térmica ficam sempre ali.", "Tomar um chimarrão"],
			["Baú do avô", 0.75, 2.7, 1.0, "O baú de madeira que o avô deixou, com as ferramentas dele.", "Pegar as ferramentas"],
			["Porta", 3.5, 4.8, 0.8, "A porta que dá para o pátio.", "Sair"],
		],
		"descricao": "A sala da casinha: a cama do Juca, o fogão a lenha e a mesa do chimarrão.",
		"no_jogo": "Dormir, tomar chimarrão e sair pela porta",
	},
	"galinheiro": {
		"nome": "Galinheiro", "w": 7.0, "d": 5.5, "porta": [3.0, 4.0], "origem": Vector2(180.0, 20.0),
		"fora": Vector2(16.3, 7.6), "obra": "galinheiro", "cercado": "galinheiro", "bichos": [0.9, 1.2, 5.5, 4.5], "zoom": 1.55,
		"caixa": [0.5, 0.4], "fileiras": [[1.0, 6.0, 2.6, 5]],
		"solido": [[0.0, 0.0, 2.9, 0.75], [5.3, 0.0, 7.0, 2.3], [0.0, 4.2, 0.9, 5.0], [6.15, 4.65, 6.65, 5.15]],
		"coisas": [
			["Ninhos", 1.45, 0.6, 1.0, "Três ninhos de palha onde as galinhas botam de manhã.", "As galinhas botam aqui"],
			["Poleiro", 6.1, 1.2, 1.0, "As varas onde as galinhas dormem, uma em cima da outra.", "As galinhas dormem aqui"],
			["Caixa de trato", 0.45, 4.6, .9, "A caixa do trato das galinhas, cheia do estoque do depósito.", "Pegar as porções (F)"],
			["Porta", 3.5, 5.3, 0.7, "A portinhola que dá para o cercado.", "Sair"],
		],
		"descricao": "O galinheiro por dentro: ninhos, poleiro e um cochinho para cada galinha. De noite cada uma dorme na frente do seu.",
		"no_jogo": "Pegar trato na caixa, encher os cochinhos e ver as galinhas de noite",
		"n2": {
			"w": 10.0, "d": 6.5, "porta": [4.5, 5.5], "bichos": [0.9, 1.2, 8.0, 5.5], "zoom": 1.25,
			"fileiras": [[1.0, 8.0, 2.5, 5], [1.0, 8.0, 4.3, 5]],
			"solido": [[0.0, 0.0, 5.4, 0.75], [8.3, 0.0, 10.0, 2.3], [0.0, 5.2, 0.9, 6.0], [9.15, 5.65, 9.65, 6.15]],
			"coisas": [
				["Ninhos", 2.7, 0.6, 1.4, "Seis ninhos de palha onde as galinhas botam de manhã.", "As galinhas botam aqui"],
				["Poleiro", 9.1, 1.2, 1.2, "As varas onde as galinhas dormem, uma em cima da outra.", "As galinhas dormem aqui"],
				["Caixa de trato", 0.45, 5.6, .9, "A caixa do trato das galinhas, cheia do estoque do depósito.", "Pegar as porções (F)"],
				["Porta", 5.0, 6.3, 0.7, "A portinhola que dá para o cercado.", "Sair"],
			],
		},
	},
	"chiqueiro": {
		"nome": "Chiqueiro", "w": 8.0, "d": 6.0, "porta": [3.5, 4.5], "origem": Vector2(210.0, 20.0),
		"fora": Vector2(7.2, 8.0), "obra": "chiqueiro", "cercado": "chiqueiro", "bichos": [0.7, 1.4, 7.0, 5.0], "zoom": 1.45,
		"caixa": [0.75, 0.55], "fileiras": [[1.3, 7.3, 1.35, 5]],
		"solido": [[7.1, 0.15, 7.9, 0.95], [7.3, 5.1, 7.9, 5.7]],
		"coisas": [
			["Lamaçal", 5.6, 4.3, .9, "A poça de lama preferida dos porcos.", "Os porcos se refrescam aqui"],
			["Cama de palha", 1.1, 4.6, 1.0, "Palha seca para forrar o chão do chiqueiro.", "Palha para a cama"],
			["Caixa de trato", 7.5, 0.55, .9, "A caixa do trato dos porcos, cheia do estoque do depósito.", "Pegar as porções (F)"],
			["Porta", 4.0, 5.8, 0.7, "A saída para o cercado.", "Sair"],
		],
		"descricao": "O abrigo de pedra dos porcos: um cochinho de pedra para cada porco, com um corredor atrás (entre pela esquerda) para encher sem passar pelos porcos. De noite cada um dorme na frente do seu.",
		"no_jogo": "Pegar trato na caixa, encher os cochinhos e ver os porcos de noite",
		"n2": {
			"w": 11.0, "d": 7.0, "porta": [5.0, 6.0], "bichos": [0.7, 1.4, 10.0, 6.0], "zoom": 1.2,
			"fileiras": [[1.3, 10.0, 1.35, 10]],
			"solido": [[10.1, 0.15, 10.9, 0.95], [10.3, 6.1, 10.9, 6.7]],
			"coisas": [
				["Lamaçal", 8.6, 5.6, 1.1, "A poça de lama preferida dos porcos.", "Os porcos se refrescam aqui"],
				["Cama de palha", 1.3, 5.8, 1.0, "Palha seca para forrar o chão do chiqueiro.", "Palha para a cama"],
				["Caixa de trato", 10.5, 0.55, .9, "A caixa do trato dos porcos, cheia do estoque do depósito.", "Pegar as porções (F)"],
				["Porta", 5.5, 6.8, 0.7, "A saída para o cercado.", "Sair"],
			],
		},
	},
	"celeiro": {
		"nome": "Celeiro", "w": 11.0, "d": 7.0, "porta": [4.2, 5.6], "origem": Vector2(240.0, 20.0),
		"fora": Vector2(39.0, 9.9), "fora_n2": Vector2(36.65, 9.9), "obra": "celeiro", "cercado": "mangueira", "bichos": [1.5, 0.5, 9.5, 6.5], "zoom": 1.25,
		"caixa": [0.9, 0.5], "corredor": [2.6, 4.3],
		"fileiras": [[1.5, 8.0, 2.35, 5, -1], [1.5, 4.1, 4.55, 2, 1], [5.7, 9.6, 4.55, 3, 1]],
		"solido": [[0.0, 0.0, 1.45, 2.65], [0.0, 4.25, 1.45, 7.0], [10.1, 3.1, 11.0, 3.8], [8.9, 0.6, 9.9, 1.6]],
		"coisas": [
			["Fardos de feno", 0.7, 1.3, 1.2, "Feno do verão passado, empilhado na ponta do celeiro.", "O feno do inverno"],
			["Caixa de trato", 10.5, 3.45, .9, "A caixa do trato das vacas e das ovelhas, cheia do estoque do depósito.", "Pegar as porções (F)"],
			["Latões de leite", 9.4, 1.1, .9, "Os latões onde o leite esperava o caminhão da cooperativa.", "Guardar o leite"],
			["Porta", 4.9, 6.8, 0.8, "O portão de correr do celeiro.", "Sair"],
		],
		"descricao": "O celeiro por dentro: um corredor deitado no meio e as baias em cima e embaixo, uma para cada vaca ou ovelha, com o cochinho virado para o corredor. De noite cada bicho dorme na sua baia.",
		"no_jogo": "Pegar trato na caixa, encher os cochinhos pelo corredor e ver as vacas e as ovelhas de noite",
		"n2": {
			"w": 17.5, "porta": [8.2, 9.6], "bichos": [1.5, 0.5, 16.0, 6.5], "zoom": .9,
			"fileiras": [[1.5, 14.5, 2.35, 10, -1], [1.5, 8.1, 4.55, 5, 1], [9.7, 16.2, 4.55, 5, 1]],
			"solido": [[0.0, 0.0, 1.45, 2.65], [0.0, 4.25, 1.45, 7.0], [16.6, 3.1, 17.5, 3.8], [15.4, 0.6, 16.4, 1.6]],
			"coisas": [
				["Fardos de feno", 0.7, 1.3, 1.2, "Feno do verão passado, empilhado na ponta do celeiro.", "O feno do inverno"],
				["Caixa de trato", 17.0, 3.45, .9, "A caixa do trato das vacas e das ovelhas, cheia do estoque do depósito.", "Pegar as porções (F)"],
				["Latões de leite", 15.9, 1.1, .9, "Os latões onde o leite esperava o caminhão da cooperativa.", "Guardar o leite"],
				["Porta", 8.9, 6.8, 0.8, "O portão de correr do celeiro.", "Sair"],
			],
		},
	},
	"estabulo": {
		"nome": "Estábulo", "w": 6.0, "d": 4.5, "porta": [3.4, 4.4], "origem": Vector2(270.0, 20.0),
		"fora": Vector2(48.5, 8.8), "obra": "estabulo", "cavalo": true, "bichos": [0.9, 0.9, 2.4, 1.9], "baias": 1,
		"solido": [[0.0, 2.65, 2.6, 2.85], [2.6, 0.0, 2.8, 2.85], [4.5, 0.2, 5.9, 1.2], [4.6, 3.0, 5.9, 3.9], [3.45, 0.0, 4.4, 0.6]],
		"coisas": [
			["Baia", 1.3, 1.4, 1.4, "A baia do cavalo, com cama de palha, cocho e o bebedouro.", "O cavalo dorme aqui"],
			["Arreio do avô", 5.2, 0.7, 1.1, "O arreio do avô, ainda pendurado no cavalete: sela, pelego e as rédeas de couro trançado.", "Lembrança do avô"],
			["Feno", 5.25, 3.45, .9, "Um fardo de feno para o cavalo.", "Comida do cavalo"],
			["Porta", 3.9, 4.3, 0.7, "A porta que dá para o piquete.", "Sair"],
		],
		"descricao": "O estábulo por dentro: a baia do cavalo e o arreio do avô. De noite o cavalo dorme na baia.",
		"no_jogo": "Ver o cavalo de noite",
		"n2": {
			"w": 11.5, "d": 4.5, "porta": [8.6, 9.6], "baias": 3, "zoom": 1.35,
			"solido": [[0.0, 2.65, 8.1, 2.85], [2.6, 0.0, 2.7, 2.85], [5.3, 0.0, 5.4, 2.85], [8.0, 0.0, 8.2, 2.85],
				[9.9, 0.2, 11.4, 1.2], [10.3, 3.0, 11.4, 3.9], [8.5, 0.0, 9.5, 0.6]],
			"coisas": [
				["Baias", 4.0, 1.4, 2.4, "Três baias, cada uma com cama de palha, cocho e bebedouro: uma para cada cavalo.", "Cada cavalo dorme na sua baia"],
				["Arreio do avô", 10.6, 0.7, 1.1, "O arreio do avô, ainda pendurado no cavalete: sela, pelego e as rédeas de couro trançado.", "Lembrança do avô"],
				["Feno", 10.85, 3.45, .9, "Um fardo de feno para os cavalos.", "Comida dos cavalos"],
				["Porta", 9.1, 4.3, 0.7, "A porta que dá para o piquete.", "Sair"],
			],
		},
	},
}

## Dados fixos de uma sala: as do sítio (SALAS) ou as da Vila, do CTG e do museu (SalasLugares).
func _dados(id: String) -> Dictionary:
	if SALAS.has(id):
		return SALAS[id]
	return jogo.atividades.mina.dados() if id == "mina" else SalasLugares.SALAS[id]

func iniciar(j: Node) -> void:
	jogo = j
	for id in SALAS:
		_criar_sala(id)

func _criar_sala(id: String) -> void:
	var s := Node3D.new()
	s.name = "Sala_" + id
	var o := origem(id)
	s.position = Vector3(o.x, 0, o.y)
	s.visible = false
	add_child(s)
	_salas[id] = s
	_montar(id)

## Nível da construção que aparece no mapa (1 para a casa).
func nivel(id: String) -> int:
	var obra: String = _dados(id).get("obra", "")
	return jogo.obras.nivel_mostrado(obra) if obra != "" and jogo.obras != null else 1

## A sala no nível atual: _dados(id) com o "n2" por cima, se a construção foi ampliada.
func sala(id := "") -> Dictionary:
	var q: Dictionary = _dados(id if id != "" else dentro)
	if nivel(id if id != "" else dentro) >= 2 and q.has("n2"):
		q = q.duplicate()
		if nivel(id if id != "" else dentro) >= 3 and q.has("n3"):
			q.merge(q.n2, true)
			q.merge(q.n3, true)
		else:
			q.merge(q.n2, true)
	return q

## Quantos lugares a sala tem (Itens.CAPACIDADE pelo nível).
func lugares(id: String) -> int:
	var c: Array = Itens.CAPACIDADE.get(_dados(id).obra, [0])
	return int(c[clampi(nivel(id) - 1, 0, c.size() - 1)])

## (Re)monta a sala no nível atual.
func _montar(id: String) -> void:
	var s: Node3D = _salas[id]
	for c in s.get_children():
		s.remove_child(c)
		c.free()
	_montes.erase(id)
	_nivel_feito[id] = nivel(id)
	if SALAS.has(id):
		call("_montar_" + id, s)
	elif id == "mina":
		Mina.montar(self, s)
	else:
		SalasLugares.montar(self, id, s)

func origem(id := "") -> Vector2:
	return _dados(id if id != "" else dentro).get("origem", SalasLugares.ORIGEM)   # a origem não muda com o nível

# ---------------------------------------------------------------- entrar e sair
## Porta de alguma construção perto do ponto ("" se nenhuma ou se ainda não foi consertada).
## A casa fica de fora: a porta dela é a PORTA_CASA do main.
func porta_perto(x: float, z: float) -> String:
	for id in SALAS:
		var s: Dictionary = _dados(id)
		if s.obra == "" or not jogo.obras.feitos.has(s.obra):
			continue
		if Vector2(x, z).distance_to(fora(id)) < 1.5:
			return id
	return ""

## Porta lá fora no nível que aparece no mapa ("fora_n2": o celeiro duplo do nível 2 entra pelo portão da esquerda).
func fora(id: String) -> Vector2:
	var s: Dictionary = _dados(id)
	return s.get("fora_n%d" % nivel(id), s.fora)

## Onde o Juca aparece lá fora ao sair: [x, z, ângulo].
func porta_fora(id: String) -> Vector3:
	if id == "casa":
		var p: Vector2 = jogo.PORTA_CASA
		return Vector3(p.x, p.y + .9, -PI / 2)
	if SalasLugares.SALAS.has(id) or id == "mina":
		for p in jogo.lugares.d.portas:
			if p.id == id:
				return Vector3(jogo.lugares.origem.x + p.x, jogo.lugares.origem.y + p.z, -PI / 2)
	var f: Vector2 = fora(id)
	return Vector3(f.x, f.y, -PI / 2)

func entrar(id: String, imediato := false) -> void:
	if dentro != "" or not (SALAS.has(id) or SalasLugares.SALAS.has(id) or id == "mina"):
		return
	jogo.cavalgada.apear()   # de cavalo não se entra: desce na porta
	Som.tocar("porta_abre", -3.0)
	_trocar(func():
		if id == "mina":
			jogo.atividades.mina.andar = 1   # a mina nasce de novo a cada entrada (andar e dia)
			if not _salas.has(id):
				_criar_sala(id)
			else:
				_montar(id)
		elif not _salas.has(id):
			_criar_sala(id)   # as salas dos lugares só são montadas na primeira visita
		elif int(_nivel_feito.get(id, 0)) != nivel(id):
			_montar(id)
		var s: Dictionary = sala(id)
		var o := origem(id)
		dentro = id
		_salas[id].visible = true
		_zoom_fora = jogo.zoom_u
		jogo.set_zoom(float(s.get("zoom", 1.8)))
		jogo.pl.x = o.x + (s.porta[0] + s.porta[1]) / 2.0
		jogo.pl.z = o.y + s.d - .6
		jogo.pl.f = PI / 2
		if _noite():
			_recolher()
		_parar_juca(), imediato)

func sair(imediato := false) -> void:
	if dentro == "":
		return
	Som.tocar("porta_fecha", -3.0)
	_trocar(func():
		var p := porta_fora(dentro)
		if dentro == "mina":
			jogo.atividades.mina.andar = 0
		_devolver()
		_salas[dentro].visible = false
		dentro = ""
		jogo.set_zoom(_zoom_fora)
		jogo.pl.x = p.x; jogo.pl.z = p.y; jogo.pl.f = p.z
		_parar_juca(), imediato)

func _parar_juca() -> void:
	jogo.mov.parar()
	jogo.pl.mv = false
	jogo.jogador.rotation.y = jogo.pl.f
	jogo.alvo = Vector3(jogo.pl.x, 0, jogo.pl.z)
	if dentro != "":
		jogo.alvo = alvo_camera(jogo.alvo)
	jogo.sol.subterraneo = dentro == "mina"
	jogo.atividades.mina.luz_do_juca(dentro == "mina")
	jogo.sol.abafado = dentro != ""   # com teto: o sol clareia a sala mas não faz sombra
	jogo.chuva_fx.visible = dentro == ""
	jogo.borboletas.visible = dentro == "" and jogo.lugares.ativo == ""
	jogo.hud.fechar_ficha()

## Cortina escura (a mesma do dormir): escurece, troca de lugar e clareia.
var _trocando := false
func _trocar(troca: Callable, imediato: bool) -> void:
	if imediato:
		troca.call()
		return
	if _trocando:
		return
	_trocando = true
	var c: ColorRect = jogo.hud.cortina
	c.modulate.a = 0.0
	c.visible = true
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	jogo.dormindo = true
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", 1.0, .3)
	tw.tween_callback(troca)
	tw.tween_interval(.15)
	tw.tween_property(c, "modulate:a", 0.0, .35)
	tw.tween_callback(func():
		c.visible = false
		jogo.dormindo = false
		_trocando = false)

## Depois de dormir: na cama acorda dentro de casa; desmaiado, a avó leva para a porta.
func ao_acordar(desmaiou: bool) -> void:
	if dentro == "":
		return
	if desmaiou or dentro != "casa":
		sair(true)
		return
	var o := origem()
	jogo.pl.x = o.x + 1.75; jogo.pl.z = o.y + 1.5; jogo.pl.f = 0.0
	_parar_juca()

## Onde salvar o Juca: lá dentro, salva na porta de fora (o save não guarda interiores).
func posicao_salva() -> Array:
	if dentro == "":
		return [jogo.pl.x, jogo.pl.z, jogo.pl.f]
	var p := porta_fora(dentro)
	return [p.x, p.y, p.z]

# ---------------------------------------------------------------- bichos dormindo lá dentro
func _noite() -> bool:
	var h: float = fmod(jogo.clock_m / 60.0, 24.0)
	return h >= jogo.bichos.HORA_RECOLHE or h < jogo.bichos.HORA_SOLTA

## Quem dorme nesta sala: os bichos do cercado e, no estábulo, o cavalo.
func moradores(id: String) -> Array:
	var s: Dictionary = _dados(id)   # (cercado e cavalo não mudam com o nível)
	var l: Array = []
	if s.has("cercado"):
		for b in jogo.bichos.lista:
			if Itens.BICHOS[b.tipo].cercado == s.cercado:
				l.append(b.a)
	if s.get("cavalo", false):
		for a in jogo.animais:
			if a.get("type", "") == "cavalo":
				l.append(a)
	return l

## Traz os bichos para dentro (de noite, com o Juca na sala); guarda onde estavam.
## Cada bicho fica parado no seu lugar (lugar_de), olhando o cocho.
func _recolher() -> void:
	var s: Dictionary = sala()
	if not s.has("bichos"):
		return
	var o := origem()
	var i := 0
	for a in moradores(dentro):
		if a.has("fora"):
			i += 1
			continue
		a.fora = [a.x, a.z, a.b]
		a.abrigado = true
		var p: Vector3 = lugar_de(dentro, i, str(a.get("type", "")))
		a.x = o.x + p.x; a.z = o.y + p.y
		a.tx = a.x; a.tz = a.z; a.w = 999.0
		a.face = p.z
		# a caixa de passeio é só o lugar dele: o sorteio de main._animais cai sempre ali
		a.b = [a.x - .8, a.z - .8, a.x + .8, a.z + .6]
		a.o.position = Vector3(a.x, 0, a.z)
		a.o.rotation.y = a.face
		_abrigados.append(a)
		i += 1

## Lugar do i-ésimo bicho da sala: [x, z local, ângulo de quem olha o cochinho].
func lugar_de(id: String, i: int, tipo: String) -> Vector3:
	var s: Dictionary = sala(id)
	if s.has("baias"):
		# cavalo: no meio da sua baia, de frente para o cocho do fundo
		return Vector3(1.3 + i * 2.7, 1.5, PI / 2)
	var cx := caixas_de(id)
	var c: Dictionary = cx[clampi(i, 0, cx.size() - 1)]
	var f: Vector2 = c.f
	var h: Vector2 = c.h
	var borda: float = h.y if f.x == 0 else h.x
	var p: Vector2 = c.c + f * (borda + float({"galinha": .25, "porco": .5, "ovelha": .45, "vaca": .6}.get(tipo, .5)))
	return Vector3(p.x, p.y, atan2(f.y, -f.x))

## Cada cochinho (local): {"c": centro, "f": para onde fica o bicho, "h": meio tamanho}.
## "fileiras" [x0, x1, z, quantos, (lado)]: ao longo de x, bicho do lado da porta (+z) ou, com
## lado -1, do lado do fundo (as baias de cima do corredor do celeiro).
## "colunas" [z0, z1, x, quantos, lado]: ao longo de z (baias dos dois lados de um corredor),
## bicho do lado "lado" (-1 = oeste, 1 = leste), olhando o corredor.
func caixas_de(id: String) -> Array:
	var q: Dictionary = sala(id)
	var l: Array = []
	var cx: Array = q.get("caixa", [.5, .4])
	for f in q.get("fileiras", []):
		var k := int(f[3])
		for j in k:
			l.append({"c": Vector2(lerpf(f[0], f[1], (j + .5) / k), f[2]), "f": Vector2(0, float(f[4]) if f.size() > 4 else 1.0), "h": Vector2(cx[0], cx[1]) / 2.0})
	for f in q.get("colunas", []):
		var k := int(f[3])
		for j in k:
			l.append({"c": Vector2(f[2], lerpf(f[0], f[1], (j + .5) / k)), "f": Vector2(float(f[4]), 0), "h": Vector2(cx[1], cx[0]) / 2.0})
	return l

## Cochinho perto do ponto local (-1 se nenhum).
func _caixa_perto(p: Vector2, alcance := .45) -> int:
	if not _dados(dentro).has("cercado"):
		return -1
	var cx := caixas_de(dentro)
	var melhor := -1
	var md := alcance
	for i in cx.size():
		var c: Vector2 = cx[i].c
		var h: Vector2 = cx[i].h
		var d := p.distance_to(Vector2(clampf(p.x, c.x - h.x, c.x + h.x), clampf(p.y, c.y - h.y, c.y + h.y)))
		if d < md:
			md = d
			melhor = i
	return melhor

## Devolve os bichos para onde estavam lá fora.
func _devolver() -> void:
	for a in _abrigados:
		if not a.has("fora"):
			continue
		var f: Array = a.fora
		a.x = f[0]; a.z = f[1]; a.b = f[2]
		a.tx = a.x; a.tz = a.z
		a.o.position = Vector3(a.x, jogo.altura_chao(a.x, a.z), a.z)
		a.erase("fora")
		a.erase("abrigado")
	_abrigados.clear()

# ---------------------------------------------------------------- dentro da sala
const RAIO_PORTA := .8   # m em volta da porta em que o clique vira "ir até a porta e sair"
## Clique na porta de dentro (ou na parede da porta): {p: onde o Juca para, raio}. Vazio se o
## clique foi em outro lugar. Quem joga só com o mouse ou no celular sai por aqui.
func porta_do_clique(p: Vector2) -> Dictionary:
	if dentro == "":
		return {}
	var s: Dictionary = sala()
	var l := _local(p.x, p.y)
	# móvel, item ou caixa de trato sob o clique têm prioridade sobre a porta
	var perto := _coisa_perto(p.x, p.y)
	if not perto.is_empty() and perto[0] != "Porta":
		return {}
	if _caixa_perto(l) >= 0:
		return {}
	for c in s.coisas:
		if c[0] != "Porta":
			continue
		var pc := Vector2(c[1], c[2])
		# só o miolo da porta (até 0,8 m) ou o vão dela na parede, sem tomar o chão da sala
		var no_vao: bool = l.y > float(s.d) - .25 and l.x > float(s.porta[0]) - .2 and l.x < float(s.porta[1]) + .2
		if l.distance_to(pc) < RAIO_PORTA or no_vao:
			return {"p": origem() + pc, "raio": maxf(.5, float(c[3]) * .8)}
	return {}

func _local(x: float, z: float) -> Vector2:
	return Vector2(x, z) - origem()

## Colisão lá dentro (main.hit pergunta aqui enquanto o Juca está dentro).
func hit(x: float, z: float) -> bool:
	var s: Dictionary = sala()
	var p := _local(x, z)
	var na_porta: bool = p.x > s.porta[0] and p.x < s.porta[1] and p.y > s.d - .3 and p.y < s.d + .6
	if (p.x < .05 or p.x > s.w - .05 or p.y < .05 or p.y > s.d - .05) and not na_porta:
		return true
	for r in s.solido:
		if p.x > r[0] and p.x < r[2] and p.y > r[1] and p.y < r[3]:
			return true
	if s.has("caixa"):
		for c in caixas_de(dentro):
			if absf(p.x - c.c.x) < c.h.x and absf(p.y - c.c.y) < c.h.y:
				return true
	return false

func alvo_camera(_a: Vector3) -> Vector3:
	var s: Dictionary = sala()
	var o := origem()
	if dentro == "mina":   # a sala fica mais para baixo e para a direita: o Juca não some atrás do avônel do canto
		return Vector3(o.x + s.w / 2.0 - 1.6, 0, o.y + s.d / 2.0 - 1.1)
	return Vector3(o.x + s.w / 2.0, 0, o.y + s.d / 2.0 - .2)

func _coisa_perto(x: float, z: float) -> Array:
	var s: Dictionary = sala()
	var p := _local(x, z)
	var melhor: Array = []
	var md := 1e9
	for c in s.coisas:
		var d := p.distance_to(Vector2(c[1], c[2]))
		if c.size() > 6:
			var rr: Array = c[6]
			d = p.distance_to(Vector2(clampf(p.x, rr[0], rr[2]), clampf(p.y, rr[1], rr[3])))
		if d < c[3] and d < md:
			md = d
			melhor = c
	return melhor

## Ficha da área (E) e nome no HUD.
func zona(x: float, z: float) -> Array:
	var b: Dictionary = jogo.bichos.bicho_perto(x, z)
	if not b.is_empty():
		return jogo.bichos.ficha(b)
	var k := _caixa_perto(_local(x, z))
	if k >= 0:
		var cheio: bool = jogo.bichos.caixas(_dados(dentro).cercado)[k]
		return ["Cochinho %d" % (k + 1), "Tem trato para hoje." if cheio else "Vazio: F põe 1 porção de trato.", "Pôr trato (F)"]
	var c := _coisa_perto(x, z)
	if not c.is_empty():
		return [c[0], c[4], c[5]]
	var s: Dictionary = sala()
	var desc: String = s.descricao
	if s.has("bichos") and not _noite():
		desc += " De dia os bichos ficam lá fora."
	return [s.nome, desc, s.no_jogo]

## F lá dentro. Devolve true se usou alguma coisa da sala.
func usar() -> bool:
	var fx := cos(float(jogo.pl.f)) * .45
	var fz := -sin(float(jogo.pl.f)) * .45
	# o cochinho bem na frente do Juca ganha do bicho (de noite eles dormem colados nele)
	var k := _caixa_perto(_local(jogo.pl.x + fx, jogo.pl.z + fz), .2)
	if k >= 0:
		jogo.bichos.por_na_caixa(_dados(dentro).cercado, k)
		return true
	var b: Dictionary = jogo.bichos.bicho_perto(jogo.pl.x + fx, jogo.pl.z + fz)
	if not b.is_empty():
		jogo.bichos.tratar(b)
		return true
	k = _caixa_perto(_local(jogo.pl.x + fx, jogo.pl.z + fz))
	if k >= 0:
		jogo.bichos.por_na_caixa(_dados(dentro).cercado, k)
		return true
	var c := _coisa_perto(jogo.pl.x + fx, jogo.pl.z + fz)
	if c.is_empty():
		c = _coisa_perto(jogo.pl.x, jogo.pl.z)
	if c.is_empty():
		return false
	match c[0]:
		"Cama do Juca":
			jogo.hud.perguntar("Dormir?", "O dia termina e a roça cresce durante a noite. O que estiver na caixa de remessa é pago de manhã.",
				[["Dormir", func(): jogo.dormir(false)], ["Ainda não", func(): pass]])
		"Porta":
			sair()
		"Baú do avô":
			if jogo.pegar_bau():
				abrir_bau()
				Som.tocar("bau_abre", -4.0)
				jogo.hud.atualizar_barra()
				jogo.hud.aviso("Do baú do avô: enxada, regador, machado e uma semente de cenoura.")
			else:
				jogo.hud.aviso("O baú está vazio. As ferramentas do avô agora são do Juca.")
		"Caixa de trato":
			jogo.bichos.pegar_trato(_dados(dentro).cercado)
		"Fogão a lenha":
			jogo.hud.aviso("O fogão está quente e a chaleira chiando. A água do mate está no ponto.")
		"Mesa":
			jogo.hud.aviso("O Juca tomou uma cuia de chimarrão. Bah, que bom!")
		_:
			var ac: String = _dados(dentro).get("acoes", {}).get(c[0], "")
			if ac == "" and c.size() > 7:
				ac = str(c[7])
			if ac == "" or not jogo.atividades.fazer(ac, c[0]):
				jogo.hud.aviso(c[4])
	return true

func atualizar(_dt: float) -> void:
	if dentro == "":
		return
	var s: Dictionary = sala()
	# passou pela porta: sai
	if not _trocando and _local(jogo.pl.x, jogo.pl.z).y > s.d + .1:
		sair()
	# os bichos chegam às 20h e saem às 6h, mesmo com o Juca lá dentro
	if _noite() and _abrigados.is_empty():
		_recolher()
	elif not _noite() and not _abrigados.is_empty():
		_devolver()
	_mostrar_montes()
	if s.has("lugar"):
		SalasLugares.atualizar(self, dentro, _salas[dentro])
	var n: float = jogo.sol.noite
	var f: ShaderMaterial = _fundos.get(_salas[dentro])
	if f != null and dentro != "mina":
		f.set_shader_parameter("perto", Color("#4d3321").lerp(Color("#1a1210"), n))
		f.set_shader_parameter("longe", Color("#0e0a0d").lerp(Color("#060508"), n))
	for v in _vidros:
		v.albedo_color = Color("#bfe0f5").lerp(Color("#1d2a48"), n)

# ---------------------------------------------------------------- montar
## Cores que levam textura (a cor vira o tom da textura, que é cinza): palha ou madeira.
const COR_PALHA := ["#d9b85c", "#e2c068", "#e8c870", "#e0b84a", "#d6b25a", "#c4a458", "#cdb98a", "#b89a70"]
const COR_MADEIRA := ["#6b4a2e", "#7a5433", "#5e3d24", "#a07450", "#8f6e4c", "#8d6340", "#8a6a48", "#7a5a3c", "#b08352",
	"#5a3a22", "#5a3218", "#8a6040", "#8a6a3c", "#6e5036", "#836242", "#8b2e24", "#b08d5c", "#a87a4c", "#a8392f", "#7a5433"]
const TEXTURAS := {
	"madeira": ["res://assets/texturas/interior/madeira.png", "res://assets/texturas/interior/madeira_n.png", 1.0],
	"palha": ["res://assets/texturas/interior/palha.png", "res://assets/texturas/interior/palha_n.png", 1.2],
}

func _mat(cor: String, rug := .9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor)
	m.roughness = rug
	var t := "palha" if cor in COR_PALHA else ("madeira" if cor in COR_MADEIRA else "")
	if t != "":
		var d: Array = TEXTURAS[t]
		m.albedo_texture = load(d[0])
		m.normal_enabled = true
		m.normal_texture = load(d[1])
		m.normal_scale = .8
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / float(d[2])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _caixa(pai: Node3D, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, cor: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	bm.material = _mat(cor)
	mi.mesh = bm
	mi.position = Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	if y0 > .9 or z1 - z0 < .12 or x1 - x0 < .12:
		# janela, prateleira, quadro e tábuas da parede: sem sombra (o sol de fora riscava o chão)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi

func _cilindro(pai: Node3D, x: float, y: float, z: float, r: float, h: float, cor: String, r_topo := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_topo < 0 else r_topo
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 1
	cm.material = _mat(cor)
	mi.mesh = cm
	mi.position = Vector3(x, y + h / 2, z)
	pai.add_child(mi)
	return mi

## Luz com cor e energia próprias (mina, salas da Vila, enfeites). A brasa (cor bem alaranjada) treme como fogo.
func _luz(pai: Node3D, pos: Vector3, cor: String, alcance: float, dia: float, noite: float) -> void:
	var c := Color(cor)
	pai.add_child(LUZES.criar("fogao" if c.r > .95 and c.b < .35 else "propria", pos,
		{"cor": c, "alcance": alcance, "queda": 1.4, "dia": dia * jogo.K_LUZ, "noite": noite * jogo.K_LUZ}))

## Lampião aceso na parede do fundo das construções dos bichos.
func _lampiao_parede(s: Node3D, x: float, y: float, alcance: float) -> void:
	_caixa(s, x - .02, y + .26, 0, x + .02, y + .3, .24, "#3b3b3b")
	LUZES.lampiao(s, Vector3(x, y, .2), {"energia": 5.0, "dia": .15, "alcance": alcance, "fora": Vector3(0, 0, .7)}, 1.15)

## Móveis do Kenney Furniture Kit (CC0, assets/modelos/moveis): centrados em (x, z) no chão
## (ou na altura y), girados em graus e na escala dada. As cores do kit (madeira laranja)
## são trocadas pelas da casa.
const MOVEIS := "res://assets/modelos/moveis/%s.glb"
const CORES_KENNEY := {"wood": "#b08352", "woodDark": "#6b4a2e", "carpet": "#a8392f", "carpetDarker": "#7a2a22"}
var _mats_kenney := {}
## Móveis do KayKit Furniture Bits (CC0, assets/modelos/moveis_kaykit): a textura do kit foi
## repintada (azul virou vermelho de coberta, amarelo virou couro). Na parede: z é a face da parede.
const MOVEIS_KAYKIT := "res://assets/modelos/moveis_kaykit/%s.gltf"
func _kaykit(pai: Node3D, nome: String, x: float, z: float, giro: float, escala: Vector3, y := 0.0, na_parede := false) -> Node3D:
	return _movel(pai, nome, x, z, giro, escala, y, MOVEIS_KAYKIT % nome, na_parede)

## Vasos de planta: no lugar dos do Kenney entram os nossos (blender/scripts/natureza/jardim.py), do mesmo tamanho.
const VASOS := {"pottedPlant": "vaso_1", "plantSmall2": "vasinho_1"}
const NATUREZA := preload("res://scripts/graficos/modelos.gd")
func _movel(pai: Node3D, nome: String, x: float, z: float, giro: float, escala: Vector3, y := 0.0, caminho := "", na_parede := false) -> Node3D:
	var cena: Node3D
	if caminho == "" and VASOS.has(nome):
		cena = Node3D.new()
		var vaso := MeshInstance3D.new()
		vaso.mesh = NATUREZA.do_jardim(VASOS[nome])
		cena.add_child(vaso)
	else:
		cena = (load(caminho if caminho != "" else MOVEIS % nome) as PackedScene).instantiate()
	var ab := AABB()
	var primeiro := true
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a: AABB = _transf_ate(m, cena) * m.get_aabb()
		ab = a if primeiro else ab.merge(a)
		primeiro = false
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat != null and CORES_KENNEY.has(mat.resource_name):
				if not _mats_kenney.has(mat.resource_name):
					var nm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					nm.albedo_color = Color(CORES_KENNEY[mat.resource_name])
					nm.roughness = .85
					_mats_kenney[mat.resource_name] = nm
				m.set_surface_override_material(i, _mats_kenney[mat.resource_name])
	var no := Node3D.new()
	no.name = nome
	no.position = Vector3(x, y, z)
	no.rotation.y = deg_to_rad(giro)
	no.scale = escala
	cena.position = -Vector3(ab.position.x + ab.size.x / 2, ab.position.y, ab.position.z if na_parede else ab.position.z + ab.size.z / 2)
	no.add_child(cena)
	pai.add_child(no)
	return no

func _transf_ate(n: Node3D, raiz: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var a: Node = n
	while a != raiz and a is Node3D:
		t = (a as Node3D).transform * t
		a = a.get_parent()
	return t

## Paredes em corte: fundo e lados inteiros, frente baixinha com o vão da porta.
func _paredes(s: Node3D, w: float, d: float, porta: Array, cor: String, rodape: String) -> void:
	var h := 2.6
	var e := .18
	# escuro em volta, para não aparecer o céu
	var fundo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 90)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/fundo_sala.gdshader")
	_fundos[s] = sm
	pm.material = sm
	fundo.mesh = pm
	fundo.position = Vector3(w / 2, -.04, d / 2)
	s.add_child(fundo)
	# as paredes não fazem sombra no chão: o sol de fora desenhava a sombra do telhado na sala
	for p in [[-e, 0, -e, w + e, h, 0], [-e, 0, 0, 0, h, d + e], [w, 0, 0, w + e, h, d + e],
			[-e, 0, d, porta[0], .4, d + e], [porta[1], 0, d, w + e, .4, d + e]]:
		var parede := _caixa(s, p[0], p[1], p[2], p[3], p[4], p[5], cor)
		parede.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# rodapé de madeira
	_caixa(s, 0, 0, 0, w, .14, .03, rodape)
	_caixa(s, 0, 0, 0, .03, .14, d, rodape)
	_caixa(s, w - .03, 0, 0, w, .14, d, rodape)
	# batentes da porta
	_caixa(s, porta[0] - .08, 0, d - .02, porta[0], .55, d + e + .02, rodape)
	_caixa(s, porta[1], 0, d - .02, porta[1] + .08, .55, d + e + .02, rodape)

func _janela(s: Node3D, x: float, y: float, larg: float, alt: float) -> void:
	_caixa(s, x - larg / 2 - .07, y - .07, .0, x + larg / 2 + .07, y + alt + .07, .06, "#6b4a2e")
	var vidro := _caixa(s, x - larg / 2, y, .02, x + larg / 2, y + alt, .07, "#bfe0f5")
	var m: StandardMaterial3D = (vidro.mesh as BoxMesh).material
	m.roughness = .3
	_vidros.append(m)
	_caixa(s, x - .025, y, .07, x + .025, y + alt, .09, "#6b4a2e")
	_caixa(s, x - larg / 2, y + alt / 2 - .025, .07, x + larg / 2, y + alt / 2 + .025, .09, "#6b4a2e")
	_caixa(s, x - larg / 2 - .12, y - .1, .06, x + larg / 2 + .12, y - .05, .2, "#6b4a2e")

func _montar_ervateira(s: Node3D) -> void:
	var sl := SalaErvateira.new()
	sl.montar(self, s)
	if jogo.ervateira != null:
		jogo.ervateira.sala = sl

func _montar_casa(s: Node3D) -> void:
	var q: Dictionary = SALAS.casa
	var w: float = q.w
	var d: float = q.d
	_assoalho(s, w, d, ["#a87a4c", "#9c7045", "#b08352", "#a2754a"])
	_paredes(s, w, d, q.porta, "#ece0c6", "#7a5433")
	_janela(s, 4.6, 1.1, 1.1, .9)
	# cama (KayKit, coberta vermelha)
	_kaykit(s, "bed_single_A", .8, 1.25, 0.0, Vector3.ONE * .6)
	_bau(s)
	# retratos em cima da cama (KayKit)
	_kaykit(s, "pictureframe_medium", .8, .0, 0.0, Vector3.ONE * .6, 1.45, true)
	_kaykit(s, "pictureframe_small_A", 1.45, .0, 0.0, Vector3.ONE * .5, 1.55, true)
	# pelego no chão
	var pelego := _cilindro(s, 2.1, 0, 1.6, .55, .04, "#f3eee2")
	pelego.scale = Vector3(1.0, 1.0, .7)
	# cômoda com enfeites (KayKit) e o lampião
	_kaykit(s, "cabinet_medium_decorated", 2.9, .28, 0.0, Vector3(.6, .5, .55))
	_cilindro(s, 2.45, .92, .3, .09, .06, "#3b3b3b")
	var globo := _cilindro(s, 2.45, .98, .3, .07, .2, "#ffcf6b", .05)
	(globo.mesh as CylinderMesh).material = LUZES.vidro()
	globo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(LUZES.criar("lampiao", Vector3(2.45, 1.45, .85), {"energia": 1.9, "dia": .06}))
	# prateleira com livros e enfeites (KayKit)
	_kaykit(s, "shelf_B_large_decorated", 2.9, .0, 0.0, Vector3.ONE * .65, 1.75, true)
	# fogão a lenha: base de tijolo, chapa de ferro, chaminé e chaleira
	_caixa(s, 5.4, 0, .05, 6.9, .72, .85, "#9a4a32")
	_caixa(s, 5.35, .72, .0, 6.95, .8, .9, "#2b2b2e")
	_caixa(s, 5.6, .15, .85, 6.0, .45, .88, "#1a1a1c")
	var boca: StandardMaterial3D = (_caixa(s, 5.65, .2, .86, 5.95, .4, .89, "#ff7a2a").mesh as BoxMesh).material
	boca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # a brasa brilha igual de dia e de noite
	boca.albedo_color = Color("#ffb547")
	_cilindro(s, 6.6, .8, .3, .11, 1.8, "#2b2b2e")
	_cilindro(s, 5.85, .8, .45, .14, .18, "#8a8f96", .1)
	s.add_child(LUZES.criar("fogao", Vector3(5.8, .4, 2.0), {"energia": 1.7}))
	# lenha ao lado do fogão
	for k in 5:
		var tora := _cilindro(s, 6.6, 0, 1.12 + (k % 3) * .16, .07, .55, "#7a5433")
		tora.rotation.z = PI / 2
		tora.position.y = .08 + floorf(k / 3.0) * .14
	# tapete (Kenney), mesa e duas cadeiras (KayKit); cuia e térmica em cima
	_movel(s, "rugRectangle", 4.95, 2.85, 0.0, Vector3(1.5, 1.0, 1.6))
	_kaykit(s, "table_medium", 4.9, 2.9, 0.0, Vector3(.75, .75, .55))
	_kaykit(s, "chair_A_wood", 4.42, 2.1, 0.0, Vector3.ONE * .6)
	_kaykit(s, "chair_A_wood", 6.12, 2.9, -90.0, Vector3.ONE * .6)
	_cilindro(s, 4.7, .745, 2.85, .06, .1, "#6b8a3a", .075)
	_cilindro(s, 4.7, .845, 2.85, .008, .08, "#c9c9c9")
	_cilindro(s, 5.0, .745, 2.9, .07, .3, "#c23b2e")
	_vela(s, Vector3(5.35, .745, 2.72))
	# pala pendurada na parede da esquerda
	_caixa(s, .0, .9, 3.4, .05, 1.8, 4.1, "#6b3a2a")
	for k in 3:
		_caixa(s, .051, .95 + k * .3, 3.4, .06, 1.05 + k * .3, 4.1, "#e0b84a")
	# capacho, cabide com o chapéu, vaso de planta e um vasinho na janela (Kenney)
	_movel(s, "rugDoormat", 3.5, 4.65, 0.0, Vector3.ONE * 2.1)
	_movel(s, "coatRackStanding", 2.02, 4.22, 0.0, Vector3.ONE * 2.1)
	_cilindro(s, 2.02, 1.62, 4.22, .2, .03, "#5a3a22")
	_cilindro(s, 2.02, 1.65, 4.22, .11, .12, "#5a3a22", .1)
	_movel(s, "pottedPlant", 6.62, 4.52, 0.0, Vector3.ONE * 2.25)
	_movel(s, "plantSmall2", 4.25, .14, 0.0, Vector3.ONE * 1.0, 1.0)
	# poltrona do avô com abajur de pé, no canto da frente (KayKit)
	_kaykit(s, "armchair_pillows", .75, 3.95, 90.0, Vector3.ONE * .5)
	_kaykit(s, "lamp_standing", .4, 4.65, 0.0, Vector3.ONE * .6)
	# cúpula de pano que acende por dentro, por cima da do modelo; a luz sai pela boca de baixo
	var cupula := _cilindro(s, .4, 1.072, 4.65, .378, .438, "#d9b98a", .168)
	var pano := (cupula.mesh as CylinderMesh).material as StandardMaterial3D
	(cupula.mesh as CylinderMesh).cap_top = false
	(cupula.mesh as CylinderMesh).cap_bottom = false
	pano.emission_enabled = true
	pano.emission = LUZES.cor_de(2500.0, .15)
	LUZES.acender(pano, .75)
	cupula.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(LUZES.criar("lampada", Vector3(.66, 1.0, 4.36), {"energia": 1.5, "alcance": 5.0}))

## Vela no pires, com a chama acesa de noite.
func _vela(s: Node3D, p: Vector3) -> void:
	_cilindro(s, p.x, p.y, p.z, .075, .015, "#8a8f96")
	_cilindro(s, p.x, p.y + .015, p.z, .028, .13, "#f3eee2")
	var chama := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .022; sm.height = .075
	sm.radial_segments = 8; sm.rings = 4
	sm.material = LUZES.vidro(4.0, 0.0, 1900.0)
	chama.mesh = sm
	chama.position = p + Vector3(0, .185, 0)
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(chama)
	s.add_child(LUZES.criar("vela", p + Vector3(0, .42, 0)))

## Chão de tábuas (tons alternados) ou de terra batida com palha espalhada.
## Baú antigo no pé da cama: corpo de tábuas com cantoneiras e cintas de ferro, tampa que gira na dobradiça
## de trás, fechadura de latão. Aberto, mostra o forro escuro por dentro.
var _bau_tampa: Node3D
func _bau(s: Node3D) -> void:
	var x0 := .3; var x1 := 1.2; var z0 := 2.45; var z1 := 2.95
	var madeira := "#6a4428"; var ferro := "#26262a"; var latao := "#c9a24a"
	_caixa(s, x0, 0.0, z0, x1, .06, z1, "#3a2414")                 # base
	_caixa(s, x0, .06, z0, x1, .44, z1, madeira)                    # corpo
	_caixa(s, x0 + .04, .43, z0 + .04, x1 - .04, .45, z1 - .04, "#1b1008")   # forro escuro (aparece com a tampa aberta)
	for ax in [x0 + .1, x1 - .16]:                                  # cintas de ferro no corpo
		_caixa(s, ax, .06, z0 - .012, ax + .06, .44, z1 + .012, ferro)
	for cx in [x0 - .012, x1 - .03]:                                # cantoneiras
		_caixa(s, cx, 0.0, z0 - .012, cx + .042, .08, z1 + .012, ferro)
	_caixa(s, (x0 + x1) / 2 - .05, .3, z1, (x0 + x1) / 2 + .05, .42, z1 + .03, latao)   # fechadura de latão
	# tampa: pivô na dobradiça de trás (z0), arredondada com uma meia-cana de madeira em cima
	var pivo := Node3D.new()
	pivo.position = Vector3((x0 + x1) / 2, .45, z0)
	s.add_child(pivo)
	var partes: Array = []
	partes.append(_caixa(s, x0 - .02, .45, z0 - .02, x1 + .02, .56, z1 + .02, madeira))
	partes.append(_caixa(s, x0 + .04, .56, z0 + .02, x1 - .04, .61, z1 - .02, madeira))
	for ax in [x0 + .1, x1 - .16]:
		partes.append(_caixa(s, ax, .45, z0 - .03, ax + .06, .6, z1 + .03, ferro))
	partes.append(_caixa(s, (x0 + x1) / 2 - .06, .38, z1 + .02, (x0 + x1) / 2 + .06, .5, z1 + .05, latao))   # aba da fechadura
	for m in partes:
		(m as Node3D).reparent(pivo)
	_bau_tampa = pivo
	pivo.rotation.x = deg_to_rad(-105.0) if jogo != null and jogo.get("historia") != null and jogo.historia.fatos.has("bau_pego") else 0.0

## Abre a tampa do baú (devagar, ou na hora se o jogo acabou de carregar).
func abrir_bau() -> void:
	if _bau_tampa != null and is_instance_valid(_bau_tampa):
		create_tween().tween_property(_bau_tampa, "rotation:x", deg_to_rad(-105.0), .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _assoalho(s: Node3D, w: float, d: float, tons: Array) -> void:
	# as tábuas vêm da textura de madeira (interiores._mat)
	_caixa(s, 0, -.05, 0, w, 0.0, d, tons[0])

func _terra(s: Node3D, w: float, d: float, cor: String, palha: String, quantas: int) -> void:
	_caixa(s, 0, -.05, 0, w, 0.0, d, cor)
	var r := RandomNumberGenerator.new()
	r.seed = int(w * 100 + d)
	for i in quantas:
		var x := r.randf_range(.2, w - .5)
		var z := r.randf_range(.2, d - .4)
		var t := _caixa(s, x, 0, z, x + r.randf_range(.15, .4), .012, z + .04, palha)
		t.rotation.y = r.randf() * PI

func _fardo(s: Node3D, x0: float, y0: float, z0: float, x1: float, z1: float) -> void:
	_caixa(s, x0, y0, z0, x1, y0 + .42, z1, "#d9b85c")
	_caixa(s, x0 + .1, y0, z0 - .005, x0 + .14, y0 + .425, z1 + .005, "#8a6a3c")
	_caixa(s, x1 - .14, y0, z0 - .005, x1 - .1, y0 + .425, z1 + .005, "#8a6a3c")

func _cocho(s: Node3D, x0: float, z0: float, x1: float, z1: float, cor: String) -> void:
	_caixa(s, x0, 0, z0, x1, .35, z1, cor)
	_caixa(s, x0 + .06, .3, z0 + .06, x1 - .06, .36, z1 - .06, "#4a3220")

## Os cochinhos da sala, um por vaga: caixote aberto com o montinho de trato dentro
## (aparece quando aquele cochinho tem trato).
func _cochinhos(s: Node3D, id: String, cor: String, borda: String) -> void:
	var montes: Array = []
	for e in caixas_de(id):
		var c: Vector2 = e.c
		var hx: float = e.h.x
		var hz: float = e.h.y
		var alto := .28 if minf(hx, hz) < .22 else .4
		_caixa(s, c.x - hx, 0, c.y - hz, c.x + hx, .06, c.y + hz, borda)
		_caixa(s, c.x - hx, 0, c.y - hz, c.x + hx, alto, c.y - hz + .05, cor)
		_caixa(s, c.x - hx, 0, c.y + hz - .05, c.x + hx, alto, c.y + hz, cor)
		_caixa(s, c.x - hx, 0, c.y - hz, c.x - hx + .05, alto, c.y + hz, cor)
		_caixa(s, c.x + hx - .05, 0, c.y - hz, c.x + hx, alto, c.y + hz, cor)
		var m := _caixa(s, c.x - hx + .08, .06, c.y - hz + .08, c.x + hx - .08, alto - .06, c.y + hz - .08, "#e2c068")
		m.visible = false
		montes.append(m)
	_montes[id] = montes

## A caixa de trato de dentro: caixote com tampa aberta, saco e a concha.
func _caixa_trato(s: Node3D, x: float, z: float) -> void:
	_caixa(s, x - .4, 0, z - .35, x + .4, .7, z + .35, "#8a6040")
	_caixa(s, x - .34, .6, z - .29, x + .34, .66, z + .29, "#e2c068")
	var tampa := _caixa(s, x - .42, .7, z - .37, x + .42, .76, z - .3, "#5e3d24")
	tampa.position.y += .2
	tampa.rotation.x = -1.2
	_cilindro(s, x + .15, .66, z + .05, .07, .14, "#9aa0a6", .08)

## Mostra o trato de cada cochinho.
func _mostrar_montes() -> void:
	if not _montes.has(dentro) or not _dados(dentro).has("cercado"):
		return
	var cx: Array = jogo.bichos.caixas(_dados(dentro).cercado)
	var montes: Array = _montes[dentro]
	for i in montes.size():
		montes[i].visible = i < cx.size() and cx[i]

func _montar_galinheiro(s: Node3D) -> void:
	var q: Dictionary = sala("galinheiro")
	var w: float = q.w
	var d: float = q.d
	_terra(s, w, d, "#b08d5c", "#e2c068", int(10 * w))
	_paredes(s, w, d, q.porta, "#b89a70", "#6b4a2e")
	# ninhos: caixotes de palha encostados no fundo (3, ou 6 no ampliado)
	var ninhos := 3 if w < 8 else 6
	_caixa(s, .2, 0, .05, .25 + ninhos * .85, .45, .7, "#7a5433")
	for k in ninhos:
		var x := .3 + k * .85
		_caixa(s, x, .45, .05, x + .75, .9, .7, "#a07450")
		_caixa(s, x + .06, .5, .3, x + .69, .66, .72, "#e8c870")
	_caixa(s, .15, .9, .0, .3 + ninhos * .85, .96, .75, "#7a5433")
	# poleiro: escadinha de varas no canto do fundo à direita
	var px0 := w - 1.6
	_janela(s, px0 + .7, 1.3, .6, .5)
	for k in 3:
		var v := _cilindro(s, px0 + .7, .35 + k * .25, .35 + k * .65, .035, 1.5, "#8d6340")
		v.rotation.z = PI / 2
		v.position.y = .35 + k * .25
	for px in [px0, px0 + 1.4]:
		var p := _caixa(s, px - .04, 0, .2, px + .04, 1.0, 1.95, "#6b4a2e")
		p.rotation.x = .25
	# os cochinhos (um por galinha), a caixa de trato e o saco de milho
	_cochinhos(s, "galinheiro", "#a07450", "#6b4a2e")
	_caixa_trato(s, .45, d - .9)
	_cilindro(s, w - .6, 0, d - .6, .22, .55, "#cdb98a", .18)
	_lampiao_parede(s, w / 2, 1.75, 5.0 + w / 2)

func _montar_chiqueiro(s: Node3D) -> void:
	var q: Dictionary = sala("chiqueiro")
	var w: float = q.w
	var d: float = q.d
	_terra(s, w, d, "#7a5a3c", "#d6b25a", int(7 * w))
	_paredes(s, w, d, q.porta, "#8f8c84", "#5c5a55")
	# pedras na parede do fundo
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in int(2.4 * w):
		var x := r.randf_range(.2, w - .6)
		var y := r.randf_range(.9, 2.2)
		_caixa(s, x, y, .0, x + r.randf_range(.3, .55), y + r.randf_range(.18, .3), .04, ["#a29f97", "#7c7972", "#96938a"][i % 3])
	# palha onde os porcos dormem (na frente de cada fileira), um monte no canto e o lamaçal
	for f in q.fileiras:
		_caixa(s, .3, 0, f[2] + .3, f[1] + .3, .03, f[2] + 1.6, "#d9b85c")
	var cc: Array = (q.coisas.filter(func(c): return c[0] == "Cama de palha"))[0]
	_caixa(s, cc[1] - .8, 0, cc[2] - .5, cc[1] + .8, .12, cc[2] + .5, "#d9b85c")
	var lc: Array = (q.coisas.filter(func(c): return c[0] == "Lamaçal"))[0]
	var lama := _cilindro(s, lc[1], 0, lc[2], lc[3], .02, "#4a3322")
	lama.scale = Vector3(1.0, 1.0, .6)
	# os cochinhos de pedra (um por porco), a caixa de trato e o balde
	_cochinhos(s, "chiqueiro", "#9a978f", "#6e6b64")
	var tc: Array = (q.coisas.filter(func(c): return c[0] == "Caixa de trato"))[0]
	_caixa_trato(s, tc[1], tc[2])
	_cilindro(s, w - .4, 0, d - .9, .2, .35, "#8a8f96", .23)
	_lampiao_parede(s, w / 2, 1.75, 5.0 + w / 2)

func _montar_celeiro(s: Node3D) -> void:
	var q: Dictionary = sala("celeiro")
	var w: float = q.w
	var d: float = q.d
	_assoalho(s, w, d, ["#7a5a3c", "#6e5036", "#836242"])
	_paredes(s, w, d, q.porta, "#8b2e24", "#e8dcc4")
	# tábuas brancas em X na parede do fundo, como o portão de fora
	var xx := 1.6
	while xx < w - 1.0:
		var t1 := _caixa(s, xx - 1.0, 1.6, .01, xx + 1.0, 1.7, .05, "#e8dcc4")
		t1.rotation.z = .5
		var t2 := _caixa(s, xx - 1.0, 1.6, .01, xx + 1.0, 1.7, .05, "#e8dcc4")
		t2.rotation.z = -.5
		xx += 4.0
	# corredor do trato deitado no meio (chão mais claro), do portão até as pontas
	var c0: float = q.corredor[0]
	var c1: float = q.corredor[1]
	_caixa(s, 0, 0, c0, w, .005, c1, "#8f6e4c")
	_caixa(s, q.porta[0], 0, c1, q.porta[1], .005, d, "#8f6e4c")
	# as baias: em cima (fundo) e embaixo (frente) do corredor, uma por cochinho
	for f in q.fileiras:
		var x0: float = f[0]
		var x1: float = f[1]
		var k: int = f[3]
		var fundo: bool = int(f[4]) < 0
		var za: float = 0.0 if fundo else c1 + .5
		var zb: float = c0 - .5 if fundo else d
		var passo := (x1 - x0) / k
		_caixa(s, x0 + .03, 0, za + .05, x1 - .03, .04, zb - .05, "#d9b85c")
		for j in k + 1:
			var x := x0 + j * passo
			_caixa(s, x - .04, .42, za, x + .04, .52, zb, "#7a5433")
			_caixa(s, x - .04, .85, za, x + .04, .95, zb, "#7a5433")
			var zm: float = zb - .06 if fundo else za + .06
			_caixa(s, x - .07, 0, zm - .07, x + .07, 1.25, zm + .07, "#5e3d24")
		for j in range(1, k, 2):
			var zm: float = zb + .02 if fundo else za - .02
			(_cilindro(s, x0 + j * passo, 1.05, zm, .06, .14, "#ffcf6b", .045).mesh as CylinderMesh).material = LUZES.vidro()
	_cochinhos(s, "celeiro", "#a07450", "#6b4a2e")
	for j in int(ceil((w - 2.0) / 5.0)):
		s.add_child(LUZES.criar("lampiao", Vector3(2.5 + j * 5.0, 2.2, d / 2), {"energia": 5.0, "dia": .1, "alcance": 7.5}))
	# feno empilhado na ponta oeste, dos dois lados do corredor
	for lado in [[0.05, c0 - .05], [c1 + .05, d - .05]]:
		for k in 2:
			_fardo(s, .1, k * .42, lado[0], .65, lado[1])
			_fardo(s, .75, k * .42, lado[0], 1.35, lado[1])
		_fardo(s, .3, .84, lado[0] + .2, 1.1, lado[1] - .2)
	# caixa de trato na ponta leste do corredor, latões no canto e o forcado no portão
	var tc: Array = (q.coisas.filter(func(c): return c[0] == "Caixa de trato"))[0]
	_caixa_trato(s, tc[1], tc[2])
	var lt: Array = (q.coisas.filter(func(c): return c[0] == "Latões de leite"))[0]
	for p in [[lt[1] - .25, lt[2] - .2], [lt[1] + .15, lt[2] + .05], [lt[1] - .25, lt[2] + .3]]:
		_cilindro(s, p[0], 0, p[1], .2, .55, "#b8bcc2", .14)
		_cilindro(s, p[0], .55, p[1], .1, .08, "#9aa0a6")
	var garfo := _caixa(s, q.porta[0] - .35, 0, d - .25, q.porta[0] - .3, 1.6, d - .2, "#8d6340")
	garfo.rotation.x = -.15

func _montar_estabulo(s: Node3D) -> void:
	var q: Dictionary = sala("estabulo")
	var w: float = q.w
	var d: float = q.d
	var baias: int = q.baias
	_terra(s, w, d, "#8a6a48", "#d9b85c", int(8 * w))
	_paredes(s, w, d, q.porta, "#8a6a48", "#5e3d24")
	# as baias (uma por cavalo que cabe): cama de palha, cerquinha baixa, cocho e bebedouro
	for i in baias:
		var bx := i * 2.7
		_caixa(s, bx + .1, 0, .1, bx + 2.6, .06, 2.6, "#c4a458")
		_caixa(s, bx, .3, 2.65, bx + 2.6, .42, 2.8, "#7a5433")
		_caixa(s, bx, .75, 2.65, bx + 2.6, .87, 2.8, "#7a5433")
		for x in [bx + .05, bx + 1.3, bx + 2.55]:
			_caixa(s, x - .05, 0, 2.62, x + .05, 1.0, 2.83, "#5e3d24")
		_caixa(s, bx + 2.6, 0, 0, bx + 2.7 if i < baias - 1 else bx + 2.8, 1.0, 2.85, "#7a5433")
		_cocho(s, bx + .15, .15, bx + 1.0, .55, "#8a6040")
		_caixa(s, bx + .3, .36, .22, bx + .85, .42, .48, "#d9b85c")
		_cilindro(s, bx + 2.1, 0, .4, .18, .3, "#8a8f96", .21)
	# o arreio do avô: cavalete com a sela e o pelego, rédeas penduradas
	var ax := w - .8
	_janela(s, ax - 1.0, 1.4, .7, .5)
	_caixa(s, ax - .6, .55, .3, ax + .6, .65, 1.1, "#6b4a2e")
	for x in [ax - .5, ax + .5]:
		_caixa(s, x - .05, 0, .35, x + .05, .6, 1.05, "#5e3d24")
	_caixa(s, ax - .45, .65, .35, ax + .45, .72, 1.05, "#f3eee2")
	_caixa(s, ax - .35, .72, .4, ax + .35, .9, 1.0, "#5a3218")
	_caixa(s, ax - .25, .9, .45, ax - .05, 1.02, .95, "#5a3218")
	for k in 3:
		_caixa(s, ax - .6 + k * .3, 1.1, .0, ax - .56 + k * .3, 1.8, .05, "#3e2414")
	_caixa(s, ax - .7, 1.8, .0, ax + .3, 1.85, .1, "#6b4a2e")
	# fardo de feno, banco e prateleira
	_fardo(s, w - 1.3, 0, 3.05, w - .2, 3.85)
	var porta_x: float = (q.porta[0] + q.porta[1]) / 2.0
	_movel(s, "bench", porta_x + .02, .3, 0.0, Vector3.ONE * 2.25)
	_kaykit(s, "shelf_A_small", 1.5, .0, 0.0, Vector3.ONE * .6, 1.5, true)
	_lampiao_parede(s, w / 2 - .6, 1.95, 4.5 + w / 2)
