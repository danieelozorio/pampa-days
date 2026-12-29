// Água dos lugares de fora do sítio (poço e arroio da mata, lagoa, Guaíba). A beira e a fundura vêm da
// máscara do lugar (canal A: 0,2 na linha d'água e sobe até o fundo), então tudo acompanha o desenho.
// Fundo refratado, absorção e reflexo são os da água do sítio (agua_comum e agua_luz). A tonalidade de cada
// lugar e o que está dentro d'água (pilares, barcos, pedras) quem põe é graficos/agua.gd.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

#define NIVEL 2

#include "res://assets/shaders/agua_comum.gdshaderinc"

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec2 tamanho = vec2(64.0);
uniform vec2 origem = vec2(0.0);
uniform vec2 corre = vec2(0.0, 0.3);      // m/s
uniform float ondas = 0.0;                // 1: marolas chegando na praia (lagoa)
uniform vec3 queda = vec3(0.0);           // x, z e raio da espuma onde a cascata bate
uniform vec3 fundo : source_color = vec3(0.105, 0.310, 0.350);
uniform vec3 meio : source_color = vec3(0.180, 0.430, 0.450);
uniform vec3 raso : source_color = vec3(0.400, 0.620, 0.540);
uniform vec3 espuma : source_color = vec3(0.900, 0.940, 0.925);
uniform vec3 absorve = vec3(2.2, 0.75, 0.85);
uniform float funda_em = 2.2;             // metros da margem até a máscara chegar em 1 (sitio/lugares.py)
uniform float rampa = 0.5;                // metros de fundura por metro para dentro
uniform vec4 batidas[32];                 // x, z, raio (m) do que está dentro d'água, -
uniform int n_batidas = 0;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz - origem;
	float a_m = texture(mascara, clamp(p / tamanho, 0.002, 0.998)).a;
	float dentro = max(0.0, a_m - 0.2) * funda_em;       // metros da linha d'água para dentro
	float funda = smoothstep(0.25, 0.95, a_m);
	float larga = texture(ruido, p / 31.0 + TIME * 0.002).r;
	vec4 r1 = texture(ruido, p / 3.4 - corre * TIME * 0.25);

	// ---- ondas: três trens que andam para lados diferentes (a brisa e a correnteza), em tamanhos diferentes
	float ampla = clamp(funda_em / 7.0, 0.0, 1.0);       // água aberta tem onda maior que poço
	vec2 g = onda(p / mix(2.3, 4.6, ampla) - corre * TIME * 0.42 + vec2(TIME * 0.012, 0.0)) * 0.6;
	vec2 g2 = onda(vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / mix(1.6, 2.9, ampla) + vec2(-TIME * 0.026, TIME * 0.019) + 0.4);
	g += vec2(g2.x * 0.8 + g2.y * 0.6, -g2.x * 0.6 + g2.y * 0.8) * 0.4;
#if NIVEL >= 2
	g += onda(p / mix(6.5, 12.0, ampla) + vec2(TIME * 0.008, TIME * 0.014)).yx * 0.35;
#endif
	// a brisa passa em rajadas: manchas mais lisas e mais franzidas
	g *= mix(0.14, 0.21, smoothstep(0.35, 0.65, larga)) * mix(0.45, 1.0, smoothstep(0.0, 1.2, dentro));

	// ---- tonalidade
	vec3 cor = mix(raso, meio, smoothstep(0.0, 0.5, funda));
	cor = mix(cor, fundo, smoothstep(0.3, 1.0, funda) * smoothstep(0.30, 0.62, larga * 0.8 + 0.12 + (r1.r - 0.5) * 0.10));

	// ---- marolas chegando na areia: cristas de luz que quebram num fio de espuma só no fim
	float esp = 0.0;
	if (ondas > 0.0) {
		float ondula = (texture(ruido, p / 17.0).g - 0.5) * 1.5;
		float perto = smoothstep(2.6, 0.2, dentro) * smoothstep(-0.02, 0.10, dentro);
		float fase = dentro * 5.2 + TIME * 0.85 + ondula * 4.0;
		float s = fract(fase / 6.2832);
		float crista = smoothstep(0.0, 0.10, s) * smoothstep(0.34, 0.10, s);
		// inclina a água na direção da margem
		vec2 rumo = vec2(dFdx(a_m), dFdy(a_m));
		vec2 px = dFdx(p); vec2 py = dFdy(p);
		float det = px.x * py.y - px.y * py.x;
		rumo = vec2(rumo.x * py.y - rumo.y * px.y, rumo.y * px.x - rumo.x * py.x) / (abs(det) < 1e-9 ? 1e-9 : det);
		rumo /= length(rumo) + 0.02;
		g += rumo * (crista - 0.35) * 0.16 * perto;
		float quebra = smoothstep(0.42, 0.60, r1.b * 0.6 + r1.a * 0.4 + (1.0 - smoothstep(0.0, 0.9, dentro)) * 0.10);
		esp = crista * smoothstep(1.9, 0.35, dentro) * quebra * 0.95;
		// a lâmina que lambe a areia: vai e volta com a marola
		float lambe = 0.10 + 0.09 * sin(TIME * 0.85 + ondula * 4.0);
		esp = max(esp, smoothstep(0.07, 0.0, abs(dentro - lambe)) * smoothstep(0.34, 0.52, r1.b) * 0.95 * smoothstep(0.0, 0.05, dentro));
	} else {
		// arroio e poço: só um pedaço ou outro de margem espuma
		float onde = smoothstep(0.52, 0.66, texture(ruido, p / 19.0).b);
		esp = smoothstep(0.05, 0.0, abs(dentro - 0.10 - (r1.b - 0.5) * 0.25)) * smoothstep(0.42, 0.60, r1.a) * onde * 0.55;
	}
	// ---- pé da cascata: borbulho no meio e anéis que se abrem e se quebram
	if (queda.z > 0.0) {
		vec2 q = (p - queda.xy) / vec2(1.25, 1.0);
		float d = length(q);
		if (d < queda.z * 3.0) {
			float ferve = texture(ruido, p / 3.6 + vec2(TIME * 0.05, -TIME * 0.21)).b * 0.55 + texture(ruido, p / 2.3 - vec2(TIME * 0.07, TIME * 0.16)).b * 0.45;
			esp = max(esp, smoothstep(queda.z * 0.95, queda.z * 0.25, d + (ferve - 0.5) * 2.6) * smoothstep(0.22, 0.58, ferve + 0.16 * smoothstep(queda.z, 0.0, d)) * 0.92);
			float foge = exp(-max(d - queda.z * 0.5, 0.0) * 0.75);
			float x = d * 6.5 - TIME * 4.2 + (r1.g - 0.5) * 2.0;
			g += q / (d + 0.05) * cos(x) * 0.26 * foge;
			esp = max(esp, smoothstep(0.72, 1.0, sin(x)) * foge * smoothstep(0.46, 0.62, ferve) * 0.45);
		}
	}
	// ---- o que está dentro d'água: colar fino e um franzido em volta
#if NIVEL >= 1
	for (int i = 0; i < n_batidas; i++) {
		vec4 b = batidas[i];
		vec2 q = p - b.xy;
		if (abs(q.x) > b.z + 0.7 || abs(q.y) > b.z + 0.7) { continue; }
		float d = length(q) - b.z + (r1.a - 0.5) * 0.10;
		esp = max(esp, smoothstep(0.10, 0.02, d) * smoothstep(0.36, 0.56, r1.b + 0.05) * 0.8);
		g += q / (length(q) + 0.05) * sin(d * 22.0 - TIME * 3.2) * exp(-max(d, 0.0) * 5.0) * 0.10;
	}
#endif

	Agua a;
	a.corpo = cor;
	a.absorve = absorve;
	// longe da margem fecha de vez: ali o chão do lugar acaba
	a.prof = dentro * rampa + smoothstep(0.75, 1.0, a_m) * 2.2 * ampla;
	a.inclina = g;
	a.espuma = clamp(esp, 0.0, 1.0);
	a.cor_espuma = espuma;
	a.cau = 1.0;
	a.opaca = 0.0;
	a.some = smoothstep(0.08, 0.0, dentro);
	a.refrata = 2.4;

#include "res://assets/shaders/agua_luz.gdshaderinc"
}
