class_name Mina
extends RefCounted
## A mina ao lado das Ruínas das Missões. Cada andar é uma sala de interiores.gd (id "mina"),
## sorteada de novo a cada dia: pedras, veios de argila e de cobre para quebrar com a picareta,
## a escada para o andar de baixo e, no fim, o elevador. Quanto mais fundo, mais cobre.
## Vai até o andar 20, em quatro faixas de cinco andares (faixa()); a cada cinco há um elevador.
## O que fica salvo: o andar mais fundo, onde o Juca está e as rochas já quebradas hoje (atividades.gd).
## Teste: ferramentas/teste_mina.gd.

const W := 18.0
const D := 11.0
const MAX_ANDAR := 20
const ELEVADORES := [5, 10, 15, 20]   # andares com elevador (de 5 em 5)
const PORTA := [7.8, 10.2]       # vão da parede sul, só no andar 1
const ESCADA_CIMA := Vector2(2.6, 1.7)
const ESCADA_BAIXO := Vector2(15.2, 2.0)
const ELEVADOR := Vector2(15.4, 8.7)
const CHEGADA := Vector2(3.4, 3.5)       # onde o Juca aparece ao descer
const SAIDA_BAIXO := Vector2(14.2, 3.6)  # onde aparece ao subir
## A porta no mapa das Missões (lugares.gd e atividades.gd usam).
const PORTA_FORA := Vector2(59.0, 53.4)
const CENTRO_FORA := Vector2(59.0, 50.6)
const INFO := {"nome": "Mina do Pampa", "descricao": "Uma boca de pedra na encosta, com escora de madeira e um lampião aceso.",
	"no_jogo": "Quebrar pedra, argila e cobre. Quanto mais fundo, melhor o achado"}
## Chance de cada rocha por andar: [pedra, argila, cobre].
const SORTE := [[80, 20, 0], [60, 30, 10], [45, 25, 30], [35, 20, 45], [30, 15, 55]]
const FAIXAS := ["Pedreira", "Veio de ferro", "Prata", "Fundo da terra"]
## Faixas de baixo (andares 6 a 20): o que sai de cada uma [tipo, peso]. Os raros pesam mais a cada andar da faixa.
const BANDAS := [
	[["pedra", 28], ["ferro", 32], ["carvao", 26], ["quartzo", 14]],
	[["pedra", 24], ["prata", 30], ["ametista", 20], ["quartzo", 12], ["ferro", 14]],
	[["pedra", 20], ["ouro", 28], ["opala", 18], ["fossil", 16], ["prata", 18]],
]
## Picareta que cada andar pede: 1 comum, 2 de aço (andares 6 a 15), 3 reforçada (16 a 20).
static func nivel_exigido(a: int) -> int:
	return 1 if a <= 5 else (2 if a <= 15 else 3)

static func faixa(a: int) -> String:
	return FAIXAS[clampi((a - 1) / 5, 0, FAIXAS.size() - 1)]

## Sorteia o que uma rocha é nos andares 6 a 20.
static func sortear(a: int, rng: RandomNumberGenerator) -> String:
	var tab: Array = BANDAS[clampi((a - 6) / 5, 0, BANDAS.size() - 1)]
	var pos := (a - 1) % 5
	var total := 0.0
	var pesos: Array = []
	for i in tab.size():
		var w := float(tab[i][1]) * (1.0 if i == 0 else 1.0 + .12 * pos)
		pesos.append(w)
		total += w
	var x := rng.randf() * total
	for i in tab.size():
		x -= float(pesos[i])
		if x < 0.0:
			return tab[i][0]
	return "pedra"
const TIPOS := {
	"pedra": {"nome": "Pedra da mina", "golpes": 2, "item": "pedra", "n": [2, 3], "texto": "Rocha dura. Dá pedra para as obras."},
	"argila": {"nome": "Veio de argila", "golpes": 2, "item": "argila", "n": [2, 3], "texto": "Terra vermelha e macia, boa para tijolo."},
	"cobre": {"nome": "Veio de cobre", "golpes": 3, "item": "cobre", "n": [1, 2], "texto": "Pontinhos verdes e alaranjados na pedra: é cobre."},
	"ferro": {"nome": "Veio de ferro", "golpes": 3, "item": "ferro", "n": [1, 2], "texto": "Pedra pesada, com veios cinza-azulados e ferrugem."},
	"carvao": {"nome": "Veio de carvão", "golpes": 2, "item": "carvao", "n": [2, 3], "texto": "Pedra preta que suja a mão: é carvão."},
	"quartzo": {"nome": "Cristal de quartzo", "golpes": 2, "item": "quartzo", "n": [1, 2], "texto": "Pontas claras que brilham de leve."},
	"prata": {"nome": "Veio de prata", "golpes": 3, "item": "prata", "n": [1, 2], "texto": "Fios prateados correndo na pedra escura."},
	"ametista": {"nome": "Geodo de ametista", "golpes": 3, "item": "ametista", "n": [1, 1], "texto": "Cristais roxos por dentro da pedra."},
	"ouro": {"nome": "Veio de ouro", "golpes": 4, "item": "ouro", "n": [1, 2], "texto": "Um fio dourado que acende com a luz do lampião."},
	"opala": {"nome": "Opala", "golpes": 3, "item": "opala", "n": [1, 1], "texto": "Uma pedra leitosa com cores que mudam."},
	"fossil": {"nome": "Fóssil", "golpes": 3, "item": "fossil", "n": [1, 1], "texto": "Um bicho enrolado em pedra, de milhões de anos."},
}

var jogo: Node
var andar := 0            # 0 = fora da mina
var fundo := 0            # o andar mais fundo a que o Juca já chegou
var quebradas := {}       # "andar:i" -> true (hoje)
var golpes := {}          # "andar:i" -> golpes dados (hoje)
var pos_salva: Array = []  # [x, z, ângulo] dentro da sala, do jogo salvo
var _cache := {}
var _luz_juca: OmniLight3D

# ---------------------------------------------------------------- estado
func nova_manha() -> void:
	quebradas.clear()
	golpes.clear()
	_cache.clear()

func coletar() -> Dictionary:
	var pos := []
	if andar > 0 and jogo.interiores.dentro == "mina":
		var o: Vector2 = jogo.interiores.origem("mina")
		pos = [snappedf(jogo.pl.x - o.x, .01), snappedf(jogo.pl.z - o.y, .01), snappedf(jogo.pl.f, .01)]
	return {"fundo": fundo, "andar": andar if jogo.interiores.dentro == "mina" else 0, "pos": pos,
		"quebradas": quebradas.keys(), "golpes": golpes}

func restaurar(d) -> void:
	# save mexido à mão ou de versão torta: tipo errado vira o padrão, sem quebrar
	if not (d is Dictionary):
		d = {}
	var fd = d.get("fundo", 0)
	fundo = clampi(int(fd) if (fd is int or fd is float) else 0, 0, MAX_ANDAR)
	quebradas.clear()
	var qb = d.get("quebradas", [])
	if qb is Array:
		for k in qb:
			quebradas[str(k)] = true
	golpes = {}
	var gp = d.get("golpes", {})
	if gp is Dictionary:
		for k in gp:
			if gp[k] is int or gp[k] is float:
				golpes[str(k)] = int(gp[k])
	var an = d.get("andar", 0)
	andar = clampi(int(an) if (an is int or an is float) else 0, 0, MAX_ANDAR)
	var ps = d.get("pos", [])
	pos_salva = []
	if ps is Array and ps.size() >= 3 and Salvar._lista_de(ps.slice(0, 3), 3):
		pos_salva = ps
	_cache.clear()

## Depois de carregar: volta para dentro da mina, no mesmo andar e no mesmo lugar do andar.
func retomar() -> void:
	var pos := pos_salva
	if andar < 1 or jogo.lugares.ativo != "missoes":
		andar = 0
		return
	var a := andar
	jogo.interiores.entrar("mina", true)
	if a > 1:
		andar = a
		jogo.interiores._montar("mina")
	var o: Vector2 = jogo.interiores.origem("mina")
	if pos.size() >= 3 and float(pos[0]) > .6 and float(pos[0]) < W - .6 and float(pos[1]) > .6 and float(pos[1]) < D - .4 and absf(float(pos[2])) < 1000.0:
		var x := float(pos[0]); var z := float(pos[1])
		if not jogo.interiores.hit(o.x + x, o.y + z):
			jogo.pl.x = o.x + x; jogo.pl.z = o.y + z; jogo.pl.f = float(pos[2])
			jogo.interiores._parar_juca()

# ---------------------------------------------------------------- o andar
## A sala do andar atual (mesmo formato de interiores.SALAS).
func dados() -> Dictionary:
	var a := maxi(andar, 1)
	var chave := "%d:%d" % [a, jogo.dia]
	if not _cache.has(chave):
		_cache[chave] = _gerar(a)
	return _cache[chave]

func _gerar(a: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = a * 7919 + int(jogo.dia) * 104729
	var fixos: Array = [CHEGADA, ESCADA_CIMA, ESCADA_BAIXO, ELEVADOR, Vector2((PORTA[0] + PORTA[1]) / 2.0, D - 1.2)]
	var rochas: Array = []
	var marcos := _marcos(a)
	var alvo := mini(9 + a, 15)
	var tent := 0
	while rochas.size() < alvo and tent < 300:
		tent += 1
		var p := Vector2(rng.randf_range(2.2, W - 1.6), rng.randf_range(1.6, D - 2.2))
		var ok := true
		for f in fixos:
			if p.distance_to(f) < 2.3:
				ok = false
		for r in rochas:
			if p.distance_to(Vector2(r.x, r.z)) < 1.5:
				ok = false
		for mk in marcos:
			if absf(p.x - mk.x) < float(mk.hx) + 1.0 and absf(p.y - mk.z) < float(mk.hz) + .95:
				ok = false
		if not ok:
			continue
		rochas.append({"x": p.x, "z": p.y})
		if not _alcanca(rochas, fixos, a, marcos):
			rochas.pop_back()
	var sorte: Array = SORTE[clampi(a - 1, 0, SORTE.size() - 1)]
	var solido: Array = []
	var coisas: Array = []
	var acoes := {}
	for i in rochas.size():
		var r: Dictionary = rochas[i]
		var sorteio := rng.randi_range(0, 99)
		if a <= 5:
			r["tipo"] = "pedra" if sorteio < sorte[0] else ("argila" if sorteio < sorte[0] + sorte[1] else "cobre")
		else:
			r["tipo"] = sortear(a, rng)
		r["giro"] = rng.randf() * TAU
		r["e"] = rng.randf_range(.8, 1.05)
		r["v"] = rng.randi_range(0, 1)
		var q: Dictionary = TIPOS[r.tipo]
		var k := "%d:%d" % [a, i]
		r["quebrada"] = quebradas.has(k)
		r["i"] = i
		if r.quebrada:
			solido.append([0.0, 0.0, 0.0, 0.0])
			coisas.append([q.nome, r.x, r.z, -1.0, q.texto, "", [0, 0, 0, 0], ""])
		else:
			solido.append([r.x - .55, r.z - .5, r.x + .55, r.z + .5])
			coisas.append([q.nome, r.x, r.z, 1.0, q.texto, "Quebrar (picareta)", [r.x - .95, r.z - .9, r.x + .95, r.z + .9], "mina:rocha:%d" % i])
	for mk in marcos:
		solido.append([mk.x - mk.hx, mk.z - mk.hz, mk.x + mk.hx, mk.z + mk.hz])
	solido.append([.35, 5.4, 1.8, 7.0])   # o vagonete
	if a == 1:
		coisas.append(["Porta", (PORTA[0] + PORTA[1]) / 2.0, D - .2, .9, "A saída da mina: a luz do dia lá fora.", "Sair"])
	else:
		coisas.append(["Escada para cima", ESCADA_CIMA.x, ESCADA_CIMA.y, 1.5, "Uma escada de madeira até o andar de cima.", "Subir (F)"])
		acoes["Escada para cima"] = "mina:subir"
	if a < MAX_ANDAR:
		coisas.append(["Escada para baixo", ESCADA_BAIXO.x, ESCADA_BAIXO.y, 1.5, "Um buraco com escada de mão: dá no andar de baixo.", "Descer (F)"])
		acoes["Escada para baixo"] = "mina:descer"
	else:
		coisas.append(["Escada entulhada", ESCADA_BAIXO.x, ESCADA_BAIXO.y, 1.5, "Desmoronou. Mais fundo, só depois que a escada for reforçada.", "Só olhar"])
	if (a == 1 and fundo >= ELEVADORES[0]) or a in ELEVADORES:
		coisas.append(["Elevador", ELEVADOR.x, ELEVADOR.y, 1.5, "O elevador de escora e corda leva à entrada ou a um andar de elevador já visitado.", "Usar o elevador (F)"])
		acoes["Elevador"] = "mina:elevador"
	return {"nome": "Mina do Pampa, andar %d" % a, "lugar": "missoes", "w": W, "d": D,
		"porta": PORTA if a == 1 else [0.0, 0.0], "zoom": .86, "solido": solido,
		"gente": [], "coisas": coisas, "acoes": acoes, "rochas": rochas, "marcos": marcos, "andar": a,
		"descricao": "%s, andar %d. Escuro, fresco e cheio de pedra." % [faixa(a), a],
		"no_jogo": "Quebrar pedra e minério com a picareta"}

## Um marco por faixa (obstáculo grande e fixo, que muda de lugar conforme o andar):
## ferro = máquina velha e vagão tombado; prata = lago subterrâneo; fundo = cristais gigantes ou fósseis.
func _marcos(a: int) -> Array:
	var v := a % 3
	var l: Array = []
	if a >= 6 and a <= 10:
		var m: Vector2 = [Vector2(9.0, 4.0), Vector2(11.5, 6.2), Vector2(6.8, 7.4)][v]
		var w: Vector2 = [Vector2(6.0, 8.3), Vector2(5.2, 4.3), Vector2(12.6, 4.0)][v]
		l.append({"tipo": "maquina", "x": m.x, "z": m.y, "hx": 1.0, "hz": .8})
		l.append({"tipo": "vagao", "x": w.x, "z": w.y, "hx": .8, "hz": .65})
	elif a >= 11 and a <= 15:
		var p: Vector2 = [Vector2(9.5, 5.2), Vector2(7.6, 6.0), Vector2(11.4, 4.8)][v]
		l.append({"tipo": "lago", "x": p.x, "z": p.y, "hx": 1.9, "hz": 1.25})
	elif a >= 16:
		if a % 2 == 1:
			var c1: Vector2 = [Vector2(8.0, 4.4), Vector2(6.5, 6.5), Vector2(11.5, 6.0)][v]
			var c2: Vector2 = [Vector2(11.2, 6.6), Vector2(10.5, 4.0), Vector2(7.5, 4.2)][v]
			l.append({"tipo": "cristal_gigante", "x": c1.x, "z": c1.y, "hx": .75, "hz": .65, "cor": "#59d6ff"})
			l.append({"tipo": "cristal_gigante", "x": c2.x, "z": c2.y, "hx": .75, "hz": .65, "cor": "#c27bff"})
		else:
			var f: Vector2 = [Vector2(9.0, 5.0), Vector2(7.5, 6.4), Vector2(11.0, 4.6)][v]
			l.append({"tipo": "fossil_gigante", "x": f.x, "z": f.y, "hx": 1.7, "hz": .85})
	return l

## Dá para ir da chegada até a escada, o elevador e a porta passando entre as rochas?
func _alcanca(rochas: Array, fixos: Array, a: int, marcos: Array = []) -> bool:
	var nx := int(W * 2)
	var nz := int(D * 2)
	var bloq := PackedByteArray()
	bloq.resize(nx * nz)
	for j in nz:
		for i in nx:
			var c := Vector2((i + .5) * .5, (j + .5) * .5)
			for r in rochas:
				if absf(c.x - r.x) < .9 and absf(c.y - r.z) < .85:
					bloq[j * nx + i] = 1
					break
			for mk in marcos:
				if absf(c.x - mk.x) < float(mk.hx) + .4 and absf(c.y - mk.z) < float(mk.hz) + .4:
					bloq[j * nx + i] = 1
	var origem := Vector2i(int(CHEGADA.x * 2), int(CHEGADA.y * 2))
	var visto := PackedByteArray()
	visto.resize(nx * nz)
	var fila: Array = [origem]
	visto[origem.y * nx + origem.x] = 1
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dd
			if n.x < 1 or n.y < 1 or n.x >= nx - 1 or n.y >= nz - 1 or visto[n.y * nx + n.x] == 1 or bloq[n.y * nx + n.x] == 1:
				continue
			visto[n.y * nx + n.x] = 1
			fila.append(n)
	for f in [ESCADA_BAIXO, ELEVADOR, ESCADA_CIMA, Vector2((PORTA[0] + PORTA[1]) / 2.0, D - 1.0)]:
		if visto[int(f.y * 2) * nx + int(f.x * 2)] == 0:
			return false
	return true

# ---------------------------------------------------------------- o que o F faz
## "rocha:3", "descer", "subir" ou "elevador". Devolve true se usou.
func agir(codigo: String) -> bool:
	var p := codigo.split(":")
	match p[0]:
		"rocha":
			_golpear(int(p[1]))
		"descer":
			if andar < MAX_ANDAR:
				var ex := nivel_exigido(andar + 1)
				if jogo.nivel_ferr("picareta") < ex:
					jogo.hud.aviso("A pedra daqui para baixo é dura demais para a picareta velha. O Germano, na ferraria da Vila, faz a de aço." if ex == 2 else "O fundo da terra é duro até para o aço. O Germano reforça a picareta com ferro, carvão e prata.")
				else:
					ir_para(andar + 1, true)
		"subir":
			if andar > 1:
				ir_para(andar - 1, false)
		"elevador":
			_elevador_painel()
		_:
			return false
	return true

## Andares a que o elevador leva: a entrada e cada andar de elevador já visitado.
func destinos_elevador() -> Array:
	var l: Array = []
	if andar != 1:
		l.append(1)
	for e in ELEVADORES:
		if e <= fundo and e != andar:
			l.append(e)
	return l

func _elevador_painel() -> void:
	var op: Array = []
	for n in destinos_elevador():
		var alvo: int = n
		op.append(["Entrada" if alvo == 1 else "Andar %d" % alvo, func(): ir_para(alvo, true)])
	op.append(["Ficar aqui", func(): pass])
	jogo.hud.perguntar("Elevador", "Para onde?", op, true)

func _golpear(i: int) -> void:
	var d := dados()
	var r: Dictionary = d.rochas[i]
	var k := "%d:%d" % [andar, i]
	if r.quebrada:
		return
	var q: Dictionary = TIPOS[r.tipo]
	var it = jogo.mochila[jogo.sel]
	if it == null or it.id != "picareta":
		var vaga: int = jogo._vaga_de("picareta")
		jogo.hud.aviso("Para quebrar %s use a picareta%s." % [q.nome.to_lower(), (" (tecla %d)" % ((vaga + 1) % 10)) if vaga >= 0 else ""])
		return
	if not jogo.cabe(q.item):
		jogo.hud.aviso("A mochila está cheia.")
		return
	var total := maxi(1, int(q.golpes) - (jogo.nivel_ferr("picareta") - 1))
	jogo._acao("golpe", "Picareta", func():
		golpes[k] = int(golpes.get(k, 0)) + 1
		if int(golpes[k]) >= total:
			_quebrou(i, q)
		else:
			_encolher(i, 1.0 - .13 * float(golpes[k]))
			var f: int = total - int(golpes[k])
			jogo.hud.aviso("%s: mais %d golpe%s." % [q.nome, f, "" if f == 1 else "s"])
		jogo.cansar("golpe"))

func _quebrou(i: int, q: Dictionary) -> void:
	var d := dados()
	var r: Dictionary = d.rochas[i]
	r.quebrada = true
	quebradas["%d:%d" % [andar, i]] = true
	d.solido[i] = [0.0, 0.0, 0.0, 0.0]
	d.coisas[i][3] = -1.0
	d.coisas[i][7] = ""
	var no: Node3D = _no_da_rocha(i)
	if no != null:
		no.visible = false
	var n: int = rng_n(q.n)
	jogo.guardar(q.item, n)
	jogo.hud.aviso("+%s" % Itens.plural(q.item, n))
	if q.item != "pedra" and randf() < .35 and jogo.cabe("pedra"):
		jogo.guardar("pedra", 1)

func rng_n(faixa: Array) -> int:
	return randi_range(int(faixa[0]), int(faixa[1]))

func _no_da_rocha(i: int) -> Node3D:
	var sala: Node3D = jogo.interiores._salas.get("mina")
	if sala == null:
		return null
	var m: Dictionary = sala.get_meta("rochas", {})
	return m.get(i)

func _encolher(i: int, f: float) -> void:
	var no := _no_da_rocha(i)
	if no != null:
		no.scale = Vector3(1.0, maxf(.35, f), 1.0)

## Luz fraca que o Juca leva na mina; apaga fora dela.
func luz_do_juca(ligada: bool) -> void:
	if _luz_juca == null:
		_luz_juca = OmniLight3D.new()
		_luz_juca.light_color = Color("#ffcf9a")
		_luz_juca.omni_range = 5.0
		_luz_juca.omni_attenuation = 1.2
		_luz_juca.light_energy = 1.1
		_luz_juca.position = Vector3(0, 1.5, .4)
		_luz_juca.shadow_enabled = false
		jogo.jogador.add_child(_luz_juca)
	_luz_juca.visible = ligada

## Troca de andar atrás da cortina. descendo: aparece na chegada; subindo: ao lado do buraco.
func ir_para(n: int, descendo: bool, imediato := false) -> void:
	var it: Node = jogo.interiores
	it._trocar(func():
		andar = n
		if n > fundo:
			fundo = n
			_cache.clear()   # o elevador aparece no andar 1
		it._montar("mina")
		var o: Vector2 = it.origem("mina")
		var p := CHEGADA if descendo else SAIDA_BAIXO
		if n == 1 and not descendo:
			p = SAIDA_BAIXO
		jogo.pl.x = o.x + p.x; jogo.pl.z = o.y + p.y; jogo.pl.f = PI / 2
		it._parar_juca()
		if descendo and n > 1:
			jogo.cansar("descer")
			jogo.hud.aviso("Andar %d" % n)
		jogo.salvar_logo(), imediato)

# ---------------------------------------------------------------- montar a sala
## Cor de cada andar: piso, pedra, o escuro em volta, a luz dos lampiões e a poça.
const PALETA := [
	{"piso": "#5e4a38", "pedra": "#86705c", "fundo": "#16100c", "luz": "#ffb468", "poca": "#35506a", "veio": "#6a4a30"},
	{"piso": "#4b4e55", "pedra": "#72757d", "fundo": "#0f1115", "luz": "#ffc486", "poca": "#2c4c6e", "veio": "#566070"},
	{"piso": "#63423a", "pedra": "#94604c", "fundo": "#1a0e0b", "luz": "#ff9d60", "poca": "#4a4060", "veio": "#a4573c"},
	{"piso": "#3b4455", "pedra": "#5e6a80", "fundo": "#0b0e15", "luz": "#a6d4ff", "poca": "#2a5280", "veio": "#4a6a96"},
	{"piso": "#33473d", "pedra": "#587063", "fundo": "#09110d", "luz": "#94efc6", "poca": "#276a60", "veio": "#3f8a6c"},
]
## Faixas de baixo: cada uma tem sua cor-base; cada andar muda um pouco o tom.
const BASES := [
	{"piso": "#54463d", "pedra": "#7d6e66", "fundo": "#120e0d", "luz": "#ffb060", "poca": "#4a3434"},
	{"piso": "#40465a", "pedra": "#8d94aa", "fundo": "#0c0e15", "luz": "#d6e4ff", "poca": "#2c4c78"},
	{"piso": "#44304a", "pedra": "#775288", "fundo": "#0e0812", "luz": "#ffd27a", "poca": "#5e2c5a"},
]

static func paleta(a: int) -> Dictionary:
	if a <= PALETA.size():
		return PALETA[a - 1]
	var b: Dictionary = BASES[clampi((a - 6) / 5, 0, BASES.size() - 1)]
	var k := (a - 1) % 5
	var r := {}
	for c in b:
		var cor := Color(b[c])
		if c in ["piso", "pedra"]:
			cor = Color.from_hsv(fposmod(cor.h + .018 * k, 1.0), cor.s, cor.v).lightened(.04 * k)
		r[c] = cor.to_html(false)
	return r

static var _malhas := {}
static var _mat_pedra: StandardMaterial3D

static func _material_pedra() -> StandardMaterial3D:
	if _mat_pedra == null:
		_mat_pedra = StandardMaterial3D.new()
		_mat_pedra.vertex_color_use_as_albedo = true
		_mat_pedra.roughness = .9
		# rocha pintada: variação de cor, rachaduras escuras e relevo, em coordenadas do mundo (sem emenda)
		var base := FastNoiseLite.new()
		base.seed = 3
		base.frequency = .035
		base.fractal_octaves = 4
		var rach := FastNoiseLite.new()
		rach.seed = 9
		rach.noise_type = FastNoiseLite.TYPE_CELLULAR
		rach.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		rach.frequency = .03
		var ib := base.get_seamless_image(128, 128)
		var ir := rach.get_seamless_image(128, 128)
		var img := Image.create(128, 128, true, Image.FORMAT_RGB8)
		var alt := Image.create(128, 128, false, Image.FORMAT_L8)
		for y in 128:
			for x in 128:
				var v := .78 + .32 * (ib.get_pixel(x, y).r - .5)
				var e := ir.get_pixel(x, y).r   # perto de 0 nas quinas das células
				var linha := smoothstep(.0, .16, e)
				v *= lerpf(.55, 1.0, linha)
				if e > .5:
					v *= 1.0
				img.set_pixel(x, y, Color(v, v * .98, v * .95))
				alt.set_pixel(x, y, Color(linha * .8 + ib.get_pixel(x, y).r * .2, 0, 0))
		img.generate_mipmaps()
		_mat_pedra.albedo_texture = ImageTexture.create_from_image(img)
		alt.bump_map_to_normal_map(5.0)
		alt.generate_mipmaps()
		_mat_pedra.normal_enabled = true
		_mat_pedra.normal_texture = ImageTexture.create_from_image(alt)
		_mat_pedra.normal_scale = .9
		_mat_pedra.uv1_triplanar = true
		_mat_pedra.uv1_world_triplanar = true
		_mat_pedra.uv1_scale = Vector3.ONE * .45
		_mat_pedra.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mat_pedra.rim_enabled = true   # quinas mais claras
		_mat_pedra.rim = .55
		_mat_pedra.rim_tint = .5
	return _mat_pedra

## Rocha de formas planas (sem musgo nem folha): cúpula irregular, sorteada pela semente.
## rug: quanto é irregular; ach: altura em relação à largura; cobertura: tinge o topo (grama do barranco).
static func malha_rocha(sem: int, cor: Color, rug := .3, ach := .85, cobertura := Color(0, 0, 0, 0)) -> ArrayMesh:
	var chave := "%d:%s:%.2f:%.2f:%s" % [sem, cor.to_html(), rug, ach, cobertura.to_html()]
	if _malhas.has(chave):
		return _malhas[chave]
	var rng := RandomNumberGenerator.new()
	rng.seed = sem
	var ruido := FastNoiseLite.new()
	ruido.seed = sem
	ruido.frequency = 1.1
	const SEG := 9
	const ANEL := 5
	var pts: Array = []
	for j in ANEL + 2:
		var fila: Array = []
		var fi := (PI * .46) * float(mini(j, ANEL)) / ANEL
		for k in SEG:
			var te := TAU * (float(k) + rng.randf_range(-.2, .2)) / SEG
			var dir := Vector3(sin(fi) * cos(te), cos(fi) * ach, sin(fi) * sin(te))
			var raio := 1.0 + rug * ruido.get_noise_3d(dir.x * 1.7, dir.y * 1.7, dir.z * 1.7) + rng.randf_range(-.08, .08)
			var p := dir * raio
			if j == 0:
				p = Vector3(rng.randf_range(-.08, .08), ach * raio, rng.randf_range(-.08, .08))
			elif j == ANEL + 1:
				p = Vector3(p.x * 1.05, 0.0, p.z * 1.05)
			fila.append(p)
		pts.append(fila)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centro := Vector3(0, ach * .3, 0)
	for j in ANEL + 1:
		for k in SEG:
			var a: Vector3 = pts[j][k]
			var b: Vector3 = pts[j][(k + 1) % SEG]
			var c: Vector3 = pts[j + 1][k]
			var d: Vector3 = pts[j + 1][(k + 1) % SEG]
			for tri in [[a, b, c], [b, d, c]]:
				var v: Array = tri
				if j == 0 and v[0] == v[1]:
					continue
				var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
				var g: Vector3 = (v[0] + v[1] + v[2]) / 3.0 - centro
				if n.dot(g) > 0.0:   # a face da frente do Godot é a horária
					v = [v[0], v[2], v[1]]
				for q in v:
					var t := clampf(float(q.y) / maxf(ach, .01), 0.0, 1.0)
					var col := cor.darkened(.5 * (1.0 - t)).lightened(.1 * t)
					col = Color(col.r * (1.0 + rng.randf_range(-.06, .06)), col.g * (1.0 + rng.randf_range(-.06, .06)), col.b * (1.0 + rng.randf_range(-.06, .06)))
					if cobertura.a > 0.0:
						col = col.lerp(cobertura, smoothstep(.55, .85, t) * cobertura.a)
					st.set_color(col)
					st.add_vertex(q)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, _material_pedra())
	_malhas[chave] = m
	return m

static func _massa(s: Node3D, malha: Mesh, pos: Vector3, esc: Vector3, giro := 0.0, sombra := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.position = pos
	mi.scale = esc
	mi.rotation.y = giro
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(mi)
	return mi

static func _formas(cor: Color, n := 5, rug := .3, ach := .9, base := 20) -> Array:
	var l: Array = []
	for i in n:
		l.append(malha_rocha(base + i * 7, cor.darkened(.03 * i), rug, ach - .06 * (i % 3)))
	return l

static func montar(it: Node, s: Node3D) -> void:
	var m: Mina = it.jogo.atividades.mina
	var d: Dictionary = m.dados()
	var a: int = d.andar
	var pal: Dictionary = paleta(a)
	_chao_e_paredes(it, s, d, pal)
	_piso(it, s, pal)
	# escoras de madeira no fundo, com travessa
	for x in [2.0, 6.0, 12.0, 16.0]:
		it._caixa(s, x - .17, 0, .3, x + .17, 2.55, .68, "#5e3d24")
	for x in [4.0, 14.0]:
		it._caixa(s, x - 2.15, 2.3, .28, x + 2.15, 2.62, .7, "#6b4a2e")
		it._caixa(s, x - 2.0, 2.0, .3, x - 1.0, 2.3, .6, "#4e331e")
	for x in [4.0, 9.0, 14.0]:
		_lampiao_parede(it, s, Vector3(x, 1.75, .85), pal)
	for p in [Vector2(5.0, 10.15), Vector2(13.5, 10.15), Vector2(17.2, 5.2)]:
		_lampiao_chao(it, s, p, pal)
	if a > 1:
		_escada_de_mao(it, s, ESCADA_CIMA)
	_buraco(it, s, ESCADA_BAIXO, a >= MAX_ANDAR)
	for c in d.coisas:
		if c[0] == "Elevador":
			_elevador(it, s, ELEVADOR)
	if a == 1:
		it._caixa(s, PORTA[0] - .35, 0, D - .02, PORTA[0] - .1, 2.1, D + .22, "#6b4a2e")
		it._caixa(s, PORTA[1] + .1, 0, D - .02, PORTA[1] + .35, 2.1, D + .22, "#6b4a2e")
		it._caixa(s, PORTA[0] - .35, 2.0, D - .02, PORTA[1] + .35, 2.3, D + .22, "#6b4a2e")
	_trilho_e_vagonete(it, s, pal)
	for mk in d.marcos:
		_marco(it, s, mk, pal)
	var nos := {}
	for r in d.rochas:
		var no := _rocha(it, s, r, pal)
		no.visible = not r.quebrada
		var kg := "%d:%d" % [a, r.i]
		if not r.quebrada and int(m.golpes.get(kg, 0)) > 0:
			no.scale = Vector3(1.0, maxf(.35, 1.0 - .13 * float(m.golpes[kg])), 1.0)
		nos[r.i] = no
	s.set_meta("rochas", nos)
	_enfeites(it, s, d, pal)

static func _chao_e_paredes(it: Node, s: Node3D, d: Dictionary, pal: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + int(d.andar)
	var cor := Color(pal.pedra)
	# o escuro da terra em volta, a perder de vista
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	pm.material = it._mat(pal.fundo, 1.0)
	var fundo := MeshInstance3D.new()
	fundo.mesh = pm
	fundo.position = Vector3(W / 2.0, -.05, D / 2.0)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(fundo)
	var claras := _formas(cor, 5, .32, .9, 20)
	var escuras := _formas(cor.darkened(.45), 5, .34, .95, 90)
	# norte: duas fileiras, a de trás mais alta e mais escura
	var x := -2.4
	while x < W + 3.0:
		var l := rng.randf_range(1.2, 1.8)
		_massa(s, claras[rng.randi() % 5], Vector3(x, -.15, -.15 + rng.randf_range(-.15, .15)), Vector3(l, rng.randf_range(2.5, 3.8), .75), rng.randf_range(-.35, .35))
		_massa(s, escuras[rng.randi() % 5], Vector3(x + .6, -.2, -1.9), Vector3(l * 1.3, rng.randf_range(4.2, 5.6), 1.5), rng.randf_range(-.4, .4))
		x += l * 1.5
	# leste: alta; oeste e sul: baixas na frente (para a câmera ver o chão) e altas lá atrás
	var z := -2.0
	while z < D + 2.6:
		var l2 := rng.randf_range(1.2, 1.8)
		_massa(s, claras[rng.randi() % 5], Vector3(W + .15, -.15, z), Vector3(.75, rng.randf_range(1.6, 2.4), l2), PI / 2 + rng.randf_range(-.3, .3))
		_massa(s, escuras[rng.randi() % 5], Vector3(W + 1.9, -.2, z + .5), Vector3(1.5, rng.randf_range(2.6, 3.4), l2 * 1.3), rng.randf_range(-.4, .4))
		_massa(s, claras[rng.randi() % 5], Vector3(-.15, -.1, z), Vector3(.75, rng.randf_range(.9, 1.5), l2), PI / 2 + rng.randf_range(-.3, .3))
		_massa(s, escuras[rng.randi() % 5], Vector3(-1.9, -.2, z + .5), Vector3(1.5, rng.randf_range(2.2, 3.0), l2 * 1.3), rng.randf_range(-.4, .4))
		z += l2 * 1.5
	x = -2.4
	while x < W + 3.0:
		var l3 := rng.randf_range(1.2, 1.7)
		var vao: bool = d.andar == 1 and x > PORTA[0] - 1.3 and x < PORTA[1] + 1.3
		if not vao:
			_massa(s, claras[rng.randi() % 5], Vector3(x, -.1, D + .2), Vector3(l3, rng.randf_range(.6, 1.0), .7), rng.randf_range(-.3, .3))
			_massa(s, escuras[rng.randi() % 5], Vector3(x, -.2, D + 1.7), Vector3(l3 * 1.2, rng.randf_range(1.4, 1.9), 1.2), rng.randf_range(-.4, .4))
		x += l3 * 1.5
	# paredes de fundo para não ficar fresta entre as pedras
	it._caixa(s, -3.0, 0, -3.2, W + 4.0, 4.2, -.1, pal.fundo)

## Piso de terra batida e pedra, mais claro no meio e escuro nas bordas.
static func _piso(it: Node, s: Node3D, pal: Dictionary) -> void:
	var rr := FastNoiseLite.new()
	rr.seed = 7
	rr.frequency = .09
	rr.fractal_octaves = 4
	var img := rr.get_image(128, 128)
	img.adjust_bcs(.9, .5, .4)
	img.generate_mipmaps()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = ImageTexture.create_from_image(img)
	mt.albedo_color = Color(pal.piso)
	mt.roughness = 1.0
	mt.uv1_scale = Vector3(W / 5.0, D / 5.0, 1.0)
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, D)
	pm.material = mt
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(W / 2.0, .012, D / 2.0)
	s.add_child(mi)

static func _vidro(cor: String, energia: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(cor)
	mat.emission_enabled = true
	mat.emission = Color(cor)
	mat.emission_energy_multiplier = energia
	return mat

static func _lampiao_parede(it: Node, s: Node3D, p: Vector3, pal: Dictionary) -> void:
	it._caixa(s, p.x - .04, p.y + .1, p.z - .06, p.x + .04, p.y + .52, p.z + .02, "#2a231f")
	var luz := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .11; sm.height = .24
	sm.material = _vidro("#ff9a30", 1.3)
	luz.mesh = sm
	luz.position = p
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(luz)
	it._luz(s, p + Vector3(0, -.1, .8), pal.luz, 7.5, 60.0, 60.0)

static func _lampiao_chao(it: Node, s: Node3D, p: Vector2, pal: Dictionary) -> void:
	it._cilindro(s, p.x, 0, p.y, .05, .55, "#2a231f", .035)
	it._cilindro(s, p.x, 0, p.y, .15, .05, "#2a231f", .12)
	var luz := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .13; sm.height = .28
	sm.material = _vidro("#ff9a30", 1.4)
	luz.mesh = sm
	luz.position = Vector3(p.x, .7, p.y)
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(luz)
	it._luz(s, Vector3(p.x, .75, p.y), pal.luz, 7.0, 80.0, 80.0)

static func _escada_de_mao(it: Node, s: Node3D, p: Vector2) -> void:
	# trilhos grossos de madeira, degraus redondos que atravessam, escoras na parede e um estrado no pé
	for dx in [-.3, .3]:
		it._caixa(s, p.x + dx - .06, 0, .42, p.x + dx + .06, 2.75, .6, "#7a5433")
		it._caixa(s, p.x + dx - .05, 0, .6, p.x + dx + .05, .1, 1.0, "#5e3d24")
	for k in 8:
		var d := it._cilindro(s, p.x, .0, .5, .035, .72, "#9a7650") as MeshInstance3D
		d.rotation.z = PI / 2
		d.position = Vector3(p.x, .28 + k * .31, .51)
	for dx in [-.3, .3]:
		it._caixa(s, p.x + dx - .04, 1.6, .3, p.x + dx + .04, 1.7, .5, "#5e3d24")
		it._caixa(s, p.x + dx - .04, .5, .3, p.x + dx + .04, .6, .5, "#5e3d24")
	it._caixa(s, p.x - .6, 0, .75, p.x + .6, .1, 1.5, "#6b4a2e")
	# a boca no teto: moldura de tábuas e uma coluna de luz fraca
	for q in [[-.75, .0, .12, .9], [.75, .0, .12, .9], [0.0, -.7, 1.5, .12]]:
		it._caixa(s, p.x + q[0] - q[2] * .5, 2.6, .75 + q[1] - q[3] * .5 + .1, p.x + q[0] + q[2] * .5, 2.78, .75 + q[1] + q[3] * .5 + .1, "#6b4a2e")
	var c := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .55; cm.bottom_radius = 1.0; cm.height = 2.5
	var feixe := StandardMaterial3D.new()
	feixe.albedo_color = Color(.95, .88, .65, .07)
	feixe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	feixe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	feixe.cull_mode = BaseMaterial3D.CULL_DISABLED
	cm.material = feixe
	c.mesh = cm
	c.position = Vector3(p.x, 1.3, .85)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(c)
	var disco := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = .55; dm.bottom_radius = .55; dm.height = .02
	dm.material = _vidro("#b8a47c", .5)
	disco.mesh = dm
	disco.position = Vector3(p.x, 2.62, .85)
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(disco)

static func _buraco(it: Node, s: Node3D, p: Vector2, entulhado: bool) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = .85; cm.bottom_radius = .85; cm.height = .02
	cm.material = it._mat("#050403", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = Vector3(p.x, .03, p.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(mi)
	for q in [[-.95, 0, .12, 1.0], [.95, 0, .12, 1.0], [0, -.95, 1.0, .12], [0, .95, 1.0, .12]]:
		it._caixa(s, p.x + q[0] - q[2] * .5, 0, p.y + q[1] - q[3] * .5, p.x + q[0] + q[2] * .5, .18, p.y + q[1] + q[3] * .5, "#6b4a2e")
	if entulhado:
		var f := _formas(Color("#6e675f"), 5, .3, .8, 300)
		for k in 8:
			_massa(s, f[k % 5], Vector3(p.x + cos(k * 2.1) * .5, .02, p.y + sin(k * 2.1) * .42), Vector3.ONE * (.3 + .05 * (k % 3)), k * 1.3, true)
	else:
		for k in 4:
			it._caixa(s, p.x - .28, .02, p.y - .55 + k * .3, p.x + .28, .07, p.y - .47 + k * .3, "#8f6e4c")

static func _elevador(it: Node, s: Node3D, p: Vector2) -> void:
	it._caixa(s, p.x - 1.0, 0, p.y - .8, p.x + 1.0, .12, p.y + .8, "#8f6e4c")
	for dx in [-1.0, 1.0]:
		for dz in [-.8, .8]:
			it._caixa(s, p.x + dx - .06, .12, p.y + dz - .06, p.x + dx + .06, 1.9, p.y + dz + .06, "#5e3d24")
	it._caixa(s, p.x - 1.06, 1.85, p.y - .86, p.x + 1.06, 1.95, p.y + .86, "#6b4a2e")
	it._caixa(s, p.x - .02, 1.95, p.y - .02, p.x + .02, 2.6, p.y + .02, "#c9b48c")

## Trilho junto da parede oeste e o vagonete carregado de minério.
static func _trilho_e_vagonete(it: Node, s: Node3D, _pal: Dictionary) -> void:
	for k in 11:
		it._caixa(s, .0, .012, 3.1 + k * .6, 1.95, .06, 3.1 + k * .6 + .14, "#4a3523")
	for x in [.45, 1.5]:
		it._caixa(s, x - .035, .055, 3.0, x + .035, .1, 9.8, "#7d7a76")
	var z := 6.2
	it._caixa(s, .42, .3, z - .72, 1.58, .72, z + .72, "#3a3531")
	it._caixa(s, .38, .68, z - .76, 1.62, .78, z + .76, "#6b5a48")
	for dx in [-.5, .5]:
		for dz in [-.5, .5]:
			var rd: MeshInstance3D = it._cilindro(s, 1.0 + dx, .0, z + dz, .17, .1, "#2a2623")
			rd.rotation.z = PI / 2
			rd.position = Vector3(1.0 + dx * 1.06, .17, z + dz)
	var f := _formas(Color("#6e675f"), 5, .3, .8, 400)
	for k in 6:
		_massa(s, f[k % 5], Vector3(.7 + .22 * (k % 3), .74, z - .4 + .27 * (k / 3) * 1.4), Vector3.ONE * (.2 + .03 * (k % 2)), k * 1.7, true)
	for k in 3:
		_brilho_cobre(s, Vector3(.75 + .25 * k, .8, z + .2 - .2 * k), .6)

static func _brilho_cobre(no: Node3D, pos: Vector3, esc: float) -> void:
	var cr := BoxMesh.new()
	cr.size = Vector3(.1, .4, .1) * esc
	cr.material = _vidro("#ff6a10", 1.7)
	var mi := MeshInstance3D.new()
	mi.mesh = cr
	mi.position = pos
	mi.rotation = Vector3(.5, pos.x * 7.0, .4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)

## O que se quebra: pedra cinza de formas variadas, argila laranja lisa, cobre com veios que brilham.
static func _rocha(it: Node, s: Node3D, r: Dictionary, pal: Dictionary) -> Node3D:
	var no := Node3D.new()
	no.position = Vector3(r.x, 0, r.z)
	no.rotation.y = r.giro
	match r.tipo:
		"pedra":
			var f := _formas(Color(pal.pedra).lightened(.05), 5, .34, .95, 600)
			var i := (int(r.i) * 3 + int(r.v)) % 5
			_massa(no, f[i], Vector3.ZERO, Vector3(.66, .85 + .08 * i, .6) * r.e, 0.0, true)
			if i % 2 == 0:
				_massa(no, f[(i + 2) % 5], Vector3(.4, 0, .25), Vector3(.28, .3, .26), 1.0, true)
		"argila":
			var cl := malha_rocha(700 + int(r.i), Color("#c9602f"), .16, .6)
			var cl2 := malha_rocha(760 + int(r.i), Color("#f0a064"), .14, .55)
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = .55
			for q in [[0.0, 0.0, .72, .62], [.38, .2, .4, .45], [-.3, -.2, .34, .4]]:
				var mi := _massa(no, cl if q[3] > .5 else cl2, Vector3(q[0], 0, q[1]), Vector3(q[2], q[3], q[2] * .9) * r.e, q[0] * 5.0, true)
				mi.material_override = mat
		_:
			_minerio(no, r)
	s.add_child(no)
	return no

## Como cada minério aparece: pedra-base, cor do brilho, segunda cor, força do brilho e a forma.
const VISUAL := {
	"cobre": {"base": "#3b3532", "cor": "#ff6a10", "cor2": "#27d9b0", "brilho": 1.7, "forma": "cristal", "sem": 800},
	"ferro": {"base": "#4d342e", "cor": "#8fa0b8", "cor2": "#c4552e", "brilho": .35, "forma": "veio", "sem": 820},
	"carvao": {"base": "#17161b", "cor": "#3b3d4c", "cor2": "#6a6f88", "brilho": .0, "forma": "blocos", "sem": 840},
	"quartzo": {"base": "#85807b", "cor": "#f4f2ec", "cor2": "#cfe8ff", "brilho": .7, "forma": "cristal", "sem": 860},
	"prata": {"base": "#3f424b", "cor": "#dfe4ee", "cor2": "#ffffff", "brilho": 1.0, "forma": "veio", "sem": 880},
	"ametista": {"base": "#463d50", "cor": "#9b4fe0", "cor2": "#dba8ff", "brilho": 1.7, "forma": "cristal", "sem": 900},
	"ouro": {"base": "#3a3229", "cor": "#ffc21a", "cor2": "#fff0a0", "brilho": 2.0, "forma": "veio", "sem": 920},
	"opala": {"base": "#625e6c", "cor": "#9ff0e0", "cor2": "#ffb3e6", "brilho": 1.6, "forma": "cristal", "sem": 940},
	"fossil": {"base": "#6c6354", "cor": "#ddd3bb", "cor2": "#b8aa8a", "brilho": .0, "forma": "fossil", "sem": 960},
}

static func _minerio(no: Node3D, r: Dictionary) -> void:
	var v: Dictionary = VISUAL[r.tipo]
	var base := malha_rocha(int(v.sem) + int(r.i), Color(v.base), .36, .95)
	_massa(no, base, Vector3.ZERO, Vector3(.64, .8, .58) * r.e, 0.0, true)
	match v.forma:
		"cristal":
			if r.tipo == "cobre":
				for k in 7:
					var cr := BoxMesh.new()
					cr.size = Vector3(.09, .26 + .13 * float(k % 3), .09)
					cr.material = _vidro(v.cor if k % 3 != 2 else v.cor2, maxf(float(v.brilho), .2))
					var mi := MeshInstance3D.new()
					mi.mesh = cr
					var ang := k * 2.4
					mi.position = Vector3(cos(ang) * .3, .5 + .08 * (k % 2), sin(ang) * .26)
					mi.rotation = Vector3(.6 * sin(ang), ang, .6 * cos(ang))
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					no.add_child(mi)
			else:
				# aglomerado de cristais facetados (prisma de 6 lados com ponta), cada um de um tamanho
				for k in 8:
					var alt := .34 + .2 * float(k % 3) + .1 * float(k % 2)
					var mi := MeshInstance3D.new()
					mi.mesh = _prisma(6, .055 + .022 * float(k % 3), alt * .62, alt * .38)
					mi.material_override = _mat_cristal(v.cor if k % 3 != 2 else v.cor2, float(v.brilho))
					var ang := k * 2.4
					mi.position = Vector3(cos(ang) * (.12 + .05 * (k % 4)), .36 + .05 * float(k % 2), sin(ang) * (.1 + .05 * (k % 3)))
					mi.rotation = Vector3(.5 * sin(ang), ang, .5 * cos(ang))
					no.add_child(mi)
		"veio":
			# pepitas facetadas e placas de metal presas na pedra, com um brilho fraco da própria cor
			var pm := _mat_metal(v.cor, float(v.brilho))
			var pm2 := _mat_metal(v.cor2, float(v.brilho) * .7)
			for k in 5:
				var nug := malha_rocha(int(v.sem) + 11 + k, Color.WHITE, .5, .75)
				var ang := k * 1.9
				var mn := _massa(no, nug, Vector3(cos(ang) * .3, .24 + .15 * float(k % 3), sin(ang) * .25 + .12), Vector3(.2 + .04 * float(k % 3), .17 + .04 * float(k % 2), .19), ang, true)
				mn.material_override = pm if k % 2 == 0 else pm2
			for k in 3:
				var pl := BoxMesh.new()
				pl.size = Vector3(.46 - .06 * k, .045, .15)
				var mp := MeshInstance3D.new()
				mp.mesh = pl
				mp.material_override = pm2 if k == 1 else pm
				mp.position = Vector3(0, .3 + .13 * k, .36 - .04 * k)
				mp.rotation = Vector3(-.5, .45 * k - .4, .3 - .25 * k)
				no.add_child(mp)
		"blocos":
			var fm := malha_rocha(int(v.sem) + 7, Color(v.cor), .3, .8)
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = .25
			mat.metallic = .35
			for q in [[.0, .0, .42], [.3, .2, .3], [-.28, .22, .28], [.05, -.3, .26]]:
				var mi := _massa(no, fm, Vector3(q[0], .38 if q[2] > .4 else .12, q[1]), Vector3.ONE * q[2], q[0] * 9.0, true)
				mi.material_override = mat
		"fossil":
			var an := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = .13; tm.outer_radius = .27
			tm.material = it_cor(v.cor, .9)
			an.mesh = tm
			an.position = Vector3(0, .48, .42)
			an.rotation = Vector3(PI / 2 - .35, 0, 0)
			no.add_child(an)
			var an2 := MeshInstance3D.new()
			var tm2 := TorusMesh.new()
			tm2.inner_radius = .05; tm2.outer_radius = .13
			tm2.material = it_cor(v.cor2, .9)
			an2.mesh = tm2
			an2.position = Vector3(.04, .5, .46)
			an2.rotation = an.rotation
			no.add_child(an2)

## Prisma de lados retos com ponta (cristal): sombreado chato, cada face aparece.
static func _prisma(lados: int, raio: float, h_corpo: float, h_ponta: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := Vector3(0, h_corpo + h_ponta, 0)
	for i in lados:
		var a0 := TAU * float(i) / lados
		var a1 := TAU * float(i + 1) / lados
		var b0 := Vector3(cos(a0) * raio, 0, sin(a0) * raio)
		var b1 := Vector3(cos(a1) * raio, 0, sin(a1) * raio)
		var t0 := Vector3(cos(a0) * raio * .86, h_corpo, sin(a0) * raio * .86)
		var t1 := Vector3(cos(a1) * raio * .86, h_corpo, sin(a1) * raio * .86)
		for p in [b0, t1, t0, b0, b1, t1, t0, t1, topo]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func _mat_cristal(cor: String, brilho: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor).darkened(.25)
	m.emission_enabled = true
	m.emission = Color(cor)
	m.emission_energy_multiplier = maxf(brilho, .6) * .75
	m.roughness = .12
	m.metallic = .25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _mat_metal(cor: String, brilho: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor).darkened(.2)
	m.metallic = .8
	m.roughness = .34
	m.emission_enabled = true
	m.emission = Color(cor).darkened(.35)
	m.emission_energy_multiplier = .25 + .35 * brilho
	return m

# ---------------------------------------------------------------- marcos de cada faixa
static func _marco(it: Node, s: Node3D, mk: Dictionary, pal: Dictionary) -> void:
	var no := Node3D.new()
	no.position = Vector3(mk.x, 0, mk.z)
	s.add_child(no)
	match mk.tipo:
		"maquina":
			it._caixa(no, -.8, 0, -.5, .8, .45, .5, "#5a4a40")
			var cal: MeshInstance3D = it._cilindro(no, 0, 0, 0, .42, 1.5, "#6d4b36")
			cal.rotation.z = PI / 2
			cal.position = Vector3(0, .88, 0)
			for x in [-.55, 0.0, .55]:
				var cinta: MeshInstance3D = it._cilindro(no, 0, 0, 0, .44, .07, "#2c2824")
				cinta.rotation.z = PI / 2
				cinta.position = Vector3(x, .88, 0)
			it._cilindro(no, .55, .9, -.05, .12, 1.15, "#3a3330", .09)
			var roda: MeshInstance3D = it._cilindro(no, 0, 0, 0, .46, .08, "#7a3f26")
			roda.rotation.x = PI / 2
			roda.position = Vector3(-.2, .85, .52)
			for k in 8:
				var dente: MeshInstance3D = it._caixa(no, -.07, -.07, -.04, .07, .07, .04, "#7a3f26")
				var ang := TAU * k / 8.0
				dente.position = Vector3(-.2 + cos(ang) * .5, .85 + sin(ang) * .5, .52)
				dente.rotation.z = ang
			it._caixa(no, -.82, .3, -.2, -.6, .62, .2, "#2a2623")
			var brasa := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(.3, .2, .05)
			bm.material = _vidro("#ff7a20", 1.2)
			brasa.mesh = bm
			brasa.position = Vector3(-.2, .25, .52)
			no.add_child(brasa)
			it._luz(no, Vector3(-.2, .5, .9), "#ff8a30", 5.0, 40.0, 40.0)
		"vagao":
			var corpo := Node3D.new()
			corpo.rotation = Vector3(0, .5, .95)
			corpo.position = Vector3(0, .42, 0)
			no.add_child(corpo)
			it._caixa(corpo, -.55, 0, -.4, .55, .5, .4, "#3a3531")
			it._caixa(corpo, -.6, .46, -.44, .6, .56, .44, "#6b5a48")
			for dz in [-.34, .34]:
				var rd: MeshInstance3D = it._cilindro(no, 0, 0, 0, .17, .1, "#2a2623")
				rd.rotation.z = PI / 2
				rd.position = Vector3(.5, .3, dz)
			var f := _formas(Color(pal.pedra), 3, .3, .8, 1200)
			for k in 4:
				_massa(no, f[k % 3], Vector3(-.7 - .25 * (k % 2), .13, -.4 + .35 * k), Vector3.ONE * (.2 + .03 * k), k * 1.3, true)
		"lago":
			var ag := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.0; cm.bottom_radius = 1.0; cm.height = .03
			cm.radial_segments = 32
			var am := StandardMaterial3D.new()
			am.albedo_color = Color("#2a86a8", .85)
			am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			am.roughness = .05
			am.metallic = .4
			am.emission_enabled = true
			am.emission = Color("#2fb6d8")
			am.emission_energy_multiplier = .55
			cm.material = am
			ag.mesh = cm
			ag.scale = Vector3(float(mk.hx), 1, float(mk.hz))
			ag.position.y = .06
			ag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.add_child(ag)
			var f := _formas(Color(pal.pedra).lightened(.05), 5, .34, .9, 1300)
			for k in 12:
				var ang := TAU * k / 12.0
				_massa(no, f[k % 5], Vector3(cos(ang) * (float(mk.hx) + .1), 0, sin(ang) * (float(mk.hz) + .08)), Vector3(.3, .22 + .06 * float(k % 3), .28), ang * 2.0, true)
			for k in 4:   # cogumelos que brilham na beira
				var ang := .9 + 1.5 * k
				var tronco: MeshInstance3D = it._cilindro(no, cos(ang) * float(mk.hx) * .8, .0, sin(ang) * float(mk.hz) * .8, .03, .2, "#cfe8f0")
				var chapeu := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = .1; sm.height = .12
				sm.material = _vidro("#5fe6ff", 1.6)
				chapeu.mesh = sm
				chapeu.position = Vector3(tronco.position.x, .2, tronco.position.z)
				chapeu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				no.add_child(chapeu)
			it._luz(no, Vector3(0, .8, 0), "#58c8e8", 7.0, 70.0, 70.0)
		"cristal_gigante":
			var cor: String = mk.cor
			for q in [[0.0, 0.0, .42, 1.5, .85, .0, .0], [.5, .18, .24, 1.0, .5, .35, -.5], [-.45, -.12, .2, .8, .4, -.4, .45]]:
				var mi := MeshInstance3D.new()
				mi.mesh = _prisma(6, q[2], q[3], q[4])
				mi.material_override = _mat_cristal(cor, 1.6)
				mi.position = Vector3(q[0], 0, q[1])
				mi.rotation = Vector3(q[5], q[0] * 4.0, q[6])
				no.add_child(mi)
			it._luz(no, Vector3(0, 1.3, .5), cor, 8.0, 80.0, 80.0)
		"fossil_gigante":
			var osso := "#d9ceb2"
			it._caixa(no, -1.6, 0, -.1, 1.6, .1, .1, "#c9bd9f")   # coluna
			for k in 6:
				var x := -1.25 + .5 * k
				var h := .62 + .22 * sin(PI * float(k) / 5.0)
				for j in 9:   # cada costela é um arco de pedacinhos
					var ang := PI * float(j) / 8.0
					var pe := it._caixa(no, -.045, -.1, -.045, .045, .1, .045, osso) as MeshInstance3D
					pe.position = Vector3(x, .1 + sin(ang) * h, cos(ang) * h * .75)
					pe.rotation.x = ang
			var f := _formas(Color("#7a6e5c"), 3, .3, .85, 1400)
			_massa(no, f[0], Vector3(0, 0, 0), Vector3(3.0, .12, 1.4), 0.0, false)
			it._luz(no, Vector3(0, 1.4, .8), "#ffe6b0", 5.0, 40.0, 40.0)

static func it_cor(cor: String, rug := .9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor)
	m.roughness = rug
	return m

## Cascalho nas bordas e no meio, poças e uma ou outra pedra solta: o chão não fica liso.
static func _enfeites(it: Node, s: Node3D, d: Dictionary, pal: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + int(d.andar)
	var f := _formas(Color(pal.pedra).darkened(.1), 5, .35, .7, 900)
	var fixos: Array = [CHEGADA, ESCADA_CIMA, ESCADA_BAIXO, ELEVADOR, Vector2((PORTA[0] + PORTA[1]) / 2.0, D - .8)]
	var livre := func(p: Vector2, folga: float) -> bool:
		for r in d.rochas:
			if p.distance_to(Vector2(r.x, r.z)) < folga:
				return false
		for q in fixos:
			if p.distance_to(q) < folga + .4:
				return false
		return true
	for k in 46:
		var borda := k % 2 == 0
		var p := Vector2(rng.randf_range(.5, W - .5), rng.randf_range(.5, D - .4))
		if borda:
			match k % 4:
				0: p.y = rng.randf_range(.45, 1.1)
				2: p.x = rng.randf_range(.45, 1.0)
		if livre.call(p, .9 if borda else 1.1):
			_massa(s, f[k % 5], Vector3(p.x, 0, p.y), Vector3.ONE * rng.randf_range(.07, .26), rng.randf() * TAU, true)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(pal.poca)
	mat.metallic = .6
	mat.roughness = .08
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = .85
	var feitas := 0
	var tent := 0
	while feitas < (2 if d.andar == 1 else 3) and tent < 60:
		tent += 1
		var p := Vector2(rng.randf_range(2.0, W - 2.0), rng.randf_range(2.0, D - 1.6))
		if not livre.call(p, 1.7):
			continue
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0; cm.bottom_radius = 1.0; cm.height = .006
		cm.radial_segments = 20
		cm.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.position = Vector3(p.x, .022, p.y)
		mi.scale = Vector3(rng.randf_range(.55, 1.0), 1.0, rng.randf_range(.4, .7))
		mi.rotation.y = rng.randf() * PI
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(mi)
		feitas += 1

# ---------------------------------------------------------------- entrada, no mapa das Missões
## As células de meio metro que a boca da mina ocupa em lugares.cel (largura W do lugar em metros).
static func bloquear_entrada(cel: PackedByteArray, largura: int) -> void:
	var n := largura * 2
	for j in range(int((CENTRO_FORA.y - 1.3) * 2), int((CENTRO_FORA.y + 1.5) * 2)):
		for i in range(int((CENTRO_FORA.x - 2.5) * 2), int((CENTRO_FORA.x + 2.5) * 2)):
			cel[j * n + i] = 1

## Tira as plantas que ficariam em cima ou na frente da boca da mina (lista x, z, giro, escala).
static func limpar_plantas(plantas: Dictionary) -> void:
	for nome in plantas:
		var l: Array = plantas[nome]
		var nova: Array = []
		for i in range(0, l.size(), 4):
			if absf(float(l[i]) - CENTRO_FORA.x) < 4.8 and float(l[i + 1]) > CENTRO_FORA.y - 3.0 and float(l[i + 1]) < CENTRO_FORA.y + 6.5:
				continue
			nova.append_array(l.slice(i, i + 4))
		plantas[nome] = nova

## As ovelhas do pasto não ficam dentro da boca da mina.
static func limpar_bichos(bichos: Array) -> void:
	for i in range(bichos.size() - 1, -1, -1):
		if absf(float(bichos[i].x) - CENTRO_FORA.x) < 7.0 and absf(float(bichos[i].z) - CENTRO_FORA.y) < 7.0:
			bichos.remove_at(i)

## A boca da mina: barranco de terra e pedra, túnel fundo escorado e lampião aceso, caminho de terra.
static func montar_entrada(it: Node, no: Node3D, p: Dictionary) -> void:
	var c := CENTRO_FORA
	var terra := Color("#7a5c3e")
	var verde := Color(.36, .55, .2, .85)
	var barranco := [[-3.0, 0.0, -.4, 1.8, 2.3, 1.4, 11], [3.0, 0.0, -.4, 1.8, 2.1, 1.4, 12], [0.0, 2.15, -1.3, 2.5, 1.3, 1.5, 13],
		[0.0, 0.0, -2.2, 3.4, 3.0, 1.7, 14], [-1.6, 0.0, -1.3, 1.6, 2.6, 1.3, 15], [1.7, 0.0, -1.3, 1.6, 2.4, 1.3, 16]]
	for b in barranco:
		_massa(no, malha_rocha(int(b[6]), terra, .22, .8, verde), Vector3(c.x + b[0], b[1], c.y + b[2]), Vector3(b[3], b[4], b[5]), float(b[6]), true)
	var pedras := _formas(Color("#6c675f"), 5, .3, .9, 55)
	for q in [[-1.55, 1.45, .55, .45], [1.7, 1.4, .62, .5], [-3.4, .8, .8, .7], [3.5, .5, .9, .8], [-2.6, 1.7, .4, .3]]:
		_massa(no, pedras[int(absf(q[0]) * 3.0) % 5], Vector3(c.x + q[0], 0, c.y + q[1]), Vector3(q[2], q[3], q[2] * .9), q[0], true)
	# túnel: três trechos cada vez mais escuros
	var z0 := c.y + 1.35
	var trechos := [["#2b2017", z0 - 1.0, z0], ["#150f0a", z0 - 2.0, z0 - 1.0], ["#060403", z0 - 3.0, z0 - 2.0]]
	for t in trechos:
		var mt := _mat_simples(t[0])
		_caixa_simples(no, Vector3(c.x, .02, (t[1] + t[2]) / 2.0), Vector3(1.9, .06, t[2] - t[1]), mt)
		_caixa_simples(no, Vector3(c.x, 2.0, (t[1] + t[2]) / 2.0), Vector3(2.1, .2, t[2] - t[1]), mt)
		for dx in [-1.0, 1.0]:
			_caixa_simples(no, Vector3(c.x + dx, 1.0, (t[1] + t[2]) / 2.0), Vector3(.2, 2.0, t[2] - t[1]), mt)
	_caixa_simples(no, Vector3(c.x, 1.0, z0 - 3.05), Vector3(2.0, 2.0, .1), _mat_simples("#030202"))
	var mad := _mat_simples("#6b4a2e")
	var esc := _mat_simples("#5a3b22")
	for zq in [z0, z0 - 1.6]:
		for dx in [-1.0, 1.0]:
			_caixa_simples(no, Vector3(c.x + dx, 1.05, zq), Vector3(.3, 2.1, .3), esc)
		_caixa_simples(no, Vector3(c.x, 2.2, zq), Vector3(2.5, .3, .34), mad)
	_caixa_simples(no, Vector3(c.x - .75, 2.0, z0), Vector3(.5, .12, .12), esc)
	var placa := _caixa_simples(no, Vector3(c.x, 2.75, z0 + .05), Vector3(1.5, .46, .1), mad)
	var rot := Label3D.new()
	rot.text = "MINA"
	rot.font_size = 64
	rot.pixel_size = .0075
	rot.modulate = Color("#e8d6a8")
	rot.outline_size = 6
	rot.outline_modulate = Color("#2a1a0e")
	rot.position = Vector3(0, 0, .06)
	placa.add_child(rot)
	# trilho que entra no túnel
	for k in 4:
		_caixa_simples(no, Vector3(c.x, .06, z0 + 1.1 - k * .55), Vector3(1.1, .05, .12), esc)
	for dx in [-.4, .4]:
		_caixa_simples(no, Vector3(c.x + dx, .1, z0 - .1), Vector3(.05, .05, 3.2), _mat_simples("#7d7a76"))
	# lampião pendurado dentro da boca e outro no poste, ambos acesos
	var lampadas: Array = [Vector3(c.x - .7, 1.75, z0 + .05), Vector3(c.x + 1.75, 1.35, z0 + .35)]
	_caixa_simples(no, Vector3(c.x + 1.75, .7, z0 + .35), Vector3(.08, 1.4, .08), esc)
	for lp in lampadas:
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = .14; sm.height = .28
		sm.material = _vidro("#ff9a30", 1.5)
		lamp.mesh = sm
		lamp.position = lp
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(lamp)
	var dentro_luz := OmniLight3D.new()
	dentro_luz.light_color = Color("#ffb468"); dentro_luz.omni_range = 4.2; dentro_luz.omni_attenuation = 1.1; dentro_luz.light_energy = 1.8
	dentro_luz.position = Vector3(c.x - .3, 1.6, z0 - .6)
	no.add_child(dentro_luz)
	var om := OmniLight3D.new()
	om.light_color = Color("#ffc877"); om.omni_range = 6.0; om.omni_attenuation = 1.2; om.light_energy = 0.0
	om.position = Vector3(c.x + 1.75, 1.6, z0 + .9)
	no.add_child(om)
	p.lampadas.append(om)
	_caminho(it, no)

## Caminho de terra da porta da mina até o caminho das ruínas, com as bordas esfumadas.
static func _caminho(it: Node, no: Node3D) -> void:
	var pts := [Vector2(59.0, 53.2), Vector2(56.0, 55.2), Vector2(51.5, 56.9), Vector2(46.5, 57.9), Vector2(41.5, 58.3)]
	var curva: Array = []
	for i in 40:
		var t := float(i) / 39.0
		var seg := minf(t * (pts.size() - 1), pts.size() - 1.001)
		var k := int(seg)
		var f := seg - k
		var a: Vector2 = pts[maxi(k - 1, 0)]
		var b: Vector2 = pts[k]
		var cc: Vector2 = pts[k + 1]
		var dd: Vector2 = pts[mini(k + 2, pts.size() - 1)]
		curva.append(.5 * ((2.0 * b) + (-a + cc) * f + (2.0 * a - 5.0 * b + 4.0 * cc - dd) * f * f + (-a + 3.0 * b - 3.0 * cc + dd) * f * f * f))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados: Array = []
	for i in curva.size():
		var ant: Vector2 = curva[maxi(i - 1, 0)]
		var prox: Vector2 = curva[mini(i + 1, curva.size() - 1)]
		var tg := (prox - ant).normalized()
		var nm := Vector2(-tg.y, tg.x)
		var t := float(i) / float(curva.size() - 1)
		var larg := lerpf(1.7, .75, t) * (1.0 + .12 * sin(i * 1.9))
		var linha: Array = []
		for q in [[-larg, 0.0], [-larg * .45, .85], [larg * .45, .85], [larg, 0.0]]:
			var pp: Vector2 = curva[i] + nm * q[0]
			var y: float = it.altura(it.origem.x + pp.x, it.origem.y + pp.y) + .03
			linha.append([Vector3(pp.x, y, pp.y), q[1] * (1.0 - .35 * t)])
		lados.append(linha)
	for i in lados.size() - 1:
		for j in 3:
			var q: Array = [lados[i][j], lados[i][j + 1], lados[i + 1][j], lados[i + 1][j + 1]]
			for tri in [[0, 2, 1], [1, 2, 3]]:
				for idx in tri:
					st.set_color(Color(1, 1, 1, float(q[idx][1])))
					st.add_vertex(q[idx][0])
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color("#a07c4e")
	mat.roughness = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)

static func _mat_simples(cor: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor)
	m.roughness = 1.0
	return m

static func _caixa_simples(no: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = pos
	no.add_child(mi)
	return mi
