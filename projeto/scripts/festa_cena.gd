extends Node
## O cenário das festas (festas.gd) na Vila e no CTG: festões de bandeirola com lâmpadas, barracas,
## fogo de chão, mastros e gente extra (assando, dançando, passeando, sentada). Monta quando o Juca
## está no lugar e tem festa, desmonta no dia seguinte. Só usa peças e pessoas que já existem
## (assets/modelos/lugares e pessoas) mais cordas, postes e bandeirolas feitos aqui com poucos triângulos.
## Para o som: festas.musica() diz qual trilha tocar ("festa_<id>" ou "") e o lugar onde vale.

const LUGARES := ["vila", "ctg", "mata", "lagoa"]
## Cada festa de festas.gd veste o lugar com a sua cara: cores, quantos fogos de chão (os primeiros do lugar),
## mastros (0, 1 ou todos), enfeite extra, assador, pares dançando ou torcendo (a animação é a mesma) e brilho das lâmpadas.
const TEMAS := {
	"saco": {"cores": ["#f2c230", "#2f8a4a", "#fff1d0"], "arranjo": "ret", "barracas": [0, 1, 2], "fogos": 0, "mastros": 1, "assador": false, "danca": true},
	"natacao": {"cores": ["#2f78c4", "#fff1d0", "#f08a3a"], "arranjo": "duas", "barracas": [0], "fogos": 0, "mastros": 0, "assador": false, "danca": false},
	"tomate": {"cores": ["#c8372d", "#fff1d0", "#2f8a4a"], "arranjo": "cruz", "barracas": [0, 2], "fogos": 0, "mastros": 1, "assador": false, "danca": true},
	"cavalo": {"cores": ["#8a5a2b", "#3f5a8a", "#e4c88f"], "arranjo": "duas", "barracas": [1], "fogos": 1, "mastros": 1, "assador": true, "danca": false},
	"pinhao": {"cores": ["#e0b04a", "#7a3b2a", "#cfe2f0"], "arranjo": "cruz", "barracas": [0, 1], "fogos": 1, "mastros": 0, "assador": true, "danca": false, "bancos": true},
	"rodeio": {"cores": ["#8a5a2b", "#e4c88f", "#c8372d"], "arranjo": "ret", "barracas": [0], "fogos": 1, "mastros": 1, "assador": true, "danca": false},
	"churrasco": {"cores": ["#c8372d", "#f2a33a", "#fff1d0"], "arranjo": "duas", "barracas": [0, 1], "fogos": 2, "mastros": 0, "assador": true, "danca": false},
	"fandango": {"danca_centro": true, "cores": ["#7b3f8c", "#f2c230", "#fff1d0"], "arranjo": "duas", "barracas": [1], "fogos": 0, "mastros": 0, "assador": false, "danca": true, "brilho": 1.4},
	"pesca": {"cores": ["#2f78c4", "#58b0a0", "#fff1d0"], "arranjo": "ret", "barracas": [0, 1], "fogos": 0, "mastros": 0, "assador": false, "danca": false},
	"chimarrao": {"cores": ["#357a42", "#c83d32", "#f2c230", "#fff1d0"], "arranjo": "cruz", "barracas": [], "fogos": 1, "mastros": 2, "assador": false, "danca": true, "brilho": 1.4, "bancos": true},
	"chula": {"danca_centro": true, "cores": ["#1f7a3b", "#c8372d", "#f2c230"], "arranjo": "cruz", "barracas": [1], "fogos": 2, "mastros": 9, "assador": true, "danca": true},
	"natal": {"cores": ["#c8372d", "#1f7a3b", "#fff1d0"], "arranjo": "ret", "barracas": [0], "fogos": 0, "mastros": 0, "assador": false, "danca": true, "brilho": 2.0},
	"virada": {"cores": ["#f2c230", "#fff1d0", "#3f5aa8"], "arranjo": "cruz", "barracas": [1], "fogos": 2, "mastros": 0, "assador": false, "danca": true, "brilho": 1.8},
}
## Cantos dos festões (x, z locais) de cada lugar, altura dos postes e onde ficam as peças.
const PRACA := {
	"vila": {"centro": [39.0, 38.2], "cantos": [[30.6, 23.6], [48.4, 23.6], [48.4, 38.2], [30.6, 38.2]],
		"fogos": [[34.2, 30.4], [43.8, 30.4]],
		"barracas": [[32.2, 31.4], [45.4, 31.4], [43.5, 37.6]],
		"mastros": [[30.4, 31.2], [47.6, 31.2], [36.0, 37.6], [42.4, 37.6]],
		"gente": [["assador", 34.2, 29.2, "trabalhando", 1.57], ["prenda_rosa", 35.2, 31.3, "comemorar", 0.0], ["peao", 36.2, 31.3, "comemorar", 3.14],
			["prenda_azul", 42.4, 31.3, "comemorar", 0.0], ["patrao", 43.4, 31.3, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[30.0, 37.8], [48.0, 37.8]]],
			["vovo", 46.6, 30.4, "sentado_cadeira", 3.14], ["gaiteiro", 41.8, 31.4, "segurando", 1.6], ["guria", 0, 0, "andar", 0.0, [[32.0, 23.4], [47.0, 23.4]]]]},
	"ctg": {"centro": [43.4, 25.6], "cantos": [[29.2, 19.2], [45.0, 19.2], [45.0, 29.8], [29.2, 29.8]],
		"fogos": [[33.0, 24.6], [43.4, 22.8]],
		"barracas": [[30.0, 28.6], [40.0, 28.6]],
		"mastros": [[29.8, 28.0], [44.0, 28.4]],
		"gente": [["assador", 33.0, 23.4, "trabalhando", 1.57], ["prenda_azul", 35.4, 27.2, "comemorar", 0.0], ["peao", 36.4, 27.2, "comemorar", 3.14],
			["prenda_rosa", 41.6, 26.4, "comemorar", 0.0], ["patrao", 42.6, 26.4, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[28.5, 27.8], [45.0, 27.8]]],
			["vovo", 45.2, 22.2, "sentado_cadeira", 3.14], ["gaiteiro", 36.4, 28.6, "segurando", 1.6]]},
	"mata": {"centro": [36.6, 42.0], "cantos": [[29.0, 39.2], [44.0, 39.2], [44.0, 46.2], [29.0, 46.2]],
		"fogos": [[34.0, 44.0], [41.4, 43.6]],
		"barracas": [[30.6, 41.6], [42.0, 45.0]],
		"mastros": [[30.0, 45.0], [43.2, 40.6]],
		"gente": [["assador", 34.0, 42.8, "trabalhando", 1.57], ["prenda_rosa", 35.4, 45.2, "comemorar", 0.0], ["peao", 36.4, 45.2, "comemorar", 3.14],
			["prenda_azul", 38.4, 41.0, "comemorar", 0.0], ["patrao", 39.4, 41.0, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[29.5, 47.2], [43.0, 47.2]]],
			["vovo", 43.4, 42.4, "sentado_cadeira", 3.14], ["gaiteiro", 36.0, 40.4, "segurando", 1.6]]},
	"lagoa": {"centro": [36.5, 21.0], "cantos": [[29.0, 18.0], [44.0, 18.0], [44.0, 23.6], [29.0, 23.6]],
		"fogos": [[34.0, 22.0], [40.0, 19.4]],
		"barracas": [[31.0, 20.6], [41.5, 20.6]],
		"mastros": [[30.0, 21.5], [43.0, 21.5]],
		"gente": [["assador", 34.0, 20.8, "trabalhando", 1.57], ["prenda_rosa", 36.4, 20.4, "comemorar", 0.0], ["peao", 37.4, 20.4, "comemorar", 3.14],
			["prenda_azul", 39.6, 21.8, "comemorar", 0.0], ["patrao", 40.6, 21.8, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[29.0, 22.5], [44.0, 22.5]]],
			["vovo", 43.0, 22.8, "sentado_cadeira", 3.14], ["gaiteiro", 38.4, 22.6, "segurando", 1.6]]},
}

var jogo: Node
var _montado := {}     # lugar -> {festa, nos, gente, luzes}
var _t := 0.0
var _mat_luz: StandardMaterial3D
var _mat_madeira: StandardMaterial3D
var _mat_flama: StandardMaterial3D
var _brilho := 1.0
var _mat_brasa: StandardMaterial3D
var _mats := {}

func iniciar(j: Node) -> void:
	jogo = j
	_mat_luz = StandardMaterial3D.new()
	_mat_luz.albedo_color = Color("#ffe3a0")
	_mat_luz.emission_enabled = true
	_mat_luz.emission = Color("#ffcf6a")
	_mat_madeira = StandardMaterial3D.new()
	_mat_madeira.albedo_color = Color("#5a3a22")
	_mat_madeira.roughness = .95
	_mat_brasa = StandardMaterial3D.new()
	_mat_brasa.albedo_color = Color("#a8360f")
	_mat_brasa.emission_enabled = true
	_mat_brasa.emission = Color("#ff6a1c")
	_mat_brasa.emission_energy_multiplier = 1.6
	_mat_flama = StandardMaterial3D.new()
	_mat_flama.vertex_color_use_as_albedo = true
	_mat_flama.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_flama.roughness = 1.0

## Festa que está montada ou por montar em um lugar agora: id ("" se não tem). Vale de 2 h antes
## do começo até o fim do horário da festa (festas.gd: lugar e h).
func festa_em(lugar: String) -> String:
	var f: Dictionary = jogo.atividades.festas.de_dia(jogo.dia)
	if f.is_empty() or f.lugar != lugar:
		return ""
	var h: float = jogo.atividades._h24()
	if h < float(f.h[0]) - 2.0 or h >= float(f.h[1]):
		return ""
	return f.id

## Trilha que o som deve tocar agora: "festa_<id>" para o Juca no lugar da festa (do começo ao fim
## do horário dela), senão "". Ids: saco, natacao, tomate, cavalo, pinhao, rodeio, churrasco, fandango, pesca, chula, natal, virada.
func musica() -> String:
	var l: String = jogo.lugares.ativo
	var f: Dictionary = jogo.atividades.festas.de_dia(jogo.dia)
	if f.is_empty() or f.lugar != l:
		return ""
	var h: float = jogo.atividades._h24()
	if h < float(f.h[0]) or h >= float(f.h[1]):
		return ""
	return "festa_" + f.id

func montado(lugar: String) -> bool:
	return _montado.has(lugar)

func gente_extra(lugar: String) -> int:
	return (_montado[lugar].gente as Array).size() if _montado.has(lugar) else 0

func _process(dt: float) -> void:
	if jogo == null or jogo.lugares == null:
		return
	if _mat_luz != null and not _montado.is_empty():   # as lâmpadas acendem com a noite
		_mat_luz.emission_energy_multiplier = (.25 + jogo.sol.noite * 3.2) * _brilho
	if not _montado.is_empty():
		_mat_brasa.emission_energy_multiplier = 1.6 + sin(jogo.tm * 9.0) * .35 + sin(jogo.tm * 5.3) * .25
	_t += dt
	if _t < 1.0:
		return
	_t = 0.0
	atualizar()

## Monta o que falta e desmonta o que já passou. Chamado a cada segundo (e pelo teste).
func atualizar() -> void:
	for lugar in _montado.keys():
		if _montado[lugar].festa != festa_em(lugar):
			_desmontar(lugar)
	var aqui: String = jogo.lugares.ativo
	if aqui in LUGARES and not _montado.has(aqui) and festa_em(aqui) != "":
		_montar(aqui, festa_em(aqui))

# ---------------------------------------------------------------- montar
func _montar(lugar: String, festa: String) -> void:
	var L: Node = jogo.lugares
	var p: Dictionary = L._prontos[lugar]
	var no: Node3D = p.no
	var o: Vector2 = L.INFO[lugar].origem
	var cfg: Dictionary = PRACA[lugar]
	var nos: Array = []
	var tema: Dictionary = TEMAS[festa]
	var cores: Array = (tema.cores as Array).map(func(c): return Color(c))
	var f_dia: Dictionary = jogo.atividades.festas.de_dia(jogo.dia)
	var antes := no.get_child_count()
	# postes e festões: cada festa tem o seu arranjo (retângulo, cruz ou duas linhas com a do meio)
	var cantos: Array = cfg.cantos
	var alt := 3.7
	for i in 4:
		_poste(no, o, cantos[i][0], cantos[i][1], alt)
	match str(tema.arranjo):
		"cruz":
			_festao(no, o, cantos[0], cantos[2], alt, cores, 1.0)
			_festao(no, o, cantos[1], cantos[3], alt, cores, 1.0)
		"duas":
			var m01: Array = [(cantos[0][0] + cantos[1][0]) / 2.0, (cantos[0][1] + cantos[1][1]) / 2.0]
			var m32: Array = [(cantos[3][0] + cantos[2][0]) / 2.0, (cantos[3][1] + cantos[2][1]) / 2.0]
			_festao(no, o, cantos[0], cantos[1], alt, cores, 0.9)
			_festao(no, o, cantos[3], cantos[2], alt, cores, 0.9)
			_festao(no, o, m01, m32, alt + .3, cores, 0.5)
		_:
			for i in 4:
				_festao(no, o, cantos[i], cantos[(i + 1) % 4], alt, cores, 0.75 if i % 2 == 0 else 0.55)
	# barracas (mesa e guarda-sol): só as da lista da festa
	for k in tema.barracas:
		if k < (cfg.barracas as Array).size():
			var q: Array = cfg.barracas[k]
			_peca(no, o, "mesa_campo", q[0], q[1], 0.0 if k % 2 == 0 else PI / 2.0)
			_peca(no, o, "guarda_sol", q[0], q[1], 0.0, 1.5)
	# a peça central própria da festa
	_central(festa, no, o, cfg.centro, cores)
	# fogo de chão (com brasa, fumaça e luz que tremula à noite)
	for q in (cfg.fogos as Array).slice(0, int(tema.fogos)):
		_peca(no, o, "fogo_chao", q[0], q[1], 0.0)
		_brasa(no, o, q[0], q[1])
		L._fogo(no, p, Vector3(q[0], L.altura(o.x + q[0], o.y + q[1]) + .3, q[1]), .5)
	# mastros: na Farroupilha são bandeiras do Rio Grande e do Brasil no cantos; nas outras, só um por lugar
	var mastros: Array = cfg.mastros
	var n_mastros := mini(mastros.size(), int(tema.mastros))
	for i in n_mastros:
		var q: Array = mastros[i]
		_peca(no, o, "mastro_rs" if i % 2 == 0 else "mastro_br", q[0], q[1], 0.0)
	# bancos em volta do fogo (Festa do Pinhão)
	if bool(tema.get("bancos", false)) and not (cfg.fogos as Array).is_empty():
		var f0: Array = cfg.fogos[0]
		for k in 3:
			_peca(no, o, "banco", f0[0] - 1.0 + k * 1.6, f0[1] + 2.4, 0.0)
	for i in range(antes, no.get_child_count()):
		nos.append(no.get_child(i))
	# gente extra
	var gente: Array = []
	var dancando := 0
	for q in cfg.gente:
		var x: float = q[1]
		var z: float = q[2]
		var rota: Array = q[5] if q.size() > 5 else []
		if not rota.is_empty():
			x = rota[0][0]; z = rota[0][1]
		if q[3] == "trabalhando" and not bool(tema.assador):
			continue
		if q[3] == "comemorar" and bool(tema.get("danca_centro", false)):   # os pares dançam em cima da pista ou do tablado
			var ce: Array = cfg.centro
			var par: Array = [[-1.2, -.7, 0.0], [-.2, -.7, 3.14], [1.0, .7, 0.0], [2.0, .7, 3.14]][dancando % 4]
			dancando += 1
			x = float(ce[0]) + par[0]; z = float(ce[1]) + par[1]
			var dc := _pessoa(no, o, p, q[0], x, z, par[2], q[3], [], float(f_dia.h[0]) - 1.0, float(f_dia.h[1]))
			(dc.n as Dictionary).erase("alterna")   # quem dança na pista não para
			gente.append(dc)
			continue
		if L.hit(o.x + x, o.y + z):
			continue   # caiu em cima de parede ou cerca: fica de fora
		gente.append(_pessoa(no, o, p, q[0], x, z, q[4], q[3], rota, float(f_dia.h[0]) - 1.0, float(f_dia.h[1])))
	# passeantes: dois dão a volta na praça, em sentidos opostos, passando entre as barracas e as fogueiras
	var cs: Array = cfg.cantos
	var volta: Array = []
	for k in 4:
		var c: Array = cs[k]
		var d: Array = cfg.centro
		volta.append([lerpf(c[0], d[0], .22), lerpf(c[1], d[1], .22)])
	var volta_inv: Array = [volta[2], volta[1], volta[0], volta[3]]
	for k in 2:
		var rt: Array = volta if k == 0 else volta_inv
		var ini: Array = []
		for j in 4:
			var cand: Array = rt[(k + j) % 4]
			if not L.hit(o.x + float(cand[0]), o.y + float(cand[1])):
				ini = cand
				break
		if ini.is_empty():
			continue
		gente.append(_pessoa(no, o, p, "guria" if k == 0 else "peao", float(ini[0]), float(ini[1]), 0.0, "andar", rt, float(f_dia.h[0]) - 1.0, float(f_dia.h[1])))
	_brilho = float(tema.get("brilho", 1.0))
	var luzes: Array = []
	_montado[lugar] = {"festa": festa, "nos": nos, "gente": gente, "luzes": luzes}

func _peca(no: Node3D, o: Vector2, nome: String, x: float, z: float, r: float, e := 1.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = jogo.lugares._malha_glb(nome)
	mi.position = Vector3(x, jogo.lugares.altura(o.x + x, o.y + z), z)
	mi.rotation.y = r
	mi.scale = Vector3.ONE * e
	no.add_child(mi)

func _poste(no: Node3D, o: Vector2, x: float, z: float, alt: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = .05; c.bottom_radius = .07; c.height = alt; c.radial_segments = 6; c.rings = 1
	mi.mesh = c
	mi.material_override = _mat_madeira
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x, jogo.lugares.altura(o.x + x, o.y + z) + alt / 2.0, z)
	no.add_child(mi)

## Corda com bandeirolas penduradas e uma lâmpada em cada ponta de bandeira.
func _festao(no: Node3D, o: Vector2, a: Array, b: Array, alt: float, cores: Array, queda: float) -> void:
	var L: Node = jogo.lugares
	var pa := Vector3(a[0], L.altura(o.x + a[0], o.y + a[1]) + alt, a[1])
	var pb := Vector3(b[0], L.altura(o.x + b[0], o.y + b[1]) + alt, b[1])
	var n: int = maxi(6, int(pa.distance_to(pb) / .5))
	var fl := SurfaceTool.new()
	fl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lu := SurfaceTool.new()
	lu.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corda := SurfaceTool.new()
	corda.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado: Vector3 = (pb - pa).cross(Vector3.UP).normalized() * .02
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var p0 := pa.lerp(pb, t0) + Vector3(0, -queda * 4.0 * t0 * (1.0 - t0), 0)
		var p1 := pa.lerp(pb, t1) + Vector3(0, -queda * 4.0 * t1 * (1.0 - t1), 0)
		for v in [p0 - lado, p1 - lado, p1 + lado, p0 - lado, p1 + lado, p0 + lado]:
			corda.set_color(Color("#3b2a1c"))
			corda.add_vertex(v)
		var c: Color = cores[i % cores.size()]
		var meio := (p0 + p1) / 2.0
		for v in [[p0, c], [p1, c], [meio + Vector3(0, -.58, 0), c.darkened(.12)]]:
			fl.set_color(v[1])
			fl.add_vertex(v[0])
		var s := .08
		for v in [meio + Vector3(-s, 0, 0), meio + Vector3(s, 0, 0), meio + Vector3(0, -s * 1.6, 0)]:
			lu.add_vertex(v)
	var m := ArrayMesh.new()
	fl.commit(m)
	m.surface_set_material(0, _mat_flama)
	corda.commit(m)
	m.surface_set_material(1, _mat_flama)
	lu.commit(m)
	m.surface_set_material(2, _mat_luz)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)

func _pessoa(no: Node3D, o: Vector2, p: Dictionary, id: String, x: float, z: float, f: float, anim: String, rota: Array, h0: float, h1: float) -> Dictionary:
	var L: Node = jogo.lugares
	var pe: Node3D = L.pessoa(id)
	no.add_child(pe)
	pe.rotation.y = f
	var an := pe.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an != null and an.has_animation(anim):
		an.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	var n := {"id": id, "nome": "Gente da festa", "x": x, "z": z, "f": f, "anim": anim, "h": [h0, h1], "festa": true,
		"falas": ["Que festa boa, Juca! Chega mais, tem de tudo.", "Faz tempo que o povo não se junta assim."]}
	if not rota.is_empty():
		n["rota"] = rota
	elif anim == "comemorar":
		n["alterna"] = ["comemorar", "parado", "parado", "comemorar"]
	var g := {"n": n, "o": pe, "anim": an, "x": o.x + x, "z": o.y + z, "f": f, "i": 0, "t": 1.0, "atual": ""}
	if id == "gaiteiro":
		L._gaita(pe)
	p.gente.append(g)
	return g

# ---------------------------------------------------------------- desmontar
func _desmontar(lugar: String) -> void:
	var d: Dictionary = _montado[lugar]
	var p: Dictionary = jogo.lugares._prontos[lugar]
	for g in d.gente:
		(p.gente as Array).erase(g)
		(g.o as Node3D).queue_free()
	for nd in d.nos:
		if not is_instance_valid(nd):
			continue
		if nd is OmniLight3D:
			(p.fogos as Array).erase(nd)
		nd.queue_free()
	_montado.erase(lugar)

# ---------------------------------------------------------------- peças próprias de cada festa
func _mat(cor: Color, emissao := 0.0) -> StandardMaterial3D:
	var k := "%s_%.1f" % [cor.to_html(), emissao]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = .85
		if emissao > 0.0:
			m.emission_enabled = true
			m.emission = cor
			m.emission_energy_multiplier = emissao
		_mats[k] = m
	return _mats[k]

func _prim(no: Node3D, o: Vector2, mesh: Mesh, x: float, y: float, z: float, cor: Color, emissao := 0.0, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(cor, emissao)
	mi.position = Vector3(x, jogo.lugares.altura(o.x + x, o.y + z) + y, z)
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # peça pequena: sem sombra, menos desenho
	no.add_child(mi)
	return mi

func _caixa(no: Node3D, o: Vector2, x: float, y: float, z: float, tam: Vector3, cor: Color, emissao := 0.0, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = tam
	_prim(no, o, b, x, y + tam.y / 2.0, z, cor, emissao, rot)

func _cil(no: Node3D, o: Vector2, x: float, y: float, z: float, raio: float, alto: float, cor: Color, emissao := 0.0, rot := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.top_radius = raio; c.bottom_radius = raio; c.height = alto; c.radial_segments = 8; c.rings = 1
	_prim(no, o, c, x, y + alto / 2.0, z, cor, emissao, rot)

func _cone(no: Node3D, o: Vector2, x: float, y: float, z: float, raio: float, alto: float, cor: Color) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.0; c.bottom_radius = raio; c.height = alto; c.radial_segments = 8; c.rings = 1
	_prim(no, o, c, x, y + alto / 2.0, z, cor)

func _bola(no: Node3D, o: Vector2, x: float, y: float, z: float, raio: float, cor: Color, emissao := 0.0) -> void:
	var sp := SphereMesh.new()
	sp.radius = raio; sp.height = raio * 2.0; sp.radial_segments = 8; sp.rings = 4
	_prim(no, o, sp, x, y, z, cor, emissao)

## Brasa por cima das cinzas do fogo de chão: o miolo não fica preto de dia.
func _brasa(no: Node3D, o: Vector2, x: float, z: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = .5; c.bottom_radius = .5; c.height = .03; c.radial_segments = 10; c.rings = 1
	var mi := _prim(no, o, c, x, .27, z, Color.WHITE)
	mi.material_override = _mat_brasa
	for k in 3:
		var a := TAU * k / 3.0
		var ch := CylinderMesh.new()
		ch.top_radius = 0.0; ch.bottom_radius = .13; ch.height = .5; ch.radial_segments = 6; ch.rings = 1
		var f := _prim(no, o, ch, x + cos(a) * .18, .5, z + sin(a) * .18, Color.WHITE)
		f.material_override = _mat_brasa

func _central(festa: String, no: Node3D, o: Vector2, c: Array, cores: Array) -> void:
	var x: float = c[0]
	var z: float = c[1]
	var ouro := Color("#f2c230")
	var madeira := Color("#8a5a2b")
	match festa:
		"chimarrao":
			jogo.ervateira.cenario_festival(self, no, o)
		"saco":   # faixa de chegada e os sacos da prova enfileirados
			_cil(no, o, x - 2.6, 0, z, .07, 3.0, madeira)
			_cil(no, o, x + 2.6, 0, z, .07, 3.0, madeira)
			_caixa(no, o, x, 2.45, z, Vector3(5.2, .55, .05), Color("#fff1d0"))
			for k in 8:
				_caixa(no, o, x - 2.4 + k * .68, 2.45, z + .03, Vector3(.34, .55, .02), cores[k % 2])
			for k in 6:
				_cil(no, o, x - 2.0 + k * .8, 0, z + 1.6, .22, .6, Color("#c9a87a"))
		"natacao":   # pódio e boias na beira da água
			_caixa(no, o, x, 0, z, Vector3(.9, .8, .8), ouro)
			_caixa(no, o, x - .9, 0, z, Vector3(.9, .55, .8), Color("#cfd6dd"))
			_caixa(no, o, x + .9, 0, z, Vector3(.9, .38, .8), Color("#c98a4b"))
			for k in 5:
				_bola(no, o, x - 2.4 + k * 1.2, .22, z + 1.6, .22, Color("#f08a3a") if k % 2 == 0 else Color("#fff1d0"))
		"tomate":   # carroça de tomate e a pilha de caixotes
			_peca(no, o, "carroca", x, z, .4)
			for k in 14:
				_bola(no, o, x - .7 + (k % 5) * .3, .9 + (k / 5) * .16, z + (k % 3) * .22 - .2, .13, Color("#c8372d"))
			_caixa(no, o, x + 2.0, 0, z + .4, Vector3(.7, .4, .5), Color("#a27a4a"))
			_caixa(no, o, x + 2.0, .4, z + .4, Vector3(.6, .4, .45), Color("#a27a4a"))
		"cavalo":   # pista curta de cerca, arquibancada e a largada
			for k in 3:
				_peca(no, o, "cerca_rodeio", x - 3.0 + k * 3.0, z, 0.0)
			_peca(no, o, "arquibancada", x, z + 2.8, PI)
			_cil(no, o, x - 3.4, 0, z - 1.0, .07, 2.8, madeira)
			_cil(no, o, x + 3.4, 0, z - 1.0, .07, 2.8, madeira)
			_caixa(no, o, x, 2.3, z - 1.0, Vector3(6.8, .5, .05), cores[1])
		"pinhao":   # tacho de pinhão e o monte sapecado
			_cil(no, o, x, 0, z, .62, .55, Color("#2c2a28"))
			_cil(no, o, x, .5, z, .55, .06, Color("#4a2a18"))
			for k in 10:
				var a := TAU * k / 10.0
				_cone(no, o, x + cos(a) * .35, .55, z + sin(a) * .35, .08, .28, Color("#6a3a22"))
			for k in 3:
				_cil(no, o, x - 1.6 + k * 1.6, 0, z + 1.5, .3, .7, madeira)
		"rodeio":   # palanque do locutor, arquibancada e a vaquinha de treino
			_peca(no, o, "palanque", x, z, 0.0)
			_peca(no, o, "arquibancada", x, z + 3.2, PI)
			_peca(no, o, "vaquinha", x + 3.4, z + .6, 1.2)
		"churrasco":   # grelha comprida com as barras vermelhas e a mesa de corte
			for k in 4:
				_cil(no, o, x - 1.4 + k * .93, 0, z, .05, .8, Color("#2c2a28"))
			_caixa(no, o, x, .8, z, Vector3(3.2, .12, .8), Color("#2c2a28"))
			for k in 6:
				_caixa(no, o, x - 1.2 + k * .48, .9, z, Vector3(.08, .04, .74), Color("#ff6a1c"), 1.6)
			_peca(no, o, "mesa_campo", x, z + 1.8, 0.0)
		"fandango":   # pista de dança de tábua com as luzes no alto
			for k in 16:   # tábua por tábua, com a cor variando e a junta aparecendo
				_caixa(no, o, x - 2.53 + k * .3375, 0, z, Vector3(.32, .14, 4.0), Color("#c9a06a").lerp(Color("#8a6238"), fposmod(k * .37, 1.0) * .55))
			for q in [[-2.7, -2.0], [2.7, -2.0], [-2.7, 2.0], [2.7, 2.0]]:
				_cil(no, o, x + q[0], 0, z + q[1], .06, 2.9, madeira)
			_festao(no, o, [x - 2.7, z - 2.0], [x + 2.7, z - 2.0], 2.9, cores, .5)
			_festao(no, o, [x - 2.7, z + 2.0], [x + 2.7, z + 2.0], 2.9, cores, .5)
		"pesca":   # barris, varas encostadas e o placar do peixe
			for k in 3:
				_cil(no, o, x - 1.2 + k * .75, 0, z, .3, .75, madeira)
			for k in 3:
				_cil(no, o, x + 1.6 + k * .2, 0, z + .3, .015, 2.2, Color("#d9c28a"), 0.0, Vector3(.35, 0, .12 * k))
			_cil(no, o, x - 2.2, 0, z - .6, .06, 2.2, madeira)
			_cil(no, o, x + 2.2, 0, z - .6, .06, 2.2, madeira)
			_caixa(no, o, x, 1.4, z - .6, Vector3(4.4, .8, .06), Color("#e6d3a6"))
			for k in 5:
				_caixa(no, o, x - 1.8 + k * .9, 1.55, z - .55, Vector3(.5, .12, .02), cores[k % 2])
		"chula":   # tablado com as bandeiras do Rio Grande e do Brasil
			_caixa(no, o, x, 0, z, Vector3(4.3, .4, 3.1), Color("#6e4c2c"))
			for k in 13:
				_caixa(no, o, x - 2.03 + k * .3385, .4, z, Vector3(.32, .05, 3.2), Color("#b0854f").lerp(Color("#7a5632"), fposmod(k * .37, 1.0) * .55))
			_peca(no, o, "mastro_rs", x - 1.5, z, 0.0)
			_peca(no, o, "mastro_br", x + 1.5, z, 0.0)
			for k in 3:
				_caixa(no, o, x, 2.0 + k * .33, z - 1.4, Vector3(2.4, .33, .04), [Color("#1f7a3b"), Color("#c8372d"), Color("#f2c230")][k])
			_cil(no, o, x - 1.2, .45, z - 1.4, .05, 2.5, madeira)
			_cil(no, o, x + 1.2, .45, z - 1.4, .05, 2.5, madeira)
		"natal":   # pinheiro de Natal com bolas acesas, estrela e presentes
			jogo.graficos.modulos.modelos.arvore_natal(no, Vector3(x, jogo.lugares.altura(o.x + x, o.y + z), z))
			for k in 5:
				_caixa(no, o, x - 1.4 + k * .7, 0, z + 1.3 + (k % 2) * .3, Vector3(.4, .35 + (k % 3) * .1, .4), [Color("#c8372d"), Color("#1f7a3b"), ouro][k % 3])
		"virada":   # três mastros de foguete com as estrelas de fogos acesas
			for k in 3:
				var px := x - 3.0 + k * 3.0
				_cil(no, o, px, 0, z, .07, 4.6, madeira)
				for q in 12:
					var a := TAU * q / 12.0
					var cor: Color = [ouro, Color("#fff1d0"), Color("#5a8ae0")][(q + k) % 3]
					_bola(no, o, px + cos(a) * .9, 5.0 + sin(a) * .9, z, .07, cor, 3.0)
				_bola(no, o, px, 5.0, z, .14, ouro, 3.5)
