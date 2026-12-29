// Cortina da cascata: fios de água caindo. UV.x atravessa a queda, UV.y desce em metros.
// Em cima a lâmina é quase transparente; caindo ela se rasga em fios e vira espuma no pé.
shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_schlick_ggx;

#define NIVEL 2

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float altura_m = 4.4;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 tom(vec3 c) { return c; }
#else
vec3 tom(vec3 c) { return pow(c, vec3(2.2)); }
#endif

varying float frente;

void vertex() {
	// a beira de cada camada é vertical: só os dois valores de UV.x existem em cada uma
	frente = (abs(UV.x - 0.37) < 0.01 || UV.x > 1.01) ? 1.0 : 0.0;
}

void fragment() {
	// a água acelera: os fios esticam para baixo
	float desce = sqrt(UV.y + 0.03) * altura_m;
	float t = TIME * 2.6;
	float f1 = texture(ruido, vec2(UV.x * 1.3, desce * 0.09 - t * 0.10)).g;
	float f2 = texture(ruido, vec2(UV.x * 3.1 + 0.4, desce * 0.13 - t * 0.17)).b;
	float fio = f1 * 0.5 + f2 * 0.5;
#if NIVEL >= 2
	fio = fio * 0.75 + texture(ruido, vec2(UV.x * 4.7 + 0.7, desce * 0.10 - t * 0.14)).a * 0.25;
#endif
	// a camada da frente vem com UV.x de 0,37 a 1,37 (lugares.gd): as duas beiras se desfiam sozinhas
	float u = frente > 0.5 ? UV.x - 0.37 : UV.x;
	float beira = smoothstep(0.0, 0.24, min(u, 1.0 - u) + (fio - 0.5) * 0.34);
	float branco = smoothstep(0.38, 0.62, fio + UV.y * 0.15 - 0.02);
	float pe = smoothstep(0.80, 1.0, UV.y + (fio - 0.5) * 0.25);
	branco = max(branco, pe * 0.8);
	ALBEDO = mix(tom(vec3(0.42, 0.68, 0.66)), tom(vec3(0.93, 0.97, 0.96)), branco);
	ALPHA = clamp(beira * smoothstep(0.0, 0.16, UV.y) * (0.34 + 0.12 * UV.y + 0.56 * branco), 0.0, 1.0);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((f1 - f2) * 1.1, 0.0, 0.0, 0.0)).xyz);
	ROUGHNESS = mix(0.22, 0.6, branco);
	SPECULAR = 0.5;
}
