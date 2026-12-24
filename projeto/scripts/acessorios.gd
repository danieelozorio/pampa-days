class_name Acessorios
## Poncho, óculos e adereços presos aos ossos do esqueleto do Juca. Os moradores já têm rosto, cabelo, bigode e roupa
## de base na própria malha (assets/modelos/pessoas); aqui entra só o que falta: poncho com forma de verdade nos que
## o usam, óculos em quem precisa e os adereços do Juca (facão, cuia, esporas). Medidas no espaço do esqueleto (frente = +Z).

## [cor do poncho, cor da barra e das franjas]
const PONCHOS := {"peao": [Color(.72, .12, .1), Color(.15, .1, .08)], "patrao": [Color(.12, .18, .42), Color(.85, .75, .5)],
	"pecuarista": [Color(.45, .3, .15), Color(.8, .7, .5)], "pescador": [Color(.3, .4, .2), Color(.9, .85, .6)],
	"gaiteiro": [Color(.45, .1, .22), Color(.9, .8, .55)], "guia": [Color(.82, .6, .15), Color(.2, .12, .08)],
	"vovo": [Color(.55, .4, .7), Color(.95, .9, .95)]}
const OCULOS := ["vovo", "professora", "medica", "padre", "farmaceutica", "bolicheiro"]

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
	var aneis := 7
	var ponto := func(t: float, k: int) -> Vector3:
		var meia := .1 + .5 * t                              # meia abertura da frente (rad): em V
		var ang := meia + (TAU - 2.0 * meia) * k / seg      # de um lado da abertura até o outro
		var r := lerpf(r_topo, r_base, pow(t, .75)) * (1.0 + .045 * t * sin(ang * 7.0))
		return Vector3(sin(ang) * r * 1.05, -t * alto, cos(ang) * r)    # ang 0 = frente (+Z)
	for a in aneis:
		var t0 := float(a) / aneis
		var t1 := float(a + 1) / aneis
		var cor := barra if t1 > .88 else base
		st.set_color(cor)
		for k in seg:
			var p00: Vector3 = ponto.call(t0, k)
			var p01: Vector3 = ponto.call(t0, k + 1)
			var p10: Vector3 = ponto.call(t1, k)
			var p11: Vector3 = ponto.call(t1, k + 1)
			for v in [p00, p10, p01, p01, p10, p11]:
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
	return m

## Poncho dos moradores que usam (id da pessoa) e óculos de quem precisa.
static func vestir(raiz: Node, id: String) -> void:
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		if PONCHOS.has(id):
			var c: Array = PONCHOS[id]
			if id == "vovo":      # xale curto
				_prender(esq, "chest", poncho_malha(c[0], c[1], .26, .14, .27), _mat_poncho(), Vector3(0, .87, 0))
			else:
				_prender(esq, "chest", poncho_malha(c[0], c[1]), _mat_poncho(), Vector3(0, .88, 0))

static func rosto(raiz: Node, id: String) -> void:
	if id not in OCULOS:
		return
	var ouro := _mat(Color(.85, .7, .25), .4, .6)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		for lado in [-1, 1]:
			var to := TorusMesh.new()
			to.inner_radius = .026
			to.outer_radius = .036
			to.rings = 14
			to.ring_segments = 6
			_prender(esq, "head", to, ouro, Vector3(.055 * lado, 1.18, .225), Basis(Vector3.RIGHT, PI / 2))
		_prender(esq, "head", _caixa(.03, .008, .008), ouro, Vector3(0, 1.185, .225))

## Adereços do Juca: facão na bainha no quadril direito, cuia de chimarrão no esquerdo e esporas nas botas.
static func equipar_juca(raiz: Node) -> void:
	var aco := _mat(Color(.8, .82, .86), .3, .9)
	var couro := _mat(Color(.2, .11, .06), .7)
	var osso := _mat(Color(.9, .85, .7), .5)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		var inclina := Basis(Vector3.BACK, -.35)
		var dir := Vector3(sin(.35), cos(.35), 0)             # para cima, ao longo do facão (inclinado)
		var o := Vector3(.215, .44, .13)
		_prender(esq, "hips", _caixa(.1, .46, .045), couro, o, inclina)                          # bainha
		_prender(esq, "hips", _caixa(.115, .05, .055), aco, o + dir * .2, inclina)               # boca de metal
		_prender(esq, "hips", _caixa(.115, .045, .055), aco, o - dir * .23, inclina)             # ponteira
		_prender(esq, "hips", _caixa(.06, .21, .05), osso, o + dir * .33, inclina)               # cabo
		_prender(esq, "hips", _caixa(.075, .035, .06), aco, o + dir * .44, inclina)              # pomo
		var cuia := _bola(.085)
		_prender(esq, "hips", cuia, _mat(Color(.45, .27, .12), .6), Vector3(-.2, .52, .04))
		_prender(esq, "hips", _caixa(.014, .15, .014), aco, Vector3(-.2, .64, .04))             # bombilha
		for lado in ["l", "r"]:
			var t := TorusMesh.new()
			t.inner_radius = .012
			t.outer_radius = .03
			t.rings = 12
			t.ring_segments = 6
			var x := .09 if lado == "l" else -.09
			_prender(esq, "foot." + lado, t, aco, Vector3(x, .075, -.085), Basis(Vector3.RIGHT, PI / 2))
