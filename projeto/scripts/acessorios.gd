class_name Acessorios
## Adereços presos aos ossos do esqueleto do Juca (facão, cuia, esporas). Os moradores já têm rosto, cabelo, bigode,
## roupa e pala na própria malha (assets/modelos/pessoas). Medidas no espaço do esqueleto (frente = +Z).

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
