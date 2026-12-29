// Oclusão das salas (scripts/graficos/oclusao.gd): encontro do piso com as paredes, quinas e pé dos móveis.
// UV = metros a partir do meio do retângulo, UV2 = metade do tamanho.
// COLOR = peso de cada beira (x-, x+, y-, y+); tudo zero = caixa de um móvel (escuro para fora dela).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float forca = 0.6;
const float ALCANCE = 1.0;        // m, da parede para o meio da sala
const float ALCANCE_MOVEL = 0.32;

float beira(float d, float peso) {
	float k = clamp(1.0 - d / ALCANCE, 0.0, 1.0);
	return 1.0 - k * k * k * peso;
}

void fragment() {
	float ao;
	if (COLOR.r + COLOR.g + COLOR.b + COLOR.a > 0.01) {
		vec2 a = UV2 + UV;
		vec2 b = UV2 - UV;
		ao = 1.0 - beira(a.x, COLOR.r) * beira(b.x, COLOR.g) * beira(a.y, COLOR.b) * beira(b.y, COLOR.a);
	} else {
		vec2 q = abs(UV) - UV2 + 0.06;
		float k = clamp(1.0 - (length(max(q, vec2(0.0))) - 0.06) / ALCANCE_MOVEL, 0.0, 1.0);
		ao = k * k * 0.85;
	}
	ao *= forca;
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.03, 0.022, 0.018) : vec3(0.0023, 0.0017, 0.0014);
	ALPHA = OUTPUT_IS_SRGB ? ao : 1.0 - pow(1.0 - ao, 2.2);
}
