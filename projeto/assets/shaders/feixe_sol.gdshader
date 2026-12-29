// Feixes de sol entre as copas e nos cantos das casas (scripts/graficos/volumetrica.gd). Um cartão por feixe, todos
// num MultiMesh: a base da cópia só diz de onde o feixe sai; o vértice estica o cartão na direção do sol e o vira
// para a câmera. Só soma luz, sem textura e sem ler a profundidade.
// INSTANCE_CUSTOM: altura até o chão (m), meia largura (m), desvio para o lado (m), sorte (0 a 1).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.8, 0.5);
uniform float forca = 0.0;
uniform vec3 sol = vec3(0.7, 0.5, -0.5);   // do chão para o sol
uniform vec3 juca = vec3(0.0);
uniform float tempo = 0.0;

varying float v_forca;
varying float v_sorte;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 olho = INV_VIEW_MATRIX[2].xyz;          // para a câmera (ortogonal: igual em toda a tela)
	vec3 lado = normalize(cross(sol, olho));
	float compr = min(INSTANCE_CUSTOM.x / sol.y, 15.0);
	float t = UV.y;
	v_sorte = INSTANCE_CUSTOM.w;
	// a copa se mexe: o feixe anda um palmo para o lado e abre e fecha devagar
	float vai = sin(tempo * 0.55 + v_sorte * 40.0);
	float larg = INSTANCE_CUSTOM.y * (1.0 + 0.45 * t);
	vec3 p = o - sol * compr * t + lado * (INSTANCE_CUSTOM.z + vai * 0.10 + UV.x * larg);
	v_forca = forca * (0.72 + 0.28 * sin(tempo * 0.31 + v_sorte * 77.0));
	// some em cima do Juca, para ele continuar fácil de ver
	vec3 d = o - sol * compr * t - juca;
	d -= olho * dot(d, olho);
	v_forca *= mix(0.35, 1.0, smoothstep(1.0, 3.5, length(d)));
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
	if (forca <= 0.0) {
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	float x = UV.x;
	float t = UV.y;
	float borda = 1.0 - x * x;
	// riscas finas dentro do feixe: as frestas entre as folhas
	float risca = 0.72 + 0.28 * sin(x * (5.0 + 5.0 * v_sorte) + v_sorte * 31.0 + tempo * 0.12);
	float a = borda * borda * risca * smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.45, 1.0, t));
	vec3 c = cor * a * v_forca;
	// no Compatibility a soma é feita já em sRGB; no Forward+ é linear e o ganho deixa os dois parecidos (medido)
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.75)) * 2.2;
}
