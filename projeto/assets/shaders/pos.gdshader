// Acabamento de tela cheia, por cima do 3D e por baixo da interface (graficos.gd, tela()).
// Um passe só para todos os efeitos: cada um tem o seu arquivo e se desliga com força 0.
// A câmera é ortogonal e olha o chão de cima, então a altura na tela É a distância até a câmera:
// foco e movimento saem certos sem precisar do mapa de profundidade (que o navegador não dá aqui).
// Ordem: foco -> movimento -> raios de luz -> cor.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;

#include "pos_foco.gdshaderinc"
#include "pos_movimento.gdshaderinc"
#include "pos_raios.gdshaderinc"
#include "pos_cor.gdshaderinc"

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = movimento(SCREEN_UV, px);
	c = raios(c, SCREEN_UV, px);
	c = cor_final(c, SCREEN_UV, px);
	COLOR = vec4(c, 1.0);
}
