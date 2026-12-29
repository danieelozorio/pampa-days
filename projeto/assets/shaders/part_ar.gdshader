// O que anda solto no ar em volta da câmera: poeirinha dourada, folhas, paina e vaga-lumes, num MultiMesh só. As
// cópias dão a volta numa caixa que acompanha a câmera, presas ao mundo: andar não as arrasta junto.
//   coluna 0 lugar na caixa (0 a 1)   1 (tamanho, fase, ritmo)   3 lugar no mundo (vaga-lume e folha de árvore)
//   INSTANCE_CUSTOM (quadro, classe, posto, preso ao mundo)   classe: 0 poeira, 1 folha, 2 paina, 3 vaga-lume
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://assets/shaders/particulas.gdshaderinc"

uniform vec3 centro = vec3(0.0);          // alvo da câmera, na altura do chão
uniform vec3 caixa = vec3(40.0, 3.2, 40.0);
uniform vec4 quanto = vec4(0.0);          // parte de cada classe que aparece (0 a 1)
uniform vec4 forca = vec4(1.0);           // opacidade de cada classe
uniform vec2 rumo_sol = vec2(1.0, 0.0);
uniform vec3 cor_po = vec3(1.0, 0.85, 0.55);
uniform float raio = 14.0;                // meia largura do que a câmera vê
uniform vec3 levou = vec3(0.0);           // quanto o vento já andou (a soma: a rajada não dá salto)
uniform float abrigo = 0.0;               // 1: dentro de casa, sem vento

vec2 volta(vec2 p) {
	return centro.xz + mod(p - centro.xz + caixa.xz * 0.5, caixa.xz) - caixa.xz * 0.5;
}

void vertex() {
	vec3 s = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[1].xyz;
	vec3 fixo = MODEL_MATRIX[3].xyz;
	int classe = int(INSTANCE_CUSTOM.y + 0.5);
	float t = tempo * b.z + b.y * 40.0;
	vec3 ar = vento * (1.0 - abrigo);
	vec3 p;
	float a = INSTANCE_CUSTOM.z < quanto[classe] ? forca[classe] : 0.0;
	vec2 canto = VERTEX.xy * b.x;
	vec3 c = COLOR.rgb;
	soma = 0.0;
	if (classe == 1) {
		// cai em zigue-zague, deita, o vento arrasta um pouco e some; cada queda começa noutro lugar
		float ciclo = t / 9.0;
		float n = floor(ciclo);
		float q = ciclo - n;
		vec2 casa = (vec2(sorte(vec2(n, b.y * 91.0)), sorte(vec2(b.y * 57.0, n))) + s.xz) * caixa.xz;
		vec2 xz = INSTANCE_CUSTOM.w > 0.5 ? fixo.xz + (s.xz - 0.5) * 2.0 : volta(casa);
		float cai = min(q / 0.78, 1.0);
		float solta = (1.0 - cai) * smoothstep(0.0, 0.1, q);
		p = vec3(xz.x, centro.y + 0.17 + (2.4 + s.y * 1.6) * (1.0 - cai * cai * 0.4 - cai * 0.6), xz.y);
		p += ar * (cai * 2.0 + max(q - 0.78, 0.0) * 0.8);
		p.xz += vec2(sin(t * 1.9), cos(t * 1.3)) * 0.35 * solta;
		canto.x *= mix(0.75, 0.3 + 0.7 * abs(cos(t * 2.6)), solta);
		canto.y *= mix(0.6, 1.0, solta);
		canto = girar(canto, b.y * 6.28 + sin(t * 1.7) * 0.9 * solta + cai * 1.5);
		a *= smoothstep(0.0, 0.06, q) * (1.0 - smoothstep(0.86, 1.0, q));
		c *= luz;
	} else if (classe == 3) {
		p = fixo + vec3(sin(t * 0.9 + b.y * 9.0) * 0.55, sin(t * 0.7 + b.y * 5.0) * 0.22, cos(t * 0.63 + b.y * 7.0) * 0.55);
		float pisca = smoothstep(0.1, 0.9, sin(t * 1.35));
		a *= pisca;
		canto *= 0.7 + 0.5 * pisca;
		soma = 1.0;
	} else {
		p.xz = volta(s.xz * caixa.xz + levou.xz * (1.0 - abrigo) * (classe == 2 ? 0.75 : 0.3) * (0.7 + 0.6 * b.y));
		p.y = centro.y + 0.25 + mod(s.y * caixa.y + sin(t * 0.5) * 0.35 + tempo * (classe == 2 ? -0.05 : 0.02), caixa.y);
		p.xz += vec2(sin(t * 0.8), cos(t * 0.57)) * 0.3;
		if (classe == 0) {
			// brilha quando vira para a luz, e mais do lado de onde ela vem
			float lado = clamp(dot(p.xz - centro.xz, rumo_sol) / raio * 0.5 + 0.5, 0.0, 1.0);
			a *= (0.25 + 0.75 * smoothstep(-0.2, 0.9, sin(t * 1.1))) * mix(mix(0.3, 1.0, lado), 1.0, abrigo);
			c = cor_po;
			soma = 0.85;
		} else {
			canto = girar(canto, sin(t * 0.6) * 1.2 + b.y * 6.0);
			c *= luz;
		}
		float topo = (p.y - centro.y - 0.25) / caixa.y;
		a *= smoothstep(0.0, 0.12, topo) * (1.0 - smoothstep(0.85, 1.0, topo));
	}
	vec2 beira = abs(p.xz - centro.xz) / caixa.xz;
	a *= 1.0 - smoothstep(0.44, 0.5, max(beira.x, beira.y));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(canto * step(0.004, a), 0.0);
	cor = vec4(c, COLOR.a * a);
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
