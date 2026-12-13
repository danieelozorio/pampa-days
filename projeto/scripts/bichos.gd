extends Node3D
## Bichos do sítio: galinhas no galinheiro, porcos no chiqueiro, vacas e ovelhas
## na mangueira do celeiro. Só vêm depois do conserto da construção.
## Compra na caixa de remessa (provisório, até existir a cidade).
## Cada dia: trato no cocho (1 porção por bicho) e carinho. O trato comprado fica no
## depósito (DEPOSITO, ao lado do galinheiro): o Juca tira as porções para a mochila
## e leva até cada cocho; cada bicho tem o seu lugar no cocho. Bicho que comeu
## na véspera amanhece com o produto pronto (ovo, leite, lã, cogumelo).
## De noite (20h às 6h) ficam dentro da construção.
## Modelos provisórios (cenas/personagens/*.tscn, do protótipo); os do Tripo
## entram depois com esqueleto e animações, como o cavalo.

## Cercados: ret [x0, z0, x1, z1] onde o bicho anda, e o cocho (centro, gira 90° se "em_pe").
## do_modelo: o chiqueiro já tem cocho de madeira no modelo (sitio.py); aqui só entra o trato.
const CERCADOS := {
	"galinheiro": {"nome": "Galinheiro", "casa": "galinheiro", "ret": [14.0, 7.1, 17.5, 9.0], "cocho": Vector2(14.25, 7.6), "em_pe": true},
	"chiqueiro": {"nome": "Chiqueiro", "casa": "chiqueiro", "ret": [5.6, 7.5, 10.5, 9.5], "cocho": Vector2(9.6, 8.4), "em_pe": false, "do_modelo": true},
	"mangueira": {"nome": "Mangueira", "casa": "celeiro", "ret": [35.6, 10.0, 42.5, 13.0], "cocho": Vector2(42.1, 11.0), "em_pe": true},
}
## Depósito de trato: tulha de madeira entre o galinheiro e a casa (chão livre na grade).
const DEPOSITO := {"pos": Vector2(20.4, 6.2), "nome": "Depósito de trato"}
const HORA_RECOLHE := 20.0
const HORA_SOLTA := 6.0
## Todos são do Tripo, pintados e animados no Blender (blender/scripts/<bicho>/).
## Galinha (0,6 m) e porco (0,75 m) vêm altos perto do Juca (1,5 m).
const ESCALA := {"vaca": 1.0, "ovelha": 1.0, "porco": .8, "galinha": .8}
## Pelagens pintadas no Blender: cada bicho comprado pega a próxima.
const PELAGENS := {"vaca": ["preta", "caramelo", "marrom", "avermelhada"], "ovelha": ["branca", "marrom", "preta"],
	"galinha": ["amarela", "carijo", "ruiva", "branca", "preta", "pintada"], "porco": ["rosa"]}
static var _mats := {}

## Veste o modelo com a pelagem (textura 1K em assets/modelos/animais).
static func pintar(o: Node, tipo: String, pelagem: String) -> void:
	if not PELAGENS.has(tipo):
		return
	var chave := tipo + "_" + pelagem
	if not _mats.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/modelos/animais/%s.png" % chave)
		m.roughness = .92
		_mats[chave] = m
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _mats[chave]
## Altura da marca do produto pronto em cima do bicho (já na escala acima).
const ALTO_MARCA := {"galinha": .68, "porco": .82, "ovelha": 1.25, "vaca": 1.45}

var jogo: Node
var lista: Array = []     # {tipo, nome, amizade, comeu, carinho, pronto, cont, a (entrada em jogo.animais), marca}
var cochos := {}          # cercado -> porções no cocho
var nos_cocho := {}       # cercado -> {no, montes (um por bicho), larg}
var ativos := {}          # cercado -> true quando a construção já foi consertada (cocho aparece)
var coracao: Texture2D
var rets := {}            # cercado -> área depois da ampliação (obras.gd GEOMETRIA)
var potreiro_ligado := true   # depois de comprar o campo do sul: vacas e ovelhas pastam no potreiro de dia
var _fora_antes := false
var rng := RandomNumberGenerator.new()

func iniciar(j: Node) -> void:
	jogo = j
	rng.randomize()
	coracao = _textura_coracao()
	for c in CERCADOS:
		cochos[c] = 0
		_montar_cocho(c)
	_montar_deposito()

# ---------------------------------------------------------------- cochos
func _montar_cocho(c: String) -> void:
	var info: Dictionary = CERCADOS[c]
	var no := Node3D.new()
	no.name = "Cocho_" + c
	no.position = Vector3(info.cocho.x, jogo.altura_chao(info.cocho.x, info.cocho.y), info.cocho.y)
	if info.em_pe:
		no.rotation.y = PI / 2
	var madeira := StandardMaterial3D.new(); madeira.albedo_color = Color("#8a6040"); madeira.roughness = 1
	var escura := StandardMaterial3D.new(); escura.albedo_color = Color("#5a3b26"); escura.roughness = 1
	var palha := StandardMaterial3D.new(); palha.albedo_color = Color("#e2c068"); palha.roughness = 1
	var larg := .7 if c == "galinheiro" else 1.0
	var pecas: Array = [[Vector3(larg, .08, .42), Vector3(0, .14, 0), madeira], [Vector3(larg, .22, .06), Vector3(0, .26, .18), madeira],
			[Vector3(larg, .22, .06), Vector3(0, .26, -.18), madeira], [Vector3(.06, .22, .42), Vector3(larg / 2, .26, 0), madeira],
			[Vector3(.06, .22, .42), Vector3(-larg / 2, .26, 0), madeira],
			[Vector3(.08, .12, .38), Vector3(larg / 2 - .08, .05, 0), escura], [Vector3(.08, .12, .38), Vector3(-larg / 2 + .08, .05, 0), escura]]
	if info.get("do_modelo", false):
		pecas.clear()
		larg = 1.3
		no.rotation.y = deg_to_rad(8)
	for p in pecas:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = p[0]
		mi.mesh = bm; mi.position = p[1]; mi.material_override = p[2]
		no.add_child(mi)
	var montes := Node3D.new()   # um montinho de trato por bicho (_atualizar_cocho)
	montes.position.y = .27 if info.get("do_modelo", false) else .25
	no.add_child(montes)
	no.visible = false
	jogo.mundo.add_child(no)
	nos_cocho[c] = {"no": no, "montes": montes, "larg": larg, "palha": palha}

## O cocho aparece quando a construção é consertada.
func _ativar_cocho(c: String) -> void:
	ativos[c] = true
	var info: Dictionary = CERCADOS[c]
	nos_cocho[c].no.visible = true
	marcar_cocho(c)
	jogo.mapa.zones.append({"nome": "Cocho", "ret": [info.cocho.x - .5, info.cocho.y - .5, 1.0, 1.0],
		"descricao": "O cocho do %s. Cada bicho come 1 porção de trato por dia." % info.nome.to_lower(),
		"no_jogo": "Pôr trato (F)"})

## Colisão do cocho (também usada ao ver as construções em outro nível).
func marcar_cocho(c: String) -> void:
	var info: Dictionary = CERCADOS[c]
	var h: float = nos_cocho[c].larg / 2 + .05
	if info.em_pe:
		jogo.marcar_solido(info.cocho.x - .25, info.cocho.y - h, info.cocho.x + .25, info.cocho.y + h)
	else:
		jogo.marcar_solido(info.cocho.x - h, info.cocho.y - .25, info.cocho.x + h, info.cocho.y + .25)

## Cada bicho tem o seu lugar no cocho: um montinho de trato por bicho, em uma ou duas
## fileiras ao longo do cocho. Lugar sem trato fica vazio.
func _atualizar_cocho(c: String) -> void:
	var nc: Dictionary = nos_cocho[c]
	var montes: Node3D = nc.montes
	var n := quantos_no(c)
	if montes.get_child_count() != n:
		for f in montes.get_children():
			montes.remove_child(f)
			f.queue_free()
		var filas := 1 if n <= 5 else 2
		var por_fila := int(ceil(float(n) / filas))
		var passo: float = (float(nc.larg) - .1) / maxf(1.0, float(por_fila))
		var fundo := .3 / filas
		for i in n:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(passo * .8, .08, fundo * .8)
			mi.mesh = bm
			mi.material_override = nc.palha
			mi.position = Vector3(-(float(nc.larg) - .1) / 2 + passo * (i % por_fila + .5), 0,
				0.0 if filas == 1 else (-.075 if i < por_fila else .075))
			montes.add_child(mi)
	for i in n:
		(montes.get_child(i) as Node3D).visible = i < int(cochos[c])

# ---------------------------------------------------------------- depósito de trato
## Tulha de tábuas com tampa e dois sacos de trato encostados.
func _montar_deposito() -> void:
	var p: Vector2 = DEPOSITO.pos
	var no := Node3D.new()
	no.name = "DepositoTrato"
	no.position = Vector3(p.x, jogo.altura_chao(p.x, p.y), p.y)
	no.rotation.y = PI / 2
	var madeira := StandardMaterial3D.new(); madeira.albedo_color = Color("#8a6040"); madeira.roughness = 1
	var escura := StandardMaterial3D.new(); escura.albedo_color = Color("#5a3b26"); escura.roughness = 1
	var saco := StandardMaterial3D.new(); saco.albedo_color = Color("#b9a36c"); saco.roughness = 1
	var palha := StandardMaterial3D.new(); palha.albedo_color = Color("#e2c068"); palha.roughness = 1
	var pecas: Array = [
		[Vector3(1.1, .7, .7), Vector3(0, .4, 0), madeira],            # caixa
		[Vector3(1.2, .08, .8), Vector3(0, .79, -.02), escura],        # tampa
		[Vector3(.08, .8, .08), Vector3(-.55, .4, .35), escura], [Vector3(.08, .8, .08), Vector3(.55, .4, .35), escura],
		[Vector3(.08, .8, .08), Vector3(-.55, .4, -.35), escura], [Vector3(.08, .8, .08), Vector3(.55, .4, -.35), escura],
		[Vector3(1.1, .06, .02), Vector3(0, .25, .36), escura], [Vector3(1.1, .06, .02), Vector3(0, .55, .36), escura],
		[Vector3(.3, .42, .22), Vector3(-.3, .21, .5), saco], [Vector3(.28, .36, .2), Vector3(.05, .18, .52), saco],
		[Vector3(.22, .05, .16), Vector3(-.3, .44, .5), palha],
	]
	for pc in pecas:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = pc[0]
		mi.mesh = bm; mi.position = pc[1]; mi.material_override = pc[2]
		no.add_child(mi)
	jogo.mundo.add_child(no)
	marcar_deposito()
	jogo.mapa.zones.append({"nome": DEPOSITO.nome, "ret": [p.x - .9, p.y - 1.0, 1.8, 2.0],
		"descricao": "A tulha do trato dos bichos. O trato comprado na caixa de remessa vem para cá.",
		"no_jogo": "Pegar as porções do dia (F)"})

## Colisão da tulha (também refeita ao ver as construções em outro nível).
func marcar_deposito() -> void:
	var p: Vector2 = DEPOSITO.pos
	jogo.marcar_solido(p.x - .4, p.y - .6, p.x + .4, p.y + .6)

func deposito_perto(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(DEPOSITO.pos) < 1.2

## Quantas porções ainda faltam nos cochos hoje (todos os cercados com bicho).
func falta_hoje() -> int:
	var n := 0
	for c in CERCADOS:
		n += maxi(0, quantos_no(c) - int(cochos[c]))
	return n

## F no depósito: tira do estoque as porções que faltam para os bichos de hoje
## (descontando as que já estão na mochila) e põe na mochila.
func pegar_trato() -> void:
	if lista.is_empty():
		jogo.hud.aviso("Ainda não tem bichos. Compre na caixa de remessa.")
		return
	var na_mao: int = jogo.contar("porcao")
	var precisa: int = falta_hoje() - na_mao
	if precisa <= 0:
		jogo.hud.aviso("Já leva %s: dá para todos os bichos de hoje." % Itens.plural("porcao", na_mao) if na_mao > 0
			else "Os cochos já têm trato para todos os bichos de hoje.")
		return
	var estoque: int = jogo.contar("trato")
	if estoque <= 0:
		jogo.hud.aviso("O depósito está vazio. Compre trato na caixa de remessa.")
		return
	if not jogo.cabe("porcao"):
		jogo.hud.aviso("A mochila está cheia.")
		return
	var n: int = mini(precisa, estoque)
	jogo._acao("interagir", "", func():
		jogo.gastar("trato", n)
		jogo.guardar("porcao", n)
		var onde: Array = []
		for c in CERCADOS:
			var f := quantos_no(c) - int(cochos[c])
			if f > 0:
				onde.append("%d %s" % [f, {"galinheiro": "no galinheiro", "chiqueiro": "no chiqueiro", "mangueira": "no celeiro"}[c]])
		var resto := "" if n >= precisa else " O depósito acabou: faltam %d. Compre mais trato na caixa de remessa." % (precisa - n)
		jogo.hud.aviso("Pegou %s. Leve até os cochos: %s.%s" % [Itens.plural("porcao", n), Itens.juntar(onde), resto]))

## Cocho perto do ponto (vazio se nenhum).
func cocho_perto(x: float, z: float) -> String:
	for c in ativos:
		if Vector2(x, z).distance_to(CERCADOS[c].cocho) < 1.15:
			return c
	return ""

func quantos_no(cercado: String) -> int:
	var n := 0
	for b in lista:
		if Itens.BICHOS[b.tipo].cercado == cercado:
			n += 1
	return n

func quantos(tipo: String) -> int:
	var n := 0
	for b in lista:
		if b.tipo == tipo:
			n += 1
	return n

## Enche o cocho: 1 porção de trato (da mochila) por bicho; sem trato, o milho na mão vale 2 porções.
func encher(c: String) -> void:
	var precisa := quantos_no(c) - int(cochos[c])
	if quantos_no(c) == 0:
		jogo.hud.aviso("Ainda não tem bicho aqui. Compre na caixa de remessa.")
		return
	if precisa <= 0:
		jogo.hud.aviso("O cocho já tem trato para todos os bichos de hoje.")
		return
	var pos: int = mini(precisa, jogo.contar("porcao"))
	var milhos := 0
	var it = jogo.mochila[jogo.sel]
	if pos < precisa and it != null and it.id == "milho":
		milhos = mini(int(ceil((precisa - pos) / 2.0)), int(it.n))
	if pos + milhos == 0:
		jogo.hud.aviso("Sem porções de trato na mochila. Pegue no depósito de trato, ao lado do galinheiro, ou ponha milho no cocho (escolha o milho na barra).")
		return
	jogo._acao("interagir", "", func():
		if pos > 0:
			jogo.gastar("porcao", pos)
		if milhos > 0:
			jogo.tirar(jogo.sel, milhos)
		cochos[c] = mini(quantos_no(c), int(cochos[c]) + pos + milhos * 2)
		_atualizar_cocho(c)
		jogo.cansar("trato")
		var falta := quantos_no(c) - int(cochos[c])
		var de := Itens.plural("porcao", pos) if pos > 0 else ""
		if milhos > 0:
			de = Itens.juntar([de, Itens.plural("milho", milhos)] if de != "" else [Itens.plural("milho", milhos)])
		jogo.hud.aviso("Pôs %s no cocho.%s" % [de, " Ainda falta para %d bicho%s." % [falta, "" if falta == 1 else "s"] if falta > 0 else " Todos vão comer hoje."]))

# ---------------------------------------------------------------- comprar
## Erro de compra (vazio se pode).
func pode_comprar(tipo: String) -> String:
	var b: Dictionary = Itens.BICHOS[tipo]
	if not jogo.obras.feitos.has(b.casa):
		return "Conserte o %s primeiro." % Itens.CONSERTOS[b.casa].nome.to_lower()
	if quantos_no(b.cercado) >= vagas(tipo):
		return "Não cabe mais: %d de %d no %s." % [quantos_no(b.cercado), vagas(tipo), Itens.NOMES_OBRA[b.casa].to_lower()] + (" Amplie o %s para caber mais." % Itens.NOMES_OBRA[b.casa].to_lower() if jogo.obras.nivel(b.casa) < 2 else "")
	if jogo.pilas < int(b.preco):
		return "Faltam %d pilas." % (int(b.preco) - jogo.pilas)
	return ""

func comprar(tipo: String) -> String:
	var erro := pode_comprar(tipo)
	if erro != "":
		return erro
	var b: Dictionary = Itens.BICHOS[tipo]
	jogo.pilas -= int(b.preco)
	var nome := _nome_livre(tipo)
	_criar(tipo, nome, {})
	jogo.salvar()
	return "%s %s chegou! Está %s." % ["A" if tipo != "porco" else "O", nome, {"galinheiro": "no galinheiro", "chiqueiro": "no chiqueiro", "mangueira": "na mangueira do celeiro"}[b.cercado]]

func _nome_livre(tipo: String) -> String:
	var usados := {}
	for x in lista:
		usados[x.nome] = true
	for n in Itens.BICHOS[tipo].nomes:
		if not usados.has(n):
			return n
	return "%s %d" % [Itens.BICHOS[tipo].nome, quantos(tipo) + 1]

## Cria o bicho no cercado. d: dados salvos (ou vazio para um bicho novo).
func _criar(tipo: String, nome: String, d: Dictionary) -> Dictionary:
	var info: Dictionary = Itens.BICHOS[tipo]
	var r: Array = ret_de(info.cercado)
	var o: Node3D = jogo._cena(jogo.CENAS_ANIMAIS[tipo])
	var pelagem := ""
	if PELAGENS.has(tipo):
		pelagem = str(d.get("pelagem", PELAGENS[tipo][quantos(tipo) % PELAGENS[tipo].size()]))
		pintar(o, tipo, pelagem)
	o.scale = Vector3.ONE * float(ESCALA.get(tipo, 1.0))
	add_child(o)
	var x := float(d.get("x", rng.randf_range(r[0], r[2])))
	var z := float(d.get("z", rng.randf_range(r[1], r[3])))
	var a := {"o": o, "type": tipo, "b": [r[0] - .8, r[1] - .8, r[2] + .8, r[3] + .6], "x": x, "z": z, "tx": x, "tz": z,
		"w": rng.randf_range(.5, 3), "ph": rng.randf() * 6, "face": rng.randf() * TAU, "isca": null,
		"pernas": jogo._pernas(o), "anim": o.find_child("AnimationPlayer", true, false), "bicho": true}
	o.position = Vector3(x, jogo.altura_chao(x, z), z)
	jogo.animais.append(a)
	var marca := Sprite3D.new()
	marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marca.pixel_size = .0038 if tipo == "galinha" else .005
	marca.no_depth_test = true
	marca.render_priority = 5
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.visible = false
	add_child(marca)
	var bicho := {"tipo": tipo, "nome": nome, "amizade": int(d.get("amizade", 0)), "comeu": bool(d.get("comeu", false)),
		"carinho": bool(d.get("carinho", false)), "pronto": int(d.get("pronto", 0)), "cont": int(d.get("cont", 0)),
		"a": a, "marca": marca, "pelagem": pelagem}
	lista.append(bicho)
	_atualizar_cocho(info.cercado)
	return bicho

## Quantos bichos cabem na construção do tipo (Itens.CAPACIDADE pelo nível). No celeiro
## vacas e ovelhas dividem as vagas.
func vagas(tipo: String) -> int:
	return capacidade(Itens.BICHOS[tipo].casa)

func capacidade(casa: String) -> int:
	var c: Array = Itens.CAPACIDADE.get(casa, [0])
	return int(c[clampi(jogo.obras.nivel(casa) - 1, 0, c.size() - 1)])

## Parte das vagas de cada tipo quando a construção é dividida (para o Liberar tudo).
func cota(tipo: String) -> int:
	var casa: String = Itens.BICHOS[tipo].casa
	var tipos: Array = Itens.BICHOS.keys().filter(func(t): return Itens.BICHOS[t].casa == casa)
	var i := tipos.find(tipo)
	var v := vagas(tipo)
	return v / tipos.size() + (1 if i < v % tipos.size() else 0)

func ret_de(c: String) -> Array:
	return rets.get(c, CERCADOS[c].ret)

## Construção ampliada: os bichos do cercado passam a andar na área nova.
func ampliar_cercado(c: String, r: Array) -> void:
	rets[c] = r
	for b in lista:
		if Itens.BICHOS[b.tipo].cercado == c and not b.a.get("pasto", false):
			b.a.b = [r[0] - .8, r[1] - .8, r[2] + .8, r[3] + .6]

## Vacas e ovelhas passam o dia no potreiro do campo do sul (fora do inverno, se o
## Juca deixou ligado na porteira do potreiro). Lá comem o pasto e não precisam de trato.
func potreiro_ativo() -> bool:
	return jogo.obras.campo_sul and potreiro_ligado and Calendario.estacao_idx(jogo.dia) != 2 and jogo.mapa.has("sul")

## De manhã: cada bicho vai para onde passa o dia (cercado ou potreiro).
func _soltar() -> void:
	var pot := potreiro_ativo()
	for b in lista:
		var a: Dictionary = b.a
		var pasta: bool = pot and Itens.BICHOS[b.tipo].cercado == "mangueira"
		if pasta == bool(a.get("pasto", false)):
			continue
		a.pasto = pasta
		var r: Array = jogo.mapa.sul.potreiro if pasta else ret_de(Itens.BICHOS[b.tipo].cercado)
		a.b = [r[0] - .4, r[1] - .4, r[2] + .4, r[3] + .4]
		a.x = rng.randf_range(r[0], r[2]); a.z = rng.randf_range(r[1], r[3])
		a.tx = a.x; a.tz = a.z
		a.o.position = Vector3(a.x, 0, a.z)

# ---------------------------------------------------------------- tratar
## Bicho na frente do Juca (vazio se nenhum perto).
func bicho_perto(x: float, z: float) -> Dictionary:
	var melhor := {}
	var dm := 9.0
	for b in lista:
		if not b.a.o.visible:
			continue
		var d := Vector2(b.a.x - x, b.a.z - z).length()
		if d < dm and d < (.7 if b.tipo == "galinha" else 1.05):
			dm = d
			melhor = b
	return melhor

## F perto de um bicho: pega o produto pronto, senão faz carinho.
func tratar(b: Dictionary) -> void:
	var info: Dictionary = Itens.BICHOS[b.tipo]
	var a: Dictionary = b.a
	# o bicho para e vira para o Juca
	a.w = 2.5
	a.tx = a.x; a.tz = a.z
	a.face = atan2(-(jogo.pl.z - a.z), jogo.pl.x - a.x)
	if int(b.pronto) > 0:
		var prod: String = info.produto
		if not jogo.cabe(prod):
			jogo.hud.aviso("A mochila está cheia.")
			return
		var n: int = b.pronto
		jogo._acao("colher", "Balde" if b.tipo == "vaca" else "", func():
			jogo.guardar(prod, n)
			b.pronto = 0
			b.marca.visible = false
			if b.tipo == "vaca" or b.tipo == "ovelha":
				jogo.cansar("tirar")
			jogo.hud.aviso("+%s de %s." % [Itens.plural(prod, n), b.nome]))
		return
	if not b.carinho:
		jogo._acao("interagir", "", func():
			b.carinho = true
			b.amizade = mini(int(Itens.AMIZADE.max), int(b.amizade) + int(Itens.AMIZADE.carinho))
			_soltar_coracao(a.o.position)
			jogo.hud.aviso("%s gostou do carinho." % b.nome))
		return
	jogo.hud.aviso(_situacao(b))

func coracoes(b: Dictionary) -> int:
	return int(b.amizade) / 200

func _situacao(b: Dictionary) -> String:
	var info: Dictionary = Itens.BICHOS[b.tipo]
	var t := "%s já ganhou carinho hoje. " % b.nome
	if int(cochos[info.cercado]) <= 0:
		t += "O cocho está vazio: sem trato, amanhã não tem %s." % Itens.nome(info.produto).to_lower()
	else:
		t += "Tem trato no cocho para esta noite."
	return t

## Texto da ficha (tecla E) quando o Juca está perto de um bicho: [nome, descrição, no jogo].
func ficha(b: Dictionary) -> Array:
	var info: Dictionary = Itens.BICHOS[b.tipo]
	var c := coracoes(b)
	var quem: String = info.nome.to_lower() + ((" " + str(b.pelagem)) if str(b.pelagem) != "" else "")
	var linhas: Array = ["%s, %s. Amizade: %d de 5 corações." % [b.nome, quem, c]]
	linhas.append("Já ganhou carinho hoje." if b.carinho else "Ainda não ganhou carinho hoje.")
	linhas.append("Tem trato no cocho." if int(cochos[info.cercado]) > 0 else "O cocho está vazio.")
	var a_cada: int = info.a_cada
	if a_cada > 1 and int(b.pronto) == 0:
		linhas.append("Dá %s a cada %d dias de trato." % [Itens.nome(info.produto).to_lower(), a_cada])
	var acao: String = info.acao + " (F)" if int(b.pronto) > 0 else ("Fazer carinho (F)" if not b.carinho else "Já cuidou hoje")
	return [b.nome, " ".join(linhas), acao]

# ---------------------------------------------------------------- dia e noite
## Virada do dia: quem tinha trato come; quem comeu pode dar produto; carinho zera.
## Devolve as linhas do resumo da manhã.
func nova_manha() -> Array:
	var linhas: Array = []
	if lista.is_empty():
		return linhas
	var com_fome: Array = []
	var prontos := {}
	for b in lista:
		var info: Dictionary = Itens.BICHOS[b.tipo]
		var c: String = info.cercado
		var pastou: bool = b.a.get("pasto", false)
		if pastou or int(cochos[c]) > 0:
			if not pastou:
				cochos[c] = int(cochos[c]) - 1
			b.amizade = mini(int(Itens.AMIZADE.max), int(b.amizade) + int(Itens.AMIZADE.comeu))
			b.cont = int(b.cont) + 1
			if int(b.cont) >= int(info.a_cada) and int(b.pronto) == 0:
				b.cont = 0
				# bicho bem tratado às vezes dá em dobro
				b.pronto = 2 if int(b.amizade) >= 700 and rng.randf() < .3 else 1
				prontos[info.produto] = int(prontos.get(info.produto, 0)) + int(b.pronto)
		else:
			b.amizade = maxi(0, int(b.amizade) + int(Itens.AMIZADE.fome))
			com_fome.append(b.nome)
		if not b.carinho:
			b.amizade = maxi(0, int(b.amizade) - 5)
		b.carinho = false
		b.marca.visible = int(b.pronto) > 0
	for c in CERCADOS:
		cochos[c] = 0   # o que sobrou no cocho estraga de noite
		_atualizar_cocho(c)
	if not prontos.is_empty():
		var p: Array = []
		for id in prontos:
			p.append(Itens.plural(id, int(prontos[id])))
		linhas.append("Os bichos deram %s. Vá buscar com F." % Itens.juntar(p))
	if not com_fome.is_empty():
		linhas.append("%s %s sem trato e não %s nada." % [Itens.juntar(com_fome), "ficou" if com_fome.size() == 1 else "ficaram", "deu" if com_fome.size() == 1 else "deram"])
	return linhas

func _process(_dt: float) -> void:
	if jogo == null:
		return
	for c in CERCADOS:
		if not ativos.has(c) and jogo.obras.feitos.has(CERCADOS[c].casa):
			_ativar_cocho(c)
	var h: float = fmod(jogo.clock_m / 60.0, 24.0)
	var fora := h >= HORA_SOLTA and h < HORA_RECOLHE
	if fora and not _fora_antes:
		_soltar()
	_fora_antes = fora
	for b in lista:
		var a: Dictionary = b.a
		var abrigado: bool = a.get("abrigado", false)   # dormindo lá dentro com o Juca (interiores.gd)
		a.o.visible = fora or abrigado
		var m: Sprite3D = b.marca
		if m.texture == null:
			m.texture = jogo.hud.icone(Itens.BICHOS[b.tipo].produto)
		m.visible = (fora or abrigado) and int(b.pronto) > 0
		if m.visible:
			var alto: float = ALTO_MARCA.get(b.tipo, 1.2)
			m.position = Vector3(a.x, a.o.position.y + alto + sin(jogo.tm * 3 + a.ph) * .06, a.z)

# ---------------------------------------------------------------- coração do carinho
func _soltar_coracao(p: Vector3) -> void:
	var s := Sprite3D.new()
	s.texture = coracao
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.pixel_size = .012
	s.no_depth_test = true
	s.render_priority = 6
	s.shaded = false
	s.position = p + Vector3(0, 1.0, 0)
	add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "position:y", p.y + 1.9, 1.1).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 1.1).set_delay(.4)
	tw.tween_callback(s.queue_free)

func _textura_coracao() -> Texture2D:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n:
			var x := (i + .5) / n * 2.6 - 1.3
			var y := 1.25 - (j + .5) / n * 2.6
			var f := pow(x * x + y * y - 1.0, 3) - x * x * y * y * y
			if f <= 0:
				var borda := f > -.06
				img.set_pixel(i, j, Color("#7a1f2a") if borda else Color("#e8566a"))
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- salvar
func coletar() -> Dictionary:
	var l: Array = []
	for b in lista:
		var p: Array = b.a.get("fora", [b.a.x, b.a.z])   # dormindo lá dentro: salva onde estava
		l.append({"tipo": b.tipo, "nome": b.nome, "pelagem": b.pelagem, "amizade": int(b.amizade), "carinho": b.carinho,
			"pronto": int(b.pronto), "cont": int(b.cont), "x": snappedf(float(p[0]), .01), "z": snappedf(float(p[1]), .01)})
	return {"lista": l, "cochos": cochos.duplicate()}

func restaurar(d: Dictionary) -> void:
	for x in d.get("lista", []):
		if Itens.BICHOS.has(str(x.tipo)):
			_criar(str(x.tipo), str(x.nome), x)
	var c: Dictionary = d.get("cochos", {})
	for k in c:
		if cochos.has(k):
			cochos[k] = int(c[k])
	for k in CERCADOS:
		_atualizar_cocho(k)
