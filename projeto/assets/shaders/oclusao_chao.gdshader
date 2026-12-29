// Escuro macio no chão em volta das construções e peças (scripts/graficos/oclusao.gd).
// A mancha vem assada da malha de verdade (ferramentas/assar_oclusao.gd): uma leitura de textura, sem luz.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float forca = 0.6;

void fragment() {
	float ao = texture(atlas, UV).r;
	float a = (1.0 - (1.0 - ao) * (1.0 - ao)) * forca;   // o pé da parede (ao ~0,3) já fica perto do escuro cheio
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.03, 0.022, 0.018) : vec3(0.0023, 0.0017, 0.0014);
	// o navegador mistura em sRGB e o Forward+ em linear: a conta deixa os dois com o mesmo tom
	ALPHA = OUTPUT_IS_SRGB ? a : 1.0 - pow(1.0 - a, 2.2);
}
