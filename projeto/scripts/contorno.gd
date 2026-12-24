class_name Contorno
## Contorno escuro nos personagens e bichos (assets/shaders/contorno.gdshader), pra eles se destacarem do cenário.

static var _sombreador: Shader

## Põe o contorno em todas as malhas do personagem. `pixels` é a espessura na tela.
static func aplicar(raiz: Node, pixels: float, cor := Color(.16, .09, .05)) -> void:
	if _sombreador == null:
		_sombreador = load("res://assets/shaders/contorno.gdshader")
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		var mt := ShaderMaterial.new()
		mt.shader = _sombreador
		mt.set_shader_parameter("pixels", pixels)
		mt.set_shader_parameter("cor", cor)
		(m as MeshInstance3D).material_overlay = mt

## Muda o tamanho do corpo (o nó "Juca" da cena Jogador, ou a própria raiz nos bichos).
static func tamanho(raiz: Node3D, fator: float, largura := 1.0) -> void:
	var c := raiz.get_node_or_null("Juca") as Node3D
	if c == null:
		c = raiz
	c.scale = Vector3(fator * largura, fator, fator * largura)
