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
// - gelo = 1 congela: a água para e vira gelo de verdade: placas (Voronoi) com
//   rachaduras claras, partes transparentes e escuras (a água funda embaixo),
//   partes leitosas, bolhas de ar presas, geada na beira e por cima.
//   No Sul só o açude (água parada) pega lâmina de gelo, nas manhãs de geada forte.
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
uniform float geada = 0.0;          // geada da manhã (0 a 1): cristais por cima do gelo
// açude: elipse (centro x, z e raios em metros) para achar a beira; z = 0 no arroio
uniform vec4 elipse = vec4(0.0);
uniform vec4 pedras[40];            // u, v, raio (m), -
uniform int n_pedras = 0;
// nível da água (m) abaixo do chão; nas bordas do mapa sobe para 0 (como o leito)
uniform float nivel = -0.45;
uniform float mapa_largura = 56.0;

const float CICLO = 1.6;            // segundos de cada tempo do flowmap

varying vec3 mundo;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mundo = w;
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

vec2 sorteio2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Voronoi: x = distância à divisa entre placas, yz = sorteio da placa
vec3 placas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 melhor = vec2(0.0);
	vec2 dono = vec2(0.0);
	float d1 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 r = c + sorteio2(i + c) * 0.85 - f;
			float d = dot(r, r);
			if (d < d1) { d1 = d; melhor = r; dono = i + c; }
		}
	}
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 r = c + sorteio2(i + c) * 0.85 - f;
			if (dot(r - melhor, r - melhor) > 0.0001)
				d2 = min(d2, dot(0.5 * (melhor + r), normalize(r - melhor)));
		}
	}
	return vec3(d2, sorteio2(dono + 7.3));
}

void fragment() {
	vec2 m = vec2(UV.x * largura, UV.y * metros_por_v);
	float borda = abs(UV.x * 2.0 - 1.0);              // 0 no meio, 1 na margem
	if (elipse.z > 0.0) {
		borda = clamp(length((mundo.xz - elipse.xy) / elipse.zw), 0.0, 1.0);
	}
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

	// ---- gelo de verdade
	float nv = 0.0;          // geada por cima (0 a 1)
	vec3 nm_gelo = vec3(0.0, 0.0, 1.0);
	if (gelo > 0.0) {
		vec2 mg = mundo.xz;                           // metros no mundo: igual no arroio e no açude
		// placas grandes, um pouco tortas pelo ruído
		vec2 tort = vec2(n(mg / 5.0, 0), n(mg / 5.0 + 0.5, 1)) - 0.5;
		vec3 pl = placas(mg / 1.35 + tort * 0.9);
		vec3 pl2 = placas(mg / 0.42 + 5.0 + tort * 0.6);
		// gelo limpo deixa ver a água funda (escuro, frio); gelo leitoso é azulado
		vec3 limpo = mix(vec3(0.10, 0.21, 0.27), vec3(0.20, 0.34, 0.38), 1.0 - fundura);
		vec3 leitoso = vec3(0.42, 0.54, 0.61);
		float leite = smoothstep(0.35, 0.95, pl.y + (n(mg / 2.3, 0) - 0.5) * 0.7);
		leite = max(leite * 0.85, smoothstep(0.55, 1.0, borda) * 0.7);
		vec3 c_gelo = mix(limpo, leitoso, leite);
		// manchas e veios dentro do gelo (água que congelou em camadas)
		float veio = smoothstep(0.45, 0.75, n(vec2(mg.x / 0.7, mg.y / 2.6) + tort, 1));
		c_gelo = mix(c_gelo, c_gelo * 1.25 + 0.03, veio * 0.35);
		// rachaduras: divisas das placas (claras, com um fio escuro no meio)
		float r1 = 1.0 - smoothstep(0.0, 0.022, pl.x);
		float r1fio = 1.0 - smoothstep(0.0, 0.006, pl.x);
		float r2 = (1.0 - smoothstep(0.0, 0.018, pl2.x)) * step(0.55, pl2.y) * (0.5 + 0.5 * leite);
		float rfina = 1.0 - smoothstep(0.0, 0.01, abs(n(mg / 1.6, 1) - 0.5));
		float rach = clamp(r1 * 0.75 + r2 * 0.45 + rfina * 0.25, 0.0, 1.0);
		// em volta da rachadura o gelo fica um pouco esbranquiçado (estilhaço)
		float halo = (1.0 - smoothstep(0.0, 0.09, pl.x)) * 0.25;
		c_gelo = mix(c_gelo, vec3(0.62, 0.72, 0.77), halo);
		c_gelo = mix(c_gelo, vec3(0.74, 0.82, 0.86), rach);
		c_gelo = mix(c_gelo, vec3(0.08, 0.15, 0.19), r1fio * 0.5);
		// bolhas de ar presas: pontinhos claros em grupos
		vec2 cb = floor(mg / 0.09);
		vec2 hb = sorteio2(cb);
		vec2 ob = fract(mg / 0.09) - 0.25 - hb * 0.5;
		float grupo = smoothstep(0.55, 0.8, n(mg / 1.1 + 2.7, 2));
		float bolha = (1.0 - smoothstep(0.08, 0.16, length(ob))) * step(0.72, hb.x) * grupo;
		c_gelo = mix(c_gelo, vec3(0.80, 0.87, 0.90), bolha * 0.8 * (1.0 - leite * 0.6));
		// geada na beira (franja recortada) e cristais em montinhos
		float fr_g = n(mg / 0.8, 3);
		float geada_b = smoothstep(0.78, 0.96, borda + (fr_g - 0.5) * 0.25);
		float monte = smoothstep(0.55, 0.8, n(mg / 2.0 + 1.3, 0) * 0.8 + fr_g * 0.3 + borda * 0.25);
		nv = clamp(max(geada_b * 0.85, geada * monte * 0.3), 0.0, 1.0);
		c_gelo = mix(c_gelo, vec3(0.80, 0.84, 0.89), nv);
		// relevo: rachaduras levantam um friso, a geada é fofa
		float e2 = 0.03;
		float h0 = placas(mg / 1.35 + tort * 0.9).x;
		float hx = placas((mg + vec2(e2, 0.0)) / 1.35 + tort * 0.9).x;
		float hz = placas((mg + vec2(0.0, e2)) / 1.35 + tort * 0.9).x;
		vec2 gg = vec2(hx - h0, hz - h0) / e2 * (1.0 - smoothstep(0.0, 0.08, h0)) * 0.6;
		gg += (vec2(n(mg / 0.5 + 0.1, 3), n(mg / 0.5 + 0.6, 3)) - 0.5) * nv * 0.8;
		nm_gelo = normalize(vec3(-gg.x, -gg.y, 1.0));
		cor = mix(cor, c_gelo, gelo);
	}

	ALBEDO = cor;
	ROUGHNESS = mix(mix(0.07, 0.4, esp), mix(0.05, 0.75, nv), gelo);
	SPECULAR = mix(0.65, mix(0.6, 0.3, nv), gelo);
	METALLIC = 0.0;
	NORMAL_MAP = mix(mix(nm, vec3(0.0, 0.0, 1.0), esp * 0.6), nm_gelo, gelo) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// beira rasa um pouco transparente: aparece o barranco embaixo
	ALPHA = clamp(mix(mix(0.62, 0.97, smoothstep(0.0, 0.5, fundura)) + esp * 0.4, 1.0, gelo), 0.0, 1.0);
}
