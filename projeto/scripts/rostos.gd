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
	# as seis moças casáveis: cada uma com o seu rosto (olho, nariz, boca, queixo, bochecha e largura da cabeça)
	"anita": {"olho": 1.6, "dist": .012, "nariz": -.045, "nariz_y": .5, "boca": .6, "queixo_l": .6, "queixo_z": -.02, "bochecha": .09, "testa": -.012, "incl": .5},
	"jandira": {"olho": 1.05, "dist": -.012, "nariz": .035, "boca": 1.45, "queixo_l": 1.25, "queixo_z": .01, "bochecha": .07, "testa": .008, "incl": -.1},
	"ligia": {"olho": .8, "dist": -.01, "nariz": .055, "boca": .66, "queixo_l": .55, "queixo_z": .025, "queixo_y": .05, "bochecha": -.03, "testa": .012, "incl": .35},
	"isadora": {"olho": .85, "dist": .006, "nariz": .01, "boca": 1.2, "queixo_l": 1.4, "queixo_z": .02, "bochecha": -.03, "testa": .014, "incl": -.55},
	"helena": {"olho": 1.3, "dist": .014, "nariz": -.01, "boca": .8, "queixo_l": .75, "queixo_z": .0, "queixo_y": -.035, "bochecha": .0, "testa": .0, "incl": .15},
	"lucia": {"olho": 1.15, "dist": -.014, "nariz": .02, "boca": 1.1, "queixo_l": .9, "queixo_z": .004, "queixo_y": -.01, "bochecha": .12, "testa": -.01, "incl": -.35},
	"juca": {"olho": 1.08, "dist": .0, "nariz": .0, "boca": 1.0, "queixo_l": .97, "queixo_z": .006, "bochecha": .02, "testa": .0}}
const TIPO_DE := {"anita": "anita", "jandira": "jandira", "ligia": "ligia", "isadora": "isadora", "helena": "helena", "lucia": "lucia", "dona_cida": "mae", "guri": "crianca", "guria": "crianca", "vovo": "idoso", "padre": "idoso", "patrao": "idoso", "pescador": "idoso",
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
			p.y += float(cfg.get("incl", 0.0)) * (absf(p.x) - OLHO.x) * f      # canto de fora para cima (puxado) ou para baixo (caído)
			p.y = c.y + (p.y - c.y) * (1.0 + (olho - 1.0) * f)
			# nariz: sai para a frente (ou entra) e sobe um pouco
			f = _w(p, NARIZ, .04)
			p.z += nariz * f
			p.y += nariz * float(cfg.get("nariz_y", .2)) * f
			# boca: mais larga ou mais estreita
			f = _w(p, BOCA, .05)
			p.x = BOCA.x + (p.x - BOCA.x) * (1.0 + (boca - 1.0) * f)
			# queixo: largura e quanto avança
			f = _w(p, QUEIXO, .07)
			p.x = QUEIXO.x + (p.x - QUEIXO.x) * (1.0 + (cfg.queixo_l - 1.0) * f)
			p.z += cfg.queixo_z * f
			p.y -= float(cfg.get("queixo_y", 0.0)) * f      # queixo mais comprido (positivo) ou curto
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
	return personalizar(malha, {"cabelo": cor, "y_cabelo": y_min})

const SOMBREADOR_PESSOA := """shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 base = vec3(1.0);
uniform vec3 cabelo = vec3(1.0);
uniform float usar_cabelo = 0.0;
uniform float y_cabelo = 1.16;
uniform vec3 pele = vec3(1.0);
uniform vec3 olho = vec3(0.0);
uniform float usar_olho = 0.0;
uniform float sardas = 0.0;
uniform float avental = 0.0;
uniform vec3 saia = vec3(0.0);
uniform float usar_saia = 0.0;
uniform vec3 lenco = vec3(0.0);
uniform float usar_lenco = 0.0;
varying vec3 rp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { rp = vec3((COLOR.r - .5) / 1.5, COLOR.g * 1.5, (COLOR.b - .5) / 1.5); }
void fragment() {
	vec3 c = texture(tex, UV).rgb * base;
	vec3 c0 = c;
	float mx = max(c.r, max(c.g, c.b));
	float s = mx - min(c.r, min(c.g, c.b));
	float pele_k = step(.12, s) * (1.0 - step(.5, s)) * step(.55, mx) * step(c.g, c.r) * step(c.b, c.g) * step(.55, c.g / max(c.r, .01)) * (1.0 - step(.86, c.g / max(c.r, .01)));
	float topo = max(max(step(y_cabelo, rp.y), step(1.0, rp.y) * step(rp.z, .03)), step(1.08, rp.y) * step(rp.z, .12));
	float kh = usar_cabelo * topo * (1.0 - pele_k) * step(.2, mx);
	c = mix(c, cabelo * (.5 + .7 * mx), kh);
	c = mix(c, c * pele, pele_k);
	float rosto = step(.12, rp.z) * step(.84, rp.y) * step(rp.y, 1.25);
	float iris = usar_olho * rosto * (1.0 - smoothstep(.022, .03, length(vec2(abs(rp.x) - .056, rp.y - 1.145))));
	iris *= step(c0.r, .5) * step(1.25, c0.r / max(c0.b, .02)) * step(.18, s);
	c = mix(c, olho * (.5 + mx * 1.1), iris);
	vec2 gp = vec2(rp.x, rp.y) * 90.0;
	float cel = hash(floor(gp)) * step(length(fract(gp) - .5), .3);
	float face = rosto * step(abs(rp.x), .15) * step(1.03, rp.y) * step(rp.y, 1.115);
	c = mix(c, c * vec3(.78, .6, .5), sardas * face * pele_k * step(.9, cel));
	float lig = step(.3, rp.y) * step(rp.y, .8) * step(.02, rp.z) * step(.82, mx) * (1.0 - step(.12, s));
	float fio = .93 + .07 * sin(rp.x * 420.0) * sin(rp.y * 420.0);
	c = mix(c, vec3(.9, .86, .74) * fio, avental * lig);
	float sa = usar_saia * step(.17, rp.y) * step(rp.y, .66) * (1.0 - pele_k) * step(.12, rp.y);
	float lis = .9 + .1 * sin(rp.x * 110.0 + rp.z * 110.0);
	c = mix(c, saia * lis * (.8 + .5 * mx), sa);
	float verde = usar_lenco * step(.72, rp.y) * step(c.r * 1.08, c.g) * step(c.b, c.g);
	c = mix(c, lenco * (.7 + mx * .6), verde);
	ALBEDO = c;
	ROUGHNESS = .85;
}
"""

static var _sombreador_pessoa: Shader

## Guarda a posição de descanso de cada vértice na cor (r,g,b) para o sombreador achar cabelo, olho e saia mesmo com a cabeça
## aumentada e o corpo animado, e troca o material de textura por um sombreador com as marcas de cada pessoa.
## opções: cabelo (Color), y_cabelo, pele (Color multiplicador), olhos (Color), sardas (0-1), avental (bool), saia (Color), lenco (Color).
static func personalizar(malha: Mesh, op: Dictionary) -> Mesh:
	if _sombreador_pessoa == null:
		_sombreador_pessoa = Shader.new()
		_sombreador_pessoa.code = SOMBREADOR_PESSOA
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var ar := malha.surface_get_arrays(s)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var mat0 := malha.surface_get_material(s)
		if mat0 is StandardMaterial3D and (mat0 as StandardMaterial3D).albedo_texture == null:
			if op.get("avental", false) and ar[Mesh.ARRAY_COLOR] != null:     # peça de cor de vértice: o avental branco chapado vira linho
				ar = _avental(ar)
				v = ar[Mesh.ARRAY_VERTEX]
			if op.has("cabelo") and ar[Mesh.ARRAY_COLOR] != null:             # touca branca de cor de vértice: vira cabelo
				var ch: PackedColorArray = ar[Mesh.ARRAY_COLOR]
				var hc: Color = op.cabelo
				for i in ch.size():
					if ch[i].get_luminance() > .7 and v[i].y > 1.15:
						ch[i] = hc.lerp(Color.WHITE, .08)
				ar[Mesh.ARRAY_COLOR] = ch
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			nova.surface_set_material(nova.get_surface_count() - 1, mat0)
			continue
		var cores := PackedColorArray()
		cores.resize(v.size())
		for i in v.size():
			cores[i] = Color(v[i].x * 1.5 + .5, v[i].y / 1.5, v[i].z * 1.5 + .5)
		ar[Mesh.ARRAY_COLOR] = cores
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		var mat := malha.surface_get_material(s)
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
			var m0 := mat as StandardMaterial3D
			var sm := ShaderMaterial.new()
			sm.shader = _sombreador_pessoa
			sm.set_shader_parameter("tex", m0.albedo_texture)
			sm.set_shader_parameter("base", Vector3(m0.albedo_color.r, m0.albedo_color.g, m0.albedo_color.b))
			if op.has("cabelo"):
				var c: Color = op.cabelo
				sm.set_shader_parameter("cabelo", Vector3(c.r, c.g, c.b))
				sm.set_shader_parameter("usar_cabelo", 1.0)
				sm.set_shader_parameter("y_cabelo", float(op.get("y_cabelo", 1.16)))
			if op.has("pele"):
				var c: Color = op.pele
				sm.set_shader_parameter("pele", Vector3(c.r, c.g, c.b))
			if op.has("olhos"):
				var c: Color = op.olhos
				sm.set_shader_parameter("olho", Vector3(c.r, c.g, c.b))
				sm.set_shader_parameter("usar_olho", 1.0)
			sm.set_shader_parameter("sardas", float(op.get("sardas", 0.0)))
			sm.set_shader_parameter("avental", 1.0 if op.get("avental", false) else 0.0)
			if op.has("saia"):
				var c: Color = op.saia
				sm.set_shader_parameter("saia", Vector3(c.r, c.g, c.b))
				sm.set_shader_parameter("usar_saia", 1.0)
			if op.has("lenco"):
				var c: Color = op.lenco
				sm.set_shader_parameter("lenco", Vector3(c.r, c.g, c.b))
				sm.set_shader_parameter("usar_lenco", 1.0)
			mat = sm
		nova.surface_set_material(nova.get_surface_count() - 1, mat)
	return nova


## Avental: barra redonda com ondas, cós e barra azuis (costura de cor) e um bolso com borda. Mexe só nos vértices claros da faixa y .3-.8.
static func _avental(ar: Array) -> Array:
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var cv: PackedColorArray = ar[Mesh.ARRAY_COLOR]
	var linho := Color(.86, .8, .66)
	var costura := Color(.42, .56, .7)
	var frente := -1
	for i in v.size():
		if cv[i].get_luminance() > .8 and v[i].y > .3 and v[i].y < .8 and v[i].z > .02:
			var y := v[i].y
			if y < .36:           # barra: sobe nas pontas (redonda) e ondula
				v[i].y += pow(minf(absf(v[i].x) / .19, 1.0), 2.0) * .1 + .012 * sin(v[i].x * 32.0)
				cv[i] = costura
			elif y > .66:         # cós
				cv[i] = costura
			else:
				cv[i] = linho
			if y > .4 and y < .5 and (frente < 0 or absf(v[i].x) < absf(v[frente].x)):
				frente = i
	if frente < 0:
		ar[Mesh.ARRAY_VERTEX] = v
		ar[Mesh.ARRAY_COLOR] = cv
		return ar
	# bolso: dois retângulos (borda e fundo) colados na frente, herdando normal, uv e pesos do vértice da frente
	var nv := v.size()
	var idx: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var nb := 0
	var bones: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	if not bones.is_empty():
		nb = bones.size() / nv
	var nor: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]
	var cx := .06
	var cy := .47
	for q in 2:
		var mx := .04 - q * .007
		var my := .037 - q * .007
		var cor := costura if q == 0 else linho.darkened(.06)
		var base := v.size()
		for k in 4:
			var px := cx + (-mx if k % 2 == 0 else mx)
			var py := cy + (-my if k < 2 else my)
			v.append(Vector3(px, py, sqrt(maxf(.18 * .18 - px * px, 0.0)) + .004 + q * .002))
			cv.append(cor)
			nor.append(nor[frente])
			if not uv.is_empty():
				uv.append(uv[frente])
			for b in nb:
				bones.append(bones[frente * nb + b])
				pesos.append(pesos[frente * nb + b])
		idx.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_COLOR] = cv
	ar[Mesh.ARRAY_NORMAL] = nor
	if not uv.is_empty():
		ar[Mesh.ARRAY_TEX_UV] = uv
	if nb > 0:
		ar[Mesh.ARRAY_BONES] = bones
		ar[Mesh.ARRAY_WEIGHTS] = pesos
	ar[Mesh.ARRAY_INDEX] = idx
	ar[Mesh.ARRAY_TANGENT] = null
	return ar
