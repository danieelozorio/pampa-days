class_name Rostos
## Fisionomia de cada pessoa: modela a malha da cabeça (vértices presos ao osso "head") com ondas suaves em volta dos olhos,
## nariz, boca, queixo e bochechas. A textura acompanha os vértices, então olho maior = olho pintado maior.
## Cada tipo (homem, mulher, criança, idoso) tem o seu jeito; a semente do id dá uma pequena variação a cada pessoa.
## Medidas no espaço do esqueleto de descanso (frente = +Z), calibradas no Juca: ponta do nariz em (0, 1,09, 0,2).

const TIPOS := {
	"homem": {"olho": .88, "dist": .0, "nariz": .03, "boca": 1.08, "queixo_l": 1.1, "queixo_z": .014, "bochecha": .0, "testa": .01},
	"mulher": {"olho": 1.22, "dist": -.002, "nariz": -.016, "boca": .93, "queixo_l": .86, "queixo_z": -.008, "bochecha": .03, "testa": -.004},
	"crianca": {"olho": 1.3, "dist": .008, "nariz": -.02, "boca": .95, "queixo_l": 1.0, "queixo_z": -.008, "bochecha": .03, "testa": -.008},
	"idoso": {"olho": .8, "dist": .0, "nariz": .045, "boca": .95, "queixo_l": 1.04, "queixo_z": .02, "bochecha": -.035, "testa": .012},
	"mae": {"olho": 1.18, "dist": .004, "nariz": .012, "boca": 1.02, "queixo_l": .95, "queixo_z": .004, "bochecha": .015, "testa": .004},
	# as seis moças casáveis: cada uma com o seu rosto (olho, nariz, boca, queixo, bochecha e largura da cabeça)
	"anita": {"olho": 1.32, "dist": .006, "nariz": -.02, "boca": .86, "queixo_l": .8, "queixo_z": -.012, "bochecha": .05, "testa": -.008, "larg": 1.0},
	"jandira": {"olho": 1.1, "dist": -.006, "nariz": .02, "boca": 1.12, "queixo_l": .98, "queixo_z": .004, "bochecha": .035, "testa": .004, "larg": 1.03},
	"ligia": {"olho": 1.02, "dist": -.002, "nariz": .03, "boca": .88, "queixo_l": .8, "queixo_z": .012, "bochecha": -.012, "testa": .006, "larg": .96},
	"isadora": {"olho": .96, "dist": .0, "nariz": .008, "boca": 1.0, "queixo_l": 1.0, "queixo_z": .01, "bochecha": -.01, "testa": .008, "larg": 1.0},
	"helena": {"olho": 1.14, "dist": .005, "nariz": -.004, "boca": .92, "queixo_l": .88, "queixo_z": .0, "bochecha": .0, "testa": .0, "larg": .97},
	"lucia": {"olho": 1.2, "dist": -.004, "nariz": .01, "boca": 1.06, "queixo_l": .96, "queixo_z": .002, "bochecha": .06, "testa": -.004, "larg": 1.04},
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
			p.x *= 1.0 + (float(cfg.get("larg", 1.0)) - 1.0) * smoothstep(.88, 1.0, p.y)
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
	if id == "juca":
		mi.mesh = personalizar(mi.mesh, {"semente": .37})      # mesmos olhos legíveis, de perto e de longe, que os moradores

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
uniform float semente = .5;
uniform vec3 pele_media = vec3(.8, .6, .5);
uniform float usar_media = 0.0;
uniform float marcar = 1.0;
uniform vec3 oculos_cor = vec3(0.0);
uniform float usar_oculos = 0.0;
uniform float avental = 0.0;
uniform vec3 saia = vec3(0.0);
uniform float usar_saia = 0.0;
uniform vec3 lenco = vec3(0.0);
uniform float usar_lenco = 0.0;
varying vec3 rp;
varying float dist;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	rp = vec3((COLOR.r - .5) / 1.5, COLOR.g * 1.5, (COLOR.b - .5) / 1.5);
	dist = PROJECTION_MATRIX[3][3] == 1.0 ? 0.0 : -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;      // câmera ortogonal (retrato) = perto
}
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
	// Rosto limpo e simpático: cobre olhos e sobrancelhas antigos da textura com a pele desfocada, alisa a pele e pinta os novos.
	vec3 pele_lisa = usar_media > .5 ? pele_media * base * pele : textureLod(tex, UV, 4.2).rgb * base * pele * 1.05;
	float pr = rosto * step(abs(rp.x), .15) * marcar;
	vec2 qa = vec2(abs(rp.x) - .056, rp.y - 1.15);
	float apaga = pr * (1.0 - smoothstep(.55, 1.15, length(qa / vec2(.105, .088))));
	float sobra = pr * step(abs(rp.x), .13) * smoothstep(1.165, 1.18, rp.y) * (1.0 - smoothstep(1.235, 1.25, rp.y));
	c = mix(c, pele_lisa, max(apaga, sobra) * .95);
	float quente = step(c.g, c.r) * step(c.b, c.g) * step(.04, s) * step(.1, mx) * step(c.g / max(c.r, .01), .93);
	float pele_rosto = pr * max(pele_k, quente) * smoothstep(.99, 1.03, rp.y) * (1.0 - smoothstep(1.19, 1.22, rp.y)) * (1.0 - smoothstep(.1, .125, abs(rp.x)));
	c = mix(c, pele_lisa, pele_rosto * .92);
	vec2 qb = vec2(abs(rp.x) - .09, rp.y - 1.055);
	c = mix(c, c * vec3(1.06, .9, .88) + vec3(.03, 0.0, 0.0), pr * pele_k * (1.0 - smoothstep(.3, 1.0, length(qb / vec2(.04, .028)))) * .5);      // bochecha corada
	float nariz = pr * step(abs(rp.x), .03) * (1.0 - smoothstep(.0, .014, abs(rp.y - 1.09))) * step(.19, rp.z);
	c = mix(c, c * vec3(.82, .66, .6), nariz * .6);
	float longe = smoothstep(4.5, 10.0, dist);      // de longe: olho maior e mais simples, íris clara com brilho
	vec2 q = vec2(abs(rp.x) - .056, rp.y - 1.145);
	vec2 er = vec2(mix(.036, .056, longe), mix(.033, .052, longe));
	float le = length(q / er);
	float esc = pr * (1.0 - smoothstep(.9, 1.0, le));
	float anel = pr * (1.0 - smoothstep(1.0, 1.15, le)) - esc;
	float tampa = pr * (1.0 - smoothstep(1.0, 1.4, le)) * step(-.003, q.y) - esc;
	vec2 ir_r = er * vec2(.8, .94);
	float ir = esc * (1.0 - smoothstep(.9, 1.0, length((q - vec2(0.0, .002)) / ir_r)));
	float pu = esc * (1.0 - smoothstep(.8, 1.0, length((q - vec2(0.0, .002)) / (ir_r * mix(.45, .38, longe)))));
	float bri = esc * (1.0 - smoothstep(.7, 1.0, length((q - er * vec2(.25, .35)) / (er * mix(.2, .3, longe)))));
	float cilio = pr * (1.0 - longe) * (1.0 - smoothstep(.6, 1.0, length((q - vec2(.037, .014)) / vec2(.012, .006))));
	vec3 cor_ir = usar_olho > .5 ? olho * .6 : vec3(.26, .14, .07);
	cor_ir = mix(cor_ir, cor_ir * 1.5 + vec3(.1, .07, .03), longe * .8);
	c = mix(c, c * vec3(.8, .7, .66), clamp(anel, 0.0, 1.0) * .3 * (1.0 - longe));
	c = mix(c, vec3(.97, .95, .91), esc);
	c = mix(c, cor_ir, ir);
	c = mix(c, vec3(.05, .03, .03), pu);
	c = mix(c, vec3(.1, .06, .05), clamp(max(tampa * (1.0 - longe * .6), cilio), 0.0, 1.0) * .95);
	c = mix(c, vec3(1.0), bri * .98);
	float bx = abs(rp.x);
	float tb = clamp((bx - .03) / .075, 0.0, 1.0);
	float v2 = fract(semente * 7.31);
	float v3 = fract(semente * 13.7);
	float cb = 1.205 + (semente - .5) * .012 + (.006 + .022 * v2) * sin(tb * 3.1416) - (.004 + .016 * v3) * tb * tb + (v3 - .5) * .01 * (1.0 - tb);
	float esp = (.0035 + .003 * semente + .0025 * longe) * (.8 + .6 * v3);
	float sob = pr * step(.03, bx) * step(bx, .105) * (1.0 - smoothstep(esp, esp + .0035, abs(rp.y - cb)));
	c = mix(c, usar_cabelo > .5 ? cabelo * .6 : vec3(.2, .12, .07), sob * .92);
	float larg_b = .022 + .02 * v3;
	float bo = pr * pele_k * step(abs(rp.x), larg_b) * (1.0 - smoothstep(.003, .006 + .004 * v2, abs(rp.y - (1.024 + rp.x * rp.x * (6.0 + 50.0 * v2) * (.022 / larg_b) * (.022 / larg_b) - .004 * v3))));
	c = mix(c, vec3(.5, .2, .18), bo * .9);
	vec2 ql = q - vec2(0.0, .012);
	float rl = length(ql / vec2(.058, .052));
	float aro = pr * smoothstep(.8, .88, rl) * (1.0 - smoothstep(.99, 1.08, rl));
	float ponte = pr * step(abs(rp.x), .014) * (1.0 - smoothstep(.003, .006, abs(rp.y - 1.168)));
	c = mix(c, oculos_cor, clamp(aro + ponte, 0.0, 1.0) * usar_oculos);
	float cabeca_k = step(.86, rp.y) * step(rp.y, 1.3) * marcar;
	float cl = max(c.r, max(c.g, c.b));
	c = mix(c, c * 1.1 + vec3(.02, .01, 0.0), cabeca_k * pele_k);                     // pele um pouco mais clara e quente
	c = mix(c, c * .78, cabeca_k * (1.0 - pele_k) * (1.0 - step(.6, cl)));            // cabelo e barba escuros ficam mais fundos: separam da pele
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
static var _medias := {}

## Cor média da pele da textura (só os pixels de cor de pele), calculada uma vez por textura: o rosto fica liso sem emendar as ilhas da textura.
static func _pele_media(t: Texture2D) -> Color:
	var k := t.resource_path if t.resource_path != "" else str(t.get_instance_id())
	if _medias.has(k):
		return _medias[k]
	var img := t.get_image()
	var r := Color(0, 0, 0, 0)
	if img != null:
		if img.is_compressed():
			img.decompress()
		var soma := Vector3.ZERO
		var n := 0
		for y in range(0, img.get_height(), 7):
			for x in range(0, img.get_width(), 7):
				var c := img.get_pixel(x, y)
				var mx := maxf(c.r, maxf(c.g, c.b))
				var sa := mx - minf(c.r, minf(c.g, c.b))
				if sa > .12 and sa < .5 and mx > .55 and c.g <= c.r and c.b <= c.g and c.g / maxf(c.r, .01) > .55 and c.g / maxf(c.r, .01) < .86:
					soma += Vector3(c.r, c.g, c.b)
					n += 1
		if n > 20:
			soma /= float(n)
			r = Color(soma.x, soma.y, soma.z, 1.0)
	_medias[k] = r
	return r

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
				var cv: PackedColorArray = ar[Mesh.ARRAY_COLOR]
				for i in cv.size():
					if cv[i].get_luminance() > .8 and v[i].y > .3 and v[i].y < .8:
						cv[i] = Color(.86, .8, .66)
				ar[Mesh.ARRAY_COLOR] = cv
			if op.has("oculos") and ar[Mesh.ARRAY_COLOR] != null and ar[Mesh.ARRAY_INDEX] != null:      # armação do modelo: tiro os triângulos (o sombreador pinta o óculos em volta dos olhos)
				var co: PackedColorArray = ar[Mesh.ARRAY_COLOR]
				var ca := Color("#3a2a22")
				var idx: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
				var sem := PackedInt32Array()
				for t in range(0, idx.size(), 3):
					var todos := true
					for k in 3:
						var i2 := idx[t + k]
						if not (v[i2].y > 1.05 and v[i2].z > -.12 and absf(co[i2].r - ca.r) + absf(co[i2].g - ca.g) + absf(co[i2].b - ca.b) < .12):
							todos = false
					if not todos:
						sem.append_array(idx.slice(t, t + 3))
				ar[Mesh.ARRAY_INDEX] = sem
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
			sm.set_shader_parameter("semente", float(op.get("semente", .5)))
			var pm := _pele_media(m0.albedo_texture)
			if pm.a > 0.5:
				sm.set_shader_parameter("pele_media", Vector3(pm.r, pm.g, pm.b))
				sm.set_shader_parameter("usar_media", 1.0)
			sm.set_shader_parameter("marcar", 1.0 if op.get("marcar", true) else 0.0)
			if op.has("oculos"):
				var co2: Color = op.oculos
				sm.set_shader_parameter("oculos_cor", Vector3(co2.r, co2.g, co2.b))
				sm.set_shader_parameter("usar_oculos", 1.0)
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
