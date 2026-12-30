class_name MarcaErva
extends Node
## A marca da família: nome, cores, símbolo, ilustração, slogan e o jeito da embalagem. Daqui saem as texturas dos
## rótulos (uma por variedade, desenhadas uma vez por RotuloErva), a malha dos pacotes e o letreiro da fachada.

const SIMBOLOS := {"cuia": "Cuia", "erveira": "Erveira", "galpao": "Galpão", "cavalo": "Cavalo crioulo", "sol": "Sol nascente", "araucaria": "Araucária",
	"chapeu": "Chapéu gaúcho", "ferradura": "Ferradura", "quero_quero": "Quero-quero", "pampa": "Paisagem do Pampa"}
## Reputação que abre cada símbolo (os outros já vêm).
const SIMBOLO_REP := {"araucaria": 2, "chapeu": 2, "ferradura": 2, "quero_quero": 3, "pampa": 3}
const TIPOS := ["Pacote de papel", "Pacote alto dobrado", "Saquinho de juta"]
const TIPO_REP := [1, 2, 3]
const ESTILOS := ["Campeiro", "Cartaz", "Antigo"]
const ILUSTRAS := ["Coxilhas", "Erval em linha", "Galpão ao entardecer", "Noite de geada"]
const CORES := ["#214e32", "#357a42", "#7d2620", "#c83d32", "#b8652a", "#e2b23c", "#f1e3bf", "#2b4a6b", "#3f8f8a", "#5a3b22", "#6b3f6e", "#26221f"]
const NOMES := ["Querência do Juca", "Alma do Pampa", "Mate Campeiro", "Recanto Gaúcho", "Tradição do Sítio"]
const SLOGANS := ["Do nosso erval à tua cuia", "Sapecada no fogo do avô", "Mate bom puxa prosa", "O verde da querência", "Feita com calma, no sítio"]
const TAM_ROTULO := Vector2i(384, 480)

var jogo: Node
var dona: Node
var dados := padrao()
var _simbolos := {}
var _rotulos := {}       # variedade -> {vp, no}
var _placas := {}        # chave -> {vp, no}
var _malhas := {}        # tipo -> Mesh (corpo na superfície 0, rótulo na 1, enfeite na 2)
var _mats := {}
static var _juta: Texture2D

static func padrao() -> Dictionary:
	return {"criada": false, "nome": "Erva do Sítio", "slogan": "Do nosso erval à tua cuia", "cor1": "#214e32", "cor2": "#e2b23c",
		"tipo": 0, "simbolo": "cuia", "ilustra": 0, "estilo": 0}

func iniciar(j: Node, d: Node) -> void:
	jogo = j
	dona = d

func simbolo(id: String) -> Texture2D:
	if not _simbolos.has(id):
		_simbolos[id] = load(RotuloErva.PASTA % id)
	return _simbolos[id]

# ---------------------------------------------------------------- texturas
func _tela(tam: Vector2i, variedade: String, letreiro: bool, d: Dictionary) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = tam
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var r := RotuloErva.new()
	r.marca = self
	r.dados = d
	r.variedade = variedade
	r.letreiro = letreiro
	r.size = Vector2(tam)
	vp.add_child(r)
	return {"vp": vp, "no": r}

func textura(variedade: String) -> Texture2D:
	if not _rotulos.has(variedade):
		_rotulos[variedade] = _tela(TAM_ROTULO, variedade, false, dados)
	return (_rotulos[variedade].vp as SubViewport).get_texture()

func textura_placa(tam: Vector2i) -> Texture2D:
	var k := str(tam)
	if not _placas.has(k):
		_placas[k] = _tela(tam, "tradicional", true, dados)
	return (_placas[k].vp as SubViewport).get_texture()

## Alguma coisa da marca mudou: redesenha o que já existe (os pacotes e a fachada usam a mesma textura).
func mudou() -> void:
	for t in _rotulos.values() + _placas.values():
		(t.no as RotuloErva).dados = dados
		(t.no as RotuloErva).queue_redraw()
		(t.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	for k in _mats:
		_pintar(_mats[k], k)
	if jogo.hud != null:
		for id in jogo.hud.icones.keys():
			if String(id).begins_with("pac_"):
				jogo.hud.icones.erase(id)

# ---------------------------------------------------------------- pacotes
## Papel amassado: o corpo é uma almofada (superelipse) com rugas; o rótulo abraça a frente meio milímetro para fora.
func _ponto(tipo: int, a: float, v: float, fora: float) -> Vector3:
	var medidas: Array = [[.30, .165, .84], [.25, .135, .98], [.29, .21, .74]][tipo]
	var e := 4.6 if tipo < 2 else 2.6
	var c := cos(a)
	var s := sin(a)
	var r := pow(pow(absf(c), e) + pow(absf(s), e), -1.0 / e)
	var perfil := 1.0
	var fundo := 1.0
	if tipo < 2:
		perfil = lerpf(.965, 1.0, sin(clampf(v, 0, 1) * PI))
		fundo = 1.0 - smoothstep(.74, 1.0, v) * .82   # a boca fecha achatada
		perfil *= 1.0 - .05 * (1.0 - smoothstep(0.0, .05, v))
	else:
		perfil = .8 + .24 * sin(clampf(v * 1.12, 0, 1) * PI) - smoothstep(.76, .87, v) * .56 + smoothstep(.88, 1.0, v) * .42
		fundo = perfil
	var ruga := sin(a * 7.0 + v * 9.0) * .5 + sin(a * 13.0 - v * 21.0 + 1.3) * .3 + sin(v * 34.0 + a * 3.0) * .2
	ruga += (1.0 if tipo < 2 else 2.2) * smoothstep(.7, 1.0, v) * sin(a * 18.0) * .8
	var rug := ruga * (.0065 if fora == 0.0 else .004)
	return Vector3(c * r * (medidas[0] * perfil + rug + fora), v * medidas[2], s * r * (medidas[1] * (perfil if tipo == 2 else perfil * fundo) + rug + fora))

func malha(tipo: int) -> Mesh:
	if _malhas.has(tipo):
		return _malhas[tipo]
	var m := ArrayMesh.new()
	var alto: float = [.84, .98, .74][tipo]
	# corpo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 40
	var nv := 18
	for j in nv + 1:
		for i in na + 1:
			st.set_uv(Vector2(i / float(na) * 4.0, j / float(nv) * 2.0))
			st.add_vertex(_ponto(tipo, TAU * i / na, j / float(nv), 0.0))
	for j in nv:
		for i in na:
			var k := j * (na + 1) + i
			for q in [k, k + na + 1, k + 1, k + 1, k + na + 1, k + na + 2]:
				st.add_index(q)
	var tampa := (nv + 1) * (na + 1)
	for v in [0.0, 1.0]:   # fundo e boca
		st.set_uv(Vector2.ZERO)
		st.add_vertex(Vector3(0, v * alto, 0))
	for i in na:
		st.add_index(tampa); st.add_index(i); st.add_index(i + 1)
		st.add_index(tampa + 1); st.add_index(nv * (na + 1) + i + 1); st.add_index(nv * (na + 1) + i)
	st.generate_normals()
	st.commit(m)
	# rótulo: a frente (+Z), de um lado ao outro
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v0: float = [.07, .1, .1][tipo]
	var v1: float = [.8, .8, .74][tipo]
	var ab: float = [.62, .6, .56][tipo]       # meia abertura em x, fração da largura
	var nx := 22
	var ny := 16
	var larg: float = [.30, .25, .29][tipo] * 2.0
	for j in ny + 1:
		for i in nx + 1:
			var u := i / float(nx)
			var a := PI / 2.0 + (0.5 - u) * PI * ab
			st.set_uv(Vector2(u, 1.0 - j / float(ny)))
			st.add_vertex(_ponto(tipo, a, lerpf(v0, v1, j / float(ny)), .004))
	for j in ny:
		for i in nx:
			var k := j * (nx + 1) + i
			for q in [k, k + nx + 1, k + 1, k + 1, k + nx + 1, k + nx + 2]:
				st.add_index(q)
	st.generate_normals()
	st.commit(m)
	# enfeite: a dobra da boca com o arame, ou o barbante do saquinho
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tipo == 2:
		var t := TorusMesh.new()
		t.inner_radius = .085; t.outer_radius = .125; t.rings = 18; t.ring_segments = 6
		st.append_from(t, 0, Transform3D(Basis.from_scale(Vector3(1.25, 1.6, .95)), Vector3(0, alto * .875, 0)))
	else:
		var b := BoxMesh.new()
		b.size = Vector3(larg * .93, .085, .05)
		st.append_from(b, 0, Transform3D(Basis(Vector3.RIGHT, .12), Vector3(0, alto - .02, .012)))
	st.generate_normals()
	st.commit(m)
	_malhas[tipo] = m
	return m

static func _textura_juta() -> Texture2D:
	if _juta == null:
		var im := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for y in 64:
			for x in 64:
				var fio := (.82 if (x / 4 + y / 4) % 2 == 0 else 1.0) * (.9 if x % 4 == 0 or y % 4 == 0 else 1.0)
				var k := fio * r.randf_range(.92, 1.05)
				im.set_pixel(x, y, Color(k, k, k))
		im.generate_mipmaps()
		_juta = ImageTexture.create_from_image(im)
	return _juta

func _pintar(m: StandardMaterial3D, chave: String) -> void:
	var tipo := int(chave.get_slice("|", 1))
	var v: String = chave.get_slice("|", 2)
	match chave.get_slice("|", 0):
		"corpo":
			if tipo == 2:
				m.albedo_color = Color("#c9a873")
				m.albedo_texture = _textura_juta()
				m.uv1_scale = Vector3(4, 4, 4)
			else:
				m.albedo_color = Color(ItensErva.VARIEDADES[v].cor).lerp(Color(dados.cor1), .4)
		"rotulo":
			m.albedo_texture = textura(v)
		"enfeite":
			m.albedo_color = Color(dados.cor2) if tipo < 2 else Color(ItensErva.VARIEDADES[v].cor)

func material(parte: String, tipo: int, v: String) -> StandardMaterial3D:
	var k := "%s|%d|%s" % [parte, tipo, v]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.roughness = .72 if parte == "rotulo" else .85
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[k] = m
		_pintar(m, k)
	return _mats[k]

## Um pacote da variedade, de pé, com a frente para +Z. tipo -1: o da marca.
func pacote(v: String, tipo := -1) -> MeshInstance3D:
	if tipo < 0:
		tipo = int(dados.tipo)
	var mi := MeshInstance3D.new()
	mi.mesh = malha(tipo)
	for i in 3:
		mi.set_surface_override_material(i, material(["corpo", "rotulo", "enfeite"][i], tipo, v))
	return mi

## Letreiro da fachada (nível 2 e 3) ou da banca da festa.
func letreiro(n: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.86, .48) if n == 2 else Vector2(3.54, .5)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura_placa(Vector2i(744, 192) if n == 2 else Vector2i(1062, 150))
	m.roughness = .7
	m.emission_enabled = true   # um tantinho de luz própria: lê-se de noite com os lampiões
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = .16
	mi.material_override = m
	mi.position = Vector3(53.45, 2.78, 26.15) if n == 2 else Vector3(52.2, 2.98, 26.49)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func liberado_simbolo(id: String) -> bool:
	return dona.reputacao_nivel() >= int(SIMBOLO_REP.get(id, 1))

func liberado_tipo(t: int) -> bool:
	return dona.reputacao_nivel() >= int(TIPO_REP[t])

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	return dados.duplicate()

func restaurar(d: Dictionary) -> void:
	dados = padrao()
	dados.criada = d.get("criada") == true
	for k in ["nome", "slogan"]:
		if d.get(k) is String:
			dados[k] = String(d[k]).substr(0, 34)
	for k in ["cor1", "cor2"]:
		if d.get(k) is String and Color.html_is_valid(d[k]):
			dados[k] = d[k]
	if d.get("simbolo") is String and SIMBOLOS.has(d.simbolo):
		dados.simbolo = d.simbolo
	for q in [["tipo", TIPOS.size()], ["ilustra", ILUSTRAS.size()], ["estilo", ESTILOS.size()]]:
		var x = d.get(q[0], 0)
		if x is int or x is float:
			dados[q[0]] = clampi(int(x), 0, q[1] - 1)
	if dados.nome.strip_edges() == "":
		dados.nome = padrao().nome
	mudou()
