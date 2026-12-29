extends Node
## Mapas de altura do chão: rachaduras e torrões da terra seca, trilha e trilho de roda afundados, junta
## funda do calçamento. As contas ficam em ruido.gdshaderinc (rachaduras, beira_trilha, micro_relevo) e no
## fim de terreno.gdshader e lugar.gdshader; o nível chega aos shaders pelo ruido.gd (`qualidade`).
## Aqui só entra e sai a imagem da terra rachada (ferramentas/texturas_altura.py): cfg "texturas" abaixo
## de 2 não a carrega. Vai como padrão do shader, então vale também para os lugares ainda não visitados.
## Paredes, madeiras e pedras ficam com o relevo.gd: outro efeito ali somaria duas vezes.

const IMAGEM := "res://assets/texturas/altura/terra_seca.png"
const CHAO := ["res://assets/shaders/terreno.gdshader", "res://assets/shaders/lugar.gdshader"]

var ligado := false
var _shaders: Array[Shader] = []   # guardados: sem dono, o do lugar.gdshader sai da memória e perde a imagem padrão

func iniciar(_jogo: Node, _graficos: Node) -> void:
	for arq in CHAO:
		_shaders.append(load(arq))

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	var on := int(cfg.get("texturas", 2)) >= 2
	if on == ligado:
		return
	ligado = on
	var img: Texture2D = load(IMAGEM) if on else null
	for sh in _shaders:
		sh.set_default_texture_parameter("terra_seca", img)

func atualizar(_dt: float) -> void:
	pass
