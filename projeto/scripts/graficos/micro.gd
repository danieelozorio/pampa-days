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

func iniciar(_jogo: Node, _graficos: Node) -> void:
	pass

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	var on := int(cfg.get("texturas", 2)) >= 2
	if on == ligado:
		return
	ligado = on
	var img: Texture2D = load(IMAGEM) if on else null
	for arq in CHAO:
		(load(arq) as Shader).set_default_texture_parameter("terra_seca", img)

func atualizar(_dt: float) -> void:
	pass
