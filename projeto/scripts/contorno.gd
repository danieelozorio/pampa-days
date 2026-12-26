class_name Contorno
## Contorno escuro nos personagens e bichos (assets/shaders/contorno.gdshader), pra eles se destacarem do cenário.

static var _sombreador: Shader

## Põe o contorno em todas as malhas do personagem. `pixels` é a espessura na tela.
## na_tela (gente): pixels exatos em qualquer zoom; sem isso o traço engrossa com a distância da câmera e risca o rosto.
static func aplicar(raiz: Node, pixels: float, cor := Color(.16, .09, .05), na_tela := false) -> void:
	if _sombreador == null:
		_sombreador = load("res://assets/shaders/contorno.gdshader")
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		var mt := ShaderMaterial.new()
		mt.shader = _sombreador
		mt.set_shader_parameter("pixels", pixels)
		mt.set_shader_parameter("cor", cor)
		mt.set_shader_parameter("na_tela", na_tela)
		(m as MeshInstance3D).material_overlay = mt

## Muda o tamanho do corpo (o nó "Juca" da cena Jogador, ou a própria raiz nos bichos).
static func tamanho(raiz: Node3D, fator: float, largura := 1.0) -> void:
	var c := raiz.get_node_or_null("Juca") as Node3D
	if c == null:
		c = raiz
	c.scale = Vector3(fator * largura, fator, fator * largura)
