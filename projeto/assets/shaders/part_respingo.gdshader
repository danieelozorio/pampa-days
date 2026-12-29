// Respingo da chuva no chão, nos telhados e na água: cada cópia fica num ponto (altura já medida pelo jogo) e pinga
// de tempo em tempo. No chão e no telhado alterna coroa e anel; na água, só o anel, maior.
//   coluna 0 (fase, período, tamanho)   1 inclinação do lugar   3 lugar   INSTANCE_CUSTOM.x: 0 chão, 1 telhado, 2 água
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://assets/shaders/particulas.gdshaderinc"


void vertex() {
	vec3 s = MODEL_MATRIX[0].xyz;
	vec3 nrm = MODEL_MATRIX[1].xyz;
	vec3 p = MODEL_MATRIX[3].xyz;
	float onde = INSTANCE_CUSTOM.x;
	float ciclo = tempo / s.y + s.x;
	float n = floor(ciclo);
	float dura = onde > 1.5 ? 0.75 : 0.26;
	float i = fract(ciclo) * s.y / dura;
	float vez = sorte(vec2(n, s.x * 53.0));
	vec2 foge = (vec2(vez, sorte(vec2(s.x * 31.0, n))) - 0.5) * (onde > 0.5 && onde < 1.5 ? 0.5 : 1.1);
	p.xz += foge;
	p.y -= dot(foge, nrm.xz) / max(nrm.y, 0.2);
	bool anel = onde > 1.5 || vez > 0.5;
	float a = step(i, 1.0) * (1.0 - i);
	vec3 v;
	if (anel) {
		vec3 tx = normalize(cross(nrm, vec3(0.0, 0.0, 1.0)));
		vec3 tz = cross(tx, nrm);
		v = (VIEW_MATRIX * vec4(p + nrm * 0.03 + (tx * VERTEX.x + tz * VERTEX.y) * s.z * (onde > 1.5 ? 2.6 : 1.1) * (0.25 + 0.75 * sqrt(i)) * step(0.004, a), 1.0)).xyz;
	} else {
		float alto = s.z * 1.15 * (0.55 + 0.6 * sin(min(i, 1.0) * 2.6));
		v = (VIEW_MATRIX * vec4(p + nrm * 0.02, 1.0)).xyz + vec3(vec2(VERTEX.x * s.z, (VERTEX.y + 0.36) * alto) * step(0.004, a), 0.0);
	}
	VERTEX = v;
	soma = 0.2;
	cor = vec4(vec3(0.88, 0.94, 1.0) * mix(luz, vec3(1.0), 0.3), a * (onde > 1.5 ? 0.42 : 0.52));
	peca = quadro(UV, anel ? 7.0 : 6.0);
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
