class_name Acessorios
## Peças de roupa e adereços em volta do corpo (poncho, xale, avental, facão, cuia, esporas) presas aos ossos do esqueleto do Juca,
## para as pessoas se distinguirem pela roupa e o Juca ter mais detalhe. Medidas no espaço do esqueleto (frente = +Z, 1,5 m de altura).

const PONCHOS := {"peao": Color(.72, .12, .1), "patrao": Color(.12, .18, .42), "pecuarista": Color(.45, .3, .15),
	"pescador": Color(.3, .4, .2), "gaiteiro": Color(.45, .1, .22), "guia": Color(.82, .6, .15), "vovo": Color(.55, .4, .7)}
const AVENTAIS := {"padeira": Color(.95, .93, .88), "assador": Color(.7, .15, .1), "ferreiro": Color(.25, .17, .1),
	"bolicheiro": Color(.2, .4, .25), "erveira": Color(.78, .68, .4), "enfermeira": Color(.95, .95, .97)}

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

static func _cilindro(rs: float, ri: float, h: float, seg := 18) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rs
	c.bottom_radius = ri
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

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

## Roupa de cada morador (id da pessoa).
static func vestir(raiz: Node, id: String) -> void:
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		if PONCHOS.has(id):
			var c: Color = PONCHOS[id]
			if id == "vovo":      # xale: curto e fechado nos ombros
				_prender(esq, "chest", _cilindro(.14, .27, .2), _mat(c), Vector3(0, .85, 0))
			else:                 # poncho: cobre os ombros e os braços até a cintura
				_prender(esq, "chest", _cilindro(.15, .35, .34), _mat(c), Vector3(0, .83, 0))
				_prender(esq, "chest", _cilindro(.345, .355, .05), _mat(c.lightened(.45)), Vector3(0, .68, 0))   # barra clara
		elif AVENTAIS.has(id):
			var c: Color = AVENTAIS[id]
			_prender(esq, "spine", _caixa(.3, .42, .035), _mat(c), Vector3(0, .5, .175))
			_prender(esq, "chest", _caixa(.2, .16, .03), _mat(c), Vector3(0, .79, .16))     # peitilho

## Adereços do Juca: facão atravessado nas costas da cintura, cuia de chimarrão no quadril e esporas nas botas.
static func equipar_juca(raiz: Node) -> void:
	var aco := _mat(Color(.72, .74, .78), .35, .8)
	var couro := _mat(Color(.35, .2, .1), .8)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		var inclina := Basis(Vector3.BACK, -.25)
		_prender(esq, "hips", _caixa(.07, .36, .03), couro, Vector3(.21, .45, .09), inclina)                 # bainha
		_prender(esq, "hips", _caixa(.045, .17, .04), _mat(Color(.85, .8, .65), .6), Vector3(.275, .71, .09), inclina)   # cabo
		var cuia := _bola(.085)
		_prender(esq, "hips", cuia, _mat(Color(.45, .27, .12), .6), Vector3(-.2, .52, .04))
		_prender(esq, "hips", _caixa(.014, .15, .014), aco, Vector3(-.2, .64, .04))            # bombilha
		for lado in ["l", "r"]:
			var t := TorusMesh.new()
			t.inner_radius = .012
			t.outer_radius = .03
			t.rings = 12
			t.ring_segments = 6
			var x := .09 if lado == "l" else -.09
			_prender(esq, "foot." + lado, t, aco, Vector3(x, .075, -.085), Basis(Vector3.RIGHT, PI / 2))

## Traços do rosto de cada morador (bigode, barba, óculos, coque, maria-chiquinha), presos ao osso da cabeça.
const TRACOS := {"patrao": ["bigode_g"], "peao": ["bigode"], "ferreiro": ["bigode", "barba"], "delegado": ["bigode"],
	"bolicheiro": ["bigode_g", "oculos"], "gaiteiro": ["bigode"], "pecuarista": ["bigode_g"], "assador": ["bigode", "barba"],
	"pescador": ["barba_g"], "padre": ["oculos"], "vovo": ["oculos", "coque_g"], "professora": ["oculos", "coque"],
	"medica": ["oculos", "coque"], "padeira": ["coque"], "enfermeira": ["coque"], "guria": ["maria"], "prenda_azul": ["maria"],
	"prenda_rosa": ["coque"], "farmaceutica": ["oculos"], "guarda": ["bigode"], "erveira": ["coque_g"]}

static func rosto(raiz: Node, id: String) -> void:
	if not TRACOS.has(id):
		return
	var escuro := _mat(Color(.1, .07, .05), .9)
	var cinza := _mat(Color(.78, .78, .8), .9)
	var ouro := _mat(Color(.85, .7, .25), .4, .6)
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var esq := e as Skeleton3D
		for t: String in TRACOS[id]:
			match t:
				"bigode", "bigode_g":
					var cm := CapsuleMesh.new()
					cm.radius = .016
					cm.height = .13
					_prender(esq, "head", cm, cinza if t == "bigode_g" else escuro, Vector3(0, 1.075, .205), Basis(Vector3.BACK, PI / 2))
				"barba", "barba_g":
					_prender(esq, "head", _bola(.085), cinza if t == "barba_g" else escuro, Vector3(0, 1.03, .11), Basis.from_scale(Vector3(1.05, .6, .9)))
				"oculos":
					for lado in [-1, 1]:
						var to := TorusMesh.new()
						to.inner_radius = .026
						to.outer_radius = .036
						to.rings = 14
						to.ring_segments = 6
						_prender(esq, "head", to, ouro, Vector3(.055 * lado, 1.18, .225), Basis(Vector3.RIGHT, PI / 2))
					_prender(esq, "head", _caixa(.03, .008, .008), ouro, Vector3(0, 1.185, .225))
				"coque", "coque_g":
					_prender(esq, "head", _bola(.08), cinza if t == "coque_g" else escuro, Vector3(0, 1.2, -.14))
				"maria":
					for lado in [-1, 1]:
						_prender(esq, "head", _bola(.06), escuro, Vector3(.17 * lado, 1.12, -.02))
