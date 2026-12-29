// Oclusão pela profundidade para o navegador (o SSAO do Godot no Compatibility supõe câmera em perspectiva:
// na nossa, ortogonal, escurece o alto da tela e não acha os cantos).
// Aqui a câmera ortogonal ajuda: num plano, a média de dois pontos opostos dá a profundidade do meio. Se os
// vizinhos estão mais perto da câmera que o meio, é canto ou fresta. Sem normais, sem sorteio e sem borrão:
// 21 leituras fixas da profundidade, sem ruído.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D profundidade : hint_depth_texture, filter_nearest, repeat_disable;
uniform float raio = 0.38;    // metros
uniform float forca = 0.45;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float dist(vec2 uv, mat4 inv) {
	float z = texture(profundidade, uv).r;
	float n = OUTPUT_IS_SRGB ? z * 2.0 - 1.0 : z;
	return -(inv[2][2] * n + inv[3][2]);   // ortogonal: é uma reta
}

float par(vec2 uv, vec2 o, float c, mat4 inv) {
	float a = c - dist(uv + o, inv);
	float b = c - dist(uv - o, inv);
	// quem está muito na frente (telhado sobre o pátio) não faz sombra em volta de si
	float perto = 1.0 - smoothstep(raio * 1.5, raio * 4.0, max(abs(a), abs(b)));
	return clamp((a + b) / raio - 0.12, 0.0, 1.0) * perto;
}

void fragment() {
	vec2 e = raio * 0.5 * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
	float c = dist(SCREEN_UV, INV_PROJECTION_MATRIX);
	float s = 0.0;
	// espiral: dez direções na meia-volta, cada uma num raio, para a borda não sair em degraus
	s += par(SCREEN_UV, e * vec2(0.316, 0.000), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(-0.162, 0.417), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(0.404, 0.370), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(-0.567, 0.280), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(0.062, 0.704), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(0.744, 0.217), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(-0.509, 0.664), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(0.464, 0.764), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(-0.934, 0.165), c, INV_PROJECTION_MATRIX);
	s += par(SCREEN_UV, e * vec2(-0.194, 0.981), c, INV_PROJECTION_MATRIX);
	ALBEDO = vec3(0.03, 0.022, 0.018);
	ALPHA = s / 10.0 * forca;
}
