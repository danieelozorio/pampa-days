// Água do arroio, com correnteza de verdade: tudo anda no sentido do arroio.
//
// A malha do arroio tem UV.x de uma margem à outra (0 a 1) e UV.y ao longo da
// correnteza (cerca de 0,25 por metro), então o UV já é o "mapa de fluxo".
// - ondinhas com ruído ESTICADO ao longo da correnteza (riscos, não manchas);
// - velocidade maior no meio e quase parada na beira (perfil de rio);
// - o deslocamento roda em dois tempos que se misturam (técnica de flowmap),
//   para a diferença de velocidade entre meio e beira não rasgar a textura;
// - espuma na margem e esteira atrás de cada pedra e pilar da ponte
//   (main.gd passa as posições em "pedras": u, v, raio em metros);
// - gelo = 1 congela: a água para, com rachaduras e geada.
// Cores frias da prancha de tom (a água é o único frio do conceito).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 fundo : source_color = vec3(0.180, 0.392, 0.478);   // #2E647A
uniform vec3 meio : source_color = vec3(0.271, 0.502, 0.584);    // #458095
uniform vec3 raso : source_color = vec3(0.412, 0.616, 0.596);    // #699D98
uniform vec3 espuma : source_color = vec3(0.886, 0.925, 0.910);
uniform float largura = 2.4;        // metros de uma margem à outra
uniform float metros_por_v = 3.97;  // metros por 1 de UV.y
uniform float velocidade = 0.7;     // m/s no meio do arroio
uniform float gelo = 0.0;
uniform vec4 pedras[40];            // u, v, raio (m), -
uniform int n_pedras = 0;
// nível da água (m) abaixo do chão; nas bordas do mapa sobe para 0 (como o leito)
uniform float nivel = -0.45;
uniform float mapa_largura = 56.0;

const float CICLO = 1.6;            // segundos de cada tempo do flowmap

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float borda = smoothstep(0.0, 1.2, w.x) * smoothstep(mapa_largura, mapa_largura - 1.2, w.x);
	VERTEX.y += nivel * borda;
}

float n(vec2 p, int c) {
	vec4 t = texture(ruido, p);
	return c == 0 ? t.r : (c == 1 ? t.g : (c == 2 ? t.b : t.a));
}

// altura das ondinhas num ponto (metros), já esticada ao longo do arroio
float ondas(vec2 m) {
	return n(vec2(m.x / 1.1, m.y / 5.5), 1) * 0.65 + n(vec2(m.x / 0.55, m.y / 2.4) + 0.37, 0) * 0.35;
}

// espuma riscada: fios finos e compridos no sentido da correnteza
float fios(vec2 m) {
	return smoothstep(0.55, 0.85, n(vec2(m.x / 0.18, m.y / 2.2), 1));
}

void fragment() {
	vec2 m = vec2(UV.x * largura, UV.y * metros_por_v);
	float borda = abs(UV.x * 2.0 - 1.0);              // 0 no meio, 1 na margem
	float fundura = 1.0 - smoothstep(0.15, 0.95, borda);
	float parada = 1.0 - gelo;
	// perfil de velocidade: rápido no meio, devagar na beira
	float vel = velocidade * (0.25 + 0.75 * (1.0 - borda * borda)) * parada;

	// flowmap em dois tempos: cada um anda um pedaço e volta, misturados
	float f0 = fract(TIME / CICLO);
	float f1 = fract(TIME / CICLO + 0.5);
	float peso = abs(f0 * 2.0 - 1.0);                  // 0 quando f0 está no meio
	vec2 d0 = vec2(0.0, -vel * f0 * CICLO);
	vec2 d1 = vec2(0.0, -vel * f1 * CICLO) + vec2(0.21, 1.37);

	// ---- relevo das ondinhas (normal) pelas diferenças da altura
	float e = 0.06;
	vec2 g0 = vec2(ondas(m + d0 + vec2(e, 0.0)) - ondas(m + d0 - vec2(e, 0.0)),
	               ondas(m + d0 + vec2(0.0, e)) - ondas(m + d0 - vec2(0.0, e)));
	vec2 g1 = vec2(ondas(m + d1 + vec2(e, 0.0)) - ondas(m + d1 - vec2(e, 0.0)),
	               ondas(m + d1 + vec2(0.0, e)) - ondas(m + d1 - vec2(0.0, e)));
	vec2 g = mix(g0, g1, peso) / (2.0 * e);
	// mais forte no meio (correnteza) e mais calma na beira
	g *= (0.35 + 0.65 * fundura) * (1.0 - gelo * 0.85);
	// o arroio corre ao longo de y: o relevo atravessado (x) pesa mais, cristas compridas
	vec3 nm = normalize(vec3(-g.x * 0.55, -g.y * 0.25, 1.0));

	// ---- cor: fundo no meio, raso esverdeado na beira, manchas lentas
	float mancha = n(m / 9.0 + vec2(0.0, -TIME * 0.04 * parada), 0);
	vec3 cor = mix(raso, meio, smoothstep(0.0, 0.45, fundura));
	cor = mix(cor, fundo, smoothstep(0.45, 1.0, fundura) * (0.75 + 0.25 * mancha));
	// riscos claros da correnteza, no meio
	float risco = mix(fios(m * vec2(1.0, 0.6) + d0), fios(m * vec2(1.0, 0.6) + d1), peso);
	cor = mix(cor, raso * 1.15, risco * fundura * 0.3);

	// ---- espuma na margem: franja recortada que desce junto, e fios soltos
	float fr = mix(n((m + d0 * 0.6) / vec2(0.6, 1.6), 0), n((m + d1 * 0.6) / vec2(0.6, 1.6), 0), peso);
	float franja = smoothstep(0.8, 0.97, borda + (fr - 0.5) * 0.2);
	float soltos = mix(fios(m + d0 * 0.7), fios(m + d1 * 0.7), peso) * smoothstep(0.55, 0.85, borda);
	float esp = franja * 0.85 + soltos * 0.45;

	// ---- pedras e pilares: espuma em volta e esteira rio abaixo (+y)
	float rastro = 0.0;
	for (int i = 0; i < n_pedras; i++) {
		vec4 pd = pedras[i];
		vec2 c = vec2(pd.x * largura, pd.y * metros_por_v);
		vec2 q = m - c;
		float r = pd.z;
		float dist = length(q);
		// colar de espuma batendo na pedra (mais forte do lado de cima)
		float colar = smoothstep(r + 0.22, r + 0.02, dist) * (q.y < 0.0 ? 1.0 : 0.6);
		// esteira: some com a distância e abre um pouco rio abaixo
		float abre = r * (1.5 + max(q.y, 0.0) * 0.45);
		float est = smoothstep(-r * 0.3, r * 0.4, q.y) * exp(-max(q.y, 0.0) / (r * 9.0 + 0.8)) * smoothstep(abre * 1.15, abre * 0.25, abs(q.x));
		// dois rastros nas bordas da esteira (a água se separa em volta da pedra)
		float bordas = smoothstep(abre * 0.35, abre * 0.8, abs(q.x));
		float riscos_est = mix(fios(vec2(q.x * 1.6, q.y) + d0 * 1.2), fios(vec2(q.x * 1.6, q.y) + d1 * 1.2), peso);
		rastro = max(rastro, max(colar * (0.65 + 0.35 * riscos_est), est * (0.45 + 0.4 * bordas + 0.6 * riscos_est)));
	}
	esp = clamp(max(esp, rastro), 0.0, 1.0) * (1.0 - gelo);
	cor = mix(cor, espuma, esp);

	// ---- gelo: azul claro, placas com rachaduras finas e geada esbranquiçada
	vec3 c_gelo = mix(vec3(0.42, 0.60, 0.70), vec3(0.56, 0.71, 0.79), n(m / 3.0, 0));
	float rach = 1.0 - smoothstep(0.0, 0.025, abs(n(m / 1.4, 1) - 0.5));
	rach = max(rach, 1.0 - smoothstep(0.0, 0.02, abs(n(m / 0.6 + 3.1, 2) - 0.5)) * 0.6);
	c_gelo = mix(c_gelo, vec3(0.80, 0.86, 0.90), rach * 0.6);
	float geada = smoothstep(0.55, 0.85, n(m / 1.2, 3) * 0.7 + borda * 0.5);
	c_gelo = mix(c_gelo, vec3(0.74, 0.80, 0.85), geada * 0.5);
	cor = mix(cor, c_gelo, gelo);

	ALBEDO = cor;
	ROUGHNESS = mix(mix(0.07, 0.4, esp), 0.18, gelo);
	SPECULAR = mix(0.65, 0.5, gelo);
	METALLIC = 0.0;
	NORMAL_MAP = mix(nm, vec3(0.0, 0.0, 1.0), esp * 0.6) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// beira rasa um pouco transparente: aparece o barranco embaixo
	ALPHA = clamp(mix(mix(0.62, 0.97, smoothstep(0.0, 0.5, fundura)) + esp * 0.4, 1.0, gelo), 0.0, 1.0);
}
