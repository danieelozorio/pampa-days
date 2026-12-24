// Copas de árvore em estilo pintado: luz suave (normais puxadas para cima, sem a cara de facetas),
// degradê claro no topo e escuro por baixo, tom variando de árvore para árvore, luz que atravessa
// a folha (contraluz quente) e balanço leve ao vento. Funciona no Compatibility (navegador).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform float suavizar : hint_range(0.0, 1.0) = 0.62;
uniform float forca_vento = 0.045;
uniform float velocidade = 1.1;
uniform vec3 topo : source_color = vec3(0.9, 0.95, 0.62);
uniform vec3 base : source_color = vec3(0.36, 0.5, 0.36);
uniform vec3 tinta : source_color = vec3(1.0);
varying float altura;
varying float variacao;
varying vec3 mpos;

// folhinhas: células pequenas com brilho e direção aleatórios, bordas escuras entre elas
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float folhinhas(vec3 p) {
	vec2 q = vec2(p.x + p.z * 0.7, p.y * 1.3 + p.z * 0.4) * 9.0;
	vec2 c = floor(q);
	vec2 f = fract(q) - 0.5;
	vec2 r = h2(c);
	float a = r.x * 6.2832;
	vec2 d = vec2(f.x * cos(a) + f.y * sin(a), -f.x * sin(a) + f.y * cos(a));
	float forma = 1.0 - smoothstep(0.2, 0.46, length(d * vec2(1.0, 1.8)));
	float nervura = smoothstep(0.05, 0.0, abs(d.x)) * step(abs(d.y), 0.36) * 0.22;   // nervura central
	return (mix(0.58, 1.12, forma) + nervura * forma) * mix(0.88, 1.12, r.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	altura = clamp(VERTEX.y / 8.0, 0.0, 1.0);
	variacao = fract(sin(dot(w.xz, vec2(12.9898, 78.233))) * 43758.5453);
	mpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float fase = w.x * 0.21 + w.z * 0.17;
	float onda = sin(TIME * velocidade + fase) * 0.65 + sin(TIME * velocidade * 2.1 + fase * 1.9 + VERTEX.x) * 0.35;
	vec3 d = inverse(mat3(MODEL_MATRIX)) * vec3(0.8, 0.0, 0.4);
	VERTEX += d * onda * forca_vento * h * 0.35;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), suavizar));
}

void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c * base, c * topo, smoothstep(0.1, 0.9, altura)) * 1.0;
	if (-VERTEX.z < 38.0) { c *= folhinhas(mpos); } else { c *= 0.9; }
	c *= mix(vec3(0.92, 0.98, 0.9), vec3(1.1, 1.04, 0.84), variacao);
	ALBEDO = c * tinta;
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}

void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	// contraluz: folha fina deixa passar a luz do lado oposto, em verde-amarelado
	float atravessa = pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 3.0) * (1.0 - nl * 0.5);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (nl + 0.28 * atravessa * vec3(0.85, 1.0, 0.35)) / PI;
}
