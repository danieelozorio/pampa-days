// Fogo de chão, pira, forja e chaminé: chama, brasas, faíscas e fumaça num desenho só. Todo fogo do jogo usa o mesmo
// material e o mesmo MultiMesh; o tamanho é a escala do nó e o lugar dele acerta a fase (dois fogos nunca iguais).
//   COLOR = quatro sorteios   INSTANCE_CUSTOM (classe, posto, 0, chaminé)   classe: 0 fumaça, 1 chama, 2 faísca, 3 brasa
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://assets/shaders/particulas.gdshaderinc"

uniform float quanto = 1.0;       // parte das cópias que aparece
uniform float cozinha = 1.0;      // força da fumaça da chaminé (hora do mate e das refeições)

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float e = length(MODEL_MATRIX[0].xyz);
	vec4 s = COLOR;
	int classe = int(INSTANCE_CUSTOM.x + 0.5);
	float chamine = INSTANCE_CUSTOM.w;
	float f0 = fract(o.x * 0.37 + o.z * 0.73);
	float rumo = s.y * 6.283;
	float longe = sqrt(s.z);
	vec3 disco = vec3(cos(rumo), 0.0, sin(rumo)) * longe;
	vec2 canto = VERTEX.xy;
	vec3 p = o;
	vec3 c;
	float a = step(INSTANCE_CUSTOM.y, quanto);
	float n;
	if (classe == 0) {
		float vida = mix(3.4, 5.2, chamine);
		float i = fract(tempo / vida + s.x + f0);
		float sobe = mix(1.3 + 1.6 * e, 3.1, chamine);
		p += disco * e * 0.35 * (1.0 + i);
		p.y += mix(0.9 * e, 0.0, chamine) + sobe * (i * 1.35 - 0.35 * i * i);
		p += vento * (i * i) * mix(1.1, 2.1, chamine) * (0.8 + 0.4 * s.w);
		p.xz += vec2(sin(tempo * 0.9 + s.w * 20.0), cos(tempo * 0.7 + s.x * 20.0)) * 0.14 * i;
		canto = girar(canto, s.w * 6.283 + (s.x - 0.5) * 2.5 * i);
		canto *= mix(e * (1.1 + 2.4 * i), 0.5 + 1.25 * i, chamine);
		a *= smoothstep(0.0, mix(0.14, 0.05, chamine), i) * (1.0 - i * sqrt(i)) * mix(0.8, 0.85 * cozinha, chamine) * FUMO;
		c = mix(vec3(0.80, 0.79, 0.78), vec3(0.90, 0.90, 0.92), chamine) * (0.88 + 0.12 * s.z);
		c *= mix(luz, max(luz, vec3(0.86, 0.74, 0.66)), (1.0 - i) * (1.0 - chamine));
		// perto da chama a fumaça pega a cor do fogo
		c = mix(c, vec3(1.0, 0.58, 0.28), (1.0 - smoothstep(0.0, 0.4, i)) * 0.65 * (1.0 - chamine));
		soma = 0.0;
		n = 1.0;
	} else if (classe == 1) {
		float i = fract(tempo * (1.25 + 0.6 * s.w) + s.x + f0);
		p += disco * e * 0.62 * (1.0 - 0.75 * i);
		p.y += e * (0.10 + 1.5 * i * (1.15 - 0.5 * longe));
		p.xz += vento.xz * i * i * 0.22 * e;
		p.x += sin(tempo * 7.0 + s.w * 30.0) * 0.07 * e * i;
		canto *= vec2(1.1, 1.85) * e * (0.55 + 0.75 * sin(i * 2.6 + 0.35)) * (1.0 - 0.35 * longe);
		canto.x *= s.z > 0.5 ? 1.0 : -1.0;
		canto = girar(canto, (s.w - 0.5) * 0.5 - vento.x * 0.12 * i);
		a *= smoothstep(0.0, 0.12, i) * (1.0 - smoothstep(0.45, 1.0, i)) * 0.62;
		c = mix(mix(vec3(1.0, 0.86, 0.46), vec3(1.0, 0.58, 0.16), smoothstep(0.0, 0.45, i + longe * 0.25)), vec3(0.92, 0.24, 0.06), smoothstep(0.4, 1.0, i));
		soma = 0.72;
		n = 12.0;
	} else if (classe == 2) {
		// a faísca sobe rebolando, apaga e nem todo ciclo solta uma
		float ciclo = tempo / (1.5 + 1.3 * s.z) + s.x + f0;
		float i = fract(ciclo);
		float vez = sorte(vec2(floor(ciclo), s.w * 71.0));
		p += disco * e * 0.4;
		p.y += e * 0.5 + (1.1 + 1.5 * s.w) * i * (0.6 + 0.8 * e);
		p += vento * i * i * (0.7 + 0.8 * vez);
		p.xz += vec2(sin(i * 9.0 + s.w * 40.0), cos(i * 7.0 + s.z * 40.0)) * 0.12 * i;
		canto *= 0.14 * (1.0 - 0.6 * i) * (0.75 + 0.5 * vez);
		a *= step(0.3, vez) * smoothstep(0.0, 0.04, i) * (1.0 - smoothstep(0.55, 1.0, i)) * (0.7 + 0.3 * sin(tempo * 23.0 + s.x * 50.0));
		c = mix(vec3(1.5, 1.05, 0.5), vec3(1.3, 0.36, 0.08), i);
		soma = 1.0;
		n = 15.0;
	} else {
		p += disco * e * 0.75;
		p.y += e * 0.12;
		canto *= e * (0.34 + 0.2 * s.w);
		a *= 0.55 + 0.4 * sin(tempo * (1.3 + 2.0 * s.w) + s.x * 30.0);
		c = vec3(1.2, 0.36, 0.08);
		soma = 1.0;
		n = 0.0;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(canto * step(0.004, a), 0.0);
	cor = vec4(c, a);
	peca = quadro(UV, n);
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
