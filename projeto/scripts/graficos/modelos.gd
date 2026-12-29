extends Node
## Modelos redesenhados da natureza: troca as malhas antigas (bolinhas, pedras lisas, cartões de folha) pelas de
## assets/modelos/natureza/graficos.glb (feitas por blender/scripts/graficos/natureza.py), com variações.
## Só muda a malha e o material do nó: posição, escala, colisão, `dados` e índices das cópias ficam iguais, então
## a limpeza da lavoura, a roça e o modo ralo do capim continuam funcionando.
## Vale para o que já está na cena e para o que nasce depois (lugares montados ao viajar, coletas, obras).

const GLB := "res://assets/modelos/natureza/graficos.glb"
const M := "res://assets/malhas/malha_%s.res"
const L := "res://assets/modelos/lugares/%s.glb"
## Malha antiga (fim do caminho) -> variações novas. Cada pedaço de 14 m do mapa usa uma delas.
const TROCAS := {
	"araucaria_a.glb": ["araucaria_a1", "araucaria_a2", "araucaria_a3"],
	"araucaria_b.glb": ["araucaria_b1", "araucaria_b2"],
	"xaxim.glb": ["xaxim_1", "xaxim_2"],
	"rochedo_a.glb": ["rochedo_a", "rochedo_a2"],
	"rochedo_b.glb": ["rochedo_b"],
	"basalto_a.glb": ["basalto_a"],
	"basalto_b.glb": ["basalto_b"],
	"malha_commontree_1_2.res": ["commontree_1_2"],
	"malha_commontree_2_2.res": ["commontree_2_2"],
	"malha_commontree_3_2.res": ["commontree_3_2"],
	"malha_commontree_4_2.res": ["commontree_4_2"],
	"malha_commontree_5_2.res": ["commontree_5_2"],
	"canteiro.glb": ["canteiro_1", "canteiro_2"],
	"hortensia.glb": ["hortensia_1", "hortensia_2", "hortensia_3"],
	"malha_natureza_umbucopa.res": ["natureza_umbucopa"],
	"malha_natureza_umbu.res": ["natureza_umbu"],
	"malha_pine_1.res": ["pinheiro_tronco"],
	"malha_pine_1_2.res": ["pinheiro_a1", "pinheiro_a2"],
	"malha_pine_2.res": ["pinheiro_tronco"],
	"malha_pine_2_2.res": ["pinheiro_b1", "pinheiro_b2"],
	"malha_natureza_arbusto1.res": ["arbusto1"],
	"malha_natureza_arbusto2.res": ["arbusto2"],
	"malha_natureza_arbustoflor.res": ["arbustoflor"],
	"malha_natureza_arbustofrutas.res": ["arbustofrutas"],
	"malha_natureza_pedra1.res": ["pedra1_1", "pedra1_2", "pedra1_3"],
	"malha_natureza_pedra2.res": ["pedra2_1", "pedra2_2", "pedra2_3"],
	"malha_natureza_pedra4.res": ["pedra4_1", "pedra4_2", "pedra4_3"],
	"malha_natureza_toco.res": ["toco_1", "toco_2", "toco_3"],
	"malha_natureza_tora.res": ["tora_1", "tora_2", "tora_3"],
}

var jogo: Node
var _novas := {}      # nome -> Mesh
var _mats := {}
var _tingidos := {}   # material de obstáculo nível 2 -> versão com a textura nova

func iniciar(j: Node, _graficos: Node) -> void:
	jogo = j
	var c := (load(GLB) as PackedScene).instantiate()
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			m.surface_set_material(s, _material(String(m.surface_get_material(s).resource_name)))
		_novas[String(mi.name)] = m
	c.free()
	get_tree().node_added.connect(_entrou)
	_varrer(jogo)

func aplicar(_cfg: Dictionary, _completo: bool) -> void:
	pass   # o nível de detalhe sai de Distância de renderização (graficos.gd: mesh_lod_threshold)

func atualizar(_dt: float) -> void:
	pass

## Uma peça nova avulsa, com o material dela (cenários das festas).
func planta(pai: Node3D, nome: String, pos: Vector3, esc := 1.0, giro := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _novas[nome]
	mi.position = pos
	mi.scale = Vector3.ONE * esc
	mi.rotation.y = giro
	pai.add_child(mi)
	return mi

## Pinheirinho de Natal: o pinheiro do mapa em tamanho de festa, com bolas de vidro, luzinhas em espiral e a estrela.
const NATAL_ESC := .56
func arvore_natal(pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	pai.add_child(n)
	planta(n, "pinheiro_tronco", Vector3.ZERO, NATAL_ESC)
	planta(n, "pinheiro_b1", Vector3.ZERO, NATAL_ESC)
	# raio da copa em cada altura (natureza.py: pinheiro_b1)
	var raio := func(h: float) -> float:
		return (2.65 * pow(clampf(1.0 - (h / NATAL_ESC - 1.0) / 6.1, 0.0, 1.0), .82) + .12) * NATAL_ESC
	var bolas := [Color("#d8362c"), Color("#f0bf3a"), Color("#3f78c4"), Color("#f3ead6")]
	_enfeites(n, 26, .085, func(i: int):
		var h := .62 + 2.75 * (i + .5) / 26.0
		var a := i * 2.4
		return [Vector3(cos(a) * raio.call(h), h - .06, sin(a) * raio.call(h)), bolas[i % 4]], .35)
	_enfeites(n, 70, .032, func(i: int):
		var h := .55 + 3.1 * i / 70.0
		var a := i * TAU / 11.0
		return [Vector3(cos(a) * raio.call(h) * 1.02, h + .05, sin(a) * raio.call(h) * 1.02), Color("#ffe2a0")], 3.0)
	var estrela := MeshInstance3D.new()
	var pr := SurfaceTool.new()
	pr.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		for lado in [-1.0, 1.0]:
			var p := func(q: int) -> Vector3:
				var g := PI * q / 5.0
				return Vector3(sin(g), cos(g), 0) * (.3 if q % 2 == 0 else .13)
			var tri: Array = [Vector3(0, 0, .07 * lado), p.call(k), p.call(k + 1)]
			if lado > 0.0:   # no Godot a frente do triângulo é no sentido do relógio
				tri = [tri[0], tri[1], tri[2]]
			else:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				pr.add_vertex(v)
	pr.generate_normals()
	estrela.mesh = pr.commit()
	estrela.material_override = _vidro(Color("#ffcf4a"), 2.2)
	estrela.position.y = 4.12
	n.add_child(estrela)
	return n

func _vidro(cor: Color, brilho: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = .22
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = brilho
	return m

## Bolinhas iguais numa chamada por cor. onde(i) -> [posição, cor].
func _enfeites(pai: Node3D, quantas: int, raio: float, onde: Callable, brilho: float) -> void:
	var por_cor := {}
	for i in quantas:
		var r: Array = onde.call(i)
		if not por_cor.has(r[1]):
			por_cor[r[1]] = []
		por_cor[r[1]].append(r[0])
	for cor in por_cor:
		var sp := SphereMesh.new()
		sp.radius = raio
		sp.height = raio * 2.0
		sp.radial_segments = 10
		sp.rings = 6
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = sp
		mm.instance_count = por_cor[cor].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, por_cor[cor][i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _vidro(cor, brilho)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(mi)

func _material(nome: String) -> Material:
	if _mats.has(nome):
		return _mats[nome]
	var r: Material
	if nome == "folha_g":
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/folhagem.gdshader")
		sm.set_shader_parameter("tremor", .02)
		sm.set_shader_parameter("cor_srgb", false)
		r = sm
	else:
		var tex: String = {"casca": "madeira", "pedra_g": "pedra"}[nome]
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = .92
		m.albedo_texture = load("res://assets/texturas/lugares/%s.png" % tex)
		m.normal_enabled = true
		m.normal_texture = load("res://assets/texturas/lugares/%s_n.png" % tex)
		m.normal_scale = .7
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		r = m
	r.resource_name = nome
	r.set_meta("janela", false)
	_mats[nome] = r
	return r

func _varrer(n: Node) -> void:
	_trocar(n)
	for f in n.get_children():
		_varrer(f)

func _entrou(n: Node) -> void:
	if n is MeshInstance3D or n is InstanciasFixas:
		_trocar.call_deferred(n)   # quem cria o nó costuma pôr a malha logo depois do add_child

## Caminho da malha original, mesmo quando o pedaço usa a cópia com níveis de detalhe (InstanciasFixas.com_lod).
var _origem := {}
func _caminho(m: Mesh) -> String:
	if m == null:
		return ""
	if m.resource_path != "":
		return m.resource_path
	if not _origem.has(m):
		_origem[m] = ""
		for k in InstanciasFixas._lods:
			if k == InstanciasFixas._lods[k]:   # a cópia também aponta para si mesma, e ela não tem caminho
				continue
			_origem[InstanciasFixas._lods[k]] = (k as Mesh).resource_path
	return _origem[m]

# sem tipo no argumento: se o nó já foi liberado, o Godot recusaria a chamada com erro
func _trocar(n) -> void:
	if not is_instance_valid(n) or not (n is GeometryInstance3D):
		return
	var malha: Mesh = null
	var mm: MultiMesh = null
	if n is MeshInstance3D:
		malha = (n as MeshInstance3D).mesh
	elif n is MultiMeshInstance3D:
		mm = (n as MultiMeshInstance3D).multimesh
		malha = mm.mesh if mm != null else null
	var cam := _caminho(malha).get_slice("::", 0).get_file()
	if not TROCAS.has(cam):
		return
	var op: Array = TROCAS[cam]
	var nova: Mesh = _novas[op[_sorteio(n) % op.size()]]
	var g := n as GeometryInstance3D
	var antigo := g.material_override
	g.material_override = null
	if antigo is BaseMaterial3D and (antigo as BaseMaterial3D).albedo_color != Color.WHITE:
		g.material_override = _tingir(antigo, nova)
	if mm != null:
		mm.mesh = nova
	else:
		(n as MeshInstance3D).mesh = nova

## Sempre a mesma variação para o mesmo lugar do mapa.
func _sorteio(n: Node3D) -> int:
	var p := n.position
	if n is MultiMeshInstance3D:
		p += (n as GeometryInstance3D).custom_aabb.get_center()
	return absi(hash(Vector2i(roundi(p.x), roundi(p.z))))

## Obstáculos de nível 2 (limpeza.gd) são mais escuros: a mesma cor, mais leve
## porque o material novo já é mais fechado que o antigo.
func _tingir(antigo: BaseMaterial3D, nova: Mesh) -> Material:
	var base := nova.surface_get_material(0) as BaseMaterial3D
	if base == null:
		return null
	if not _tingidos.has(antigo):
		var m := base.duplicate() as BaseMaterial3D
		m.albedo_color = antigo.albedo_color.lerp(Color.WHITE, .4)
		_tingidos[antigo] = m
	return _tingidos[antigo]
