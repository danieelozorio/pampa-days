extends Node3D
## A roça: quadrados de 1 m afofados, molhados e plantados, e o crescimento das culturas.
## Cada pé ocupa 1 quadrado; um saco de semente planta 3 × 3.

const M := "res://assets/malhas/malha_%s.res"
const MAT := "res://assets/materiais/%s.tres"
const GLB := "res://assets/modelos/culturas/%s.glb"

## Um pé pronto foi colhido: quadrado, cultura, a malha que estava lá e onde (para efeitos de colheita).
signal colhido(q: Vector2i, cultura: String, malha: Mesh, onde: Transform3D)

var jogo: Node
var arado := {}      # Vector2i -> true
var molhado := {}    # Vector2i -> true
var plantas := {}    # Vector2i -> {cultura, dias, estagio, no}
var tiles := {}      # Vector2i -> true (o desenho é das cópias em _terra)
var mato := {}       # Vector2i -> [[MultiMesh, índice], ...]

var mats := {}

func iniciar(j: Node) -> void:
	jogo = j
	_preparar_materiais()
	_indexar_mato()
	# o primeiro canteiro já vem afofado
	for l in jogo.mapa.get("lavouras", []):
		if l.get("arado", false):
			var r: Array = l.r
			for x in range(int(r[0]), int(r[0] + r[2])):
				for z in range(int(r[1]), int(r[1] + r[3])):
					_afofar(Vector2i(x, z))

func _preparar_materiais() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#6F9A35")
	m.roughness = 1.0
	mats["talo"] = m
	# terra afofada: textura de torrões feita aqui (sem arquivo), presa ao mundo
	# para os quadrados vizinhos emendarem sem costura; molhada fica escura e brilha um pouco
	var tex := _texturas_terra()
	mat_terra = ShaderMaterial.new()
	mat_terra.shader = load("res://assets/shaders/terra_roca.gdshader")
	mat_terra.set_shader_parameter("cor_terra", tex[0])
	mat_terra.set_shader_parameter("normal_terra", tex[1])
	mat_terra.set_shader_parameter("ruido", load("res://assets/texturas/terreno_ruido.png"))

## Textura de terra revolvida (256 px, emenda nas bordas): torrões, grãos claros e
## pontinhos de palha. Devolve [cor, normal].
func _texturas_terra() -> Array:
	const T := 256
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = .012
	ruido.fractal_octaves = 4
	var torrao := FastNoiseLite.new()
	torrao.seed = 11
	torrao.noise_type = FastNoiseLite.TYPE_CELLULAR
	torrao.frequency = .07
	torrao.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	torrao.fractal_type = FastNoiseLite.FRACTAL_NONE
	var img_r := ruido.get_seamless_image(T, T)
	var img_t := torrao.get_seamless_image(T, T)
	var miudo := FastNoiseLite.new()
	miudo.seed = 3
	miudo.frequency = .09
	miudo.fractal_octaves = 3
	var img_g := miudo.get_seamless_image(T, T)
	var cor := Image.create(T, T, false, Image.FORMAT_RGB8)
	var alto := Image.create(T, T, false, Image.FORMAT_L8)
	var escuro := Color("#3E2111")
	var medio := Color("#6E4127")
	var claro := Color("#93613D")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in T:
		for x in T:
			var r := img_r.get_pixel(x, y).r            # manchas grandes
			var t := clampf(img_t.get_pixel(x, y).r * 1.5, 0.0, 1.0)   # 0 entre torrões, 1 no meio
			var g := img_g.get_pixel(x, y).r               # terra solta, miúda
			var h := t * .3 + g * .42 + r * .28
			var c := escuro.lerp(medio, smoothstep(.05, .45, h)).lerp(claro, smoothstep(.55, .95, h))
			c = c.lerp(Color("#5A3A28"), (r - .5) * .5)
			c = c * (.92 + rng.randf() * .16)
			cor.set_pixel(x, y, c)
			alto.set_pixel(x, y, Color(h, h, h))
	# grãozinhos claros e fiapos de palha
	for i in 260:
		var x := rng.randi() % T
		var y := rng.randi() % T
		var c := Color("#B59A78") if i % 3 else Color("#C9B06A")
		var comp := 1 if i % 3 else rng.randi_range(2, 4)
		var dx := rng.randi_range(0, 1)
		for k in comp:
			cor.set_pixel((x + k * dx) % T, (y + k * (1 - dx)) % T, c * (.85 + rng.randf() * .2))
			alto.set_pixel((x + k * dx) % T, (y + k * (1 - dx)) % T, Color.WHITE)
	cor.generate_mipmaps()
	alto.bump_map_to_normal_map(5.0)
	alto.generate_mipmaps()
	return [ImageTexture.create_from_image(cor), ImageTexture.create_from_image(alto)]

## A ponte abriu a lavoura de lá: o capim de lá também passa a sumir ao afofar.
func reindexar_mato() -> void:
	mato.clear()
	_indexar_mato()
	for q in arado:
		mato.erase(q)

## Guarda quais cópias de capim e plantinhas ficam em cada quadrado de lavoura
## (para sumirem quando o Juca afofa a terra).
func _indexar_mato() -> void:
	var veg: Node = jogo.mundo.find_child("Vegetacao", true, false)
	if veg == null:
		return
	for n in veg.get_children():
		var mmi := n as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		var mm := mmi.multimesh
		for i in mm.instance_count:
			var p := mm.get_instance_transform(i).origin
			var q := Vector2i(int(floor(p.x)), int(floor(p.z)))
			if not _perto_de_lavoura(q):
				continue
			if not mato.has(q):
				mato[q] = []
			mato[q].append([mm, i])

func _perto_de_lavoura(q: Vector2i) -> bool:
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if not jogo.lavoura_em(q.x + dx + .5, q.y + dz + .5).is_empty():
				return true
	return false

# ---------------------------------------------------------------- consultas
func tem_planta(q: Vector2i) -> bool:
	return plantas.has(q)

func pronta(q: Vector2i) -> bool:
	return plantas.has(q) and plantas[q].estagio == 2

func esta_arado(q: Vector2i) -> bool:
	return arado.has(q)

func esta_molhado(q: Vector2i) -> bool:
	return molhado.has(q)

## Motivo para não poder afofar (vazio se pode).
func erro_arar(q: Vector2i) -> String:
	if jogo.lavoura_em(q.x + .5, q.y + .5).is_empty():
		return "Só dá para afofar a terra dentro da lavoura."
	if jogo.limpeza.tem(q):
		var ob: Dictionary = jogo.limpeza.em(q)
		var info: Dictionary = Itens.OBSTACULOS[ob.tipo]
		return "Tem %s aqui: tire com %s primeiro." % [info.nome.to_lower(), "o machado" if info.ferramenta == "machado" else "a picareta"]
	if arado.has(q):
		return "Esta terra já está afofada."
	return ""

# ---------------------------------------------------------------- ações
var _aparado := {}   # quadrados vizinhos de canteiro cujo capim já foi rebaixado

func arar(q: Vector2i) -> void:
	for c in mato.get(q, []):
		(c[0] as MultiMesh).set_instance_transform(c[1], Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -5, 0)))
	mato.erase(q)
	# o capim alto da borda do canteiro fica baixinho, para a roça não sumir no mato
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var v := q + Vector2i(dx, dz)
			if (dx == 0 and dz == 0) or arado.has(v) or _aparado.has(v):
				continue
			_aparado[v] = true
			for c in mato.get(v, []):
				var mm := c[0] as MultiMesh
				var tr := mm.get_instance_transform(c[1])
				tr.basis = tr.basis.scaled(Vector3(1, .3, 1))
				mm.set_instance_transform(c[1], tr)
	_afofar(q)
	if jogo.irrigacao != null and jogo.irrigacao.cobre(q):
		molhado[q] = true
		_pintar_tile(q)

func _afofar(q: Vector2i) -> void:
	arado[q] = true
	tiles[q] = true
	_suja_terra()

func regar(q: Vector2i) -> bool:
	if not arado.has(q) or molhado.has(q):
		return false
	molhado[q] = true
	_pintar_tile(q)
	return true

func _pintar_tile(_q: Vector2i) -> void:
	_suja_terra()

## Planta um saco em volta do quadrado (3 × 3). Devolve quantos pés pegaram.
func plantar_saco(centro: Vector2i, cultura: String) -> int:
	var n := 0
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q := centro + Vector2i(dx, dz)
			if arado.has(q) and not plantas.has(q):
				plantas[q] = {"cultura": cultura, "dias": 0, "estagio": 0, "no": null}
				_montar_planta(q)
				n += 1
	return n

## Quantos quadrados do 3 × 3 aceitam semente.
func vagas_saco(centro: Vector2i) -> int:
	var n := 0
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q := centro + Vector2i(dx, dz)
			if arado.has(q) and not plantas.has(q):
				n += 1
	return n

## Colhe o pé pronto e devolve o item (vazio se não havia o que colher).
func colher(q: Vector2i) -> String:
	if not pronta(q):
		return ""
	var p: Dictionary = plantas[q]
	var c: Dictionary = Itens.CULTURAS[p.cultura]
	var malha := malha_de(q)
	if malha != null:
		colhido.emit(q, p.cultura, malha, lugar_do_pe(q))
	if c.has("rebrota"):
		# fica o pé sem fruta (estágio 3) e volta a dar fruta depois de alguns dias regados
		p.estagio = 3
		p.dias = 0
		_montar_planta(q)
	else:
		if p.no:
			p.no.queue_free()
		plantas.erase(q)
		_suja_pes()
	return c.item

## Virada do dia: o que foi regado cresce um dia; a terra seca; com chuva, tudo amanhece molhado.
## virou: índice da estação nova quando a estação muda hoje (-1 se não muda). O que não
## serve para a estação nova murcha antes de crescer (pronta ou não: colha antes da virada).
## geada_forte: milho e abóbora (Calendario.SENSIVEIS_GEADA) não crescem esta noite.
func nova_manha(chuva: bool, virou: int = -1, geada_forte := false) -> Dictionary:
	var prontas := 0
	var secas := 0
	var queimadas := 0
	var murchas := {}   # cultura -> quantos pés
	if virou >= 0:
		for q in plantas.keys():
			var p: Dictionary = plantas[q]
			if not Calendario.cultura_serve(p.cultura, virou):
				murchas[p.cultura] = int(murchas.get(p.cultura, 0)) + 1
				if p.no:
					p.no.queue_free()
				plantas.erase(q)
	for q in plantas:
		var p: Dictionary = plantas[q]
		if molhado.has(q):
			if p.estagio == 3:
				if not (geada_forte and p.cultura in Calendario.SENSIVEIS_GEADA):
					p.dias += 1
					if p.dias == int(Itens.CULTURAS[p.cultura].rebrota) - 1:
						_montar_planta(q)   # perto de rebrotar: ganha flor
			elif p.estagio < 2:
				if geada_forte and p.cultura in Calendario.SENSIVEIS_GEADA:
					queimadas += 1
				else:
					p.dias += 1
		elif p.estagio < 2:
			secas += 1
		if p.estagio == 3:
			if p.dias >= int(Itens.CULTURAS[p.cultura].rebrota):
				p.estagio = 2
				_montar_planta(q)
				prontas += 1
			continue
		var total: int = Itens.CULTURAS[p.cultura].dias
		var e := 2 if p.dias >= total else (1 if p.dias * 3 >= total else 0)
		if e != p.estagio:
			p.estagio = e
			_montar_planta(q)
			if e == 2:
				prontas += 1
	molhado.clear()
	if chuva:
		for q in arado:
			molhado[q] = true
	_suja_terra()
	_suja_pes()   # as fases do meio (broto, em desenvolvimento) mudam com os dias
	return {"prontas": prontas, "secas": secas, "murchas": murchas, "queimadas": queimadas}

# ---------------------------------------------------------------- modelos das plantas
## Cada cultura tem um .glb (blender/scripts/culturas) com uma malha por fase e variação: <cultura>_<fase>_<a|b|c>.
## Fases do desenho (as regras só conhecem os estágios 0 a 3 e os dias): 0 recém-plantada, 1 broto, 2 jovem,
## 3 em desenvolvimento, 4 pronta, 5 colhida, 6 rebrotando, 7 (opcional) copa se refazendo.
static func fase_de(cultura: String, estagio: int, dias: int, tem_7 := false) -> int:
	match estagio:
		0:
			return 0 if dias == 0 else 1
		1:
			return 3 if dias * 3 >= int(Itens.CULTURAS[cultura].dias) * 2 else 2
		2:
			return 4
	var brota := maxi((int(Itens.CULTURAS[cultura].get("rebrota", 2)) - 1) / 2, 1)
	if dias < brota:
		return 5
	return 7 if tem_7 and dias > brota else 6

## O jeito de cada uma no vento: metros do balanço, metros que deita na rajada, ritmo, altura.
const VENTO := {
	"cenoura": [.05, .07, 2.3, .4], "milho": [.07, .17, 1.05, 1.4], "trigo": [.07, .26, 1.7, .8],
	"tomate": [.035, .05, 1.6, .9], "morango": [.025, .035, 2.2, .2], "abobora": [.03, .05, 1.3, .35],
	"batata_doce": [.025, .04, 1.9, .22], "uva": [.03, .045, 1.4, 1.1], "erva_mate": [.035, .07, 1.3, .9],
}
static var _malhas := {}     # cultura -> {fase: [malhas]}
static var _mats_planta := {}

static func tem_modelo(cultura: String) -> bool:
	return not _malhas_da(cultura).is_empty()

static func _malhas_da(cultura: String) -> Dictionary:
	if not _malhas.has(cultura):
		var r := {}
		if ResourceLoader.exists(GLB % cultura):
			var c: Node = (load(GLB % cultura) as PackedScene).instantiate()
			for mi in c.find_children("*", "MeshInstance3D", true, false):
				var nome := String(mi.name).trim_prefix(cultura + "_")   # "4_a", ou uma peça avulsa ("fim")
				var k: Variant = int(nome.left(1)) if nome.left(1).is_valid_int() else nome
				if not r.has(k):
					r[k] = []
				r[k].append((mi as MeshInstance3D).mesh)
			c.free()
		_malhas[cultura] = r
	return _malhas[cultura]

static func _malhas_de(cultura: String, fase: int) -> Array:
	var r := _malhas_da(cultura)
	while fase > 0 and not r.has(fase):
		fase -= 1
	return r[fase]

## Material da cultura (um só para todos os pés). Também serve à horta da avó e às plantas dos lugares.
static func material_de(cultura: String) -> ShaderMaterial:
	if not _mats_planta.has(cultura):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/planta_vento.gdshader")
		var v: Array = VENTO.get(cultura, [.04, .06, 1.6, .6])
		m.set_shader_parameter("forca", v[0])
		m.set_shader_parameter("curva_rajada", v[1])
		m.set_shader_parameter("ritmo", v[2])
		m.set_shader_parameter("altura_ref", v[3])
		m.set_shader_parameter("brilho_rajada", .22 if cultura == "trigo" else .06)
		_mats_planta[cultura] = m
	return _mats_planta[cultura]

func _fase_em(q: Vector2i) -> int:
	var p: Dictionary = plantas[q]
	return fase_de(p.cultura, p.estagio, p.dias, _malhas_da(p.cultura).has(7))

## A malha que está no quadrado (null se não há pé ou se a cultura não tem modelo próprio).
func malha_de(q: Vector2i) -> Mesh:
	if not plantas.has(q) or not tem_modelo(plantas[q].cultura):
		return null
	var l := _malhas_de(plantas[q].cultura, _fase_em(q))
	return l[absi(hash(q * 7 + Vector2i(3, 1))) % l.size()]

const TOPO := .08   # altura do alto do camalhão, onde o pé nasce

## Lugar do pé: sempre o mesmo para o mesmo quadrado, com um pouco de giro, tamanho, inclinação e desvio,
## para a fileira ficar alinhada sem parecer carimbo. A parreira não se mexe: os arames têm de emendar.
func lugar_do_pe(q: Vector2i) -> Transform3D:
	var o := Vector3(q.x + .5, TOPO, q.y + .5)
	if plantas.has(q) and plantas[q].cultura == "uva":
		return Transform3D(Basis.IDENTITY, o)
	var h := absi(hash(q))
	var s := func(k: int) -> float: return float((h >> k) & 255) / 255.0 - .5
	var b := Basis(Vector3.UP, s.call(1) * .55)
	b = Basis(Vector3(s.call(9), 0, s.call(5)).normalized() if h & 6 else Vector3.RIGHT, s.call(12) * .11) * b
	var e: float = 1.0 + s.call(17) * .17
	return Transform3D(b * Basis.from_scale(Vector3(e, e * (1.0 + s.call(20) * .12), e)), o + Vector3(s.call(3) * .09, 0, s.call(14) * .07))

# ---- desenho em lotes: os pés iguais de um pedaço do mapa saem numa chamada só
const LOTE := 16.0
var mat_terra: ShaderMaterial
var _nos := {}               # chave -> MultiMeshInstance3D
var _pes_sujos := false
var _terra_suja := false

func _suja_pes() -> void:
	if not _pes_sujos:
		_pes_sujos = true
		_refazer_pes.call_deferred()
	_suja_terra()   # a sombra no pé de cada planta mora na terra

func _suja_terra() -> void:
	if not _terra_suja:
		_terra_suja = true
		_refazer_terra.call_deferred()

## Para quem muda `plantas` por fora (capturas).
func remontar() -> void:
	_suja_pes()

func _por(lotes: Dictionary, malha: Mesh, mat: Material, sombra: bool, q: Vector2i, t: Transform3D, extra := []) -> void:
	var k := [malha, Vector2i((Vector2(q) / LOTE).floor())]
	if not lotes.has(k):
		lotes[k] = [PackedFloat32Array(), mat, sombra]
	var b := t.basis
	lotes[k][0].append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z] + extra)

func _desenhar(grupo: String, lotes: Dictionary, com_dados := false) -> void:
	var velhos: Dictionary = _nos.get(grupo, {})
	var novos := {}
	for k in lotes:
		var n: MultiMeshInstance3D = velhos.get(k)
		if n == null:
			n = MultiMeshInstance3D.new()
			n.multimesh = MultiMesh.new()
			n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			n.multimesh.use_custom_data = com_dados
			n.multimesh.mesh = k[0]
			n.material_override = lotes[k][1]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lotes[k][2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.extra_cull_margin = .4
			add_child(n)
		var d: PackedFloat32Array = lotes[k][0]
		n.multimesh.instance_count = d.size() / (16 if com_dados else 12)
		n.multimesh.buffer = d
		novos[k] = n
	for k in velhos:
		if not novos.has(k):
			velhos[k].queue_free()
	_nos[grupo] = novos

func _refazer_pes() -> void:
	_pes_sujos = false
	var lotes := {}
	for q in plantas:
		var c: String = plantas[q].cultura
		if not tem_modelo(c):
			continue
		var t := lugar_do_pe(q)
		_por(lotes, malha_de(q), material_de(c), _fase_em(q) >= 2 or c == "uva", q, t)
		if c == "uva" and (not plantas.has(q + Vector2i(1, 0)) or plantas[q + Vector2i(1, 0)].cultura != "uva"):
			_por(lotes, _malhas_da("uva").fim[0], material_de("uva"), true, q, t)
	_desenhar("pes", lotes)

const VIZ := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

func _refazer_terra() -> void:
	_terra_suja = false
	if _malha_da_terra == null:
		_malha_da_terra = _malha_terra()
	var lotes := {}
	var soltos := {}
	var miudezas := _malhas_da("terra")
	for q in tiles:
		var viz := 0
		var molha := 0
		for i in 8:
			if arado.has(q + VIZ[i]):
				viz |= 1 << i
				if molhado.has(q + VIZ[i]):
					molha |= 1 << i
			elif molhado.has(q):
				molha |= 1 << i   # para a grama a terra molhada não clareia
		var sombra: float = [0.0, .15, .45, .75, 1.0, .7, .9, 1.0][_fase_em(q)] if plantas.has(q) else 0.0
		_por(lotes, _malha_da_terra, mat_terra, false, q, Transform3D(Basis.IDENTITY, Vector3(q.x + .5, .012, q.y + .5)),
			[1.0 if molhado.has(q) else 0.0, viz / 255.0, molha / 255.0, sombra])
		# torrões, palha e folha seca: poucos no meio, mais na beira
		if miudezas.is_empty():
			continue
		var h := absi(hash(q * 13))
		for k in (1 if viz == 255 else 3):
			var tipo: String = ["torrao", "torrao", "folha", "palha", "torrao", "folha"][(h >> (k * 3)) % 6]
			var g := float((h >> (k * 5)) & 63) / 63.0 * TAU
			var r := .3 + .22 * float((h >> (k * 4 + 7)) & 15) / 15.0
			var p := Vector3(cos(g) * r, 0, clampf(sin(g) * r * 1.3, -.5, .5))
			p.y = .012 + .085 * pow(.5 + .5 * cos(p.z * TAU), .8) * (1.0 if viz == 255 else .5)
			_por(soltos, miudezas[tipo][0], material_de("terra"), false, q, Transform3D(Basis(Vector3.UP, g * 3.0) * Basis.from_scale(Vector3.ONE * (.8 + .5 * float((h >> k) & 7) / 7.0)), p + Vector3(q.x + .5, 0, q.y + .5)))
	_desenhar("terra", lotes, true)
	_desenhar("soltos", soltos)

var _malha_da_terra: ArrayMesh
## Quadrado de 1 m com saia de 0,2 m, plano: quem levanta o camalhão é o terra_roca.gdshader.
func _malha_terra() -> ArrayMesh:
	var xs := [-.7, -.6, -.5, -.3, -.1, .1, .3, .5, .6, .7]
	var zs := [-.7, -.6, -.5, -.42, -.34, -.26, -.18, -.09, 0.0, .09, .18, .26, .34, .42, .5, .6, .7]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for z in zs:
		for x in xs:
			v.append(Vector3(x, 0, z)); n.append(Vector3.UP); uv.append(Vector2.ZERO)
	var w := xs.size()
	for j in zs.size() - 1:
		for i in w - 1:
			var a := j * w + i
			ix.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-.7, -.05, -.7), Vector3(1.4, .25, 1.4))
	return m

## Geada da manhã nas lavouras (main._aplicar_geada).
func gear(g: float) -> void:
	mat_terra.set_shader_parameter("geada", g)
	for c in _mats_planta:
		_mats_planta[c].set_shader_parameter("geada", g)

func _peca(pai: Node3D, malha: String, mat, pos := Vector3.ZERO, esc := 1.0, rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load(M % malha)
	mi.material_override = mat if mat is Material else load(MAT % mat)
	mi.position = pos
	mi.scale = Vector3.ONE * esc
	mi.rotation.y = rot
	pai.add_child(mi)
	return mi

func _montar_planta(q: Vector2i) -> void:
	var p: Dictionary = plantas[q]
	if p.no:
		p.no.queue_free()
		p.no = null
	if tem_modelo(p.cultura):
		_suja_pes()
		return
	var n := Node3D.new()
	n.position = Vector3(q.x + .5, .04, q.y + .5)
	n.rotation.y = float(hash(q) % 628) / 100.0
	n.scale = Vector3.ONE * (ESCALA_PE if p.estagio < 2 else ESCALA_ADULTO)
	add_child(n)
	p.no = n
	montar_cultura(n, p.cultura, p.estagio, p.estagio == 3 and p.dias >= int(Itens.CULTURAS[p.cultura].rebrota) - 1)

## Os pés ficam um terço maiores que o modelo base, para lerem bem na câmera do jogo.
const ESCALA_PE := 1.5          # semente e broto
const ESCALA_ADULTO := 1.2      # pé adulto: menor, para dar para ver cada pé num 3 × 3 inteiro

## Cores das folhas de quem ainda não tem modelo próprio: [base, ponta].
const FOLHAS := {
	"erva_mate": ["#1f5a30", "#4c9a50"], # verde bem escuro e grosso
	"erva_mate_novo": ["#6fa83a", "#c2e86a"],   # brotos novos
}
var _folhas := {}

## Material de folha com vento. escuro: pé já colhido (folha mais escura e cansada).
func _folha(cultura: String, escuro := false) -> ShaderMaterial:
	var chave := "%s%s" % [cultura, escuro]
	if not _folhas.has(chave):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/planta_lisa.gdshader")
		var f: Array = FOLHAS[cultura]
		var k := .62 if escuro else 1.0
		m.set_shader_parameter("base", Color(f[0]) * Color(k, k, k))
		m.set_shader_parameter("ponta", Color(f[1]) * Color(k, k, k))
		m.set_shader_parameter("altura_ref", .5 if cultura != "milho" else 1.0)
		if cultura.begins_with("erva_mate"):
			m.set_shader_parameter("rugosidade", .4)
		_folhas[chave] = m
	return _folhas[chave]

func _cil(pai: Node3D, pos: Vector3, raio: float, alt: float, cor: String, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raio
	cm.bottom_radius = raio
	cm.height = alt
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(cor)
	mat.roughness = 1.0
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)

## Folha comprida e lustrosa (elipse achatada) saindo para fora; incl: quanto sobe (0 = deitada).
func _folha_longa(pai: Node3D, mat, pos: Vector3, comp: float, rot: float, incl: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load(M % "esfera_baixa")
	mi.material_override = mat
	# eixo x da elipse aponta para fora; o centro da folha fica meio comprimento adiante
	var b := Basis(Vector3.UP, -rot) * Basis(Vector3(0, 0, 1), incl)
	mi.basis = b.scaled(Vector3(comp, comp * .11, comp * .38))
	mi.position = pos + b * Vector3(comp * .5, 0, 0)
	pai.add_child(mi)

func _flor(pai: Node3D, pos: Vector3, cor: Color, esc: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load(M % "esfera_baixa")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = .8
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * esc
	pai.add_child(mi)

## Também usado nos ícones da barra. rebrotando: pé colhido a um dia de dar fruto (ganha flor).
func montar_cultura(n: Node3D, cultura: String, estagio: int, rebrotando := false) -> void:
	if tem_modelo(cultura):
		var mi := MeshInstance3D.new()
		mi.mesh = _malhas_de(cultura, 6 if estagio == 3 and rebrotando else [1, 3, 4, 5][estagio])[0]
		mi.material_override = material_de(cultura)
		n.add_child(mi)
		return
	var f := _folha(cultura, estagio == 3)
	if estagio == 0:
		_cil(n, Vector3(0, .02, 0), .2, .07, "#2c1a10")   # montinho de terra escura sobre a semente
	# tamanho do pé: semente (broto minúsculo), crescendo, adulto
	var t := .5 if estagio == 0 else (.75 if estagio == 1 else 1.0)
	match cultura:
		"erva_mate":
			# erveira: tronquinho claro, copa podada em camadas, folhas compridas e brilhantes
			var porte := .35 if estagio == 0 else (.6 if estagio == 1 else 1.0)
			if estagio == 3:
				porte = .75
			_cil(n, Vector3(0, .22 * porte + .03, 0), .04, .44 * porte + .06, "#d8c79c")   # tronco claro
			var camadas := 1 if estagio < 2 else (2 if estagio == 3 else 3)
			for c in camadas:
				var y := (.42 + c * .2) * porte + .06
				var raio := (.34 - c * .08) * porte + .04
				var topo := MeshInstance3D.new()
				topo.mesh = load(M % "esfera_baixa")
				topo.material_override = f
				topo.position = Vector3(0, y, 0)
				topo.scale = Vector3(raio * 2, .13 * porte + .03, raio * 2)
				n.add_child(topo)
				# folhas compridas saindo da copa, para cima e para fora
				var qf := 4 if estagio < 2 else 7 - c
				for k in qf:
					var ang := k * 6.283 / qf + c * .5
					_folha_longa(n, f, Vector3(cos(ang) * raio * .7, y, sin(ang) * raio * .7), (.17 * porte + .05), ang, .5 - c * .1)
			if estagio == 2:
				for k in 6:
					var ang := k * 1.05
					_folha_longa(n, _folha("erva_mate_novo"), Vector3(cos(ang) * .08, .85, sin(ang) * .08), .18, ang, .7)   # brotos claros no topo
				for k in 7:
					var ang := k * .9 + .3
					var cacho := Vector3(cos(ang) * .3, .48 + (k % 3) * .17, sin(ang) * .3)
					for b in 3:
						_flor(n, cacho + Vector3(b * .045 - .045, (b % 2) * .03, 0), Color("#d6281f"), .065)   # frutinhas vermelhas
			elif estagio == 3:
				for j in 4:
					var ang := j * 1.57 + .4
					_cil(n, Vector3(cos(ang) * .12, .62, sin(ang) * .12), .02, .1, "#9a7a4a")   # cotocos da poda
				if rebrotando:
					for k in 5:
						var ang := k * 1.26
						_folha_longa(n, _folha("erva_mate_novo"), Vector3(cos(ang) * .08, .62, sin(ang) * .08), .12, ang, .7)
