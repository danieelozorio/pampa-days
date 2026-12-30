class_name Ervateira
extends Node3D
## Do Erval ao Chimarrão: o coração da ervateira. Junta os módulos da pasta (produção, marca, encomendas, missões,
## painel, sala, festival, chimarrão), cuida da construção no mapa (tapera do avô e três níveis), da reputação e do
## que se vê do lado de fora quando ela trabalha. main.gd só chama os ganchos daqui; o save entra por coletar/restaurar.
## Guia do que existe e de onde mexer: projeto/ERVATEIRA.md. Testes: ferramentas/teste_ervateira.gd.

const LUZES := preload("res://scripts/graficos/luzes.gd")
const PARTICULAS := preload("res://scripts/graficos/particulas.gd")

const LOCAL := Vector3(52.2, 0, 24.4)
const PATIO := [49.3, 17.3, 54.95, 29.5]
## Colisão, esconderijos e zona de cada nível (0 = a tapera do avô), no formato de obras.GEOMETRIA.
const PLANTA := [
	{"livre": [PATIO], "solido": [[50.0, 21.9, 54.4, 25.7]], "esconder": [PATIO]},
	{"livre": [PATIO], "solido": [[49.9, 21.2, 54.5, 24.5], [52.9, 24.7, 54.5, 25.3], [52.9, 26.1, 54.6, 27.8], [50.0, 26.2, 51.3, 26.8]], "esconder": [PATIO]},
	{"livre": [PATIO], "solido": [[49.7, 20.9, 54.7, 25.9], [53.0, 26.8, 54.5, 27.4], [49.8, 27.4, 51.2, 27.9], [52.4, 27.5, 54.2, 28.4]], "esconder": [PATIO]},
	{"livre": [PATIO], "solido": [[49.5, 20.8, 54.9, 26.3], [52.9, 26.4, 54.8, 27.4], [52.8, 27.6, 54.6, 28.6], [49.5, 26.5, 50.3, 28.0], [51.8, 27.2, 52.8, 28.0]], "esconder": [PATIO]},
]
## Área que fica transparente quando o Juca passa atrás: [x, z, largura, fundo, altura].
const PREDIO := [[50.0, 21.9, 4.4, 4.0, 1.8], [49.9, 21.2, 4.6, 3.3, 3.9], [49.7, 20.9, 5.0, 5.0, 5.0], [49.5, 20.8, 5.4, 5.4, 6.4]]
const ZONA := {"nome": "Velho barbaquá", "ret": [49.4, 19.5, 5.4, 9.2],
	"descricao": "A tapera onde o avô sapecava a erva da família. O forno caiu e o mato tomou conta, mas os tijolos do barbaquá ainda estão ali.",
	"no_jogo": "Ouvir a Dona Iara, na Mata da Cascata, sobre o barbaquá"}
const NOMES_NIVEL := ["", "Barbaquá do avô", "Pequena ervateira", "Ervateira regional"]
const DESCRICAO := ["", "O barbaquá do avô aceso de novo: forno, pilão e bancada debaixo do alpendre.",
	"A pequena ervateira da família, com moinho de pedra e a marca na fachada.",
	"A ervateira regional: dois andares, torre de secagem, esteiras e expedição para o Rio Grande inteiro."]
## Por nível: chaminé, lampiões [x, y, z] e onde a pilha de produto pronto aparece no pátio.
const CHAMINE := [Vector3.ZERO, Vector3(53.75, 4.35, 22.05), Vector3(53.95, 5.95, 21.95), Vector3(53.9, 7.95, 21.8)]
const PILHA := [[], [[50.3, 25.1], [50.35, 25.55]], [[54.45, 26.35], [54.4, 27.0], [49.95, 28.4], [50.6, 28.45]], [[52.4, 26.75], [52.45, 28.4], [53.0, 28.95], [53.6, 29.0]]]

const REPUTACAO := ["Aprendiz de erveiro", "Pequeno produtor", "Erveiro conhecido", "Mestre erveiro", "Orgulho do Pampa"]
const REP_PONTOS := [0, 60, 180, 400, 800]
const REP_ABRE := ["Vender e trocar com os vizinhos.",
	"Erva com marcela, encomendas do CTG e mais símbolos para a marca.",
	"Erva premium (na ervateira regional), pacote de juta e contratos semanais.",
	"Compradores da fronteira e a cuia de prata na loja de decoração.",
	"O letreiro dourado e os melhores preços: 10% a mais nas encomendas."]

var jogo: Node
var producao := ProducaoErva.new()
var marca: Node
var encomendas := EncomendasErva.new()
var missoes := MissoesErva.new()
var chimarrao := Chimarrao.new()
var painel: Node
var festival: Node
var sala: RefCounted
var rep := 0.0
var vendidos := {}          # id base -> unidades vendidas
var vitrine := {}           # variedade -> pacotes na prateleira dos produtores do bolicho da Vila
var trofeus := {}           # ano do festival -> 1 bronze, 2 prata, 3 ouro
var _no: Node3D
var _vida: Node3D           # fumaça, lampiões, letreiro e pilhas do pátio (refeito a cada nível)
var _fumacas: Array = []
var _brasa: OmniLight3D
var _t := 0.0
var _pilha_feita := -1
var _pronto := false

# ---------------------------------------------------------------- montar
## Antes das obras: elas guardam a colisão do sítio com a tapera já marcada.
func montar_predio(j: Node) -> void:
	jogo = j
	_no = Node3D.new()
	_no.name = "Ervateira"
	jogo.mundo.get_node("Construcoes").add_child(_no)
	var modelo := (load("res://assets/modelos/sitio/ervateira.glb") as PackedScene).instantiate() as Node3D
	modelo.name = "Modelo"
	modelo.position = LOCAL
	modelo.set_meta("predio", jogo.predios.size())
	_no.add_child(modelo)
	var p: Array = PREDIO[0]
	jogo.predios.append({"x": p[0], "z": p[1], "w": p[2], "d": p[3], "h": p[4], "mats": [], "fade": 1.0})
	jogo.marcar_livre(PATIO[0], PATIO[1], PATIO[2], PATIO[3])
	for r in PLANTA[0].solido:
		jogo.marcar_solido(r[0], r[1], r[2], r[3])
	jogo.mapa.zones.append(ZONA.duplicate(true))

func iniciar(j: Node) -> void:
	jogo = j
	producao.jogo = j
	producao.dona = self
	encomendas.jogo = j
	encomendas.dona = self
	missoes.jogo = j
	missoes.dona = self
	chimarrao.jogo = j
	chimarrao.dona = self
	marca = MarcaErva.new()
	marca.name = "Marca"
	add_child(marca)
	marca.iniciar(j, self)
	painel = PainelErvateira.new()
	painel.name = "PainelErvateira"
	add_child(painel)
	painel.iniciar(j, self)
	festival = FestivalChimarrao.new()
	festival.name = "FestivalChimarrao"
	add_child(festival)
	festival.iniciar(j, self)
	jogo.obras.esconder_instancias([PATIO])
	jogo.registrar_predio(_no.get_node("Modelo"))
	_chao_de_terra()
	_pronto = true
	refazer_fora()

## Terra batida no pátio e o caminho até a estrada da lavoura.
func _chao_de_terra() -> void:
	var im := Image.create_empty(64, 96, false, Image.FORMAT_RGBA8)
	var r := FastNoiseLite.new()
	r.seed = 9
	r.frequency = .09
	for y in 96:
		for x in 64:
			var u := absf(x / 63.0 - .5) * 2.0
			var v := absf(y / 95.0 - .5) * 2.0
			var a := 1.0 - smoothstep(.55, 1.0, maxf(u, v) + r.get_noise_2d(x, y) * .35)
			var c := Color("#8a6a48").lerp(Color("#a98a62"), clampf(.5 + r.get_noise_2d(x * 2.0 + 300.0, y * 2.0) * .9, 0, 1))
			im.set_pixel(x, y, Color(c, a * .92))
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.render_priority = -1
	var mi := MeshInstance3D.new()
	mi.name = "PatioErvateira"
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 9.6)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(52.1, jogo.altura_chao(52.1, 25.0) + .025, 25.1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## 0 = ainda é a tapera.
func nivel() -> int:
	return jogo.obras.nivel("ervateira") if jogo.obras.feitos.has("ervateira") else 0

func liberada() -> bool:
	return missoes.comecou("barbaqua") or jogo.obras.feitos.has("ervateira")

## Nível 1, chamado por obras.ampliar.
func levantar() -> void:
	jogo.obras.feitos["ervateira"] = true
	jogo.obras.niveis["ervateira"] = 1
	jogo.obras._trocar_modelo("Ervateira", jogo.obras.modelo_glb("ervateira", 1))
	jogo.obras._aplicar_colisao(PLANTA[1])
	mudou_de_nivel()

func mudou_de_nivel() -> void:
	var n := nivel()
	var p: Array = PREDIO[n]
	var pr: Dictionary = jogo.predios[int(_no.get_node("Modelo").get_meta("predio"))]
	pr.x = p[0]; pr.z = p[1]; pr.w = p[2]; pr.d = p[3]; pr.h = p[4]
	for z in jogo.mapa.zones:
		if z.nome in [ZONA.nome, "Ervateira"]:
			z.nome = "Ervateira"
			z.descricao = DESCRICAO[n]
			z.no_jogo = "Entrar pela porta (F) e tocar a produção"
	jogo.obras._desencalhar()
	refazer_fora()
	if n >= 3:
		producao.automatico = true
	missoes.conferir()

# ---------------------------------------------------------------- lado de fora
func refazer_fora() -> void:
	if not _pronto:
		return
	if _vida != null:
		_vida.queue_free()
	_vida = Node3D.new()
	_vida.name = "VidaErvateira"
	add_child(_vida)
	_fumacas.clear()
	_brasa = null
	_pilha_feita = -1
	var n := nivel()
	if n == 0:
		return
	var f := PARTICULAS.chamine()
	f.position = CHAMINE[n]
	f.scale = Vector3.ONE * [1.0, 1.0, 1.3, 1.7][n]
	_vida.add_child(f)
	_fumacas.append([f, ["sapeco", "secagem"]])
	if n == 1:
		# o barbaquá do pátio: brasa na boca e fumaça da secagem
		var b := PARTICULAS.chamine()
		b.position = Vector3(53.75, 1.7, 26.9)
		b.scale = Vector3.ONE * .8
		_vida.add_child(b)
		_fumacas.append([b, ["secagem"]])
		_brasa = LUZES.criar("fogueira", Vector3(53.75, .7, 28.1), {"energia": 5.0, "alcance": 4.0, "dia": 1.4})
		_vida.add_child(_brasa)
	else:
		_brasa = LUZES.criar("fogueira", Vector3(51.25, 1.2, [0, 0, 26.6, 26.9][n]), {"energia": 3.4, "alcance": 4.5, "dia": .3})
		_vida.add_child(_brasa)
	for q in [[], [Vector3(51.85, 1.62, 24.75)], [Vector3(50.05, 1.95, 26.25), Vector3(52.55, 1.95, 26.25)], [Vector3(50.05, 3.0, 26.75), Vector3(54.35, 3.0, 26.75)]][n]:
		var l := LUZES.criar("lampiao", q, {"energia": 2.2, "alcance": 7.0})
		_vida.add_child(l)
	if n >= 2:
		_vida.add_child(marca.letreiro(n))

func _reflete_fora() -> void:
	for f in _fumacas:
		(f[0] as Node3D).visible = (f[1] as Array).any(func(e): return producao.rodando(e))
	if _brasa != null:
		_brasa.light_color = Color("#ff9a4a")
		_brasa.set_meta("acesa", producao.rodando("secagem") or producao.rodando("sapeco"))
	var n := nivel()
	if n == 0:
		return
	var prontas := 0
	for id in producao.estoque:
		if ItensErva.pronta(id):
			prontas += int(producao.estoque[id].n)
	var quer := mini((PILHA[n] as Array).size(), int(ceil(prontas / float([1, 8, 20, 40][n]))))
	if quer == _pilha_feita:
		return
	_pilha_feita = quer
	for c in _vida.get_children():
		if c.has_meta("pilha"):
			c.queue_free()
	for k in quer:
		var mi := MeshInstance3D.new()
		mi.mesh = jogo.lugares._malha_glb("erv_saco" if k % 2 == 0 or n == 1 else "erv_caixa")
		mi.position = Vector3(PILHA[n][k][0], 0, PILHA[n][k][1])
		mi.rotation.y = k * 1.3
		mi.set_meta("pilha", true)
		_vida.add_child(mi)

# ---------------------------------------------------------------- todo quadro
func atualizar(dt: float) -> void:
	if sala != null and jogo.interiores.dentro == "ervateira":
		sala.atualizar(dt)
	_t += dt
	if _t < .4:
		return
	_t = 0.0
	conferir()
	_reflete_fora()
	missoes.conferir()

func conferir() -> void:
	var prontos: Array = producao.conferir()
	if prontos.is_empty():
		return
	var p: Array = []
	for l in prontos:
		p.append("%d de %s" % [int(l.n), ItensErva.nome(l.id_sai).to_lower()])
	jogo.hud.aviso("Na ervateira ficou pronto: %s." % Itens.juntar(p.slice(0, 3)))
	missoes.conferir()
	painel.refrescar()

# ---------------------------------------------------------------- o dia vira
func antes_da_manha() -> void:
	producao.anotar_dia()
	# o que está na caixa foi vendido agora
	for id in jogo.caixa:
		vendeu(str(id), int(jogo.caixa[id]))

func nova_manha() -> Array:
	var linhas: Array = []
	var prontos: Array = producao.conferir()
	if not prontos.is_empty():
		var soma := {}
		for l in prontos:
			soma[l.id_sai] = int(soma.get(l.id_sai, 0)) + int(l.n)
		var p: Array = []
		for id in soma:
			p.append("%d de %s" % [soma[id], ItensErva.nome(id).to_lower()])
		linhas.append("A ervateira trabalhou de noite: %s." % Itens.juntar(p))
	linhas.append_array(encomendas.nova_manha())
	for v in vitrine.keys():
		vitrine[v] = int(vitrine[v]) - 1
		if vitrine[v] <= 0:
			vitrine.erase(v)
	chimarrao.nova_manha()
	return linhas

# ---------------------------------------------------------------- reputação
func reputacao_nivel() -> int:
	var n := 1
	for i in REP_PONTOS.size():
		if rep >= float(REP_PONTOS[i]):
			n = i + 1
	return n

func nome_reputacao(n := 0) -> String:
	return REPUTACAO[clampi((n if n > 0 else reputacao_nivel()) - 1, 0, 4)]

func ganhar_rep(p: float) -> void:
	var antes := reputacao_nivel()
	rep = clampf(rep + p, 0.0, 2000.0)
	var agora := reputacao_nivel()
	if agora > antes:
		jogo.hud.aviso("Reputação nova: %s! %s" % [nome_reputacao(), REP_ABRE[agora - 1]])
		Som.tocar("comemorar")
		if agora >= 4 and antes < 4:
			jogo.decoracao.tem["cuia_prata"] = maxi(1, int(jogo.decoracao.tem.get("cuia_prata", 0)))
		marca.mudou()

## Venda de erva (caixa de remessa, lojas da vila ou encomenda): conta para as missões e dá um pouco de fama.
func vendeu(id: String, n: int) -> void:
	if not ItensErva.pronta(id) or n <= 0:
		return
	var b := ItensErva.base(id)
	vendidos[b] = int(vendidos.get(b, 0)) + n
	var por_um: float = .08 * ItensErva.qualidade(id) * (1.5 if Itens.ITENS[id].has("pacote") else 1.0)
	ganhar_rep(minf(12.0, por_um * n))
	missoes.conferir()

## Pacote vendido no bolicho vai para a prateleira dos produtores; os fregueses levam alguns por dia.
const VITRINE_CABE := 15
func abasteceu(id: String, n: int) -> void:
	if not ItensErva.pronta(id) or not Itens.ITENS[id].has("pacote"):
		return
	var v := ItensErva.variedade(id)
	vitrine[v] = mini(VITRINE_CABE, int(vitrine.get(v, 0)) + n)

func total_vendido() -> int:
	var t := 0
	for id in vendidos:
		t += int(vendidos[id])
	return t

# ---------------------------------------------------------------- ganchos do main
## F na zona da tapera, antes de a obra estar liberada. true se respondeu.
func usar_fora(zona: String) -> bool:
	if zona != ZONA.nome or liberada():
		return false
	jogo.hud.aviso("Aqui o avô sapecava a erva da família. A Dona Iara, lá na Mata da Cascata, trabalhou com ele: vale uma prosa."
		if not missoes.feitas.has("conselho") else missoes.dica())
	return true

## Tesoura de poda: poda os pés prontos em volta (3 × 3). Cada pé dá 2 ramos frescos e rebrota.
const RAMOS_POR_PE := 2
func podar(q: Vector2i) -> void:
	var prontos: Array = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var v := q + Vector2i(dx, dz)
			if jogo.roca.pronta(v) and jogo.roca.plantas[v].cultura == "erva_mate":
				prontos.append(v)
	if prontos.is_empty():
		jogo.hud.aviso("A tesoura de poda é para a erva-mate no ponto: com o pé fechado e escuro." if not jogo.roca.tem_planta(q) else jogo._estado_planta(q))
		return
	if not jogo.cabe("ramo_erva"):
		jogo.hud.aviso("A mochila está cheia.")
		return
	jogo._acao("cortando", "TesouraPoda", func():
		var n := 0
		var soma := 0.0
		for v in prontos:
			soma += producao.podou(v, RAMOS_POR_PE)
			jogo.roca.colher(v)
			jogo.graficos.modulos.particulas.efeito("folhinha", Vector3(v.x + .5, jogo.altura_chao(v.x + .5, v.y + .5) + .7, v.y + .5), {"n": 1.4, "area": .4})
			n += RAMOS_POR_PE
		jogo.guardar("ramo_erva", n)
		jogo.cansar("podar")
		missoes.podou(prontos.size())
		var extra := ""
		if prontos.size() >= 5:   # os galhos grossos da poda viram lenha miúda para o forno
			jogo.guardar("lenha", 1)
			extra = " e 1 feixe de galhos para o forno"
		var est := ItensErva.estrelas(soma / prontos.size())
		jogo.hud.aviso("Podou %d pé%s: +%s%s. Folha %s." % [prontos.size(), "" if prontos.size() == 1 else "s", Itens.plural("ramo_erva", n), extra, String(ItensErva.Q_NOMES[est - 1]).to_lower()]), 1.7)

func abrir_painel(aba := "") -> void:
	conferir()
	painel.abrir(aba)

## atividades.fazer("erv:<coisa>") cai aqui (coisas da sala).
func fazer(ac: String) -> bool:
	if ac == "cuia":
		chimarrao.escolher()
	elif ac == "vitrine":
		var n := 0
		for v in vitrine:
			n += int(vitrine[v])
		jogo.hud.aviso("A prateleira dos produtores está vazia. O Ataliba expõe aqui os pacotes de erva que tu venderes para ele." if n == 0 else
			"%d pacote%s da %s na prateleira do bolicho. Os fregueses levam um de cada por dia." % [n, "" if n == 1 else "s", str(marca.dados.nome)])
	elif ac == "trofeus":
		jogo.hud.aviso("A prateleira dos troféus ainda espera o Festival do Chimarrão." if trofeus.is_empty() else "Os troféus do Festival do Chimarrão, polidos todo sábado.")
	else:
		abrir_painel(ac)
	return true

# ---------------------------------------------------------------- liberar tudo e save
func liberar() -> Array:
	var feito: Array = []
	if missoes.liberar():
		feito.append("missões da erva")
	if rep < REP_PONTOS[4]:
		rep = REP_PONTOS[4]
		feito.append("reputação de erveiro")
	return feito

## Depois de as obras do menu "Liberar tudo" subirem os níveis: material para experimentar cada etapa.
func liberar_estoque() -> Array:
	if producao.estoque.size() > 0 or nivel() == 0:
		return []
	producao.por("ramo_erva", 60, 62.0)
	producao.por("erva", 30, 70.0)
	producao.por("marcela", 12, 60.0)
	producao.por("cancheada", 24, 72.0)
	for v in ItensErva.ORDEM:
		producao.por("erva_%s_q4" % v, 8, 80.0)
		producao.por("pac_%s_q4" % v, 6, 80.0)
	jogo.materiais["embalagem"] = maxi(50, int(jogo.materiais.get("embalagem", 0)))
	jogo.materiais["lenha"] = maxi(30, int(jogo.materiais.get("lenha", 0)))
	trofeus["1"] = 3
	encomendas.sortear()
	if not marca.dados.criada:
		marca.dados.criada = true
		marca.mudou()
	return ["estoque da ervateira"]

func coletar() -> Dictionary:
	return {"nivel": nivel(), "producao": producao.coletar(), "marca": marca.coletar(), "encomendas": encomendas.coletar(), "missoes": missoes.coletar(),
		"chimarrao": chimarrao.coletar(), "rep": rep, "vendidos": vendidos, "vitrine": vitrine, "trofeus": trofeus, "festival": festival.coletar()}

## Save antigo chega aqui com {}: tudo no padrão (tapera fechada, missão 1 por começar).
func restaurar(d: Dictionary) -> void:
	var n = d.get("nivel", 0)
	if (n is int or n is float) and int(n) >= 1 and nivel() == 0:
		levantar()
	producao.restaurar(d.get("producao", {}) if d.get("producao") is Dictionary else {})
	marca.restaurar(d.get("marca", {}) if d.get("marca") is Dictionary else {})
	missoes.restaurar(d.get("missoes", {}) if d.get("missoes") is Dictionary else {})
	encomendas.restaurar(d.get("encomendas", {}) if d.get("encomendas") is Dictionary else {})
	chimarrao.restaurar(d.get("chimarrao", {}) if d.get("chimarrao") is Dictionary else {})
	festival.restaurar(d.get("festival", {}) if d.get("festival") is Dictionary else {})
	var r = d.get("rep", 0.0)
	rep = clampf(float(r), 0.0, 2000.0) if (r is int or r is float) else 0.0
	vendidos = {}
	trofeus = {}
	vitrine = {}
	for par in [["vendidos", vendidos], ["trofeus", trofeus], ["vitrine", vitrine]]:
		var x = d.get(par[0])
		if x is Dictionary:
			for k in x:
				if x[k] is int or x[k] is float:
					par[1][str(k)] = int(x[k])
	refazer_fora()

# ---------------------------------------------------------------- cenário do festival (festa_cena._central chama)
## Palco de premiação, cuia gigante, bancas com os pacotes da marca, sacos, térmicas e a mesa da exposição de cuias.
func cenario_festival(fc: Node, no: Node3D, o: Vector2) -> void:
	var c := FestivalChimarrao.PALCO
	fc._peca(no, o, "erv_palco", c.x, c.y, 0.0)
	fc._peca(no, o, "erv_cuia_festa", 44.8, 27.0, 0.0)
	for b in [["erv_barraca_a", 32.0, 27.2], ["erv_barraca_b", 35.0, 26.4], ["erv_barraca_a", 45.4, 37.2], ["erv_barraca_b", 29.0, 38.6]]:
		fc._peca(no, o, b[0], b[1], b[2], 0.0)
	for s in [["erv_saco_aberto", 33.5, 27.7], ["erv_saco", 33.9, 26.9], ["erv_saco_aberto", 36.6, 26.9], ["erv_saco", 43.9, 37.6], ["erv_caixa", 27.4, 39.0], ["erv_saco_aberto", 30.4, 38.9], ["erv_lenha", 36.4, 30.0]]:
		fc._peca(no, o, s[0], s[1], s[2], float(s[1]) * 1.7)
	# exposição: mesa com térmicas e troféus
	fc._peca(no, o, "mesa_campo", 41.9, 27.4, 0.0)
	var y: float = jogo.lugares.altura(o.x + 41.9, o.y + 27.4)
	for k in 5:
		var mi := MeshInstance3D.new()
		mi.mesh = jogo.lugares._malha_glb(["erv_termica", "erv_trofeu_1", "erv_trofeu_3", "erv_trofeu_2", "erv_termica"][k])
		mi.position = Vector3(41.2 + k * .35, y + .78, 27.4)
		mi.scale = Vector3.ONE * .8
		no.add_child(mi)
	# a banca da casa: os pacotes e o letreiro da marca
	var vs: Array = ItensErva.ORDEM
	for k in 6:
		var p: MeshInstance3D = marca.pacote(vs[k])
		p.scale = Vector3.ONE * .42
		p.position = Vector3(31.25 + k * .3, jogo.lugares.altura(o.x + 32.0, o.y + 27.2) + .95, 27.35)
		no.add_child(p)
	var pl: MeshInstance3D = marca.letreiro(2)
	pl.position = Vector3(32.0, jogo.lugares.altura(o.x + 32.0, o.y + 27.2) + .6, 27.6)
	no.add_child(pl)
