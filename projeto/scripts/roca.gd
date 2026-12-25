extends Node3D
## A roça: quadrados de 1 m afofados, molhados e plantados, e o crescimento das culturas.
## Cada pé ocupa 1 quadrado; um saco de semente planta 3 × 3.

const M := "res://assets/malhas/malha_%s.res"
const MAT := "res://assets/materiais/%s.tres"

var jogo: Node
var arado := {}      # Vector2i -> true
var molhado := {}    # Vector2i -> true
var plantas := {}    # Vector2i -> {cultura, dias, estagio, no}
var tiles := {}      # Vector2i -> MeshInstance3D
var mato := {}       # Vector2i -> [[MultiMesh, índice], ...]

var malha_tile: ArrayMesh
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
	var cores := {"talo": "#6F9A35"}
	for k in cores:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(cores[k])
		m.roughness = 1.0
		mats[k] = m
	# terra afofada: textura de torrões feita aqui (sem arquivo), presa ao mundo
	# para os quadrados vizinhos emendarem sem costura; molhada fica escura e brilha um pouco
	var tex := _texturas_terra()
	for k in ["seco", "molhado"]:
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex[0]
		m.normal_enabled = true
		m.normal_texture = tex[1]
		m.normal_scale = 1.2
		m.vertex_color_use_as_albedo = true
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * .8     # a textura cobre 1,25 m
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if k == "seco":
			m.roughness = 1.0
		else:
			m.albedo_color = Color(.6, .48, .42)
			m.roughness = .72
			m.normal_scale = .8
		mats[k] = m
	malha_tile = _malha_leiras()

## Quadrado afofado: duas leiras arredondadas por metro (sulcos a cada 0,5 m, como o
## canteiro pintado no chão). Topo das leiras mais claro, fundo do sulco mais escuro.
func _malha_leiras() -> ArrayMesh:
	const N := 32            # fatias ao longo de z
	const ALTO := .06       # altura da leira acima do sulco
	const FUNDO := -.012     # até onde descem as bordas
	var alt := func(z: float) -> float:
		var c := .5 + .5 * cos(TAU * 2.0 * (z - .25))   # 1 no topo (z = ±0,25), 0 no sulco
		return ALTO * pow(c, .8)
	var cor := func(h: float) -> Color:
		var t := h / ALTO
		return Color(.5, .47, .45).lerp(Color(1.12, 1.08, 1.04), t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		var za := -.5 + float(i) / N
		var zb := -.5 + float(i + 1) / N
		var ha: float = alt.call(za)
		var hb: float = alt.call(zb)
		var na := Vector3(0, 1, -(alt.call(za + .002) - alt.call(za - .002)) / .004).normalized()
		var nb := Vector3(0, 1, -(alt.call(zb + .002) - alt.call(zb - .002)) / .004).normalized()
		# topo
		for v in [[-.5, za, ha, na], [.5, za, ha, na], [.5, zb, hb, nb], [-.5, za, ha, na], [.5, zb, hb, nb], [-.5, zb, hb, nb]]:
			st.set_normal(v[3]); st.set_color(cor.call(v[2]))
			st.add_vertex(Vector3(v[0], v[2], v[1]))
		# bordas leste e oeste (aparecem quando o vizinho não está afofado)
		for lado in [-.5, .5]:
			var n := Vector3(signf(lado), 0, 0)
			var q := [[za, FUNDO], [za, ha], [zb, hb], [za, FUNDO], [zb, hb], [zb, FUNDO]]
			if lado < 0:
				q = [q[0], q[2], q[1], q[3], q[5], q[4]]
			for v in q:
				st.set_normal(n); st.set_color(cor.call(maxf(v[1], 0.0)) * .8)
				st.add_vertex(Vector3(lado, v[1], v[0]))
	# pontas norte e sul (no sulco, altura 0)
	for z in [-.5, .5]:
		var n := Vector3(0, 0, signf(z))
		var q := [[-.5, FUNDO], [.5, FUNDO], [.5, 0.0], [-.5, FUNDO], [.5, 0.0], [-.5, 0.0]]
		if z < 0:
			q = [q[0], q[2], q[1], q[3], q[5], q[4]]
		for v in q:
			st.set_normal(n); st.set_color(Color(.5, .48, .46))
			st.add_vertex(Vector3(v[0], v[1], z))
	return st.commit()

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
	torrao.frequency = .1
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
			var h := t * .55 + g * .25 + r * .2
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
	var t := MeshInstance3D.new()
	t.mesh = malha_tile
	t.position = Vector3(q.x + .5, .012, q.y + .5)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t)
	tiles[q] = t
	_pintar_tile(q)

func regar(q: Vector2i) -> bool:
	if not arado.has(q) or molhado.has(q):
		return false
	molhado[q] = true
	_pintar_tile(q)
	return true

func _pintar_tile(q: Vector2i) -> void:
	var t: MeshInstance3D = tiles[q]
	var w := "molhado" if molhado.has(q) else "seco"
	t.set_surface_override_material(0, mats[w])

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
	if c.has("rebrota"):
		# fica o pé sem fruta (estágio 3) e volta a dar fruta depois de alguns dias regados
		p.estagio = 3
		p.dias = 0
		_montar_planta(q)
	else:
		if p.no:
			p.no.queue_free()
		plantas.erase(q)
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
	for q in tiles:
		_pintar_tile(q)
	return {"prontas": prontas, "secas": secas, "murchas": murchas, "queimadas": queimadas}

# ---------------------------------------------------------------- modelos das plantas
func _peca(pai: Node3D, malha: String, mat, pos := Vector3.ZERO, esc := 1.0, rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load(M % malha)
	mi.material_override = mat if mat is Material else load(MAT % mat)
	mi.position = pos
	mi.scale = Vector3.ONE * esc
	mi.rotation.y = rot
	pai.add_child(mi)
	return mi

## Modelo pronto do kit de comida da Kenney (assets/modelos/comida).
func _comida(pai: Node3D, nome: String, pos := Vector3.ZERO, esc := 1.0, rot := 0.0, incl := 0.0) -> void:
	var no: Node3D = (load("res://assets/modelos/comida/%s.glb" % nome) as PackedScene).instantiate()
	no.position = pos
	no.scale = Vector3.ONE * esc
	no.rotation = Vector3(incl, rot, 0)
	pai.add_child(no)

## Fruta do kit de comida da Kenney (malha com o material de comida).
func _fruta(pai: Node3D, malha: String, pos: Vector3, esc: float, rot: float, tom := Color(1.0, .55, .55)) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load(M % malha)
	# a cor do kit sai desbotada à luz do jogo: escurece para o vermelho aparecer
	var mat := (load("res://assets/materiais/mat_bancafeira_apple.tres") as Material).duplicate() as StandardMaterial3D
	mat.albedo_color = tom
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * esc
	mi.rotation.y = rot
	pai.add_child(mi)

func _montar_planta(q: Vector2i) -> void:
	var p: Dictionary = plantas[q]
	if p.no:
		p.no.queue_free()
	var n := Node3D.new()
	n.position = Vector3(q.x + .5, .04, q.y + .5)
	n.rotation.y = 0.0 if p.cultura == "uva" else float(hash(q) % 628) / 100.0   # parreira sempre de leste a oeste
	n.scale = Vector3.ONE * (ESCALA_PE if p.estagio < 2 else ESCALA_ADULTO)
	add_child(n)
	p.no = n
	montar_cultura(n, p.cultura, p.estagio, p.estagio == 3 and p.dias >= int(Itens.CULTURAS[p.cultura].rebrota) - 1)

## Os pés ficam um terço maiores que o modelo base, para lerem bem na câmera do jogo.
const ESCALA_PE := 1.5          # semente e broto
const ESCALA_ADULTO := 1.2      # pé adulto: menor, para dar para ver cada pé num 3 × 3 inteiro

## Cores das folhas de cada cultura: [base, ponta]. Cada uma tem tom e forma próprios já no broto.
const FOLHAS := {
	"cenoura": ["#4f9a2a", "#a8de5c"],   # verde-claro, rendado
	"milho": ["#2f7a22", "#79b843"],     # lâmina estreita e comprida
	"abobora": ["#25602a", "#4f9a3c"],   # folha larga, verde-escuro
	"tomate": ["#2a6a45", "#5fae6a"],    # verde-azulado, recortado
	"morango": ["#3a9a3a", "#9cd75e"],   # trevo redondo, verde vivo
	"batata_doce": ["#4a3a6a", "#86c85a"],   # folha redonda, pé roxeado
	"uva": ["#3f7a2a", "#9acb4a"],       # folha de videira, verde-limão
	"erva_mate": ["#1f5a30", "#4c9a50"], # verde bem escuro e grosso
	"erva_mate_novo": ["#6fa83a", "#c2e86a"],   # brotos novos
}
var _folhas := {}

## Material de folha com vento. escuro: pé já colhido (folha mais escura e cansada).
func _folha(cultura: String, escuro := false) -> ShaderMaterial:
	var chave := "%s%s" % [cultura, escuro]
	if not _folhas.has(chave):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/planta_vento.gdshader")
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

func _peca_incl(pai: Node3D, malha: String, mat, pos: Vector3, esc: float, rot: float, incl: float, dir: float) -> void:
	var mi := _peca(pai, malha, mat, pos, esc, 0.0)
	# inclina a folha para fora: gira para a direção, inclina, e o giro de volta é do próprio eixo
	mi.rotation = Vector3(0, 0, 0)
	mi.basis = Basis(Vector3.UP, rot) * Basis(Vector3(0, 0, -1), incl)
	mi.scale = Vector3.ONE * esc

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
	if cultura == "trigo":
		_montar_trigo(n, estagio)
		return
	if cultura == "cenoura" and estagio == 2:
		_comida(n, "carrot", Vector3(0, -.24, 0), 1.6)
		_peca(n, "crop_carrot", _folha("cenoura"), Vector3(0, .05, 0), .8)
		return
	var f := _folha(cultura, estagio == 3)
	if estagio == 0:
		_cil(n, Vector3(0, .02, 0), .2, .07, "#2c1a10")   # montinho de terra escura sobre a semente
	# tamanho do pé: semente (broto minúsculo), crescendo, adulto
	var t := .5 if estagio == 0 else (.75 if estagio == 1 else 1.0)
	match cultura:
		"cenoura":
			for k in 3:
				_peca(n, "crop_carrot", f, Vector3(cos(k * 2.1) * .1, 0, sin(k * 2.1) * .1), (.6 if estagio else .5) * (1.0 - k * .12), k * 2.1)
		"milho":
			var qt := 1 if estagio == 0 else 2
			for k in qt:
				var pos := Vector3(-.17, 0, -.1) if k == 0 else Vector3(.17, 0, .12)
				_peca(n, "crops_cornstaged", f, pos, .45 if estagio == 0 else (.7 if estagio == 1 else 1.2), k * 2.5)
				if estagio == 2:
					_comida(n, "corn", pos + Vector3(0, .62, 0), 1.2, k * 2.5 + .6, .5)
					_comida(n, "corn", pos + Vector3(0, .9, 0), 1.05, k * 2.5 + 3.7, .5)
				elif estagio == 3:
					# palha onde estavam as espigas e, perto de rebrotar, as sedas novas
					for h in [.62, .9]:
						_flor(n, pos + Vector3(0.04, h, 0), Color("#b59a52") if not rebrotando else Color("#e8d27a"), .05)
		"abobora":
			for k in 3:
				var ang := k * 2.1 + .4
				_peca(n, "plant_1_big", f, Vector3(cos(ang) * .18 * t, 0, sin(ang) * .18 * t), .3 * t + .05, ang)
			if estagio >= 2:
				# ramas compridas rastejando pelo chão, com folhas ao longo
				for k in 4:
					var ang := k * 1.57 + .8
					var comp := .55 if estagio == 2 else .75
					_cil(n, Vector3(cos(ang) * comp / 2, .03, sin(ang) * comp / 2), .018, comp, "#3f6b2a", Vector3(0, -ang, PI / 2))
					_peca(n, "plant_1_big", f, Vector3(cos(ang) * comp, 0, sin(ang) * comp), .1, ang)
			if estagio == 2:
				_fruta(n, "pumpkin", Vector3(.05, 0, -.05), 2.0, float(hash(n.position) % 628) / 100.0, Color(1.0, .5, .22))
			elif estagio == 3 and rebrotando:
				_flor(n, Vector3(.05, .3, -.05), Color("#ffc21a"), .1)
				_fruta(n, "pumpkin", Vector3(.12, 0, .1), .7, 1.0, Color(.5, .7, .3))
		"tomate":
			_peca(n, "crops_cornstaged", f, Vector3.ZERO, .2 if estagio == 0 else (.45 if estagio == 1 else .8), .7)
			if estagio >= 1:
				# estaca de madeira com amarrilho: o tomate se reconhece de longe, com ou sem fruto
				var alt := .55 if estagio == 1 else 1.05
				_cil(n, Vector3(.12, alt / 2, .1), .018, alt, "#8a5a2e")
				for h in ([.3] if estagio == 1 else [.35, .62, .88]):
					_cil(n, Vector3(.12, h, .1), .045, .04, "#efe2b0")
			if estagio >= 1:
				for k in 4:
					var ang := k * 1.57 + .5
					_peca(n, "fern_1", f, Vector3(cos(ang) * .1, .12 + k * .13, sin(ang) * .1) * t, .1 * t + .06, ang)
			if estagio == 2:
				for k in 5:
					var ang := k * 1.26
					_fruta(n, "tomato", Vector3(cos(ang) * .2, .18 + k * .1, sin(ang) * .2), 2.8, ang)
			elif estagio == 3:
				for k in 3:
					var ang := k * 2.1
					# cabinhos secos onde havia tomate; perto de rebrotar, flor amarela e tomatinho verde
					_flor(n, Vector3(cos(ang) * .17, .25 + k * .12, sin(ang) * .17), Color("#ffd23a") if rebrotando else Color("#6b5a2e"), .05)
				if rebrotando:
					_fruta(n, "tomato", Vector3(.15, .3, .1), 1.2, 0.0, Color(.55, .8, .35))
		"morango":
			if estagio >= 1:
				_cil(n, Vector3(0, .015, 0), .28, .03, "#bf9640")   # palhinha em volta
			var qt := 1 if estagio == 0 else 4
			for k in qt:
				var ang := k * 1.57
				_peca(n, "clover_1", f, Vector3(cos(ang) * .1 * t, 0, sin(ang) * .1 * t), .3 * t + .08, ang)
			if estagio == 2:
				for k in 5:
					var ang := k * 1.26
					_fruta(n, "strawberry", Vector3(cos(ang) * .3, .1, sin(ang) * .3), 3.2, ang)
			elif estagio == 3 and rebrotando:
				for k in 3:
					var ang := k * 2.1
					_flor(n, Vector3(cos(ang) * .24, .12, sin(ang) * .24), Color("#fff6e0"), .06)
		"batata_doce":
			# ramas roxas rastejando com folhas redondas; pronta, as batatas roxas aparecem na terra
			var qr := 2 if estagio == 0 else (3 if estagio == 1 else 5)
			for k in qr:
				var ang := k * 6.283 / qr + .3
				var comp := .34 if estagio == 0 else (.5 if estagio == 1 else .6)
				_cil(n, Vector3(cos(ang) * comp / 2, .03, sin(ang) * comp / 2), .014, comp, "#7a3f8f", Vector3(0, -ang, PI / 2))
				_peca(n, "clover_1", f, Vector3(cos(ang) * comp, 0, sin(ang) * comp), (.3 * t + .06) * (1.5 if estagio < 2 else 1.0), ang)
			if estagio == 2:
				for k in 3:
					var ang := k * 2.1 + .5
					_flor(n, Vector3(cos(ang) * .16, .05, sin(ang) * .16), Color("#8d3a8f"), .22)
		"uva":
			# parreira: dois mourões com arame; a videira sobe pelo arame e os cachos pendem
			var alt := .6 if estagio == 1 else 1.0
			if estagio >= 1:
				for s in [-1, 1]:
					_cil(n, Vector3(s * .42, alt / 2, 0), .035, alt, "#6a4a2a")
				for h in ([.5] if estagio == 1 else [.45, .9]):
					_cil(n, Vector3(0, h, 0), .008, .84, "#cfcfcf", Vector3(0, 0, PI / 2))
			_cil(n, Vector3(0, .17 if estagio else .1, 0), .03, .34 if estagio else .2, "#5a4028")   # tronco
			var folhas := 2 if estagio == 0 else (4 if estagio == 1 else 7)
			for k in folhas:
				var x := (k - (folhas - 1) / 2.0) * (.7 / maxf(folhas - 1, 1)) if estagio else 0.0
				_peca(n, "plant_1_big", f, Vector3(x, .2 if estagio == 0 else (.38 + (k % 2) * .3) * (alt if estagio else 1.0), .03 * (k % 3 - 1)), .12 if estagio == 0 else .17, k * 1.3)
			if estagio == 2:
				for k in 5:
					_fruta(n, "grapes", Vector3((k - 2) * .17, .72 if k % 2 == 0 else .55, .1), 1.15, k * .8, Color(.55, .38, .75))
			elif estagio == 3 and rebrotando:
				for k in 3:
					_fruta(n, "grapes", Vector3((k - 1) * .25, .6, .1), .6, k * .8, Color(.5, .75, .35))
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

func _montar_trigo(n: Node3D, estagio: int) -> void:
	if estagio == 0:
		_peca(n, "crop_carrot", mats.talo, Vector3.ZERO, .45)
		return
	# pronto: três touceiras douradas, para o canteiro parecer cheio
	var e := .6 if estagio == 1 else 1.1
	var lugares := [Vector3.ZERO] if estagio == 1 else [Vector3(-.18, 0, -.12), Vector3(.2, 0, -.05), Vector3(0, 0, .2)]
	for k in lugares.size():
		_peca(n, "crops_wheatstageb", mats.talo if estagio == 1 else "mat_lavouras_crops_wheatstageb", lugares[k], e, k * 2.1)
		_peca(n, "crops_wheatstageb_2", mats.talo if estagio == 1 else "mat_lavouras_crops_wheatstageb_2", lugares[k], e, k * 2.1)
