class_name SalaErvateira
extends RefCounted
## A ervateira por dentro, nos três níveis, no formato de interiores.SALAS. interiores.gd monta (montar) e a
## ervateira.gd chama atualizar(dt) enquanto o Juca está lá: máquina com lote anda, máquina parada fica parada, e as
## prateleiras e os sacos mostram o estoque de verdade. Peças: blender/scripts/lugares/ervateira.py (erv_*).

const PORTA_TXT := "A porta que dá para o pátio."
const LUZES := preload("res://scripts/graficos/luzes.gd")
const PARTICULAS := preload("res://scripts/graficos/particulas.gd")
const DADOS := {
	"nome": "Barbaquá do avô", "w": 10.4, "d": 6.0, "porta": [4.7, 5.7], "origem": Vector2(330.0, 20.0), "zoom": 1.25,
	"fora": Vector2(51.1, 25.2), "fora_n2": Vector2(51.25, 26.6), "fora_n3": Vector2(51.15, 26.95), "obra": "ervateira",
	"solido": [[.2, 0, 2.1, 1.75], [2.6, 0, 4.7, 1.85], [5.0, .3, 6.0, 1.2], [6.3, .3, 7.3, 1.2], [8.1, 0, 10.2, .95], [.1, 3.6, 1.0, 5.4], [9.3, 3.4, 10.3, 4.8]],
	"coisas": [
		["Forno do sapeco", 1.15, 1.7, .9, "O tacho do avô em cima do fogo de lenha. É ligeiro: uma hora e a folha está no ponto.", "Sapecar os ramos (F)", [.3, .3, 2.0, 1.75], "erv:lote_sapeco"],
		["Barbaquá", 3.65, 1.8, .9, "A grade em arco onde a erva seca sem pressa, por cima do calor.", "Secar a erva (F)", [2.7, .3, 4.6, 1.85], "erv:lote_secagem"],
		["Pilão de canchear", 5.5, 1.2, .8, "Pilão de guajuvira. A erva seca entra folha e sai cancheada.", "Canchear (F)", [5.0, .3, 6.0, 1.2], "erv:lote_cancheamento"],
		["Pilão de moer", 6.8, 1.2, .8, "O mesmo braço, mais paciência: aqui sai a moagem tradicional.", "Moer (F)", [6.3, .3, 7.3, 1.2], "erv:lote_moagem"],
		["Bancada do mate", 9.15, .95, .8, "A térmica, a cuia e as ervas da casa.", "Escolher a erva da cuia (F)", [8.1, 0, 10.2, .95], "erv:cuia"],
		["Quadro da ervateira", 7.75, .6, .8, "Lotes, estoque, receitas, encomendas e reputação: está tudo no quadro.", "Abrir o quadro (F)", [7.4, 0, 8.1, .5], "erv:producao"],
		["Depósito", .6, 4.5, .9, "Onde ficam os ramos e a erva pronta.", "Guardar e retirar (F)", [.1, 3.6, 1.0, 5.4], "erv:estoque"],
		["Lenha do forno", 9.8, 4.1, .9, "Lenha de poda, seca, para o fogo não parar.", "Ver as máquinas (F)", [9.3, 3.4, 10.3, 4.8], "erv:maquinas"],
		["Porta", 5.2, 5.8, .7, PORTA_TXT, "Sair"],
	],
	"descricao": "Cheiro de fumaça boa e folha verde. O forno, o barbaquá e os pilões do avô, limpos e de volta ao trabalho.",
	"no_jogo": "Tocar a produção, guardar a erva e escolher o mate",
	"n2": {
		"nome": "Pequena ervateira", "w": 14.6, "d": 6.8, "porta": [6.7, 7.7], "zoom": 1.08,
		"solido": [[.3, 0, 3.0, 1.8], [3.2, 0, 6.0, 1.9], [6.2, 0, 9.0, 1.4], [9.4, 0, 10.7, 2.3], [12.3, 0, 14.6, .7], [1.9, 3.5, 4.1, 4.5], [9.6, 3.5, 11.8, 4.5], [.1, 4.9, 1.1, 6.6], [13.4, 4.2, 14.5, 5.8]],
		"coisas": [
			["Forno do sapeco", 1.65, 1.8, .8, "O tambor gira em cima do fogo e a folha não queima mais.", "Sapecar os ramos (F)", [.4, .3, 2.9, 1.8], "erv:lote_sapeco"],
			["Carijo", 4.6, 1.9, .8, "O carijo grande, com exaustor: seca mais erva, com menos fumaça.", "Secar a erva (F)", [3.3, .3, 5.9, 1.9], "erv:lote_secagem"],
			["Soque", 7.6, 1.4, .8, "Cinco hastes de madeira batendo no cocho, uma depois da outra.", "Canchear (F)", [6.3, .3, 8.9, 1.4], "erv:lote_cancheamento"],
			["Moinho de pedra", 10.05, 2.3, .8, "Duas mós que o Germano afinou. Perto, a erva sai fina; longe, sai grossa.", "Moer (F)", [9.4, .3, 10.7, 2.3], "erv:lote_moagem"],
			["Quadro da ervateira", 11.5, .5, .8, "Lotes, estoque, receitas, marca, encomendas e reputação.", "Abrir o quadro (F)", [10.9, 0, 12.2, .5], "erv:producao"],
			["Prateleira da marca", 13.4, .7, .8, "Os pacotes prontos, virados para a frente, como a avó gosta.", "Minha marca (F)", [12.4, 0, 14.5, .7], "erv:marca"],
			["Bancada de mistura", 3.0, 4.5, .8, "Marcela, funcho e o segredo de cada casa.", "Misturar (F)", [2.0, 3.5, 4.0, 4.5], "erv:lote_mistura"],
			["Mesa de embalar", 10.7, 4.5, .8, "Papel, balança e barbante.", "Empacotar (F)", [9.7, 3.5, 11.7, 4.5], "erv:lote_embalagem"],
			["Depósito", .6, 5.7, .8, "Onde ficam os ramos e a erva pronta.", "Guardar e retirar (F)", [.1, 4.9, 1.1, 6.6], "erv:estoque"],
			["Mesa do mate", 13.9, 5.0, .9, "A térmica, a cuia e a prateleirinha dos troféus.", "Escolher a erva da cuia (F)", [13.4, 4.2, 14.5, 5.8], "erv:cuia"],
			["Porta", 7.2, 6.6, .7, PORTA_TXT, "Sair"],
		],
		"descricao": "O tambor, o soque e o moinho de pedra. Na prateleira, os pacotes com o nome da família.",
	},
	"n3": {
		"nome": "Ervateira regional", "w": 17.0, "d": 8.0, "porta": [8.0, 9.0], "zoom": .96,
		"solido": [[.3, 0, 3.0, 1.8], [3.3, 0, 6.8, 1.8], [7.1, 0, 9.9, 1.4], [10.3, 0, 11.6, 2.3], [13.4, 0, 16.9, .7], [2.0, 3.9, 4.2, 4.9], [9.9, 3.9, 12.1, 4.9], [12.3, 3.9, 15.5, 4.9],
			[.1, 5.6, 1.3, 7.7], [5.1, 3.9, 6.8, 4.8], [15.8, 5.7, 16.9, 7.4], [12.2, 6.6, 14.6, 7.7]],
		"coisas": [
			["Forno do sapeco", 1.65, 1.8, .8, "Tambor de ferro, fogo regulado e a primeira esteira esperando.", "Sapecar os ramos (F)", [.4, .3, 2.9, 1.8], "erv:lote_sapeco"],
			["Secador de esteira", 5.05, 1.8, .8, "Três andares de bandeja e um termômetro. O calor do barbaquá, sem a noite em claro.", "Secar a erva (F)", [3.4, .3, 6.7, 1.8], "erv:lote_secagem"],
			["Soque a polia", 8.5, 1.4, .8, "As cinco hastes, agora na força da polia.", "Canchear (F)", [7.2, .3, 9.8, 1.4], "erv:lote_cancheamento"],
			["Moinho de pedra", 10.95, 2.3, .8, "As mós do nível antigo, que não se troca o que é bom.", "Moer (F)", [10.3, .3, 11.6, 2.3], "erv:lote_moagem"],
			["Quadro da ervateira", 12.5, .5, .8, "Lotes, estoque, receitas, marca, encomendas e reputação.", "Abrir o quadro (F)", [11.8, 0, 13.2, .5], "erv:producao"],
			["Prateleira da marca", 15.1, .7, .9, "Pacote por pacote, a linha inteira da casa.", "Minha marca (F)", [13.5, 0, 16.8, .7], "erv:marca"],
			["Bancada de mistura", 3.1, 4.9, .8, "Aqui nasce a premium: metade medida, metade nariz.", "Misturar (F)", [2.1, 3.9, 4.1, 4.9], "erv:lote_mistura"],
			["Linha de embalagem", 12.6, 4.9, .9, "O pacote sai da mesa, anda na esteira e cai na caixa.", "Empacotar (F)", [10.0, 3.9, 15.4, 4.9], "erv:lote_embalagem"],
			["Escritório", 5.95, 4.8, .8, "O livro-caixa, as cartas dos compradores e um retrato do Olavo.", "Encomendas e contratos (F)", [5.2, 3.9, 6.7, 4.8], "erv:encomendas"],
			["Depósito", .7, 6.7, .9, "Onde ficam os ramos e a erva pronta.", "Guardar e retirar (F)", [.1, 5.6, 1.3, 7.7], "erv:estoque"],
			["Expedição", 13.4, 7.0, .9, "Caixas fechadas, prontas para pegar a estrada.", "Encomendas e contratos (F)", [12.2, 6.6, 14.6, 7.7], "erv:encomendas"],
			["Mesa do mate", 16.4, 6.5, .9, "A térmica, a cuia e a prateleirinha dos troféus.", "Escolher a erva da cuia (F)", [15.8, 5.7, 16.9, 7.4], "erv:cuia"],
			["Porta", 8.5, 7.8, .7, PORTA_TXT, "Sair"],
		],
		"descricao": "Tijolo, ferro e polia: a ervateira que manda erva para o Rio Grande inteiro, com o barulho bom de coisa andando.",
	},
}

var jogo: Node
var dona: Node
var _i: Node                 # interiores.gd (ajudantes de montar)
var _s: Node3D
var _n := 1
var _o := Vector3.ZERO
var _t := 0.0
var _chuva_folha := 0.0
var _tambor: Node3D
var _maos: Array = []         # [nó, etapa, y de base, fase]
var _hastes: Array = []
var _cames: Node3D
var _mo: Node3D
var _eng: Array = []          # [nó, etapa, giro]
var _fogos: Array = []        # [fogo, luz, etapa]
var _correia: StandardMaterial3D
var _na_esteira: Array = []
var _produtos: Node3D
var _chave := ""
var _bocas := {}              # etapa -> ponto (local) onde saltam as partículas

func montar(interiores: Node, s: Node3D) -> void:
	_i = interiores
	jogo = interiores.jogo
	_s = s
	_maos.clear(); _hastes.clear(); _eng.clear(); _fogos.clear(); _na_esteira.clear(); _bocas.clear()
	_tambor = null; _cames = null; _mo = null; _correia = null; _produtos = null
	_chave = ""
	_n = clampi(interiores.nivel("ervateira"), 1, 3)
	_o = s.position
	var d: Dictionary = interiores.sala("ervateira")
	interiores._assoalho(s, d.w, d.d, ["#7a5a3c"] if _n < 3 else ["#8a6a48"])
	interiores._paredes(s, d.w, d.d, d.porta, ["#8a6a48", "#efe3cc", "#b5654a"][_n - 1], "#5e3d24")
	if jogo.lugares == null:
		interiores._nivel_feito["ervateira"] = 0
		return   # na abertura do jogo as peças ainda não têm material; entrar na sala monta de novo
	dona = jogo.ervateira
	[_nivel_1, _nivel_2, _nivel_3][_n - 1].call()
	# vigas do telhado e lampiões
	for x in ([.12, 3.5, 6.9, 10.1] if _n == 1 else ([.12, 4.8, 9.6, 14.3] if _n == 2 else [.12, 5.6, 11.2, 16.7])):
		interiores._caixa(s, x, 0, .0, x + .16, 2.6, .12, "#5e3d24")
	interiores._caixa(s, 0, 2.48, .0, d.w, 2.62, .16, "#5e3d24")
	_repor()

func _peca(nome: String, x: float, z: float, giro := 0.0, y := 0.0, e := 1.0, pai: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = jogo.lugares._malha_glb("erv_" + nome)
	mi.position = Vector3(x, y, z)
	mi.rotation.y = giro
	mi.scale = Vector3.ONE * e
	(pai if pai != null else _s).add_child(mi)
	return mi

func _fogo(x: float, y: float, z: float, etapa: String, tam := .5) -> void:
	var f := PARTICULAS.fogo(tam)
	f.position = Vector3(x, y, z)
	_s.add_child(f)
	var l := LUZES.criar("fogueira", Vector3(x, y + .35, z + .5), {"energia": 4.6, "alcance": 4.5, "dia": .75})
	_s.add_child(l)
	_fogos.append([f, l, etapa])

func _mesa_do_mate(x: float, z: float) -> void:
	if _n > 1:
		_i._caixa(_s, x - .5, .72, z - .75, x + .5, .8, z + .75, "#8a6040")
		for p in [[-.42, -.65], [.34, -.65], [-.42, .57], [.34, .57]]:
			_i._caixa(_s, x + p[0], 0, z + p[1], x + p[0] + .08, .72, z + p[1] + .08, "#5e3d24")
	var y := .8 if _n > 1 else .93
	_peca("termica", x - .1, z + .3 if _n > 1 else z + .1, .5, y)
	var c := (load(jogo.CUIA_GLB) as PackedScene).instantiate() as Node3D
	c.position = Vector3(x + .22, y, z + .3 if _n > 1 else z + .15)
	c.scale = Vector3.ONE * 1.1
	_s.add_child(c)

func _soque(x: float, z: float) -> void:
	_peca("soque", x, z)
	for k in 5:
		var h := _peca("haste", x - .88 + .44 * k, z, 0.0, .3)
		_hastes.append(h)
	_cames = _peca("cames", x, z - .32, 0.0, 1.5)
	_bocas["cancheamento"] = Vector3(x, .8, z + .15)

func _moinho(x: float, z: float) -> void:
	_peca("moinho", x, z)
	_mo = _peca("mo", x, z, 0.0, 1.0)
	_bocas["moagem"] = Vector3(x, .75, z + 1.0)

func _forno_2(x: float, z: float) -> void:
	_peca("forno2", x, z)
	_tambor = _peca("tambor", x, z, 0.0, 1.38)
	_fogo(x, .12, z + .42, "sapeco", .42)
	_bocas["sapeco"] = Vector3(x + 1.2, 1.1, z + .1)

func _engrenagens(x: float, y: float, etapa: String) -> void:
	var g := _peca("engrenagem_g", x, .14, 0.0, y)
	var p := _peca("engrenagem_p", x + .83, .14, 0.0, y + .12)
	_eng.append([g, etapa, 1.0])
	_eng.append([p, etapa, -2.0])

func _nivel_1() -> void:
	_peca("forno1", 1.15, .8)
	_fogo(1.15, .12, 1.22, "sapeco", .42)
	_bocas["sapeco"] = Vector3(1.15, 1.2, .8)
	_peca("barbaqua1", 3.65, .95)
	_fogo(3.65, .08, 1.62, "secagem", .36)
	_bocas["secagem"] = Vector3(3.65, 1.3, .95)
	for q in [[5.5, "cancheamento", 0.0], [6.8, "moagem", 1.4]]:
		_peca("pilao", q[0], .75)
		_maos.append([_peca("mao_pilao", q[0], .75, 0.0, .6), q[1], .6, q[2]])
		_bocas[q[1]] = Vector3(q[0], .95, .75)
	_peca("quadro", 7.72, .05, 0.0, 0.0, .86)
	_peca("bancada", 9.15, .45)
	_mesa_do_mate(9.75, .4)
	_peca("lenha", 9.8, 4.1, PI / 2)
	_peca("ramos", 2.35, 2.2, .4)
	_i._janela(_s, 6.15, 1.45, .8, .7)
	_i._lampiao_parede(_s, 2.4, 1.5, 6.0)
	_i._lampiao_parede(_s, 8.6, 1.6, 6.0)

func _nivel_2() -> void:
	_forno_2(1.45, .8)
	_peca("barbaqua2", 4.6, .95)
	for x in [3.9, 5.3]:
		_fogo(x, .08, 1.72, "secagem", .36)
	_bocas["secagem"] = Vector3(4.6, 1.4, .95)
	_soque(7.6, .75)
	_moinho(10.05, .85)
	_engrenagens(8.95, 1.95, "moagem")
	_peca("quadro", 11.5, .05)
	_peca("prateleira", 13.4, .3)
	_peca("bancada", 3.0, 4.0)
	_bocas["mistura"] = Vector3(2.45, 1.15, 4.0)
	_peca("embalar", 10.7, 4.0)
	_bocas["embalagem"] = Vector3(11.3, 1.3, 4.05)
	_peca("caixa", 12.3, 4.1, .2)
	_mesa_do_mate(13.9, 5.0)
	_peca("lenha", 3.15, 2.5, .08)
	_peca("ramos", 1.0, 2.7, .4)
	_peca("carrinho", 5.2, 5.8, .5)
	for x in [6.1, 11.9]:
		_i._lampiao_parede(_s, x, 1.6, 7.5)

func _nivel_3() -> void:
	_forno_2(1.45, .8)
	_peca("barbaqua3", 5.05, .9)
	_fogo(4.35, .1, 1.5, "secagem", .3)
	_bocas["secagem"] = Vector3(5.05, 1.7, .9)
	_soque(8.5, .75)
	_moinho(10.95, .85)
	_engrenagens(9.75, 1.95, "moagem")
	_engrenagens(6.75, 2.0, "cancheamento")
	_peca("quadro", 12.5, .05)
	_peca("prateleira", 14.35, .3)
	_peca("prateleira", 16.05 - .02, .3, 0.0, 0.0, .78)
	_peca("bancada", 3.1, 4.4)
	_bocas["mistura"] = Vector3(2.55, 1.15, 4.4)
	_peca("embalar", 11.0, 4.4)
	_bocas["embalagem"] = Vector3(11.65, 1.3, 4.45)
	_peca("esteira", 13.8, 4.4)
	_esteira(13.8, 4.4, 2.9)
	_peca("escritorio", 5.95, 4.35)
	_peca("caixa", 12.7, 7.1, .1); _peca("caixa", 13.45, 7.15, -.1); _peca("caixa", 14.2, 7.1, .05); _peca("caixa", 13.05, 7.1, .2, .4); _peca("caixa", 13.85, 7.1, -.15, .4)
	_peca("carrinho", 10.2, 6.7, .3)
	_mesa_do_mate(16.35, 6.5)
	_peca("lenha", 3.2, 2.35, .05)
	_peca("ramos", 1.0, 2.6, .4)
	for x in [3.15, 7.0, 13.05]:
		_i._lampiao_parede(_s, x, 1.65, 8.0)

## A correia que anda: um plano com listras cuja textura corre.
func _esteira(x: float, z: float, w: float) -> void:
	var im := Image.create_empty(32, 8, false, Image.FORMAT_RGB8)
	for a in 32:
		for b in 8:
			im.set_pixel(a, b, Color("#3a3532") if a % 16 < 2 else Color("#57504a"))
	im.generate_mipmaps()
	_correia = StandardMaterial3D.new()
	_correia.albedo_texture = ImageTexture.create_from_image(im)
	_correia.uv1_scale = Vector3(w * 1.2, 1, 1)
	_correia.roughness = .9
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, .56)
	pm.material = _correia
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(x, .835, z)
	_s.add_child(mi)
	for k in 5:
		var p: MeshInstance3D = dona.marca.pacote(ItensErva.ORDEM[k])
		p.scale = Vector3.ONE * .4
		p.position = Vector3(x - w / 2.0 + w * k / 5.0, .84, z)
		p.set_meta("x0", x - w / 2.0)
		p.set_meta("w", w)
		p.set_meta("k", k)
		_s.add_child(p)
		_na_esteira.append(p)

# ---------------------------------------------------------------- estoque à vista
func _repor() -> void:
	if dona == null:
		return
	var pr: ProducaoErva = dona.producao
	var pac: Array = []
	var granel := 0
	var ramos: int = pr.tem("ramo_erva") + pr.tem("erva")
	for id in pr.estoque:
		if String(id).begins_with("pac_"):
			pac.append([ItensErva.variedade(id), int(pr.estoque[id].n)])
		elif ItensErva.pronta(id) or String(id).begins_with("cancheada"):
			granel += int(pr.estoque[id].n)
	pac.sort_custom(func(a, b): return ItensErva.ORDEM.find(a[0]) < ItensErva.ORDEM.find(b[0]))
	var chave := "%s|%d|%d|%s|%d" % [str(pac), mini(9, ceili(granel / 8.0)), mini(4, ceili(ramos / 10.0)), str(dona.trofeus), _n]
	if chave == _chave:
		return
	_chave = chave
	if _produtos != null:
		_produtos.queue_free()
	_produtos = Node3D.new()
	_s.add_child(_produtos)
	# pacotes na prateleira: até 5 por tábua, todas as variedades aparecem
	if _n >= 2:
		var vagas: Array = []
		for base in ([[13.4, 1.0]] if _n == 2 else [[14.35, 1.0], [16.03, .78]]):
			for y in [1.4, .85, .3]:
				for k in 5:
					vagas.append([Vector3(base[0] + (-.84 + .42 * k) * base[1], (y + .03) * base[1], .34), base[1]])
		var fila := repartir(pac, vagas.size())
		for k in fila.size():
			var mi: MeshInstance3D = dona.marca.pacote(fila[k])
			mi.position = vagas[k][0]
			mi.scale = Vector3.ONE * .47 * float(vagas[k][1])
			mi.rotation.y = sin(k * 2.3) * .08
			_produtos.add_child(mi)
	var dep: Array = [[.5, 3.95], [.55, 4.6], [.5, 5.2], [1.1, 4.3], [1.1, 4.95]] if _n == 1 else ([[.5, 5.2], [.55, 5.85], [.5, 6.4], [1.05, 5.5], [1.1, 6.15]] if _n == 2 else
		[[.5, 5.9], [.55, 6.55], [.5, 7.2], [1.05, 6.2], [1.1, 6.85], [1.7, 6.4], [1.75, 7.1], [2.35, 6.7], [2.4, 7.3]])
	var usados := 0
	for k in mini(dep.size(), ceili(granel / 8.0)):
		_peca("saco" if k % 3 != 1 else "saco_aberto", dep[k][0], dep[k][1], k * 1.7, 0.0, .95, _produtos)
		usados += 1
	for k in mini(3, ceili(ramos / 10.0)):
		if usados + k < dep.size():
			_peca("ramos", dep[usados + k][0] + .05, dep[usados + k][1], k * .9, 0.0, 1.0, _produtos)
	# troféus na mesa do mate
	var anos: Array = dona.trofeus.keys()
	for k in mini(3, anos.size()):
		var pos: Vector3 = Vector3(8.45 + k * .3, .93, .3) if _n == 1 else (Vector3(13.7 + (k % 2) * .4, .8, 4.45 + k * .28) if _n == 2 else Vector3(16.15 + (k % 2) * .4, .8, 5.95 + k * .28))
		_peca("trofeu_%d" % clampi(int(dona.trofeus[anos[-1 - k]]), 1, 3), pos.x, pos.z, 0.0, pos.y, .72, _produtos)

## Divide as vagas da prateleira entre as variedades ([[variedade, quantos], ...]), uma por vez, e devolve em ordem.
static func repartir(pac: Array, vagas: int) -> Array:
	var tem := {}
	var falta := vagas
	var andou := true
	while falta > 0 and andou:
		andou = false
		for p in pac:
			if falta > 0 and int(tem.get(p[0], 0)) < int(p[1]):
				tem[p[0]] = int(tem.get(p[0], 0)) + 1
				falta -= 1
				andou = true
	var fila: Array = []
	for v in ItensErva.ORDEM:
		for k in int(tem.get(v, 0)):
			fila.append(v)
	return fila

## Bolicho do Ataliba (Vila): a prateleira dos produtores mostra os pacotes que o Juca vendeu lá.
static func vitrine(it: Node, s: Node3D) -> void:
	var d: Node = it.jogo.ervateira
	var chave := str(d.vitrine) + str(d.marca.dados.hash())
	if str(s.get_meta("vitrine", "")) == chave:
		return
	s.set_meta("vitrine", chave)
	var velho := s.get_node_or_null("Vitrine")
	if velho != null:
		velho.free()
	var cheia: bool = not d.vitrine.is_empty()
	for c in s.get_children():   # a estante de secos da direita dá lugar à dos produtores
		if String(c.name).contains("estante_secos") and absf((c as Node3D).position.x - 6.75) < .1:
			(c as Node3D).visible = not cheia
	if not cheia:
		return
	var no := Node3D.new()
	no.name = "Vitrine"
	no.position = Vector3(6.75, 0, .32)
	no.scale = Vector3.ONE * 1.02
	s.add_child(no)
	var est := MeshInstance3D.new()
	est.mesh = it.jogo.lugares._malha_glb("erv_prateleira")
	no.add_child(est)
	var pac: Array = []
	for v in ItensErva.ORDEM:
		if int(d.vitrine.get(v, 0)) > 0:
			pac.append([v, int(d.vitrine[v])])
	var fila := repartir(pac, 15)
	for k in fila.size():
		var mi: MeshInstance3D = d.marca.pacote(fila[k])
		mi.position = Vector3(-.84 + .42 * (k % 5), [1.43, .88, .33][k / 5], .04)
		mi.scale = Vector3.ONE * .47
		no.add_child(mi)

# ---------------------------------------------------------------- todo quadro
func atualizar(dt: float) -> void:
	if dona == null or not is_instance_valid(_s):
		return
	_t += dt
	var pr: ProducaoErva = dona.producao
	var on := {}
	for e in ItensErva.ETAPAS:
		on[e] = pr.rodando(e)
	if _tambor != null and on.sapeco:
		_tambor.rotation.x += dt * 2.2
	for m in _maos:
		var alvo: float = m[2]
		if on[m[1]]:
			var f := fposmod(_t * 1.1 + float(m[3]), 1.0)
			alvo += .34 * (1.0 - pow(absf(f * 2.0 - 1.0), 2.5))
		m[0].position.y = lerpf(m[0].position.y, alvo, minf(1.0, dt * 18.0))
	if on.cancheamento and _cames != null:
		_cames.rotation.x -= dt * 2.4
	for k in _hastes.size():
		var y := .3
		if on.cancheamento:
			var f := fposmod(_t * .55 + k * .2, 1.0)
			y += .36 * (f / .7 if f < .7 else maxf(0.0, 1.0 - (f - .7) / .12))
		_hastes[k].position.y = y
	if _mo != null and on.moagem:
		_mo.rotation.y += dt * 1.7
	for g in _eng:
		if on[g[1]]:
			g[0].rotation.z += dt * float(g[2])
	if _correia != null:
		if on.embalagem:
			_correia.uv1_offset.x -= dt * .55
		for p in _na_esteira:
			p.visible = on.embalagem
			if on.embalagem:
				var w: float = p.get_meta("w")
				p.position.x = float(p.get_meta("x0")) + .2 + fposmod(_t * .38 + w * int(p.get_meta("k")) / 5.0, w - .4)
	for f in _fogos:
		(f[0] as Node3D).visible = on[f[2]]
		(f[1] as OmniLight3D).set_meta("acesa", on[f[2]])   # luzes.gd apaga a chama sem fogo
	_particulas(dt, on)
	_repor()

func _particulas(dt: float, on: Dictionary) -> void:
	_chuva_folha -= dt
	if _chuva_folha > 0:
		return
	_chuva_folha = .55
	var pt = jogo.graficos.modulos.particulas
	for e in _bocas:
		if not on[e]:
			continue
		var p: Vector3 = _o + _bocas[e]
		match e:
			"sapeco":
				pt.efeito("folhinha", p, {"n": .5, "area": .2, "chao": .02})
				pt.efeito("faisca", p - Vector3(0, .5, -.4), {"n": .7, "area": .2})
				pt.efeito("poeira", p + Vector3(0, .5, 0), {"cor": Color("#d6d3c8"), "n": .5})
			"secagem":
				pt.efeito("poeira", p + Vector3(randf_range(-.5, .5), .2, 0), {"cor": Color("#dcd6c6"), "n": .5})
			"embalagem":
				pt.efeito("poeira", p, {"cor": Color("#a8bf6a"), "n": .35})
			_:
				pt.efeito("serragem", p, {"cor": Color("#9db55a"), "n": .7, "area": .2})
				pt.efeito("poeira", p, {"cor": Color("#a8bf6a"), "n": .4})
	# som das máquinas, sem martelar o ouvido: uma batida a cada tanto
	if on.cancheamento and fmod(_t, 1.8) < .55:
		Som.tocar("martelo", -20.0)
	if on.moagem and fmod(_t, 3.0) < .55:
		Som.tocar("serrar", -24.0)
	if on.sapeco and fmod(_t, 4.0) < .55:
		Som.tocar("colher", -22.0)
