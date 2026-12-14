extends Node
## Nitidez das texturas vistas de lado (chão, paredes, telhados): liga o filtro anisotrópico em todo
## material 3D que entra na cena, inclusive os que vêm dos .glb (o Godot importa todos com o filtro
## comum, que borra a textura quando a câmera olha de viés). O nível fica em project.godot
## (rendering/textures/default_filters/anisotropic_filtering_level). As imagens em si são afiadas
## por ferramentas/nitidez.py; os shaders usam filter_linear_mipmap_anisotropic.

const FILTRO := BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func _ready() -> void:
	get_tree().node_added.connect(_entrou)
	_varrer(get_tree().root)

func _varrer(n: Node) -> void:
	_entrou(n)
	for f in n.get_children():
		_varrer(f)

func _entrou(n: Node) -> void:
	if n is GeometryInstance3D:
		# adiado: quem cria o nó costuma pôr a malha e o material logo depois do add_child
		_ajustar_no.call_deferred(n)

func _ajustar_no(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var g := n as GeometryInstance3D
	_material(g.material_override)
	_material(g.material_overlay)
	var malha: Mesh = null
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		malha = mi.mesh
		for i in mi.get_surface_override_material_count():
			_material(mi.get_surface_override_material(i))
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		malha = (g as MultiMeshInstance3D).multimesh.mesh
	if malha:
		for i in malha.get_surface_count():
			_material(malha.surface_get_material(i))

## Só troca o filtro padrão (linear com mipmaps); quem escolheu outro (pixelado, sem mipmap) fica.
static func _material(m: Material) -> void:
	while m:
		if m is BaseMaterial3D and (m as BaseMaterial3D).texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
			(m as BaseMaterial3D).texture_filter = FILTRO
		m = m.next_pass
