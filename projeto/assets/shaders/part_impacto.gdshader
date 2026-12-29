// Piscina de impactos: poeira dos pés, terra, lascas, capim, gotas, serragem. Um MultiMesh só; cada cópia guarda
// como nasceu e a conta daqui diz onde ela está agora:
//   coluna 0 velocidade   1 (hora em que nasceu, vida, tamanho)   2 (gravidade, arrasto, giro)   3 lugar
//   INSTANCE_CUSTOM (quadro, quanto cresce, altura até o chão, jeito: 0 poeira, 1 sólido, 2 gota, 3 faísca)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://assets/shaders/particulas.gdshaderinc"

void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[1].xyz;
	vec3 c = MODEL_MATRIX[2].xyz;
	vec3 p = MODEL_MATRIX[3].xyz;
	float t = tempo - b.x;
	float i = t / max(b.y, 0.001);
	float jeito = INSTANCE_CUSTOM.w;
	float cai = -1.0;
	if (c.x > 0.5) {   // o que pesa para onde encosta no chão
		cai = (v.y + sqrt(v.y * v.y + 2.0 * c.x * max(INSTANCE_CUSTOM.z, 0.0))) / c.x;
		t = min(t, cai);
	}
	float s = c.y > 0.01 ? (1.0 - exp(-c.y * t)) / c.y : t;
	p += v * s;
	p.y -= 0.5 * c.x * t * t;
	p += vento * (jeito < 0.5 ? 0.35 * t * i : 0.0);
	float tam = b.z * (1.0 + INSTANCE_CUSTOM.y * sqrt(max(i, 0.0)));
	float a = step(0.0, i) * step(i, 1.0);
	a *= jeito < 0.5 ? smoothstep(0.0, 0.08, i) * (1.0 - i * i) * (1.0 - i * 0.35) * FUMO : 1.0 - smoothstep(0.7, 1.0, i);
	vec2 canto = VERTEX.xy;
	if (jeito > 1.5) {   // comprida no rumo em que anda
		vec3 anda = (VIEW_MATRIX * vec4(v * exp(-c.y * t) - vec3(0.0, c.x * t, 0.0), 0.0)).xyz;
		vec2 d = normalize(anda.xy + vec2(0.0001));
		float estica = 1.0 + min(length(anda.xy) * 0.12, 1.2);
		canto = vec2(-d.y, d.x) * canto.x * 0.7 - d * canto.y * estica * (jeito > 2.5 ? 1.4 : 1.0);
		a *= (jeito < 2.5 && t >= cai) ? 0.0 : 1.0;
	} else {
		canto = girar(canto, c.z * t + b.x * 40.0 + p.x * 9.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(canto * tam * step(0.001, a), 0.0);
	soma = jeito > 2.5 ? 1.0 : 0.0;
	cor = vec4(COLOR.rgb * mix(luz, vec3(1.0), soma), COLOR.a * a);
	peca = quadro(UV, INSTANCE_CUSTOM.x);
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
