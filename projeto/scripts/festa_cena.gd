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
	"saco": {"cores": ["#f2c230", "#2f8a4a", "#fff1d0"], "fogos": 0, "mastros": 1, "assador": false, "danca": true},
	"natacao": {"cores": ["#2f78c4", "#fff1d0", "#f08a3a"], "fogos": 0, "mastros": 0, "assador": false, "danca": false},
	"tomate": {"cores": ["#c8372d", "#fff1d0", "#2f8a4a"], "fogos": 0, "mastros": 1, "assador": false, "danca": true},
	"cavalo": {"cores": ["#8a5a2b", "#3f5a8a", "#e4c88f"], "fogos": 1, "mastros": 1, "assador": true, "danca": false},
	"pinhao": {"cores": ["#e0b04a", "#7a3b2a", "#cfe2f0"], "fogos": 1, "mastros": 0, "assador": true, "danca": false, "bancos": true},
	"rodeio": {"cores": ["#8a5a2b", "#e4c88f", "#c8372d"], "fogos": 1, "mastros": 1, "assador": true, "danca": false},
	"churrasco": {"cores": ["#c8372d", "#f2a33a", "#fff1d0"], "fogos": 2, "mastros": 0, "assador": true, "danca": false},
	"fandango": {"cores": ["#7b3f8c", "#f2c230", "#fff1d0"], "fogos": 0, "mastros": 0, "assador": false, "danca": true, "brilho": 1.4},
	"pesca": {"cores": ["#2f78c4", "#58b0a0", "#fff1d0"], "fogos": 0, "mastros": 0, "assador": false, "danca": false},
	"chula": {"cores": ["#1f7a3b", "#c8372d", "#f2c230"], "fogos": 2, "mastros": 9, "assador": true, "danca": true},
	"natal": {"cores": ["#c8372d", "#1f7a3b", "#fff1d0"], "fogos": 0, "mastros": 0, "assador": false, "danca": true, "brilho": 2.0},
	"virada": {"cores": ["#f2c230", "#fff1d0", "#3f5aa8"], "fogos": 2, "mastros": 0, "assador": false, "danca": true, "brilho": 1.8},
}
## Cantos dos festões (x, z locais) de cada lugar, altura dos postes e onde ficam as peças.
const PRACA := {
	"vila": {"cantos": [[30.6, 23.6], [48.4, 23.6], [48.4, 38.2], [30.6, 38.2]],
		"fogos": [[34.2, 30.4], [43.8, 30.4]],
		"barracas": [[32.2, 31.4], [45.4, 31.4], [43.5, 37.6]],
		"mastros": [[30.4, 31.2], [47.6, 31.2], [36.0, 37.6], [42.4, 37.6]],
		"gente": [["assador", 34.2, 29.2, "trabalhando", 1.57], ["prenda_rosa", 35.2, 31.3, "comemorar", 0.0], ["peao", 36.2, 31.3, "comemorar", 3.14],
			["prenda_azul", 42.4, 31.3, "comemorar", 0.0], ["patrao", 43.4, 31.3, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[30.0, 37.8], [48.0, 37.8]]],
			["vovo", 46.6, 30.4, "sentado_cadeira", 3.14], ["gaiteiro", 41.8, 31.4, "segurando", 1.6], ["guria", 0, 0, "andar", 0.0, [[32.0, 23.4], [47.0, 23.4]]]]},
	"ctg": {"cantos": [[29.2, 19.2], [45.0, 19.2], [45.0, 29.8], [29.2, 29.8]],
		"fogos": [[33.0, 24.6], [43.4, 22.8]],
		"barracas": [[30.0, 28.6], [40.0, 28.6]],
		"mastros": [[29.8, 28.0], [44.0, 28.4]],
		"gente": [["assador", 33.0, 23.4, "trabalhando", 1.57], ["prenda_azul", 35.4, 27.2, "comemorar", 0.0], ["peao", 36.4, 27.2, "comemorar", 3.14],
			["prenda_rosa", 41.6, 26.4, "comemorar", 0.0], ["patrao", 42.6, 26.4, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[28.5, 27.8], [45.0, 27.8]]],
			["vovo", 45.2, 22.2, "sentado_cadeira", 3.14], ["gaiteiro", 36.4, 28.6, "segurando", 1.6]]},
	"mata": {"cantos": [[28.0, 46.0], [43.0, 46.0], [43.0, 55.0], [28.0, 55.0]],
		"fogos": [[34.5, 52.8], [39.5, 52.0]],
		"barracas": [[30.5, 50.5], [41.0, 48.0]],
		"mastros": [[29.0, 48.0], [42.0, 53.5]],
		"gente": [["assador", 34.5, 51.6, "trabalhando", 1.57], ["prenda_rosa", 36.0, 49.6, "comemorar", 0.0], ["peao", 37.0, 49.6, "comemorar", 3.14],
			["prenda_azul", 39.0, 50.4, "comemorar", 0.0], ["patrao", 40.0, 50.4, "comemorar", 3.14], ["guri", 0, 0, "andar", 0.0, [[29.0, 56.5], [42.0, 56.5]]],
			["vovo", 40.6, 53.4, "sentado_cadeira", 3.14], ["gaiteiro", 36.5, 52.2, "segurando", 1.6]]},
	"lagoa": {"cantos": [[29.0, 18.0], [44.0, 18.0], [44.0, 23.6], [29.0, 23.6]],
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

func iniciar(j: Node) -> void:
	jogo = j
	_mat_luz = StandardMaterial3D.new()
	_mat_luz.albedo_color = Color("#ffe3a0")
	_mat_luz.emission_enabled = true
	_mat_luz.emission = Color("#ffcf6a")
	_mat_madeira = StandardMaterial3D.new()
	_mat_madeira.albedo_color = Color("#5a3a22")
	_mat_madeira.roughness = .95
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
	# postes e festões em volta da praça
	var cantos: Array = cfg.cantos
	var alt := 3.7
	for i in 4:
		var a: Array = cantos[i]
		var b: Array = cantos[(i + 1) % 4]
		_poste(no, o, a[0], a[1], alt)
		_festao(no, o, a, b, alt, cores, 0.75 if i % 2 == 0 else 0.55)
	# barracas: mesa e guarda-sol, cada festa com o seu enfeite na frente
	for q in cfg.barracas:
		_peca(no, o, "mesa_campo", q[0], q[1], 0.0)
		_peca(no, o, "guarda_sol", q[0], q[1], 0.0, 1.5)
	# fogo de chão (com brasa, fumaça e luz que tremula à noite)
	for q in (cfg.fogos as Array).slice(0, int(tema.fogos)):
		_peca(no, o, "fogo_chao", q[0], q[1], 0.0)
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
	for q in cfg.gente:
		var x: float = q[1]
		var z: float = q[2]
		var rota: Array = q[5] if q.size() > 5 else []
		if not rota.is_empty():
			x = rota[0][0]; z = rota[0][1]
		if q[3] == "trabalhando" and not bool(tema.assador):
			continue
		if L.hit(o.x + x, o.y + z):
			continue   # caiu em cima de parede ou cerca: fica de fora
		gente.append(_pessoa(no, o, p, q[0], x, z, q[4], q[3], rota, float(f_dia.h[0]) - 1.0, float(f_dia.h[1])))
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
	no.add_child(mi)

func _pessoa(no: Node3D, o: Vector2, p: Dictionary, id: String, x: float, z: float, f: float, anim: String, rota: Array, h0: float, h1: float) -> Dictionary:
	var L: Node = jogo.lugares
	var pe: Node3D = L.pessoa(id)
	no.add_child(pe)
	pe.rotation.y = f
	var an := pe.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an != null and an.has_animation(anim):
		an.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	var n := {"id": id, "x": x, "z": z, "f": f, "anim": anim, "h": [h0, h1], "festa": true}
	if not rota.is_empty():
		n["rota"] = rota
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
