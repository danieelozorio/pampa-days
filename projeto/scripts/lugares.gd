extends Node3D
## Lugares de fora do sítio: Vila, CTG, Mata da Cascata, Lagoa, Ruínas das Missões e Acampamento Farroupilha.
##
## Cada lugar fica montado na mesma cena, longe do sítio (x a partir de X0), como as salas de
## interiores.gd: o relógio, a roça e o salvar continuam iguais. Quem anda, bate ou pergunta a
## altura do chão usa as funções do main (celula, hit, altura_chao, deck_y), que passam para cá
## quando x >= X0. O lugar só é montado na primeira visita (atrás da cortina).
##
## Os dados saem de sitio/lugares.py (dados/lugar_<id>.json e assets/texturas/lugares/mascara_<id>.png)
## e os modelos de blender/scripts/lugares. O que dá para fazer em cada ponto está em atividades.gd.
## Teste: ferramentas/teste_lugares.gd.

const X0 := 380.0
const MODELOS := "res://assets/modelos/lugares/%s.glb"
const PESSOAS := "res://assets/modelos/pessoas/%s.glb"
## Largura da barriga de cada pessoa (1 = reto): gordos e magros para as silhuetas não se repetirem.
const BARRIGA := {"ferreiro": 1.3, "bolicheiro": 1.35, "patrao": 1.22, "assador": 1.3, "padre": 1.2, "pecuarista": 1.15, "padeira": 1.15,
	"peao": .882, "guarda": .92, "aparicio": .92, "pescador": .95, "vovo": .95, "gaiteiro": 1.05, "delegado": 1.1, "guri": .92}
## Corpo de cada pessoa: altura (Juca = 1,3), largura e cabeça, para ninguém ter a mesma silhueta.
## [altura, largura, cabeça]
const CORPO := {"guri": [1.1, .95, 1.3], "guria": [1.1, .95, 1.3], "vovo": [1.3, 1.0, 1.2],
	"padre": [1.6, .95, 1.1], "patrao": [1.65, 1.1, 1.15], "peao": [1.6, 1.0, 1.2], "ferreiro": [1.7, 1.2, 1.1],
	"pecuarista": [1.55, 1.1, 1.15], "guarda": [1.6, 1.0, 1.2], "aparicio": [1.6, 1.0, 1.2], "delegado": [1.62, 1.12, 1.15], "padeira": [1.4, 1.12, 1.25],
	"prenda_azul": [1.45, .95, 1.25], "prenda_rosa": [1.45, .95, 1.25], "gaiteiro": [1.5, 1.05, 1.2], "bolicheiro": [1.45, 1.15, 1.2],
	"erveira": [1.4, 1.0, 1.25], "dona_cida": [1.4, 1.0, 1.25], "enfermeira": [1.45, .95, 1.25], "medica": [1.5, .95, 1.2], "farmaceutica": [1.45, .95, 1.2],
	"professora": [1.5, .95, 1.2], "pescador": [1.5, 1.0, 1.2], "assador": [1.55, 1.15, 1.15], "guia": [1.5, .95, 1.2]}
## Altura de cada pessoa em relação ao Juca (1 = igual), medida pelo osso da cabeça: o Juca fica no meio dos adultos
## (mulheres um pouco abaixo) e as crianças bem abaixo. A escala sai da altura real do esqueleto, então cada modelo chega no alvo.
const ALVO := {"peao": .882, "patrao": .885, "ferreiro": .998, "padre": .967, "guarda": .946, "aparicio": .946, "delegado": .956, "pecuarista": .88, "assador": .889, "bolicheiro": .933, "gaiteiro": .944, "pescador": .915, "vovo": .887, "guri": .631, "guria": .631, "padeira": .864, "prenda_azul": .921, "prenda_rosa": .921, "erveira": .95, "dona_cida": .95, "enfermeira": .912, "medica": .941, "farmaceutica": .931, "professora": .921, "guia": .941, "moca_helena": .951, "moca_anita": .981, "moca_jandira": 1.003, "moca_ligia": .981, "moca_isadora": .981, "moca_lucia": 1.026}
## regiao: coluna e linha no mapa do pampa (tecla M). curto: nome nas placas das saídas e nesse mapa.
const INFO := {
	"sitio": {"nome": "Sítio do Juca", "curto": "Sítio", "regiao": Vector2i(1, 1), "texto": "A casa, a roça e os bichos."},
	"vila": {"nome": "Vila do Pampa", "curto": "Vila", "origem": Vector2(400, 0), "regiao": Vector2i(2, 1),
		"texto": "Praça, igreja, farmácia, armazém, padaria, ferraria, pecuária, hospital e delegacia."},
	"ctg": {"nome": "CTG Porteira do Pampa", "curto": "CTG", "origem": Vector2(540, 0), "regiao": Vector2i(2, 0),
		"texto": "Churrasco no fogo de chão, tiro de laço e baile no sábado de noite."},
	"mata": {"nome": "Mata da Cascata", "curto": "Mata", "origem": Vector2(680, 0), "regiao": Vector2i(0, 1),
		"texto": "Araucárias, cascata e a cabana da erveira. Dá pinhão, marcela e erva-mate."},
	"lagoa": {"nome": "Lagoa dos Barros", "curto": "Lagoa", "origem": Vector2(820, 0), "regiao": Vector2i(2, 2),
		"texto": "Praia, farol, trapiche e a peixaria. Os peixes grandes moram aqui."},
	"missoes": {"nome": "Ruínas das Missões", "curto": "Missões", "origem": Vector2(960, 0), "regiao": Vector2i(3, 1),
		"texto": "A igreja de pedra dos guaranis, o museu e cinco relíquias perdidas."},
	"acampamento": {"nome": "Acampamento Farroupilha", "curto": "Acampamento", "origem": Vector2(1100, 0), "regiao": Vector2i(1, 0),
		"texto": "Na beira do rio: doze piquetes, costelão, shows, oficina de mate e roda-gigante."},
}
## Para onde cada lado leva. Sempre de ida e volta: quem sai pelo leste chega pelo oeste do vizinho (teste_lugares.gd confere).
## Onde fica a saída de cada lado: "saidas" no lugar_<id>.json (saida() em sitio/lugares.py) e SAIDAS_SITIO aqui.
const LADOS := {
	"sitio": {"norte": "acampamento", "leste": "vila", "oeste": "mata"},
	"vila": {"norte": "ctg", "sul": "lagoa", "leste": "missoes", "oeste": "sitio"},
	"ctg": {"sul": "vila", "oeste": "acampamento"},
	"mata": {"leste": "sitio"},
	"lagoa": {"norte": "vila"},
	"missoes": {"oeste": "vila"},
	"acampamento": {"sul": "sitio", "leste": "ctg"},
}
const OPOSTO := {"norte": "sul", "sul": "norte", "leste": "oeste", "oeste": "leste"}
const MIN_TRECHO := 15   # minutos do relógio de um lugar ao vizinho
## Saídas do sítio: ret = onde troca de mapa [x0, z0, x1, z1]; chega = [x, z, ângulo] de quem entra; marco = anel e seta.
const SAIDAS_SITIO := [
	{"lado": "leste", "ret": [54.9, 13.0, 57.0, 16.0], "chega": [53.0, 14.5, PI], "marco": [54.3, 14.5]},
	{"lado": "oeste", "ret": [-1.0, 13.0, 1.1, 16.0], "chega": [4.4, 14.5, 0.0], "marco": [2.4, 14.5]},
	{"lado": "norte", "ret": [11.0, -1.0, 13.6, 1.9], "chega": [12.3, 5.4, -PI / 2], "marco": [12.3, 2.6]},
]
const PLACA := Vector2(53.3, 12.3)   # placa da estrada, ao lado da porteira leste (sólida: main._ready)
## Áreas do sítio (dados/mapa.json) onde o F também passa pela porteira.
const PORTEIRAS := {"Saída leste": "leste", "Saída oeste": "oeste", "Saída norte": "norte"}
## Nome da planta no JSON -> [[malha, material], ...], sombra, some no modo leve.
const PLANTAS := {
	"arv1": [[["commontree_1", "mat_arvores_pine_2"], ["commontree_1_2", "mat_arvores_commontree_1"]], true, false],
	"arv2": [[["commontree_2", "mat_arvores_pine_2"], ["commontree_2_2", "mat_arvores_commontree_1"]], true, false],
	"arv3": [[["commontree_3", "mat_arvores_pine_2"], ["commontree_3_2", "mat_arvores_commontree_1"]], true, false],
	"arv4": [[["commontree_4", "mat_arvores_pine_2"], ["commontree_4_2", "mat_arvores_commontree_1"]], true, false],
	"arv5": [[["commontree_5", "mat_arvores_pine_2"], ["commontree_5_2", "mat_arvores_commontree_1"]], true, false],
	"pin1": [[["pine_1", "mat_arvores_pine_2"], ["pine_1_2", "mat_arvores_pine_2_2"]], true, false],
	"pin2": [[["pine_2", "mat_arvores_pine_2"], ["pine_2_2", "mat_arvores_pine_2_2"]], true, false],
	"umbu": [[["natureza_umbu", "mat_natureza_umbu"], ["natureza_umbucopa", "res://assets/modelos/mat_pintado.tres"]], true, false],
	"arb1": [[["natureza_arbusto1", "mat_natureza_misto"]], true, false],
	"arb2": [[["natureza_arbusto2", "mat_natureza_misto"]], true, false],
	"arbflor": [[["natureza_arbustoflor", "mat_natureza_misto"]], true, false],
	"arbfruta": [[["natureza_arbustofrutas", "mat_natureza_misto"]], true, false],
	"touceira": [[["natureza_touceira", "mat_natureza_misto"]], true, false],
	"pedra1": [[["natureza_pedra1", "mat_natureza_misto"]], true, false],
	"pedra4": [[["natureza_pedra4", "mat_natureza_misto"]], true, false],
	"tora": [[["natureza_tora", "mat_natureza_misto"]], true, false],
	"toco": [[["natureza_toco", "mat_natureza_misto"]], true, false],
	"moita": [[["bush_common_flowers", "mat_arvores_commontree_1"], ["bush_common_flowers_2", "mat_vegetacao_flower_3_group"]], false, false],
	"capim1": [[["grass_common_short", "mat_capim_vento"]], false, true],
	"capim2": [[["grass_wispy_short", "mat_capim_vento"]], false, true],
	"trevo": [[["clover_1", "mat_vegetacao_clover_1"]], false, true],
	"planta": [[["plant_1_big", "mat_vegetacao_clover_1"]], false, true],
	"flor3": [[["flower_3_group", "mat_vegetacao_clover_1"], ["flower_3_group_2", "mat_vegetacao_flower_3_group"]], false, true],
	"flor4": [[["flower_4_group", "mat_vegetacao_clover_1"], ["flower_4_group_2", "mat_vegetacao_flower_3_group"]], false, true],
	"seixo2": [[["pebble_round_2", "mat_margens_pebble_round_1"]], false, true],
	"seixo3": [[["pebble_round_3", "mat_margens_pebble_round_1"]], false, true],
	"samambaia": [[["fern_1", "mat_vegetacao_clover_1"]], false, true],
	"cogumelo": [[["mushroom_common", "mat_vegetacao_mushroom_common"]], false, true],
}
## Plantas que são modelos nossos (.glb): entram como cópias também.
const PLANTAS_GLB := {"arv1": "araucaria_a", "arv2": "araucaria_b", "arv3": "araucaria_a", "arv4": "araucaria_b", "arv5": "araucaria_a", "ara_a": "araucaria_a", "ara_b": "araucaria_b", "xaxim": "xaxim", "junco": "junco"}
const COLETA_GLB := {"pinhao": "pinhao", "marcela": "marcela", "reliquia": "reliquia"}

var jogo: Node
var ativo := ""            # "" = no sítio
var _aguas_mundo := {}     # id do lugar -> retângulos de água no mundo (para o som)

## 0 a 1: quão perto de água corrente o Juca está neste lugar (1 = na beira ou a menos de 2 m).
func agua_perto(x: float, z: float) -> float:
	var dmin := 1e9
	for r in _aguas_mundo.get(ativo, []):
		var dx := maxf(maxf(r[0] - x, x - r[2]), 0.0)
		var dz := maxf(maxf(r[1] - z, z - r[3]), 0.0)
		dmin = minf(dmin, sqrt(dx * dx + dz * dz))
	return clampf(1.0 - (dmin - 2.0) / 10.0, 0.0, 1.0)
var d := {}                # dados do lugar ativo (JSON)
var origem := Vector2.ZERO
var W := 0
var H := 0
var cel := PackedByteArray()
var alturas := PackedFloat32Array()
var gente: Array = []      # {n: dados, o, anim, x, z, f, i, t, atual}
var coletas: Array = []    # {c: dados, k: chave, o}
var astar: AStarGrid2D     # grade do clique para andar (clique_mov.gd)
var _marcos_sitio: Array = []   # setas das porteiras do sítio
var _prontos := {}         # id -> tudo o que foi montado daquele lugar
var _mats := {}
var _mats_chao: Array = []
var _malhas_ok := {}
var _fogos: Array = []

func iniciar(j: Node) -> void:
	jogo = j
	# a placa da estrada na porteira leste do sítio
	var p := _malha_glb("placa_estrada")
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.position = Vector3(PLACA.x, 0, PLACA.y)
	add_child(mi)
	for s in SAIDAS_SITIO:
		_marcos_sitio.append(_por_marco(self, s.marco[0], s.marco[1], 1.3 if s.lado == "oeste" else 1.9, s.lado, "sitio"))

# ---------------------------------------------------------------- de um lugar ao outro
## Minutos do relógio entre dois lugares ("" ou "sitio" é o sítio), passando de vizinho em vizinho.
func minutos(de: String, para: String) -> int:
	de = de if de != "" else "sitio"
	para = para if para != "" else "sitio"
	var passos := {de: 0}
	var fila: Array = [de]
	while not fila.is_empty():
		var q: String = fila.pop_front()
		if q == para:
			break
		for v in LADOS[q].values():
			if not passos.has(v):
				passos[v] = int(passos[q]) + 1
				fila.append(v)
	return int(passos[para]) * MIN_TRECHO

## Saídas do mapa onde o Juca está.
func saidas() -> Array:
	return d.get("saidas", []) if ativo != "" else SAIDAS_SITIO

## Lugar vizinho daquele lado ("" se não há).
func vizinho(lado: String) -> String:
	return LADOS[ativo if ativo != "" else "sitio"].get(lado, "")

## Passa para o vizinho daquele lado.
func sair_por(lado: String) -> void:
	if vizinho(lado) != "":
		viajar(vizinho(lado))

## Andou até a beirada: troca de mapa sozinho (main._process, depois de mover).
func vigiar_saidas() -> void:
	if not jogo.pl.mv or jogo.interiores.dentro != "" or jogo.cena.ativa or jogo.acao_t > 0:
		return
	var lado := saida_em(jogo.pl.x, jogo.pl.z)
	if lado != "":
		sair_por(lado)

## Lado da saída que cobre este ponto do mundo ("" fora delas).
func saida_em(x: float, z: float) -> String:
	var o := origem if ativo != "" else Vector2.ZERO
	for s in saidas():
		var r: Array = s.ret
		if x - o.x > r[0] and z - o.y > r[1] and x - o.x < r[2] and z - o.y < r[3]:
			return s.lado
	return ""

## Vai até um lugar ("sitio" volta para casa). Chega pelo lado de onde veio; sem ser vizinho, pela chegada padrão.
func viajar(para: String, imediato := false) -> void:
	if para == ativo or (para == "sitio" and ativo == "") or not INFO.has(para):
		return
	var m := minutos(ativo, para)
	var de := ativo if ativo != "" else "sitio"
	jogo.interiores._trocar(func():
		if jogo.interiores.dentro != "":
			jogo.interiores.sair(true)
		jogo.clique.cancelar()
		jogo.clock_m += m
		if para == "sitio":
			_sair()
			var s := _chegada(de, SAIDAS_SITIO[0].chega)
			_por_juca(s[0], s[1], s[2])
		else:
			_entrar(para)
			var c := _chegada(de, d.chegada)
			_por_juca(origem.x + c[0], origem.y + c[1], c[2])
			jogo.hud.aviso(INFO[para].nome)
			jogo.atividades.chegou(para)
			jogo.historia.ao_chegar(para)
			jogo.atividades.festas.ao_chegar(para)
		jogo.salvar_logo(), imediato)

## Onde aparece quem vem de um vizinho [x, z, ângulo]; padrao se não há saída para lá.
func _chegada(de: String, padrao: Array) -> Array:
	for s in saidas():
		if vizinho(s.lado) == de:
			return s.chega
	return padrao

## De volta ao sítio sem gastar tempo (dormir, desmaio, começar o dia).
func voltar_para_casa() -> void:
	if ativo != "":
		_sair()

func _por_juca(x: float, z: float, f: float) -> void:
	jogo.pl.x = x; jogo.pl.z = z; jogo.pl.f = f
	jogo.interiores._parar_juca()

func _entrar(id: String) -> void:
	if ativo != "":
		_sair()
	if not _prontos.has(id):
		_montar(id)
	var p: Dictionary = _prontos[id]
	ativo = id
	d = p.d; origem = INFO[id].origem; W = int(d.largura); H = int(d.altura)
	cel = p.cel; alturas = p.alturas; gente = p.gente; coletas = p.coletas; astar = p.astar; _fogos = p.fogos
	(p.no as Node3D).visible = true
	for a in p.bichos:
		jogo.animais.append(a)
	_mostrar_coletas()
	aplicar_estacao()

func _sair() -> void:
	var p: Dictionary = _prontos[ativo]
	(p.no as Node3D).visible = false
	for a in p.bichos:
		jogo.animais.erase(a)
	ativo = ""
	d = {}; gente = []; coletas = []; _fogos = []

# ---------------------------------------------------------------- chão e colisão
func contem(x: float) -> bool:
	return x >= X0 and ativo != ""

func celula(x: float, z: float) -> int:
	var i := int(floor((x - origem.x) * 2))
	var j := int(floor((z - origem.y) * 2))
	if i < 0 or j < 0 or i >= W * 2 or j >= H * 2:
		return 1
	return cel[j * W * 2 + i]

func hit(x: float, z: float) -> bool:
	return celula(x, z) != 0

func altura(x: float, z: float) -> float:
	var px := clampf((x - origem.x) * 2, 0, W * 2 - .001)
	var pz := clampf((z - origem.y) * 2, 0, H * 2 - .001)
	var i := int(px); var j := int(pz)
	var fx := px - i; var fz := pz - j
	var n := W * 2 + 1
	return lerpf(lerpf(alturas[j * n + i], alturas[j * n + i + 1], fx), lerpf(alturas[(j + 1) * n + i], alturas[(j + 1) * n + i + 1], fx), fz)

## Altura onde se pisa: pinguela e trapiche por cima da água.
func piso(x: float, z: float) -> float:
	var lx := x - origem.x; var lz := z - origem.y
	for p in d.pisos:
		if lx > p[0] and lz > p[1] and lx < p[2] and lz < p[3]:
			return p[4]
	return altura(x, z)

## A câmera não mostra o que fica fora do desenho do lugar.
func alvo_camera(a: Vector3, hw: float, hd: float) -> Vector3:
	var ex: float = hw * jogo.CY + hd * jogo.SY
	var ez: float = hd * jogo.CY + hw * jogo.SY
	a.x = origem.x + (W / 2.0 if ex * 2 >= W else clampf(a.x - origem.x, ex, W - ex))
	a.z = origem.y + (H / 2.0 if ez * 2 >= H else clampf(a.z - origem.y, ez, H - ez))
	return a

# ---------------------------------------------------------------- o que está perto
## O que dá para usar perto do ponto: {"tipo": pessoa|porta|coisa|coleta, "o": ..., "x", "z", "raio"} ou vazio.
func perto(x: float, z: float) -> Dictionary:
	var melhor := {}
	for g in gente:
		if (g.o as Node3D).visible:
			_melhor(melhor, "pessoa", g, g.x, g.z, float(g.n.get("raio", 1.5)), x, z)
	for c in coletas:
		if (c.o as Node3D).visible:
			_melhor(melhor, "coleta", c.c, origem.x + c.c.x, origem.y + c.c.z, 1.1, x, z)
			if melhor.get("o") == c.c:
				melhor["k"] = c
	for p in d.get("portas", []):
		_melhor(melhor, "porta", p, origem.x + p.x, origem.y + p.z, 1.3, x, z)
	for c in d.get("coisas", []):
		_melhor(melhor, "coisa", c, origem.x + c.x, origem.y + c.z, float(c.raio), x, z)
	return melhor

## Guarda em m o mais perto, medindo pela fração do raio (coisa grande não esconde a pequena).
func _melhor(m: Dictionary, tipo: String, o: Variant, ox: float, oz: float, raio: float, x: float, z: float) -> void:
	var q := Vector2(ox - x, oz - z).length() / raio
	if q < float(m.get("q", 1.0)):
		m.clear()
		m.merge({"tipo": tipo, "o": o, "x": ox, "z": oz, "raio": raio, "q": q})

func zona(x: float, z: float) -> Array:
	var p := perto(x, z)
	match p.get("tipo", ""):
		"pessoa":
			return [p.o.n.nome, p.o.n.falas[0], "Conversar (F)"]
		"coleta":
			var it: Dictionary = jogo.atividades.COLETA[p.o.tipo]
			return [it.nome, it.texto, "Pegar (F)"]
		"porta":
			var s: Dictionary = SalasLugares.SALAS.get(p.o.id, Mina.INFO)
			var fe: String = jogo.atividades.fechado(p.o.id)
			return [s.nome, s.descricao, fe if fe != "" else "Entrar (F)"]
		"coisa":
			if (p.o.acao as String).begins_with("sair:"):
				var v: Dictionary = INFO[vizinho((p.o.acao as String).substr(5))]
				return ["Para " + v.nome, v.texto, "Siga em frente ou aperte F"]
			return [p.o.nome, p.o.desc, p.o.jogo]
	return []

## F num lugar. Devolve true se havia o que usar.
func usar() -> bool:
	var fx := cos(float(jogo.pl.f)) * .45
	var fz := -sin(float(jogo.pl.f)) * .45
	var p := perto(jogo.pl.x + fx, jogo.pl.z + fz)
	if p.is_empty():
		p = perto(jogo.pl.x, jogo.pl.z)
	if p.is_empty():
		return false
	match p.tipo:
		"pessoa":
			jogo.atividades.conversar(p.o.n)
			return true
		"coleta":
			jogo.atividades.colher(p.k)
			return true
		"porta":
			var fe: String = jogo.atividades.fechado(p.o.id)
			if fe != "":
				jogo.hud.aviso(fe)
			else:
				jogo.interiores.entrar(p.o.id)
			return true
		"coisa":
			return jogo.atividades.fazer(p.o.acao, p.o.nome)
	return false

func _mostrar_coletas() -> void:
	for c in coletas:
		(c.o as Node3D).visible = jogo.atividades.tem_coleta(ativo, c.k, c.c)

## Pessoas do lugar que ocupam espaço (main.corpos).
func corpos() -> Array:
	var r: Array = []
	for g in gente:
		if (g.o as Node3D).visible and not g.n.get("livre", false):
			r.append(["pessoa", 1.0, 0.0, g.x, g.z, g])
	return r

# ---------------------------------------------------------------- laço
func atualizar(dt: float) -> void:
	for o in _marcos_sitio:
		(o as Node3D).visible = ativo == "" and jogo.interiores.dentro == ""
	_balancar(_marcos_sitio if ativo == "" else _prontos[ativo].marcos)
	if ativo == "":
		return
	var hora := fmod(jogo.clock_m / 60.0, 24.0)
	var h24: float = hora + (24.0 if hora < 5.0 else 0.0)
	var dentro: bool = jogo.interiores.dentro != ""
	for g in gente:
		var n: Dictionary = g.n
		var o: Node3D = g.o
		o.visible = h24 >= n.h[0] and h24 < n.h[1]
		if not o.visible or dentro:
			continue
		var dx: float = jogo.pl.x - g.x
		var dz: float = jogo.pl.z - g.z
		var dist := Vector2(dx, dz).length()
		var nome_a: String = n.anim
		var f: float = g.f
		if n.has("rota") and dist > 1.7:
			if g.t > 0:
				g.t -= dt
			else:
				var alvo: Array = n.rota[g.i]
				if _andar_ate(g, origem.x + alvo[0], origem.y + alvo[1], dt * 1.05):
					g.i = (int(g.i) + 1) % (n.rota as Array).size()
					g.t = randf_range(1.0, 5.0)
				else:
					nome_a = "andar"
				f = g.f
		elif n.has("alterna"):
			g["ta"] = float(g.get("ta", randf() * 6.0)) - dt   # a festa: bate palma, depois conversa, depois bate palma
			if float(g.ta) <= 0.0:
				g["ta"] = randf_range(3.0, 7.0)
				g["k"] = (int(g.get("k", 0)) + 1) % (n.alterna as Array).size()
			nome_a = n.alterna[int(g.get("k", 0))]
			if dist < 2.4:
				f = atan2(-dz, dx)
		elif dist < 2.4 and nome_a != "sentado_cadeira" and nome_a != "cavando":
			f = atan2(-dz, dx)   # vira para o Juca
		o.position = Vector3(g.x - origem.x, altura(g.x, g.z) + float(n.get("y", 0.0)), g.z - origem.y)
		o.rotation.y += jogo._ang(f - o.rotation.y) * minf(1, dt * 6)
		_tocar(g, nome_a)
	for c in coletas:
		if (c.o as Node3D).visible:
			(c.o as Node3D).position.y = float(c.y) + (absf(sin(jogo.tm * 2.2 + float(c.c.x))) * .1 if c.c.tipo in ["reliquia", "achado", "concha"] else 0.0)
	var mf = _prontos[ativo].get("marco_festa")
	if mf != null:
		(mf as Node3D).visible = jogo.atividades.festas.ativa_aqui()   # a seta só aparece em dia de festa
	if _prontos[ativo].has("roda") and hora >= 10.0:   # a roda-gigante gira das 10h à meia-noite
		_girar_roda(_prontos[ativo].roda, dt * .22)
	for l in _prontos[ativo].lampadas:
		(l as OmniLight3D).light_energy = jogo.sol.noite * 2.4
		(l as OmniLight3D).visible = jogo.sol.noite > .02
	for l in _fogos:
		(l as OmniLight3D).light_energy = (2.6 + sin(jogo.tm * 11.0) * .3 + sin(jogo.tm * 7.3) * .3) * (.35 + jogo.sol.noite) * .5

## As setas sobem e descem, planas e de frente para a câmera.
func _balancar(marcos: Array) -> void:
	for o in marcos:
		var seta: Node3D = o.get_node("Seta")
		seta.position.y = float(o.get_meta("alto")) + sin(jogo.tm * 3.0) * .12
		seta.global_basis = jogo.get_viewport().get_camera_3d().global_basis

func _andar_ate(g: Dictionary, x: float, z: float, passo: float) -> bool:
	var v := Vector2(x - g.x, z - g.z)
	var l := v.length()
	if l < .08:
		return true
	var q := v / l * minf(l, passo)
	g.f = atan2(-v.y, v.x)
	if not jogo.esbarra_no_juca("pessoa", 1.0, 0.0, g.x, g.z, g.x + q.x, g.z + q.y):
		g.x += q.x; g.z += q.y
	else:   # o Juca no caminho: espera virada para ele e segue quando ele sai
		g.f = atan2(-(jogo.pl.z - g.z), jogo.pl.x - g.x)
	return false

func _tocar(g: Dictionary, nome: String) -> void:
	if g.atual == nome or g.anim == null or not g.anim.has_animation(nome):
		return
	g.atual = nome
	g.anim.play(nome, .25)
	if nome != "andar" and g.anim.current_animation != "":
		g.anim.seek(randf() * g.anim.current_animation_length, true)   # cada um no seu tempo

## Pessoa com o esqueleto e as animações do Juca e a malha própria (blender/scripts/lugares/pessoas.py).
## Quem repete o mesmo modelo (os dois guardas) ganha variação: altura, barriga e malha própria (rosto, roupa e bigode).
const VARIANTES := {
	"Anita": {"malha": "moca_anita", "pintada": true, "alt": 1.0, "barriga": 1.0, "cor": Color(1, 1, 1), "id": "anita"},
	"Jandira": {"malha": "moca_jandira", "pintada": true, "alt": 1.0, "barriga": 1.0, "cor": Color(1, 1, 1), "id": "jandira"},
	"Arqueóloga Lígia": {"malha": "moca_ligia", "pintada": true, "alt": 1.0, "barriga": 1.0, "cor": Color(1, 1, 1), "id": "ligia"},
	"Cabo Isadora": {"malha": "moca_isadora", "pintada": true, "alt": 1.0, "barriga": 1.0, "cor": Color(1, 1, 1), "id": "isadora"},
	"Dra. Helena": {"malha": "moca_helena", "pintada": true, "alt": 1.0, "barriga": 1.0, "cor": Color(1, 1, 1), "id": "helena"},
	"Dona Lúcia": {"malha": "moca_lucia", "pintada": true, "alt": 1.0, "barriga": 1.0, "cor": Color(1, 1, 1), "id": "lucia"},
	"Dona Cida": {"alt": .93, "barriga": 1.1, "cor": Color(1, 1, 1), "id": "dona_cida", "malha": "dona_cida"},
	"Seu Aparício": {"alt": 1.1, "barriga": .88, "cor": Color(1, 1, 1), "malha": "aparicio", "id": "aparicio"}}
func pessoa(id: String, nome := "") -> Node3D:
	if id == "mae" or id == "dona_cida":      # a Mãe do Juca tem um visual só: no mundo, no retrato e nas cenas
		id = "erveira"
		nome = "Dona Cida"
	var vr_m: Dictionary = VARIANTES.get(nome, {})
	id = vr_m.get("malha", id)
	var o: Node3D = jogo._cena("Jogador")
	var corpo := o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var src := (load(PESSOAS % id) as PackedScene).instantiate()
	var m := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	corpo.mesh = m.mesh
	corpo.skin = m.skin
	var vr0: Dictionary = VARIANTES.get(nome, {})
	var rid: String = vr0.get("id", id)
	corpo.mesh = m.mesh if vr0.get("pintada", false) else Rostos.modelar(m.mesh, m.skin, rid)      # rosto pintado: a malha não se deforma
	for i in corpo.mesh.get_surface_count():
		var mt := corpo.mesh.surface_get_material(i) as StandardMaterial3D
		mt.roughness = .85
		if mt.albedo_texture == null:
			mt.vertex_color_use_as_albedo = true
			mt.vertex_color_is_srgb = true
		elif not vr0.get("pintada", false):      # um pouco de brilho próprio: o rosto não some na sombra do chapéu
			mt.emission_enabled = true
			mt.emission_texture = mt.albedo_texture
			mt.emission_energy_multiplier = .3 if mt.resource_name.begins_with("rosto_") else .12
	src.free()
	var cp: Array = (CORPO.get(id, [1.45, 1.0, 1.2]) as Array).duplicate()
	if vr0.has("larg"):
		cp[1] *= float(vr0.larg)
	var vr: Dictionary = VARIANTES.get(nome, {})
	if not vr.is_empty():
		cp[0] *= vr.alt
		for i in corpo.mesh.get_surface_count():
			var mv := (corpo.mesh.surface_get_material(i) as StandardMaterial3D).duplicate() as StandardMaterial3D
			mv.albedo_color = vr.cor
			corpo.mesh.surface_set_material(i, mv)
	var marcas := {}      # cabelo, pele, olhos, sardas, avental, saia e lenço de cada moça (sombreador em Rostos.personalizar)
	for k in ["pele", "olhos", "sardas", "avental", "saia", "lenco", "suave"]:
		if vr0.has(k):
			marcas[k] = vr0[k]
	if vr0.has("cabelo_escuro"):
		marcas["cabelo"] = vr0.cabelo_escuro
	if not marcas.is_empty() or not vr0.get("pintada", false):      # todos (menos as pintadas) passam pelo sombreador: olhos, sobrancelha e boca legíveis
		corpo.mesh = Rostos.personalizar(corpo.mesh, marcas)
	if vr0.get("moca", false) and not vr0.get("pintada", false):
		Acessorios.sobrancelhas(o, vr0.get("cabelo", Color(.12, .07, .05)))
	cp[2] = maxf(cp[2] + .2, 1.4)   # cabeça maior: o rosto aparece no zoom normal (avaliação do PR 87)
	Vida.instalar(o, true, cp[2], BARRIGA.get(id, 1.0) * float(vr.get("barriga", 1.0)))
	if vr0.get("rabo", false):
		Acessorios.rabo_de_cavalo(o, vr0.get("cabelo", Color(.2, .12, .07)))
	if vr0.get("safari", false):
		Acessorios.chapeu_safari(o)
	Acessorios.vestir(o, rid)
	if ALVO.has(id) or id.begins_with("moca_"):
		Contorno.tamanho(o, 1.0, 1.0)
		var h0 := _altura_osso(o)
		var ref := _altura_osso(jogo.jogador)      # o Juca como aparece no mapa (com o 1,3 do main.gd)
		if h0 > .1:
			cp[0] = float(ALVO.get(id, .95)) * ref / h0 * float(vr.get("alt", 1.0))
	Contorno.tamanho(o, cp[0], cp[1])
	if vr0.get("pintada", false):      # mesmo contorno fino do Juca; o rosto pintado ganha um pouco de brilho próprio (não escurece na sombra)
		for i in corpo.mesh.get_surface_count():
			var mf := corpo.mesh.surface_get_material(i) as StandardMaterial3D
			if mf != null and mf.albedo_texture != null and mf.resource_name != "peca":      # só rosto e avental pintados brilham; a roupa tem a trama por cima da cor
				mf.emission_enabled = true
				mf.emission_texture = mf.albedo_texture
				mf.emission_energy_multiplier = .6
		Contorno.aplicar(o, 1.2, Color(.22, .15, .11), true)
	else:
		Contorno.aplicar(o, 1.2, Color(.16, .09, .05), true)
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for a in ["parado", "parado_pe", "segurando", "sentado_cadeira", "sentado_chao", "trabalhando", "cavando", "andar"]:
		if an.has_animation(a):
			an.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return o

## Altura (m) do osso da cabeça com a escala atual dos nós, medida no espaço da raiz (fora da árvore).
func _altura_osso(raiz: Node3D) -> float:
	var sk := raiz.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var i := sk.find_bone("head")
	var t := Transform3D.IDENTITY
	var n: Node3D = sk
	while n != null and n != raiz:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return (t * sk.get_bone_global_rest(i).origin).y

# ---------------------------------------------------------------- materiais
const TEX := ["reboco", "madeira", "telha", "pedra", "metal", "palha"]
## Material pelo nome da superfície do .glb: cor no vértice, textura cinza por cima.
func material(nome: String) -> Material:
	if _mats.has(nome):
		return _mats[nome]
	if nome == "folha_a":
		var sm := ShaderMaterial.new()
		sm.resource_name = nome
		sm.shader = load("res://assets/shaders/folhagem.gdshader")
		sm.set_meta("janela", false)
		_mats[nome] = sm
		return sm
	if nome == "telha":
		var st := ShaderMaterial.new()
		st.resource_name = nome
		st.shader = load("res://assets/shaders/telha.gdshader")
		st.set_shader_parameter("albedo_tex", load("res://assets/texturas/lugares/telha.png"))
		st.set_shader_parameter("normal_tex", load("res://assets/texturas/lugares/telha_n.png"))
		st.set_meta("janela", false)
		_mats[nome] = st
		return st
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = .55 if nome == "metal" else .88
	m.metallic = .25 if nome == "metal" else 0.0
	m.set_meta("janela", nome == "janela")
	if nome in TEX:
		m.albedo_texture = load("res://assets/texturas/lugares/%s.png" % nome)
		m.normal_enabled = true
		m.normal_texture = load("res://assets/texturas/lugares/%s_n.png" % nome)
		m.normal_scale = .8
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif nome == "janela":
		m.roughness = .25
		m.emission_enabled = true
		m.emission = Color("#ffcf70")
		m.emission_energy_multiplier = 0.0
		jogo.mats_janela.append(m)
	elif nome == "folha_a":
		m.roughness = 1.0
	_mats[nome] = m
	return m

## Malha de uma peça com os materiais do jogo (compartilhados).
func _malha_glb(nome: String) -> Mesh:
	if _malhas_ok.has(nome):
		return _malhas_ok[nome]
	var c := (load(MODELOS % nome) as PackedScene).instantiate()
	var m: Mesh = (c.find_children("*", "MeshInstance3D", true, false)[0] if not (c is MeshInstance3D) else c).mesh
	for i in m.get_surface_count():
		var sn := String(m.surface_get_material(i).resource_name)
		var mt := material(sn)
		if nome in ["fogo_chao", "pira", "costelao"] and sn == "janela":
			mt = mt.duplicate()   # brasa: acesa dia e noite
			mt.emission = Color("#ff6a1c")
			mt.emission_energy_multiplier = 1.4
		m.surface_set_material(i, mt)
	c.free()
	_malhas_ok[nome] = m
	return m

# ---------------------------------------------------------------- montar
func _montar(id: String) -> void:
	var dd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/lugar_%s.json" % id))
	if id == "missoes":   # a boca da mina, ao lado das ruínas (mina.gd)
		dd.portas.append({"id": "mina", "x": Mina.PORTA_FORA.x, "z": Mina.PORTA_FORA.y})
		Mina.limpar_plantas(dd.plantas)
		Mina.limpar_bichos(dd.bichos)
	var no := Node3D.new()
	no.name = "Lugar_" + id
	var o: Vector2 = INFO[id].origem
	no.position = Vector3(o.x, 0, o.y)
	add_child(no)
	# retângulos de água no mundo (x0, z0, x1, z1), para o som da água chegar perto deles
	var rets: Array = []
	for a in dd.get("aguas", []):
		if a is Dictionary and a.has("ret"):
			rets.append([o.x + a.ret[0], o.y + a.ret[1], o.x + a.ret[2], o.y + a.ret[3]])
	if dd.has("queda"):
		rets.append([o.x + dd.queda[0] - dd.queda[2] / 2.0, o.y + dd.queda[1] - 1.0, o.x + dd.queda[0] + dd.queda[2] / 2.0, o.y + dd.queda[1] + 3.0])
	_aguas_mundo[id] = rets
	var p := {"d": dd, "no": no, "gente": [], "coletas": [], "bichos": [], "fogos": [], "lampadas": [], "marcos": []}
	var c: PackedByteArray = (dd.colisao as String).to_ascii_buffer()
	for i in c.size():
		c[i] -= 48
	if id == "missoes":
		Mina.bloquear_entrada(c, int(dd.largura))
	p["cel"] = c
	var cm := Marshalls.base64_to_raw(dd.relevo)
	var alt := PackedFloat32Array()
	alt.resize(cm.size() / 2)
	for i in alt.size():
		alt[i] = cm.decode_s16(i * 2) / 100.0
	p["alturas"] = alt
	# estas contas usam o lugar que está sendo montado
	origem = o; W = int(dd.largura); H = int(dd.altura); cel = c; alturas = alt
	p["astar"] = _grade_de_andar()
	_montar_chao(id, no, dd)
	_montar_agua(no, dd)
	_montar_pecas(no, dd, p)
	if id == "missoes":
		Mina.montar_entrada(self, no, p)
	_montar_plantas(no, dd)
	_montar_gente(no, dd, p)
	_montar_bichos(no, dd, p)
	for l in dd.luzes:
		var om := OmniLight3D.new()
		om.light_color = Color("#ffc877"); om.omni_range = l[3]; om.omni_attenuation = 1.2; om.light_energy = 0.0
		om.position = Vector3(l[0], l[1], l[2])
		no.add_child(om)
		p.lampadas.append(om)
	var fp: Dictionary = jogo.atividades.festas.ponto(id)
	if not fp.is_empty():
		dd.coisas.append(fp)   # a "Largada das festas" não vem do JSON
	for q in dd.coisas:
		if q.has("marco"):
			var mk := _por_marco(no, q.marco[0], q.marco[1], q.marco[2], (q.acao as String).trim_prefix("sair:") if (q.acao as String).begins_with("sair:") else "", id)
			p.marcos.append(mk)
			if q.get("acao") == "festa":
				p["marco_festa"] = mk
	_prontos[id] = p

func _grade_de_andar() -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = Rect2i(int(origem.x * 2), int(origem.y * 2), W * 2, H * 2)
	g.cell_size = Vector2.ONE
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	# a mesma folga do main._livre: a célula e as vizinhas dos lados
	var n := W * 2
	for j in H * 2:
		for i in n:
			var k := j * n + i
			if cel[k] != 0 or (i > 0 and cel[k - 1] != 0) or (i < n - 1 and cel[k + 1] != 0):
				g.set_point_solid(g.region.position + Vector2i(i, j), true)
	return g

const PEDACO_CHAO := 32   # vértices de 0,5 m: pedaços de 16 m
func _montar_chao(id: String, no: Node3D, dd: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/lugar.gdshader")
	var base := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	for k in ["ruido", "grama_det", "terra_det"]:
		m.set_shader_parameter(k, base.get_shader_parameter(k))
	m.set_shader_parameter("mascara", load("res://assets/texturas/lugares/mascara_%s.png" % id))
	m.set_shader_parameter("tamanho", Vector2(W, H))
	m.set_shader_parameter("origem", origem)
	if dd.has("praca"):
		m.set_shader_parameter("praca", Vector4(dd.praca[0], dd.praca[1], dd.praca[2], dd.praca[3]))
	for q in dd.get("estruturas", []):
		if q is Dictionary and q.get("tipo", "") == "chafariz":
			m.set_shader_parameter("fonte", Vector2(q.x, q.z))
	if id == "vila":
		m.set_shader_parameter("fonte", Vector2(39.0, 34.4))   # chafariz da praça
	m.set_shader_parameter("areia", float(dd.get("areia", 0.0)))
	m.set_shader_parameter("vermelha", float(dd.get("terra_vermelha", 0.0)))
	m.set_shader_parameter("mata", float(dd.get("tom_mata", 0.0)))
	_mats_chao.append(m)
	var nx := W * 2
	var nz := H * 2
	var lin := nx + 1
	for bz in range(0, nz, PEDACO_CHAO):
		for bx in range(0, nx, PEDACO_CHAO):
			var x1 := mini(bx + PEDACO_CHAO, nx)
			var z1 := mini(bz + PEDACO_CHAO, nz)
			var v := PackedVector3Array()
			var nr := PackedVector3Array()
			var ta := PackedFloat32Array()
			var ix := PackedInt32Array()
			for j in range(bz, z1 + 1):
				for i in range(bx, x1 + 1):
					var y := alturas[j * lin + i]
					v.append(Vector3(i * .5, y, j * .5))
					var hx := alturas[j * lin + mini(i + 1, nx)] - alturas[j * lin + maxi(i - 1, 0)]
					var hz := alturas[mini(j + 1, nz) * lin + i] - alturas[maxi(j - 1, 0) * lin + i]
					nr.append(Vector3(-hx, 1.0, -hz).normalized())
					ta.append_array([1.0, 0.0, 0.0, 1.0])
			var w := x1 - bx + 1
			for j in z1 - bz:
				for i in x1 - bx:
					var a := j * w + i
					ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_TANGENT] = ta; arr[Mesh.ARRAY_INDEX] = ix
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(0, m)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			no.add_child(mi)
	# o campo em volta, para não aparecer o fim do mundo com a câmera afastada
	var fora := load("res://assets/materiais/mat_terreno_chaofora.tres")
	var quads := [[-60, -60, W + 60, 0, float(dd.get("norte_y", 0.0))], [-60, 0, 0, H, 0.0], [W, 0, W + 60, H, 0.0], [-60, H, W + 60, H + 60, 0.0]]
	if dd.get("sem_fora", "") == "oeste":   # acampamento: a oeste é o Guaíba
		quads = [[11, -60, W + 60, 0, 0.0], quads[2], [11, H, W + 60, H + 60, 0.0]]
	if dd.get("sem_fora", "") == "sul":   # lagoa: ao sul é tudo água
		quads = [quads[0], [-60, 0, 0, 34, 0.0], [W, 0, W + 60, 34, 0.0]]
	for q in quads:
		var pm := PlaneMesh.new()
		pm.size = Vector2(q[2] - q[0], q[3] - q[1])
		pm.material = fora
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.position = Vector3((q[0] + q[2]) / 2.0, q[4] - .02, (q[1] + q[3]) / 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi)

func _montar_agua(no: Node3D, dd: Dictionary) -> void:
	for a in dd.aguas:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/agua_lugar.gdshader")
		m.set_shader_parameter("ruido", (load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial).get_shader_parameter("ruido"))
		m.set_shader_parameter("mascara", load("res://assets/texturas/lugares/mascara_%s.png" % dd.id))
		m.set_shader_parameter("tamanho", Vector2(W, H))
		m.set_shader_parameter("origem", origem)
		m.set_shader_parameter("corre", Vector2(a.corre[0], a.corre[1]))
		m.set_shader_parameter("ondas", 1.0 if dd.has("areia") else 0.0)
		if dd.has("queda") and a.y < 1.0:
			m.set_shader_parameter("queda", Vector3(dd.queda[0], float(dd.queda[1]) + float(dd.queda[5]) + .7, 2.3))
		var r: Array = a.ret
		var pm := PlaneMesh.new()
		pm.size = Vector2(r[2] - r[0], r[3] - r[1])
		pm.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.position = Vector3((r[0] + r[2]) / 2.0, a.y, (r[1] + r[3]) / 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi)
	if dd.has("queda"):
		_montar_cascata(no, dd.queda)

## Cortina d'água [x, z, largura, y de cima, y de baixo, avanço] e a névoa no pé dela.
func _montar_cascata(no: Node3D, q: Array) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cascata.gdshader")
	m.set_shader_parameter("ruido", (load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial).get_shader_parameter("ruido"))
	for camada in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 12
		for i in n + 1:
			var t := float(i) / n
			var y := lerpf(q[3] + .04, q[4] - .1, t * t)
			var z: float = q[1] + q[5] * (1.0 - pow(1.0 - t, 1.7)) + camada * .16
			var meia: float = q[2] * (.5 + t * .08) * (1.0 - camada * .25)
			for l in [-1.0, 1.0]:
				st.set_uv(Vector2((l + 1.0) / 2.0 + camada * .37, t))
				st.set_normal(Vector3(0, .35, .94))
				st.add_vertex(Vector3(q[0] + l * meia, y, z))
		for i in n:
			for k in [0, 1, 2, 1, 3, 2]:
				st.add_index(i * 2 + k)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi)
	var nv := _particulas(no, Vector3(q[0], q[4] + .1, q[1] + q[5] + .5), 42, 1.5, Color(.95, .98, 1.0, .34), .55, Vector3(q[2] * .5, .05, .4))
	nv.gravity = Vector3(0, -.5, .2)
	nv.initial_velocity_min = .7; nv.initial_velocity_max = 1.5

func _particulas(no: Node3D, pos: Vector3, n: int, vida: float, cor: Color, tam: float, caixa: Vector3) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n; c.lifetime = vida
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = caixa
	c.direction = Vector3.UP; c.spread = 25.0
	c.scale_amount_min = .5; c.scale_amount_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(cor, 0.0)); g.set_color(1, Color(cor, 0.0)); g.add_point(.25, cor)
	c.color_ramp = g
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * tam
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var gt := GradientTexture2D.new()
	gt.width = 32; gt.height = 32; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5)
	var gg := Gradient.new(); gg.set_color(0, Color.WHITE); gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	m.albedo_texture = gt
	qm.material = m
	c.mesh = qm
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.position = pos
	no.add_child(c)
	return c

func _montar_pecas(no: Node3D, dd: Dictionary, p: Dictionary) -> void:
	var grupos := {}
	for q in dd.pecas:
		if not grupos.has(q.n):
			grupos[q.n] = []
		grupos[q.n].append(q)
	for nome in grupos:
		var l: Array = grupos[nome]
		if l.size() >= 3 and not l[0].has("predio"):
			var dados := PackedFloat32Array()
			for q in l:
				_copia(dados, q.x, q.y, q.z, deg_to_rad(q.get("r", 0.0)), q.get("e", 1.0))
			_instancias(no, _malha_glb(nome), null, dados, true)
			continue
		for q in l:
			var mi := MeshInstance3D.new()
			mi.mesh = _malha_glb(nome)
			mi.position = Vector3(q.x, q.y, q.z)
			mi.rotation.y = deg_to_rad(q.get("r", 0.0))
			mi.scale = Vector3.ONE * float(q.get("e", 1.0))
			no.add_child(mi)
			if q.has("predio"):
				# materiais só dele, para ficar transparente quando o Juca passa atrás (main.predios)
				var b: Array = q.predio
				var pr := {"x": origem.x + b[0], "z": origem.y + b[1], "w": b[2], "d": b[3], "h": b[4], "mats": [], "fade": 1.0}
				for i in mi.mesh.get_surface_count():
					var nm = mi.mesh.surface_get_material(i).duplicate()
					mi.set_surface_override_material(i, nm)
					pr.mats.append(nm)
					if nm.get_meta("janela", false):
						jogo.mats_janela.append(nm)
				jogo.predios.append(pr)
			if q.has("placa"):
				_placa(mi, q.placa)
			for lt in q.get("letreiros", []):
				_placa(mi, lt[0], lt[1], lt[2], lt[3], lt[4])
			if nome == "roda_base":
				_roda_gigante(mi, p)
			elif nome == "pira":
				_fogo(no, p, Vector3(q.x, q.y + 2.05, q.z), .42)
			elif nome == "costelao":
				for dx in [-1.7, 1.7]:
					_fogo(no, p, Vector3(q.x + dx, q.y + .25, q.z), .4)
			if nome == "fogo_chao":
				_fogo(no, p, Vector3(q.x, q.y + .3, q.z), .5)
			elif nome == "ferraria":
				_fogo(no, p, Vector3(q.x + 3.2, q.y + 1.0, q.z - .8), .22)

## O nome do piquete na placa em branco do modelo (lugar e inclinação: blender/scripts/lugares/acampamento.py).
## y, z: meio da placa; larg: largura que cabe; tam: 1 = letra dos piquetes.
func _placa(peca: Node3D, texto: String, y := 2.72, z := 3.08, larg := 3.95, tam := 1.0) -> void:
	var fonte: Font = load("res://assets/fontes/Baloo2.ttf")
	var l := Label3D.new()
	l.text = texto
	l.font = fonte
	l.font_size = 96
	l.outline_size = 0
	l.modulate = Color("#ffd457")
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.pixel_size = minf(.0058 * tam, larg / fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	l.rotation.x = deg_to_rad(-24.0)
	l.position = Vector3(0, y, z) + l.basis.z * .06
	peca.add_child(l)

const RODA_EIXO := 5.8      # altura do cubo e raio das cabines (CUBO e R no acampamento.py)
const RODA_RAIO := 4.2
## O aro que gira e as dez cabines, que ficam sempre de pé (atualizar).
func _roda_gigante(base: Node3D, p: Dictionary) -> void:
	var aro := MeshInstance3D.new()
	aro.mesh = _malha_glb("roda_aro")
	aro.position.y = RODA_EIXO
	base.add_child(aro)
	var cabines: Array = []
	for k in 10:
		var c := MeshInstance3D.new()
		c.mesh = _malha_glb(["cabine_a", "cabine_b", "cabine_c"][k % 3])
		base.add_child(c)
		cabines.append(c)
	p["roda"] = {"aro": aro, "cabines": cabines, "a": 0.0}
	_girar_roda(p.roda, 0.0)

func _girar_roda(r: Dictionary, passo: float) -> void:
	r.a = fmod(float(r.a) + passo, TAU)
	(r.aro as Node3D).rotation.z = r.a
	for k in 10:
		var a: float = float(r.a) + k * TAU / 10.0
		(r.cabines[k] as Node3D).position = Vector3(cos(a) * RODA_RAIO, RODA_EIXO + sin(a) * RODA_RAIO, 0)

func _fogo(no: Node3D, p: Dictionary, pos: Vector3, tam: float) -> void:
	var f := _particulas(no, pos, 16, .7, Color(1.0, .55, .15, .85), tam, Vector3(tam * .7, .05, tam * .7))
	f.gravity = Vector3(0, 1.6, 0)
	f.initial_velocity_min = .3; f.initial_velocity_max = .8
	var s := _particulas(no, pos + Vector3(0, .8, 0), 12, 3.0, Color(.8, .78, .75, .22), tam * 1.7, Vector3(tam * .5, .1, tam * .5))
	s.gravity = Vector3(.25, .5, 0)
	s.initial_velocity_min = .3; s.initial_velocity_max = .6
	var l := OmniLight3D.new()
	l.light_color = Color("#ff9a45"); l.omni_range = 5.0; l.position = pos + Vector3(0, .6, 0)
	no.add_child(l)
	p.fogos.append(l)

## Uma cópia no formato do MultiMesh (3 linhas de 4: base e posição).
func _copia(b: PackedFloat32Array, x: float, y: float, z: float, a: float, e: float) -> void:
	var c := cos(a) * e
	var s := sin(a) * e
	b.append_array([c, 0.0, s, x, 0.0, e, 0.0, y, -s, 0.0, c, z])

func _instancias(no: Node3D, malha: Mesh, mat: Material, dados: PackedFloat32Array, sombra: bool, some := false) -> void:
	var g := Node3D.new()
	no.add_child(g)
	var n := InstanciasFixas.new()
	n.malha = malha
	n.dados = dados
	if mat:
		n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(n)
	n.dividir(jogo.PEDACO, mat != null)
	if some:
		g.add_to_group("capim_lugar")
		if jogo.graficos.modo == "leve" and not jogo.graficos.completo():
			for q in g.get_children():
				(q as InstanciasFixas).rarear(true)

## Modo leve dos gráficos (graficos.gd): metade do capim também aqui.
func rarear(leve: bool) -> void:
	for g in get_tree().get_nodes_in_group("capim_lugar"):
		for q in g.get_children():
			(q as InstanciasFixas).rarear(leve)

## Clareiras: onde a festa monta a praça, as árvores grandes ficam de fora (não cobrem a câmera). Em m locais.
const CLAREIRAS := {"mata": Rect2(26.0, 35.0, 22.0, 22.0)}

func _montar_plantas(no: Node3D, dd: Dictionary) -> void:
	for nome in dd.plantas:
		var l: Array = dd.plantas[nome]
		if CLAREIRAS.has(dd.id) and (nome.begins_with("ara") or nome.begins_with("arv") or nome.begins_with("pin")):
			var r: Rect2 = CLAREIRAS[dd.id]
			var sobra: Array = []
			for i in range(0, l.size(), 4):
				if not r.has_point(Vector2(l[i], l[i + 1])):
					sobra.append_array(l.slice(i, i + 4))
			l = sobra
		var dados := PackedFloat32Array()
		for i in range(0, l.size(), 4):
			var y := altura(origem.x + l[i], origem.y + l[i + 1])
			_copia(dados, l[i], y, l[i + 1], l[i + 2], l[i + 3])
		if nome.begins_with("arv") or nome.begins_with("ara") or nome.begins_with("pin") or nome == "umbu":
			_sombras_chao(no, l, 1.7)
		if PLANTAS_GLB.has(nome):
			_instancias(no, _malha_glb(PLANTAS_GLB[nome]), null, dados, nome != "junco")
			continue
		var pl: Array = PLANTAS[nome]
		for par in pl[0]:
			_instancias(no, load("res://assets/malhas/malha_%s.res" % par[0]), load(par[1] if (par[1] as String).begins_with("res://") else "res://assets/materiais/%s.tres" % par[1]), dados, pl[1], pl[2])

func _montar_gente(no: Node3D, dd: Dictionary, p: Dictionary) -> void:
	for n in dd.gente:
		var o := pessoa(n.id, str(n.get("nome", "")))
		o.scale = Vector3.ONE * float(n.get("esc", 1.0))
		no.add_child(o)
		o.rotation.y = n.f
		var g := {"n": n, "o": o, "anim": o.find_child("AnimationPlayer", true, false), "x": origem.x + n.x, "z": origem.y + n.z, "f": n.f, "i": 0, "t": 1.0, "atual": ""}
		if n.id == "gaiteiro":
			_gaita(o)
		p.gente.append(g)
	# coleta do dia (pinhão, marcela, relíquia...) e o objeto perdido do delegado
	var l: Array = dd.coleta.duplicate()
	for i in l.size():
		p.coletas.append(_por_coleta(no, l[i], str(i)))
	for c in jogo.atividades.ESCONDERIJOS.get(dd.id, []):
		p.coletas.append(_por_coleta(no, {"tipo": "achado", "x": c[0], "z": c[1]}, "achado%d" % p.coletas.size()))

func _por_coleta(no: Node3D, c: Dictionary, k: String) -> Dictionary:
	var o := Node3D.new()
	var mi := MeshInstance3D.new()
	if COLETA_GLB.has(c.tipo):
		mi.mesh = _malha_glb(COLETA_GLB[c.tipo])
		mi.scale = Vector3.ONE * {"reliquia": 1.3, "pinhao": 1.25}.get(c.tipo, 1.0)
	elif c.tipo == "erva":
		mi.mesh = load("res://assets/malhas/malha_natureza_arbusto1.res")
		mi.material_override = load("res://assets/materiais/mat_natureza_misto.tres")
	else:
		var i: Node3D = Node3D.new()
		jogo.hud._modelo_icone(i, "concha" if c.tipo == "concha" else "achado")
		i.scale = Vector3.ONE * .55
		o.add_child(i)
	o.add_child(mi)
	var y := altura(origem.x + c.x, origem.y + c.z)
	o.position = Vector3(c.x, y, c.z)
	# um anel discreto no chão mostra que dá para pegar
	var an := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = .43; t.outer_radius = .48; t.rings = 24; t.ring_segments = 5
	an.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, .88, .4, .75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	an.material_override = m
	an.position.y = .06
	an.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.add_child(an)
	no.add_child(o)
	return {"c": c, "k": k, "o": o, "y": y}

## Anel no chão e uma seta que balança em cima. Nas saídas (lado) a seta aponta para fora, com o nome do vizinho.
func _por_marco(no: Node3D, x: float, z: float, alto: float, lado := "", id := "") -> Node3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, .8, .25)
	var o := Node3D.new()
	o.position = Vector3(x, 0.0 if id == "sitio" else altura(origem.x + x, origem.y + z), z)
	var anel := TorusMesh.new()
	anel.inner_radius = .72; anel.outer_radius = .84; anel.rings = 32; anel.ring_segments = 5
	var ponta := PrismMesh.new()
	ponta.size = Vector3(.8, .5, .06)
	var haste := BoxMesh.new()
	haste.size = Vector3(.3, .42, .06)
	var seta := Node3D.new()
	seta.name = "Seta"
	var bico := Node3D.new()   # o desenho aponta para baixo; gira para o lado da saída
	bico.rotation.z = {"oeste": -PI / 2, "leste": PI / 2, "norte": PI}.get(lado, 0.0)
	seta.add_child(bico)
	if lado != "":
		var l := Label3D.new()
		l.text = INFO[LADOS[id][lado]].curto
		l.font = load("res://assets/fontes/Baloo2.ttf")
		l.font_size = 72
		l.outline_size = 22
		l.modulate = Color("#fff3d0")
		l.outline_modulate = Color("#3a2413")
		l.pixel_size = .0085
		l.position.y = 1.0
		if lado in ["oeste", "norte"]:   # no alto da tela o nome em cima da seta sumiria atrás das placas: vai ao lado
			l.position = Vector3(.75, .1, 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.no_depth_test = true
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		seta.add_child(l)
	for q in [[anel, o, .12], [ponta, bico, 0.0], [haste, bico, .45]]:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.material_override = m
		mi.position.y = q[2]
		if q[0] == ponta:
			mi.rotation.z = PI   # bico para baixo
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(q[1] as Node3D).add_child(mi)
	seta.position.y = alto
	o.set_meta("alto", alto)
	o.add_child(seta)
	no.add_child(o)
	return o

## A gaita do Tio Nestor: dois caixotes vermelhos e o fole, na frente do peito.
func _gaita(o: Node3D) -> void:
	for q in [[-.13, "#a8332a", .1], [0.0, "#2b2b2e", .16], [.13, "#a8332a", .1]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(.16, .26, q[2])
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(q[1])
		mi.material_override = m
		mi.position = Vector3(.3, .62, q[0])
		o.add_child(mi)

func _montar_bichos(no: Node3D, dd: Dictionary, p: Dictionary) -> void:
	for b in dd.bichos:
		var o: Node3D = jogo._cena(jogo.CENAS_ANIMAIS[b.tipo])
		if jogo.BICHOS.PELAGENS.has(b.tipo):
			var pel: Array = jogo.BICHOS.PELAGENS[b.tipo]
			jogo.BICHOS.pintar(o, b.tipo, pel[p.bichos.size() % pel.size()])
		# bicho anda em coordenadas do mundo (main._animais): fora do nó do lugar, num nó só deles
		var g := Node3D.new()
		g.top_level = true
		no.add_child(g)
		g.add_child(o)
		var r: Array = b.area
		p.bichos.append({"o": o, "type": b.tipo, "b": [origem.x + r[0], origem.y + r[1], origem.x + r[2], origem.y + r[3]], "x": origem.x + b.x, "z": origem.y + b.z,
			"tx": 0.0, "tz": 0.0, "w": randf_range(.5, 3.0), "ph": randf() * 6.0, "face": randf() * 6.0, "isca": null, "pernas": jogo._pernas(o), "anim": o.find_child("AnimationPlayer", true, false)})

## Cor do campo e geada iguais às do sítio (main.aplicar_estacao e _aplicar_geada).
func aplicar_estacao() -> void:
	var b := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	for m in _mats_chao:
		for k in ["grama_quente", "grama", "grama_fechada", "geada"]:
			var v = b.get_shader_parameter(k)
			if v != null:
				(m as ShaderMaterial).set_shader_parameter(k, v)

# ---------------------------------------------------------------- salvar
## Onde o Juca está ([id, x, z, ângulo] em metros do lugar), ou vazio no sítio.
func coletar() -> Array:
	if ativo == "":
		return []
	var p: Array = jogo.interiores.posicao_salva()
	return [ativo, p[0] - origem.x, p[1] - origem.y, p[2]]

## Volta para o lugar salvo (depois que o HUD existe).
func retomar(l: Array) -> void:
	if l.size() < 4 or not INFO.has(str(l[0])) or str(l[0]) == "sitio":
		return
	_entrar(str(l[0]))
	var x := float(l[1]); var z := float(l[2]); var f := float(l[3])
	# posição que não cabe no lugar (save estragado): chega pela entrada daquele lugar
	if not (x >= 0.0 and x <= W and z >= 0.0 and z <= H and absf(f) < 1000.0):
		var c: Array = d.chegada
		x = c[0]; z = c[1]; f = c[2]
	_por_juca(origem.x + x, origem.y + z, f)

## Sombra de contato das árvores: um MultiMesh de manchas macias no chão (uma chamada de desenho por tipo).
## l: lista [x, z, ângulo, escala, ...]; raio em metros para escala 1.
func _sombras_chao(no: Node3D, l: Array, raio: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	pm.material = Graficos_sombra_material()
	mm.mesh = pm
	mm.instance_count = l.size() / 4
	for i in range(0, l.size(), 4):
		var e: float = float(l[i + 3]) * raio
		var y := altura(origem.x + l[i], origem.y + l[i + 1]) + 0.04
		mm.set_instance_transform(i / 4, Transform3D(Basis.from_scale(Vector3(e, 1.0, e)), Vector3(l[i], y, l[i + 1])))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 20, 400))
	no.add_child(mi)

func Graficos_sombra_material() -> Material:
	var gr := preload("res://scripts/graficos.gd")
	if gr._mat_sombra == null:
		var tmp := Node3D.new()
		gr.sombra_contato(tmp, 0.1)   # cria o material compartilhado
		tmp.free()
	return gr._mat_sombra
