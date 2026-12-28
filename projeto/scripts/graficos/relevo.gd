extends Node
## Mapas de normais: dá relevo de madeira, pedra, reboco, telha, casca, metal, palha e tecido aos
## materiais que já existem na cena, sem mexer nos .tres nem nos .glb. As imagens saem de
## ferramentas/normais.py (assets/texturas/normais). Só age com cfg "texturas" = 2 (Alta).
##
## O material diz quem é pelo nome da superfície (kit da Vila, também nos prédios do sítio, com UV em
## metros), pela textura de cor, pelo arquivo .tres ou, nas salas, pela cor. O jogo duplica materiais
## por prédio (transparência): por isso o valor de antes fica guardado no próprio material (meta ANTES),
## vai junto na cópia, e dá para desfazer em qualquer uma.
## Mexe só em normal_enabled/normal_texture/normal_scale e, onde a malha não tem UV que preste e não há
## textura de cor, em uv1_triplanar/uv1_scale (três leituras; peças pequenas do varal e das salas).

const PASTA := "res://assets/texturas/normais/%s.png"
const ANTES := &"relevo_antes"

## Superfície do kit (resource_name) -> força. A telha fica de fora: cada uma já é modelada, e qualquer
## normal ali só esgarça a linha de sombra na curva dela.
const KIT := {"madeira": 1.0, "pedra": 1.0, "reboco": 1.0, "metal": 1.0, "palha": .9}
## Textura de cor -> [mapa, força]
const POR_TEXTURA := {
	"res://assets/texturas/Bark_NormalTree.png": ["casca", 1.0],
	"res://assets/texturas/natureza_misto.png": ["natureza_misto", 1.0],
	"res://assets/texturas/natureza_umbu.png": ["natureza_umbu", 1.0],
	"res://assets/texturas/interior/madeira.png": ["assoalho", 1.0],
	"res://assets/texturas/interior/palha.png": ["palha_sala", .9],
}
## Peças pintadas com UV próprio: o veio foi assado no UV delas.
const POR_ARQUIVO := {
	"res://assets/modelos/sitio/relevo/ponte_pintado.tres": ["ponte", .85],
	"res://assets/modelos/sitio/relevo/casinha_pintado.tres": ["casinha", 1.0],
	"res://assets/modelos/sitio/relevo/remessa_pintado.tres": ["remessa", 1.0],
	"res://assets/modelos/sitio/relevo/poco_pintado.tres": ["poco", .6],
}
## Nas salas (interiores.gd), cor lisa -> [mapa, força, metros por repetição], em triplanar.
const POR_COR := {
	"ece0c6": ["reboco", 1.0, 2.6],   # parede da casa
	"8f8c84": ["pedra", .8, 1.8],     # parede de pedra
	"9a4a32": ["pedra", .7, 1.2],     # tijolo do fogão
	"6b3a2a": ["tecido", 1.0, .8],    # pala na parede
	"f3eee2": ["tecido", 1.0, .8],    # pelego
	"a8392f": ["tecido", .9, .8],     # tapete
	"7a2a22": ["tecido", .9, .8],     # barra do tapete
}
const TELHA := "res://assets/shaders/telha.gdshader"

var ligado := false
var _mapas := {}

func iniciar(_jogo: Node, _graficos: Node) -> void:
	get_tree().node_added.connect(_entrou)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	var on := int(cfg.get("texturas", 2)) >= 2
	if on == ligado:
		return
	ligado = on
	_varrer(get_tree().root)
	if not on:
		_mapas.clear()

func atualizar(_dt: float) -> void:
	pass

func _varrer(n: Node) -> void:
	_ajustar_no(n)
	for f in n.get_children():
		_varrer(f)

func _entrou(n: Node) -> void:
	if n is GeometryInstance3D:
		# adiado: quem cria o nó costuma pôr a malha e o material logo depois do add_child
		_ajustar_no.call_deferred(n)

# sem tipo no argumento: se o nó já foi liberado, o Godot recusaria a chamada com erro
func _ajustar_no(n) -> void:
	if not is_instance_valid(n) or not n is GeometryInstance3D:
		return
	var g := n as GeometryInstance3D
	_material(g.material_override, g)
	var malha: Mesh = null
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		malha = mi.mesh
		for i in mi.get_surface_override_material_count():
			_material(mi.get_surface_override_material(i), g)
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		malha = (g as MultiMeshInstance3D).multimesh.mesh
	if malha:
		for i in malha.get_surface_count():
			_material(malha.surface_get_material(i), g)

func _mapa(nome: String) -> Texture2D:
	if not _mapas.has(nome):
		_mapas[nome] = load(PASTA % nome)
	return _mapas[nome]

func _material(m: Material, g: GeometryInstance3D) -> void:
	if m == null or m.has_meta(ANTES) == ligado:
		return
	if m is ShaderMaterial:
		_telha(m as ShaderMaterial)
		return
	var b := m as BaseMaterial3D
	if b == null:
		return
	if not ligado:
		var a: Array = b.get_meta(ANTES)
		b.normal_enabled = a[0]
		b.normal_texture = a[1]
		b.normal_scale = a[2]
		b.uv1_triplanar = a[3]
		b.uv1_scale = a[4]
		b.remove_meta(ANTES)
		return
	var r := _receita(b, g)
	if r.is_empty():
		return
	b.set_meta(ANTES, [b.normal_enabled, b.normal_texture, b.normal_scale, b.uv1_triplanar, b.uv1_scale])
	b.normal_enabled = true
	b.normal_texture = _mapa(r[0])
	b.normal_scale = r[1]
	if r.size() > 2:
		b.uv1_triplanar = true
		b.uv1_scale = Vector3.ONE / float(r[2])

## [mapa, força] ou [mapa, força, metros] (triplanar); vazio = fica como está.
func _receita(b: BaseMaterial3D, g: GeometryInstance3D) -> Array:
	if b.albedo_texture:
		var arq := b.albedo_texture.resource_path
		if POR_TEXTURA.has(arq):
			return POR_TEXTURA[arq]
		if KIT.has(b.resource_name) and arq.begins_with("res://assets/texturas/lugares/"):
			return [b.resource_name, KIT[b.resource_name]]
		return []
	if b.normal_enabled or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return []
	if POR_ARQUIVO.has(b.resource_path):
		return POR_ARQUIVO[b.resource_path]
	if KIT.has(b.resource_name) and not b.ao_enabled:   # os de ao têm UV de atlas
		return [b.resource_name, KIT[b.resource_name]]
	if b.vertex_color_use_as_albedo or not g.is_inside_tree():
		return []
	if g.name == &"Pano":   # roupa no varal
		return ["tecido", 1.0, .5]
	var cor := b.albedo_color.to_html(false)
	if POR_COR.has(cor) and String(g.get_path()).contains("/Interiores/"):
		return POR_COR[cor]
	return []

## As telhas da Vila e da fazenda têm shader próprio, que já lê uma normal: troca só a imagem.
func _telha(s: ShaderMaterial) -> void:
	if s.shader == null or s.shader.resource_path != TELHA:
		return
	if ligado:
		s.set_meta(ANTES, s.get_shader_parameter("normal_tex"))
		s.set_shader_parameter("normal_tex", _mapa("telha"))
	else:
		s.set_shader_parameter("normal_tex", s.get_meta(ANTES))
		s.remove_meta(ANTES)
