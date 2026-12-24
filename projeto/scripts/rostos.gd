class_name Rostos
## Fisionomia de cada pessoa: modela a malha da cabeça (vértices presos ao osso "head") com ondas suaves em volta dos olhos,
## nariz, boca, queixo e bochechas. A textura acompanha os vértices, então olho maior = olho pintado maior.
## Cada tipo (homem, mulher, criança, idoso) tem o seu jeito; a semente do id dá uma pequena variação a cada pessoa.
## Medidas no espaço do esqueleto de descanso (frente = +Z), calibradas no Juca: ponta do nariz em (0, 1,09, 0,2).

const TIPOS := {
	"homem": {"olho": .88, "dist": .0, "nariz": .03, "boca": 1.08, "queixo_l": 1.1, "queixo_z": .014, "bochecha": .0, "testa": .01},
	"mulher": {"olho": 1.22, "dist": -.002, "nariz": -.016, "boca": .93, "queixo_l": .86, "queixo_z": -.008, "bochecha": .03, "testa": -.004},
	"crianca": {"olho": 1.4, "dist": .01, "nariz": -.02, "boca": .9, "queixo_l": .9, "queixo_z": -.012, "bochecha": .09, "testa": -.008},
	"idoso": {"olho": .8, "dist": .0, "nariz": .045, "boca": .95, "queixo_l": 1.04, "queixo_z": .02, "bochecha": -.035, "testa": .012},
	"mae": {"olho": 1.18, "dist": .004, "nariz": .012, "boca": 1.02, "queixo_l": .95, "queixo_z": .004, "bochecha": .015, "testa": .004},
	"juca": {"olho": 1.08, "dist": .0, "nariz": .0, "boca": 1.0, "queixo_l": .97, "queixo_z": .006, "bochecha": .02, "testa": .0}}
const TIPO_DE := {"anita": "mulher", "jandira": "mulher", "ligia": "mulher", "isadora": "mulher", "helena": "mulher", "lucia": "mulher", "dona_cida": "mae", "guri": "crianca", "guria": "crianca", "vovo": "idoso", "padre": "idoso", "patrao": "idoso", "pescador": "idoso",
	"padeira": "mulher", "enfermeira": "mulher", "medica": "mulher", "farmaceutica": "mulher", "professora": "mulher",
	"erveira": "mulher", "prenda_azul": "mulher", "prenda_rosa": "mulher", "guia": "mulher"}

const CHAPEU := ["juca", "peao", "patrao", "pecuarista", "pescador", "gaiteiro", "guarda", "delegado", "padre", "ferreiro", "bolicheiro", "assador"]
const BARBADOS := ["ferreiro", "peao", "gaiteiro", "assador", "pescador", "patrao", "vovo", "guarda", "delegado"]
const OLHO := Vector3(.05, 1.14, .185)
const NARIZ := Vector3(0, 1.09, .2)
const BOCA := Vector3(0, 1.03, .185)
const QUEIXO := Vector3(0, .94, .13)
const BOCHECHA := Vector3(.13, 1.04, .13)

static func _w(p: Vector3, c: Vector3, s: float) -> float:
	return exp(-p.distance_squared_to(c) / (2.0 * s * s))

static func tipo(id: String) -> String:
	return "juca" if id == "juca" else TIPO_DE.get(id, "homem")

## Devolve uma malha nova com o rosto modelado (a original fica como está, é compartilhada).
static func modelar(malha: Mesh, skin: Skin, id: String) -> Mesh:
	var cfg: Dictionary = TIPOS[tipo(id)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var j := func(a: float) -> float:       # variação pequena e fixa de cada pessoa
		return a * (1.0 + rng.randf_range(-.04, .04))
	var cabeca := -1
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == "head":
			cabeca = i
	if cabeca < 0:
		return malha
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var ar := malha.surface_get_arrays(s)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
		if b.is_empty():
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			nova.surface_set_material(s, malha.surface_get_material(s))
			continue
		var nb := b.size() / v.size()
		var olho: float = j.call(cfg.olho) * 1.12
		var dist: float = cfg.dist + rng.randf_range(-.003, .003)
		var nariz: float = j.call(cfg.nariz)
		var boca: float = j.call(cfg.boca)
		var tem_chapeu := id in CHAPEU
		var aba := .85 if id == "juca" else .62
		for i in v.size():
			var pw := 0.0
			for k in nb:
				if b[i * nb + k] == cabeca:
					pw += w[i * nb + k]
			var p := v[i]
			if tem_chapeu and pw >= .6 and p.y > 1.24:
				# chapéu: aba mais curta e a frente erguida, para os olhos aparecerem na câmera alta do jogo
				var kc := smoothstep(1.24, 1.3, p.y)
				var rr := Vector2(p.x, p.z)
				if rr.length() > .2:
					rr = rr.normalized() * (.2 + (rr.length() - .2) * lerpf(1.0, aba, kc))
					p.x = rr.x
					p.z = rr.y
				var pivo := Vector3(0, 1.26, -.08)
				p = p.lerp(pivo + Basis(Vector3.RIGHT, -.24) * (p - pivo), kc)
				v[i] = p
				continue
			if pw < .6 or p.z < .02 or p.y > 1.3 or p.y < .84:
				continue
			var lado := -1.0 if p.x < 0 else 1.0
			# olhos: crescem em volta do centro e se afastam ou aproximam
			var c := Vector3(OLHO.x * lado, OLHO.y, OLHO.z)
			var f := _w(p, c, .045)
			p.x = c.x + (p.x - c.x) * (1.0 + (olho - 1.0) * f) + lado * dist * f
			p.y = c.y + (p.y - c.y) * (1.0 + (olho - 1.0) * f)
			# nariz: sai para a frente (ou entra) e sobe um pouco
			f = _w(p, NARIZ, .04)
			p.z += nariz * f
			p.y += nariz * .2 * f
			# boca: mais larga ou mais estreita
			f = _w(p, BOCA, .05)
			p.x = BOCA.x + (p.x - BOCA.x) * (1.0 + (boca - 1.0) * f)
			# queixo: largura e quanto avança
			f = _w(p, QUEIXO, .07)
			p.x = QUEIXO.x + (p.x - QUEIXO.x) * (1.0 + (cfg.queixo_l - 1.0) * f)
			p.z += cfg.queixo_z * f
			# bochechas: cheias (criança, mulher) ou fundas (idoso)
			f = _w(p, Vector3(BOCHECHA.x * lado, BOCHECHA.y, BOCHECHA.z), .06)
			p.x += lado * cfg.bochecha * f
			p.z += cfg.bochecha * .5 * f
			# sobrancelhas mais grossas (a textura estica junto)
			f = _w(p, Vector3(OLHO.x * lado, 1.215, .19), .035)
			p.y = 1.215 + (p.y - 1.215) * (1.0 + .7 * f)
			# barba cheia: incha o queixo e a mandíbula de quem tem barba
			if id in BARBADOS and p.y < 1.0:
				f = _w(p, Vector3(0, .96, .12), .09)
				p.z += .035 * f
				p.x *= 1.0 + .12 * f
			# testa
			f = _w(p, Vector3(0, 1.22, .17), .07)
			p.z += cfg.testa * f
			v[i] = p
		ar[Mesh.ARRAY_VERTEX] = v
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		nova.surface_set_material(s, malha.surface_get_material(s))
	return nova

## Troca a malha do MeshInstance3D pela de rosto modelado.
static func aplicar(mi: MeshInstance3D, id: String) -> void:
	mi.mesh = modelar(mi.mesh, mi.skin, id)

## Tinge o cabelo (cinza/branco da textura, acima de y_min) sem mexer na textura: o branco do cabelo, da blusa e do avental é o mesmo
## pedaço da atlas, então a troca é por shader (altura do vértice + pouca saturação).
static func tingir_cabelo(malha: Mesh, y_min: float, cor: Color) -> Mesh:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nuniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;\nuniform vec3 cor;\nuniform float y_min;\nvarying float yy;\nvarying float zz;\nvoid vertex() { yy = VERTEX.y; zz = VERTEX.z; }\nvoid fragment() {\n\tvec3 c = texture(tex, UV).rgb;\n\tfloat s = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));\n\tfloat topo = max(step(y_min, yy), step(1.0, yy) * step(zz, .03));\n\tfloat k = topo * (1.0 - smoothstep(.16, .26, s));\n\tALBEDO = mix(c, c * cor, k);\n\tROUGHNESS = .85;\n}\n"
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, malha.surface_get_arrays(s))
		var mat := malha.surface_get_material(s)
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("tex", (mat as StandardMaterial3D).albedo_texture)
			sm.set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
			sm.set_shader_parameter("y_min", y_min)
			mat = sm
		nova.surface_set_material(nova.get_surface_count() - 1, mat)
	return nova
