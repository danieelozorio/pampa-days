class_name Acessorios
## Poncho, óculos e adereços presos aos ossos do esqueleto do Juca. Os moradores já têm rosto, cabelo, bigode e roupa
## de base na própria malha (assets/modelos/pessoas); aqui entra só o que falta: poncho com forma de verdade nos que
## o usam, óculos em quem precisa e os adereços do Juca (facão, cuia, esporas). Medidas no espaço do esqueleto (frente = +Z).

## [cor do poncho, cor da barra e das franjas]
const PONCHOS := {"peao": [Color(.72, .12, .1), Color(.15, .1, .08)], "patrao": [Color(.12, .18, .42), Color(.85, .75, .5)],
	"pecuarista": [Color(.45, .3, .15), Color(.8, .7, .5)], "pescador": [Color(.3, .4, .2), Color(.9, .85, .6)],
	"gaiteiro": [Color(.45, .1, .22), Color(.9, .8, .55)], "guia": [Color(.82, .6, .15), Color(.2, .12, .08)],
	"vovo": [Color(.55, .4, .7), Color(.95, .9, .95)], "dona_cida": [Color(.55, .08, .12), Color(.95, .85, .6)]}
## Óculos só em quatro (Helena, de armação dourada, e Dona Lúcia, de verde-água, vêm pintadas no modelo delas): cada um com cor e forma próprias.
const OCULOS := {"vovo": {"cor": Color(.72, .74, .78), "forma": "redondo"},
	"professora": {"cor": Color(.45, .1, .2), "forma": "quadrado"}}

static func _mat(c: Color, rugo := .85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugo
	m.metallic = metal
	return m

## Prende `malha` ao osso `nome`, com o deslocamento `desl` e a rotação `rot` no espaço do esqueleto (pose de descanso).
static func _prender(esq: Skeleton3D, nome: String, malha: Mesh, mat: Material, desl: Vector3, rot := Basis.IDENTITY) -> void:
	var i := esq.find_bone(nome)
	if i < 0:
		return
	var b := esq.get_bone_global_rest(i).basis.orthonormalized()
	var org := esq.get_bone_global_rest(i).origin
	var ba := BoneAttachment3D.new()
	ba.name = "Ac_" + nome
	ba.bone_name = nome
	esq.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.transform = Transform3D(b.inverse() * rot, b.inverse() * (desl - org))
	ba.add_child(mi)

static func _caixa(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func _bola(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s

## Poncho de verdade: gola no pescoço, abertura em V na frente, dobras que crescem para baixo, barra colorida e franjas.
static func poncho_malha(base: Color, barra: Color, alto := .42, r_topo := .15, r_base := .37) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	var aneis := 14
	var ponto := func(t: float, k: int) -> Vector3:
		var meia := .1 + .5 * t                              # meia abertura da frente (rad): em V
		var ang := meia + (TAU - 2.0 * meia) * k / seg      # de um lado da abertura até o outro
		var r := lerpf(r_topo, r_base, pow(t, .75)) * (1.0 + .045 * t * sin(ang * 7.0))
		return Vector3(sin(ang) * r * 1.05, -t * alto, cos(ang) * r)    # ang 0 = frente (+Z)
	for a in aneis:
		var t0 := float(a) / aneis
		var t1 := float(a + 1) / aneis
		var cor := barra if (t1 > .9 or (t0 >= .5 and t1 <= .6) or (t0 >= .7 and t1 <= .77)) else base      # barra e duas listras
		st.set_color(cor)
		for k in seg:
			var p00: Vector3 = ponto.call(t0, k)
			var p01: Vector3 = ponto.call(t0, k + 1)
			var p10: Vector3 = ponto.call(t1, k)
			var p11: Vector3 = ponto.call(t1, k + 1)
			var uvs := [Vector2(k, t0), Vector2(k, t1), Vector2(k + 1, t0), Vector2(k + 1, t0), Vector2(k, t1), Vector2(k + 1, t1)]
			var q := 0
			for v in [p00, p10, p01, p01, p10, p11]:
				st.set_uv((uvs[q] as Vector2) * Vector2(.5, 6.0))
				q += 1
				st.add_vertex(v)
	# franjas: tirinhas curtas na barra, uma sim, uma não
	st.set_color(barra)
	for k in range(0, seg, 2):
		var f0: Vector3 = ponto.call(1.0, k)
		var f1: Vector3 = ponto.call(1.0, k + 1)
		var dir := Vector3(0, -.07, 0)
		var meio := (f0 + f1) * .5
		for v in [f0, f0 + dir, meio, meio, f0 + dir, meio + dir * .9]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func _mat_poncho() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = .95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _trama()
	m.uv1_scale = Vector3(1, 1, 1)
	return m

## Poncho dos moradores que usam (id da pessoa) e óculos de quem precisa.
static func vestir(raiz: Node, id: String) -> void:
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		if PONCHOS.has(id):
			var c: Array = PONCHOS[id]
			if id == "vovo" or id == "dona_cida":      # xale curto
				_prender(esq, "chest", poncho_malha(c[0], c[1], .26, .14, .27), _mat_poncho(), Vector3(0, .87, 0))
			else:
				_prender(esq, "chest", poncho_malha(c[0], c[1]), _mat_poncho(), Vector3(0, .88, 0))

static func rosto(raiz: Node, id: String) -> void:
	if not OCULOS.has(id):
		return
	var cfg: Dictionary = OCULOS[id]
	var arm := _mat(cfg.cor, .4, .6)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		for lado in [-1, 1]:
			if cfg.forma == "redondo":
				var to := TorusMesh.new()
				to.inner_radius = .03
				to.outer_radius = .052
				to.rings = 14
				to.ring_segments = 6
				_prender(esq, "head", to, arm, Vector3(.055 * lado, 1.18, .225), Basis(Vector3.RIGHT, PI / 2))
			else:      # lente retangular: quatro lados
				var c := Vector3(.055 * lado, 1.18, .225)
				_prender(esq, "head", _caixa(.1, .014, .014), arm, c + Vector3(0, .033, 0))
				_prender(esq, "head", _caixa(.1, .014, .014), arm, c - Vector3(0, .033, 0))
				_prender(esq, "head", _caixa(.014, .07, .014), arm, c + Vector3(.05, 0, 0))
				_prender(esq, "head", _caixa(.014, .07, .014), arm, c - Vector3(.05, 0, 0))
		_prender(esq, "head", _caixa(.03, .008, .008), arm, Vector3(0, 1.185, .225))

## Adereços do Juca: facão curto nas costas, cuia de chimarrão no esquerdo e esporas nas botas.
static func equipar_juca(raiz: Node) -> void:
	var aco := _mat(Color(.8, .82, .86), .3, .9)
	var couro := _mat(Color(.55, .26, .1), .6)
	var osso := _mat(Color(.9, .85, .7), .5)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		# Facão curto atravessado nas costas, preso ao cinto: silhueta simples (bainha, cabo e guarda).
		var inclina := Basis(Vector3.BACK, .12)
		var dir := Vector3(cos(.12), sin(.12), 0)             # ao longo do facão (cabo para o lado direito do Juca)
		var o := Vector3(0, .63, -.16)
		_prender(esq, "hips", _caixa(.3, .055, .035), couro, o, inclina)                         # bainha
		_prender(esq, "hips", _caixa(.03, .065, .042), aco, o - dir * .13, inclina)              # ponteira
		_prender(esq, "hips", _caixa(.03, .065, .042), aco, o + dir * .12, inclina)              # boca de metal
		_prender(esq, "hips", _caixa(.13, .04, .035), osso, o + dir * .21, inclina)              # cabo
		_prender(esq, "hips", _caixa(.02, .1, .045), aco, o + dir * .145, inclina)               # guarda-mão
		# Cuia de chimarrão pequena, pendurada no quadril esquerdo, sem bombilha comprida.
		var cuia := _bola(.06)
		_prender(esq, "hips", cuia, _mat(Color(.45, .27, .12), .6), Vector3(-.2, .5, .04))
		_prender(esq, "hips", _caixa(.01, .07, .01), aco, Vector3(-.2, .58, .04))                # bombilha
		for lado in ["l", "r"]:
			var t := TorusMesh.new()
			t.inner_radius = .012
			t.outer_radius = .03
			t.rings = 12
			t.ring_segments = 6
			var x := .09 if lado == "l" else -.09
			_prender(esq, "foot." + lado, t, aco, Vector3(x, .075, -.085), Basis(Vector3.RIGHT, PI / 2))

static var _trama_tex: ImageTexture
## Trama de lã (fios cruzados e xadrez fino) em tons de cinza: multiplica a cor do poncho.
static func _trama() -> ImageTexture:
	if _trama_tex == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var fio := .9 if (x + y) % 2 == 0 else 1.0                   # urdidura e trama
				var xadrez := .82 if ((x / 8) + (y / 8)) % 2 == 0 and (x % 8 < 2 or y % 8 < 2) else 1.0
				var g := fio * xadrez
				im.set_pixel(x, y, Color(g, g, g))
		_trama_tex = ImageTexture.create_from_image(im)
	return _trama_tex

## Traço extra para diferenciar quem repete o mesmo modelo (os dois guardas): bigode grosso e grisalho.
static func bigode_grisalho(raiz: Node) -> void:
	var cinza := _mat(Color(.8, .8, .82), .9)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var cm := CapsuleMesh.new()
		cm.radius = .026
		cm.height = .16
		_prender(e as Skeleton3D, "head", cm, cinza, Vector3(0, 1.075, .215), Basis(Vector3.BACK, PI / 2))
		for lado in [-1, 1]:      # pontas viradas para baixo
			_prender(e as Skeleton3D, "head", cm, cinza, Vector3(.075 * lado, 1.045, .205), Basis(Vector3.BACK, PI / 2 + .9 * lado) * Basis.from_scale(Vector3(.8, .55, .8)))

## Rabo de cavalo preso atrás da cabeça (cabo Isadora).
static func rabo_de_cavalo(raiz: Node, cor: Color) -> void:
	var m := _mat(cor, .8)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var amarra := SphereMesh.new()
		amarra.radius = .05
		amarra.height = .1
		_prender(e as Skeleton3D, "head", amarra, m, Vector3(0, 1.17, -.2))
		var cm := CapsuleMesh.new()
		cm.radius = .045
		cm.height = .3
		_prender(e as Skeleton3D, "head", cm, m, Vector3(0, 1.05, -.26), Basis(Vector3.RIGHT, -.25))

## Chapéu de aventureira, aba larga cáqui com fita (arqueóloga Lígia).
static func chapeu_safari(raiz: Node) -> void:
	var cor := _mat(Color(.62, .5, .3), .9)
	var fita := _mat(Color(.35, .2, .1), .9)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var aba := CylinderMesh.new()
		aba.top_radius = .27
		aba.bottom_radius = .27
		aba.height = .02
		_prender(e as Skeleton3D, "head", aba, cor, Vector3(0, 1.27, .0))
		var copa := CylinderMesh.new()
		copa.top_radius = .15
		copa.bottom_radius = .18
		copa.height = .13
		_prender(e as Skeleton3D, "head", copa, cor, Vector3(0, 1.335, 0))
		var f := CylinderMesh.new()
		f.top_radius = .183
		f.bottom_radius = .187
		f.height = .03
		_prender(e as Skeleton3D, "head", f, fita, Vector3(0, 1.29, 0))

## Sobrancelhas e pálpebras de alto contraste, pintadas em 3D (aparecem no zoom normal; usadas nas moças casáveis).
static func sobrancelhas(raiz: Node, cor: Color) -> void:
	var m := _mat(cor, .9)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		for lado in [-1, 1]:
			var cm := CapsuleMesh.new()
			cm.radius = .007
			cm.height = .06
			_prender(e as Skeleton3D, "head", cm, m, Vector3(.056 * lado, 1.172, .205), Basis(Vector3.BACK, PI / 2 + .16 * lado) * Basis(Vector3.RIGHT, -.2))
