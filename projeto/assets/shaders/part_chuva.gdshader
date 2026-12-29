// Chuva: riscos que caem inclinados numa caixa em volta da câmera (scripts/graficos/chuva.gd). Presos ao mundo, e o
// telhado, a árvore e o chão os escondem pela profundidade.
//   coluna 0 lugar na caixa (0 a 1)   1 (comprimento, velocidade, força)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://assets/shaders/particulas.gdshaderinc"

uniform vec3 centro = vec3(0.0);
uniform vec3 caixa = vec3(40.0, 13.0, 40.0);
uniform vec2 inclina = vec2(0.16, 0.05);   // metros de lado a cada metro de queda
uniform float ponto = 0.02;                // metros por pixel da tela: o risco nunca some de tão fino

void vertex() {
	vec3 s = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[1].xyz;
	float queda = s.y * caixa.y + tempo * b.y;
	float y = caixa.y - mod(queda, caixa.y);
	// cada queda noutro ponto
	float n = floor(queda / caixa.y);
	vec2 xz = (s.xz + vec2(sorte(vec2(n, s.x * 97.0)), sorte(vec2(s.z * 89.0, n)))) * caixa.xz;
	xz = centro.xz + mod(xz - centro.xz + caixa.xz * 0.5, caixa.xz) - caixa.xz * 0.5;
	vec3 p = vec3(xz.x - inclina.x * y, centro.y - 0.8 + y, xz.y - inclina.y * y);
	vec2 d = normalize((VIEW_MATRIX * vec4(inclina.x, -1.0, inclina.y, 0.0)).xy);
	vec2 canto = vec2(-d.y, d.x) * VERTEX.x * max(0.03, ponto * 3.8) - d * VERTEX.y * b.x;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(canto, 0.0);
	soma = 0.25;
	cor = vec4(vec3(0.86, 0.92, 0.98) * mix(luz, vec3(1.0), 0.35), b.z * smoothstep(0.0, 1.5, caixa.y - y));
	peca = quadro(UV, 14.0);
}

void fragment() {
	vec4 t = texture(atlas, peca);
	float a = t.a * cor.a;
	ALPHA = a * (1.0 - soma);
	ALBEDO = tom(t.rgb * cor.rgb) * PESO(a);
#ifdef FORA_DO_GL
	PREMUL_ALPHA_FACTOR = a;
#endif
}
