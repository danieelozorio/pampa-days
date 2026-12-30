extends Node
## Modelos redesenhados da natureza: troca as malhas antigas (bolinhas, pedras lisas, cartões de folha) pelas de
## assets/modelos/natureza/graficos.glb (feitas por blender/scripts/graficos/natureza.py), com variações.
## Só muda a malha e o material do nó: posição, escala, colisão, `dados` e índices das cópias ficam iguais, então
## a limpeza da lavoura, a roça e o modo ralo do capim continuam funcionando.
## Vale para o que já está na cena e para o que nasce depois (lugares montados ao viajar, coletas, obras).

const JARDIM := "res://assets/modelos/natureza/jardim.glb"
const GLBS := ["res://assets/modelos/natureza/graficos.glb", "res://assets/modelos/natureza/rasteira.glb",
	JARDIM, "res://assets/modelos/natureza/arvores.glb"]   # a última vale mais: arvores.glb refaz as copas de graficos.glb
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
	# jardim.glb (blender/scripts/natureza/jardim.py): horta da avó e marcela de colher
	"malha_cabbage.res": ["couve_1", "couve_2"],
	"malha_crop_carrot.res": ["cenourinha_1", "cenourinha_2"],
	"malha_crop_carrot_2.res": [],
	"malha_tomato.res": ["tomatinho_1", "tomatinho_2"],
	"marcela.glb": ["marcela_1"],
	# arvores.glb (blender/scripts/natureza/arvores.py): os troncos novos nascem para a copa de mesmo número
	"malha_commontree_1.res": ["commontree_1"],
	"malha_commontree_2.res": ["commontree_2"],
	"malha_commontree_3.res": ["commontree_3"],
	"malha_commontree_4.res": ["commontree_4"],
	"malha_commontree_5.res": ["commontree_5"],
	"malha_bush_common_flowers.res": ["moita_1", "moita_2", "moita_3"],
	"malha_bush_common_flowers_2.res": [],
	"malha_natureza_butia1.res": ["butia_1"],
	"malha_natureza_butia2.res": ["butia_2"],
	"malha_natureza_butia3.res": ["butia_3"],
	"malha_natureza_espinilho1.res": ["espinilho_1"],
	"malha_natureza_espinilho2.res": ["espinilho_2"],
	"malha_natureza_espinilho3.res": ["espinilho_3"],
	"malha_natureza_salgueiro1.res": ["salgueiro_1"],
	"malha_natureza_salgueiro2.res": ["salgueiro_2"],
	"malha_natureza_salgueiro3.res": ["salgueiro_3"],
	"malha_natureza_figueira1.res": ["figueira_1"],
	"malha_natureza_figueira2.res": ["figueira_2"],
	"malha_natureza_figueira3.res": ["figueira_3"],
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
	# rasteira.glb (blender/scripts/natureza/rasteira.py). A flor antiga vinha em duas malhas: a segunda some
	"malha_grass_common_short.res": ["capim_curto_1", "capim_curto_2", "capim_curto_3"],
	"malha_grass_wispy_short.res": ["capim_medio_1", "capim_medio_2", "capim_medio_3"],
	"malha_clover_1.res": ["trevo_1", "trevo_2", "trevo_3"],
	"malha_plant_1_big.res": ["folha_larga_1", "gravata_1", "folha_larga_2", "gravata_2"],
	"malha_flower_3_group.res": ["flor_baixa_1", "flor_baixa_2", "flor_baixa_3", "flor_baixa_4"],
	"malha_flower_3_group_2.res": [],
	"malha_flower_4_group.res": ["flor_alta_1", "flor_alta_2", "flor_alta_3"],
	"malha_flower_4_group_2.res": [],
	"malha_fern_1.res": ["samambaia_1", "samambaia_2", "samambaia_3"],
	"malha_mushroom_common.res": ["cogumelo_1", "cogumelo_2", "cogumelo_3"],
	"malha_natureza_capimpampas1.res": ["capim_pampas_1"],
	"malha_natureza_capimpampas2.res": ["capim_pampas_2"],
	"malha_natureza_capimpampas3.res": ["capim_pampas_3"],
	"malha_natureza_touceira.res": ["touceira_1", "touceira_2"],
	"junco.glb": ["junco_1", "junco_2", "junco_3"],
}

const ROCA := preload("res://scripts/roca.gd")
## Vêm no grupo da vegetação rasteira, que não faz sombra, mas são altas e precisam dela para não flutuar.
const SOMBRA := ["butia", "espinilho", "salgueiro", "figueira", "capimpampas", "bush_common"]

## Peça avulsa do jardim (vaso, canteiro), com material: serve antes de o módulo iniciar (salas, decoração).
static var _jardim := {}
static func do_jardim(nome: String) -> Mesh:
	if _jardim.is_empty():
		var c := (load(JARDIM) as PackedScene).instantiate()
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			var mt := ROCA.material_de("jardim")
			mt.resource_name = "jardim"   # a malha é dividida com quem abrir o .glb de novo: o nome tem que ficar
			mi.mesh.surface_set_material(0, mt)
			_jardim[String(mi.name)] = mi.mesh
		c.free()
	return _jardim[nome]

var jogo: Node
var _novas := {}      # nome -> Mesh
var _mats := {}
var _tingidos := {}   # material de obstáculo nível 2 -> versão com a textura nova

func iniciar(j: Node, _graficos: Node) -> void:
	jogo = j
	for arq in GLBS:
		var c := (load(arq) as PackedScene).instantiate()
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

## Estação nas copas. Só a folha_c (cinamomo, salgueiro, plátano...) doura e rareia; araucária, butiá, figueira,
## umbu, pinheiro e as moitas são de folha perene e no máximo pegam geada e o verde novo.
##                verão, outono, inverno, primavera
const DOURADO := [0.0, .85, .7, 0.0]
const QUEDA := [0.0, .1, .42, 0.0]
const BROTO := [0.0, 0.0, 0.0, .8]
var _visto := []
func atualizar(_dt: float) -> void:
	if "pl" in jogo:   # folhas entre a câmera e o Juca abrem um vão (folhagem.gdshader)
		var onde := Vector3(jogo.pl.x, jogo.altura_chao(jogo.pl.x, jogo.pl.z) + .8, jogo.pl.z)
		for m in ["folha_g", "folha_c"]:
			(_material(m) as ShaderMaterial).set_shader_parameter("juca", onde)
	var agora := [Calendario.estacao_idx(jogo.dia), snappedf(jogo.geada_agora, .02)]
	if agora == _visto:
		return
	_visto = agora
	var e: int = agora[0]
	var c := _material("folha_c") as ShaderMaterial
	c.set_shader_parameter("dourado", DOURADO[e])
	c.set_shader_parameter("queda", QUEDA[e])
	c.set_shader_parameter("broto", BROTO[e])
	c.set_shader_parameter("geada", agora[1])
	var g := _material("folha_g") as ShaderMaterial
	g.set_shader_parameter("broto", BROTO[e] * .5)
	g.set_shader_parameter("geada", agora[1])

## Uma das malhas novas, já com o material (vegetacao.gd planta com elas).
func malha(nome: String) -> Mesh:
	return _novas[nome]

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
	if nome in ["rasteira", "mat_capim_vento"]:   # o segundo é o da malha já aberta (voltar ao começo do jogo)
		return load("res://assets/materiais/mat_capim_vento.tres")
	if nome == "jardim":
		return ROCA.material_de("jardim")
	if nome in ["folha_g", "folha_c"]:
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/folhagem.gdshader")
		if not OS.has_feature("web"):   # no navegador o recorte pesa: lá a copa fica inteira
			var sj := Shader.new()
			sj.code = sm.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define VER_JUCA")
			sm.shader = sj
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
	if op.is_empty():
		(n as Node3D).visible = false
		return
	var nova: Mesh = _novas[op[_sorteio(n) % op.size()]]
	var g := n as GeometryInstance3D
	if SOMBRA.any(func(k): return cam.contains(k)):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var antigo := g.material_override
	g.material_override = null
	if antigo is BaseMaterial3D and (antigo as BaseMaterial3D).albedo_color != Color.WHITE:
		g.material_override = _tingir(antigo, nova)
	elif nova.surface_get_material(0) == _material("rasteira") and not (cam.contains("capimpampas") or cam.contains("junco")):
		g.material_override = _material("rasteira")   # é por ele que o espelho d'água sabe que é capim (reflexos.gd)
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
