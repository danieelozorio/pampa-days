// Água dos lugares de fora do sítio (poço e arroio da mata, lagoa). A beira vem da máscara do
// lugar (canal A: 0,25 na margem e sobe até o fundo), então a espuma acompanha o desenho.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec2 tamanho = vec2(64.0);
uniform vec2 origem = vec2(0.0);
uniform vec2 corre = vec2(0.0, 0.3);      // m/s
uniform float ondas = 0.0;                // 1: marolas chegando na praia (lagoa)
uniform vec3 queda = vec3(0.0);           // x, z e raio da espuma onde a cascata bate
uniform vec3 fundo : source_color = vec3(0.150, 0.360, 0.450);
uniform vec3 meio : source_color = vec3(0.255, 0.500, 0.580);
uniform vec3 raso : source_color = vec3(0.460, 0.680, 0.640);
uniform vec3 espuma : source_color = vec3(0.900, 0.940, 0.925);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float alt(vec2 p) {
	return texture(ruido, p / 5.5 - corre * TIME / 5.5).r * 0.55 + texture(ruido, p.yx / 2.3 - corre.yx * TIME * 1.4 / 2.3 + vec2(TIME * 0.02, 0.3)).g * 0.45;
}

void fragment() {
	vec2 p = mundo.xz - origem;
	float a = texture(mascara, clamp(p / tamanho, 0.002, 0.998)).a;
	float funda = smoothstep(0.3, 0.95, a);
	float e = 0.07;
	float h = alt(p);
	vec2 g = vec2(alt(p + vec2(e, 0.0)) - h, alt(p + vec2(0.0, e)) - h) / e;
	vec3 cor = mix(raso, meio, smoothstep(0.0, 0.45, funda));
	cor = mix(cor, fundo, smoothstep(0.4, 1.0, funda) * (0.7 + 0.3 * texture(ruido, p / 24.0).r));
	cor = mix(cor, raso * 1.12, smoothstep(0.60, 0.74, h) * 0.32);
	// franja na margem, roída pelo ruído; na lagoa, linhas de marola que chegam na areia
	float n = texture(ruido, p / 1.7 - corre * TIME * 0.4).b;
	float esp = 1.0 - smoothstep(0.27, 0.36, a + (n - 0.5) * 0.12);
	if (ondas > 0.0) {
		float fase = a * 26.0 + TIME * 0.9 + (texture(ruido, p / 13.0).g - 0.5) * 7.0;
		float crista = smoothstep(0.80, 0.98, sin(fase)) * smoothstep(0.62, 0.34, a);
		esp = max(esp, crista * (0.45 + 0.5 * n));
	}
	if (queda.z > 0.0) {
		float d = length((p - queda.xy) / vec2(1.25, 1.0));
		float anel = sin(d * 5.0 - TIME * 4.0) * 0.5 + 0.5;
		esp = max(esp, smoothstep(queda.z, queda.z * 0.3, d + (n - 0.5) * 1.6));
		esp = max(esp, smoothstep(0.75, 1.0, anel) * smoothstep(queda.z * 2.2, queda.z * 0.7, d) * 0.45);
	}
	// cáusticas: rede de luz dançando no fundo raso
	float c1 = texture(ruido, p / 1.4 + vec2(TIME * 0.05, -TIME * 0.03)).g;
	float c2 = texture(ruido, p.yx / 1.9 + vec2(-TIME * 0.04, TIME * 0.05)).b;
	float cau = smoothstep(0.84, 1.0, 1.0 - abs(c1 - c2) * 3.2);
	cor += vec3(0.30, 0.36, 0.22) * cau * (1.0 - funda) * (1.0 - esp) * 0.75;
	// reflexo do céu nas beiradas do olhar (Fresnel) e cor mais viva no fundo
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	cor = mix(cor, vec3(0.70, 0.86, 0.96), fres * 0.5);
	cor = mix(cor, espuma, clamp(esp, 0.0, 1.0) * 0.9);
	ALBEDO = cor;
	ALPHA = mix(0.62, 0.95, smoothstep(0.0, 0.5, funda + esp));
	ROUGHNESS = mix(0.32, 0.7, esp);
	SPECULAR = 0.3;
	NORMAL_MAP = normalize(vec3(-g * 0.14, 1.0)) * 0.5 + 0.5;
}
