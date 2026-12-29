// Água do arroio, do açude e das valas, com correnteza de verdade: tudo anda no sentido do arroio.
//
// A malha do arroio tem UV.x de uma margem à outra (0 a 1) e UV.y ao longo da
// correnteza (cerca de 0,25 por metro), então o UV já é o "mapa de fluxo".
// - ondinhas em duas direções, esticadas ao longo da correnteza (agua_ondas.png);
// - velocidade maior no meio e quase parada na beira (perfil de rio);
// - o deslocamento roda em dois tempos que se misturam (técnica de flowmap),
//   para a diferença de velocidade entre meio e beira não rasgar a textura;
// - o fundo aparece no raso, entortado pela onda, e some com a fundura: primeiro o vermelho;
// - espuma fina e quebrada só onde a água bate: pedra, pilar da ponte (main.gd passa as
//   posições em "pedras": u, v, raio em metros) e um ou outro pedaço de margem;
// - gelo = 1 congela: a água para e vira gelo de verdade: placas (Voronoi) com
//   rachaduras claras, partes transparentes e escuras (a água funda embaixo),
//   partes leitosas, bolhas de ar presas, geada na beira e por cima.
//   No Sul só o açude (água parada) pega lâmina de gelo, nas manhãs de geada forte.
// Cores frias da prancha de tom (a água é o único frio do conceito), puxadas para o verde do pampa.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

#define NIVEL 2

#include "res://assets/shaders/agua_comum.gdshaderinc"

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 fundo : source_color = vec3(0.110, 0.290, 0.300);   // #1C4A4D
uniform vec3 meio : source_color = vec3(0.185, 0.390, 0.375);    // #2F6360
uniform vec3 raso : source_color = vec3(0.350, 0.480, 0.380);    // #597A61
uniform vec3 espuma : source_color = vec3(0.886, 0.925, 0.910);
uniform vec3 absorve = vec3(2.7, 1.05, 1.45);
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

// inclinação das ondinhas (x atravessa o arroio, y desce com ele): uma camada comprida e uma miúda, cruzada
vec2 relevo(vec2 m) {
	vec2 a = onda(m / vec2(2.1, 4.4));
	vec2 b = onda(vec2(m.y * 0.6 + m.x, m.y - m.x * 0.6) / vec2(1.7, 1.9) + 0.37);
	return a * vec2(1.0, 0.55) + vec2(b.x - b.y * 0.6, b.x * 0.6 + b.y) * 0.45;
}

// espuma riscada: fios finos e compridos no sentido da correnteza
float fios(vec2 m) {
	return smoothstep(0.52, 0.80, n(vec2(m.x / 0.9, m.y / 5.0), 3) * 0.6 + n(vec2(m.x / 1.7, m.y / 7.0), 2) * 0.4);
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
	float na_beira = largura * 0.5 * (1.0 - borda);   // metros até a margem
	if (elipse.z > 0.0) {
		borda = clamp(length((mundo.xz - elipse.xy) / elipse.zw), 0.0, 1.0);
		na_beira = (1.0 - borda) * elipse.w;
	}
	float larg_rasa = min(0.95, largura * 0.45);
	float fundura = smoothstep(0.0, larg_rasa, na_beira);
	float parada = 1.0 - gelo;
	// perfil de velocidade: rápido no meio, devagar na beira
	float vel = velocidade * (0.25 + 0.75 * (1.0 - borda * borda)) * parada;
	float calma = smoothstep(0.6, 0.05, velocidade);   // 1 no açude: ondas largas e baixas

	// flowmap em dois tempos: cada um anda um pedaço e volta, misturados
	float f0 = fract(TIME / CICLO);
	float f1 = fract(TIME / CICLO + 0.5);
	float peso = abs(f0 * 2.0 - 1.0);                  // 0 quando f0 está no meio
	vec2 d0 = vec2(0.0, -vel * f0 * CICLO);
	vec2 d1 = vec2(0.0, -vel * f1 * CICLO) + vec2(0.21, 1.37);

	// ---- ondinhas. No açude a brisa as empurra devagar; no arroio quem manda é a correnteza
	vec2 brisa = vec2(0.10, 0.05) * TIME * parada;
	vec2 g;
#if NIVEL == 0
	g = relevo(m * mix(1.0, 0.62, calma) - vec2(0.0, vel * TIME * 0.3) + brisa) * 0.75;
#else
	vec2 me = m * mix(1.0, 0.62, calma) + brisa;
	g = mix(relevo(me + d0), relevo(me + d1), peso);
#endif
	// mais forte no meio (correnteza) e mais calma na beira
	g *= mix(0.38 * (0.35 + 0.65 * fundura), 0.15, calma) * (1.0 - gelo * 0.85);

	// ---- cor: a turva do fundo com manchas lentas e largas
	float mancha = n(m / vec2(7.0, 15.0) + vec2(0.0, -TIME * 0.02 * parada), 0);
	vec3 cor = mix(raso, meio, smoothstep(0.0, 0.5, fundura));
	cor = mix(cor, fundo, smoothstep(0.35, 1.0, fundura) * smoothstep(0.25, 0.75, mancha + 0.12));

	// ---- espuma: só onde a água bate. Na margem, uma linha fina em um pedaço ou outro
	float corre = 1.0 - calma;
	float risc = 0.0;
	float roe = 0.5;
#if NIVEL >= 1
	risc = mix(fios(m * vec2(1.0, 0.6) + d0), fios(m * vec2(1.0, 0.6) + d1), peso);
	roe = mix(n((m + d0 * 0.7) / vec2(1.1, 2.0), 2), n((m + d1 * 0.7) / vec2(1.1, 2.0), 2), peso);
#else
	roe = n(m / vec2(1.1, 2.0) - vec2(0.0, vel * TIME * 0.25), 2);
#endif
	float onde = smoothstep(0.50, 0.66, n(vec2(UV.x * 0.4 + 0.1, m.y / 23.0), 2));
	float linha = smoothstep(0.045, 0.0, abs(na_beira - 0.10 - (roe - 0.5) * 0.22)) * smoothstep(0.40, 0.60, roe);
	float esp = linha * onde * 0.55 * corre * step(1.0, largura);
	// riscos claros da correnteza, no meio
	cor = mix(cor, raso, risc * fundura * 0.28 * corre);

	// ---- pedras e pilares: colar fino do lado de cima e esteira rio abaixo (+y)
	for (int i = 0; i < n_pedras; i++) {
		vec4 pd = pedras[i];
		vec2 q = m - vec2(pd.x * largura, pd.y * metros_por_v);
		float r = pd.z;
		if (abs(q.x) > r * 3.0 + 0.4 || q.y < -r - 0.4 || q.y > r * 9.0 + 1.0) { continue; }
		float dist = length(q) + (roe - 0.5) * 0.16;
		float colar = smoothstep(r + 0.07, r + 0.01, dist) * smoothstep(r - 0.12, r - 0.03, dist) * smoothstep(r * 0.7, -r * 0.7, q.y) * smoothstep(0.36, 0.56, roe);
		// esteira: some com a distância, abre rio abaixo e só as duas bordas espumam
		float abre = r * 0.9 + max(q.y, 0.0) * 0.22;
		float vai = smoothstep(-r * 0.2, r * 0.5, q.y) * exp(-max(q.y, 0.0) / (r * 3.5 + 0.35));
		float bordas = smoothstep(0.10, 0.0, abs(abs(q.x) - abre));
		float miolo = smoothstep(abre, abre * 0.3, abs(q.x));
		esp = max(esp, max(colar, vai * (bordas * 0.55 * smoothstep(0.35, 0.6, roe) + miolo * risc * 0.7)));
		// a água franze em volta da pedra
		g += q / (dist + 0.05) * sin(dist * 26.0 - TIME * 5.0) * exp(-abs(dist - r) * 7.0) * 0.10 * parada;
	}
	esp = clamp(esp, 0.0, 1.0) * (1.0 - gelo);

	// inclinação do UV para o mundo (o arroio faz curva, a vala vai para qualquer lado)
	vec2 px = dFdx(mundo.xz); vec2 py = dFdy(mundo.xz);
	vec2 mx = dFdx(m); vec2 my = dFdy(m);
	float det = px.x * py.y - px.y * py.x;
	vec2 dg = vec2(dot(g, mx), dot(g, my));
	g = vec2(dg.x * py.y - dg.y * px.y, dg.y * px.x - dg.x * py.x) / (abs(det) < 1e-9 ? 1e-9 : det);

	// ---- gelo de verdade
	float nv = 0.0;          // geada por cima (0 a 1)
	if (gelo > 0.0) {
		vec2 mg = mundo.xz;                           // metros no mundo: igual no arroio e no açude
		float funda_g = 1.0 - smoothstep(0.15, 0.95, borda);
		// placas grandes, um pouco tortas pelo ruído
		vec2 tort = vec2(n(mg / 5.0, 0), n(mg / 5.0 + 0.5, 1)) - 0.5;
		vec3 pl = placas(mg / 1.35 + tort * 0.9);
		vec3 pl2 = placas(mg / 0.42 + 5.0 + tort * 0.6);
		// gelo limpo deixa ver a água funda (escuro, frio); gelo leitoso é azulado
		vec3 limpo = mix(vec3(0.10, 0.21, 0.27), vec3(0.20, 0.34, 0.38), 1.0 - funda_g);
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
		float hx = placas((mg + vec2(e2, 0.0)) / 1.35 + tort * 0.9).x;
		float hz = placas((mg + vec2(0.0, e2)) / 1.35 + tort * 0.9).x;
		vec2 gg = vec2(hx - pl.x, hz - pl.x) / e2 * (1.0 - smoothstep(0.0, 0.08, pl.x)) * 0.6;
		gg += (vec2(n(mg / 0.5 + 0.1, 3), n(mg / 0.5 + 0.6, 3)) - 0.5) * nv * 0.8;
		g = mix(g, gg, gelo);
		cor = mix(cor, tom(c_gelo), gelo);
	}

	Agua a;
	a.corpo = cor;
	a.absorve = absorve;
	// o leito do arroio fica a 0,33 m da lâmina; o meio (e a vala) conta como mais fundo, para a cor fechar
	a.prof = clamp(largura * 0.25, 0.32, 0.52) * fundura * (0.85 + 0.3 * mancha);
	a.inclina = g;
	a.espuma = esp;
	a.cor_espuma = espuma;
	a.cau = 1.0;
	a.opaca = gelo;
	a.some = smoothstep(0.10, 0.0, na_beira / min(1.0, largura)) * (1.0 - gelo);
	a.refrata = 2.6;

#include "res://assets/shaders/agua_luz.gdshaderinc"

	ROUGHNESS = mix(ROUGHNESS, mix(0.05, 0.75, nv), gelo);
	SPECULAR = mix(SPECULAR, mix(0.6, 0.3, nv), gelo);
}
