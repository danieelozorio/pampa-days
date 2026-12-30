// Marca do clicar para andar (scripts/clique_mov.gd): um clarão macio no chão, um aro fino de beira
// esfumada e uma onda que abre e some na hora do clique. Um plano só, UV de 0 a 1.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.96, 0.86);
uniform float forca = 0.0;   // 0 some, 1 cheia
uniform float onda = 1.0;    // 0 no clique, 1 quando a onda já sumiu
uniform float noite = 0.0;   // 0 dia, 1 noite fechada

float aro(float r, float raio, float meia) {
	float d = (r - raio) / meia;
	return exp(-d * d);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = 0.58 * aro(r, 0.42, 0.07);                      // aro parado
	a += 0.20 * (1.0 - smoothstep(0.0, 0.46, r));             // miolo claro
	a += 0.40 * (1.0 - onda) * aro(r, mix(0.30, 0.86, onda), 0.07);
	a = min(a, 1.0) * mix(1.0, OUTPUT_IS_SRGB ? 0.5 : 0.35, noite);   // no escuro o mesmo claro brilha demais
	// sombra larga e leve por baixo: destaca o aro na terra clara da estrada
	float s = 0.22 * aro(r, 0.44, 0.17) * (1.0 - noite);
	float t = a + s * (1.0 - a);
	ALBEDO = mix(vec3(0.07, 0.05, 0.03), cor, a / max(t, 0.001));
	ALPHA = clamp(t * (1.0 - smoothstep(0.88, 1.0, r)) * forca, 0.0, 1.0);
}
