// Chão dos lugares de fora do sítio (Vila, CTG, Mata, Lagoa, Missões): mesmo desenho do
// terreno.gdshader (grama, trilha, terra batida), com calçamento de pedra e areia no lugar da
// lavoura. O relevo já vem na malha (lugares.gd). A máscara sai de sitio/lugares.py:
//   R = trilhas   G = calçamento   B = terra batida / areia   A = água (sobe para o fundo)
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://assets/shaders/ruido.gdshaderinc"

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 tamanho = vec2(56.0, 50.0);
uniform vec2 origem = vec2(0.0);      // canto do lugar no mundo
uniform vec4 praca = vec4(-1.0);      // retângulo (x0, z0, x1, z1) com lajota em vez de paralelepípedo
uniform vec2 fonte = vec2(-999.0);       // centro do chafariz: ganha mosaico em volta
uniform float areia = 0.0;            // 1: terra batida e barranco viram areia de praia
uniform float vermelha = 0.0;         // 1: terra vermelha das Missões
uniform float mata = 0.0;             // 1: chão de folhas da mata, mais fechado
uniform float relevo = 0.95;
// geada: 0 sem geada, 1 geada forte logo cedo (main.gd; derrete com o sol)
uniform float geada = 0.0;
// chuva: 0 seco, 1 encharcado (scripts/graficos/rugosidade.gd)
uniform float molhado = 0.0;


varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// As cores do calçamento foram escritas em sRGB: no Forward+ viram luz linear (senão a pedra sai lavada)
vec3 tom(vec3 c) { return OUTPUT_IS_SRGB ? c : pow((c + 0.055) / 1.055, vec3(2.4)); }

vec2 sorteio(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Pedras em fiada: x = distância até a junta (m), yz = sorteio da pedra; `fora` = para que lado fica a
// junta mais perto (dá a inclinação da beirada sem calcular a pedra três vezes). torto: quanto cada uma foge da linha
vec3 pedras(vec2 p, vec2 tam, float torto, out vec2 fora) {
	vec2 q = p / tam;
	float fila = floor(q.y);
	q.x += 0.5 * mod(fila, 2.0) + (sorteio(vec2(fila, 3.0)).x - 0.5) * torto;
	vec2 c = vec2(floor(q.x), fila);
	vec2 f = fract(q) - 0.5;
	vec2 s = sorteio(c);
	vec2 d = (0.5 - abs(f) - s.yx * 0.06 * torto) * tam;
	const float R = 0.03;                             // quina arredondada
	vec2 m = max(vec2(R) - d, vec2(0.0));
	fora = sign(f) * ((m.x > 0.0 && m.y > 0.0) ? normalize(m) : (d.x < d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0)));
	return vec3((m.x > 0.0 || m.y > 0.0) ? R - length(m) : min(d.x, d.y), s);
}

void fragment() {
	vec2 p = wpos.xz - origem;
	vec4 m = texture(mascara, p / tamanho);
	Ruidos r = ler_ruidos(p);

	// ---- pesos primeiro: assim cada pixel só lê o detalhe (folha ou terra) que vai mostrar
	float des = m.b + (r.b.g - 0.5) * 0.45 + (r.c.r - 0.5) * 0.2 + (r.grao - 0.5) * 0.18;
	float d_mix = smoothstep(0.30, 0.58, des);
	float ba = smoothstep(0.15, 0.45, m.a + (r.c.b - 0.5) * 0.3);
	float t = borda_trilha(m.r, r);
	float trilha = smoothstep(0.47, 0.525, t);
	float centro = smoothstep(0.52, 0.8, t);
	float calc = smoothstep(0.44, 0.52, m.g + (r.c.b - 0.5) * 0.16 + (r.c.g - 0.5) * 0.14 + (r.grao - 0.5) * 0.08);
	float terra_peso = clamp(max(max(trilha, d_mix * 0.8), max(ba, calc * 0.6)), 0.0, 1.0);

	vec4 gd = vec4(1.0, 0.5, 0.5, 0.5);
	vec4 td = vec4(1.0, 0.0, 0.5, 0.5);
	if (terra_peso < 0.99) { gd = detalhe_grama(p, r); }
	if (terra_peso > 0.01) { td = detalhe_terra(p, r); }

	vec3 areia_c = vec3(0.86, 0.77, 0.58);
	vec3 tinta_t = mix(vec3(1.0), vec3(1.12, 0.74, 0.60), vermelha);

	// ---- grama; na mata, folhas secas e sombra entre as árvores
	vec3 cor = cor_grama(r, gd);
	cor *= mix(vec3(0.86, 0.93, 0.78), vec3(1.10, 1.05, 0.90), smoothstep(0.28, 0.72, r.a.r));
	vec3 serrapilheira = mix(vec3(0.30, 0.24, 0.13), vec3(0.25, 0.32, 0.12), smoothstep(0.35, 0.65, r.b.g)) * gd.r * (0.8 + 0.4 * r.c.g);
	cor = mix(cor, serrapilheira, mata * (0.25 + 0.55 * smoothstep(0.42, 0.64, r.c.b * 0.3 + r.c.r * 0.3 + r.b.b * 0.4)));

	// ---- terra batida (pátios, currais, porteiras, pé das cercas): em retalhos
	vec3 c_batida = mix(terra_borda, batida, r.c.b * 0.7) * (0.88 + 0.12 * r.grao) * td.r;
	c_batida = mix(c_batida, terra_umida * td.r, smoothstep(0.5, 0.72, r.b.r * 0.5 + r.c.r * 0.5) * 0.4);
	c_batida = mix(c_batida, vec3(0.70, 0.66, 0.58) * td.r, td.g * 0.5);
	c_batida = mix(c_batida * tinta_t, areia_c * (0.84 + 0.10 * r.c.b + 0.14 * r.b.r) * mix(1.0, td.r, 0.45), areia);
	float retalho = smoothstep(0.3, 0.6, r.c.b * 0.7 + r.grao * 0.3 + m.b * 0.35);
	cor = mix(cor, c_batida, d_mix * mix(mix(0.35, 0.8, retalho), 1.0, areia));

	// ---- barranco do arroio (a água cobre o leito)
	vec3 c_barr = mix(barranco, terra_umida, smoothstep(0.55, 0.9, m.a)) * (0.86 + 0.28 * r.b.b) * td.r;
	c_barr = mix(c_barr, vec3(0.55, 0.52, 0.47) * td.r, td.g * 0.45);
	c_barr = mix(c_barr, mix(areia_c, vec3(0.55, 0.50, 0.36), smoothstep(0.2, 0.6, m.a)) * mix(1.0, td.r, 0.4), areia);
	cor = mix(cor, c_barr, ba);
	// faixa molhada onde a água lambe a margem
	cor *= mix(1.0, 0.72, smoothstep(0.05, 0.17, m.a) * (1.0 - smoothstep(0.22, 0.30, m.a)));

	// ---- trilhas
	vec3 c_terra = cor_trilha(t, r, td) * tinta_t;
	c_terra = mix(c_terra, areia_c * (0.72 + 0.12 * r.c.b + 0.26 * smoothstep(0.3, 0.7, r.b.r * 0.6 + r.b.b * 0.4)) * td.r, areia * 0.55);
	cor = mix(cor, c_terra, trilha);

	// ---- calçamento: paralelepípedo nas ruas, lajota grande na praça, com grama nas juntas
	vec2 inc_calc = vec2(0.0);
	float fresta = 0.0;
	if (calc > 0.0) {
		float na_praca = step(praca.x, p.x) * step(p.x, praca.z) * step(praca.y, p.y) * step(p.y, praca.w);
		vec2 tam = mix(vec2(0.34, 0.22), vec2(0.8, 0.8), na_praca);
		vec2 fora;
		vec3 pd = pedras(p, tam, mix(1.0, 0.12, na_praca), fora);
		float beira = clamp(pd.x / 0.05, 0.0, 1.0);
		inc_calc = -fora * beira * (1.0 - beira) * 1.44;   // derivada da quina arredondada
		vec3 c_par = mix(tom(vec3(0.41, 0.40, 0.39)), tom(vec3(0.63, 0.60, 0.55)), pd.y);
		c_par = mix(c_par, tom(vec3(0.56, 0.45, 0.37)), step(0.82, pd.z) * 0.6);
		c_par = mix(c_par, tom(vec3(0.38, 0.41, 0.44)), step(pd.z, 0.12) * 0.6);
		// praça: xadrez discreto de lajota clara e rosada
		vec3 c_laj = mix(tom(vec3(0.76, 0.70, 0.60)), tom(vec3(0.67, 0.53, 0.44)), step(0.5, fract((floor(p.x / 0.8 + 0.25) + floor(p.y / 0.8)) * 0.5)) * 0.55) * (0.94 + 0.1 * pd.y);
		// mosaico da praça: borda escura em volta, anel de pedra com estrela de oito pontas ao redor do chafariz
		vec2 rel = p - fonte;
		float rd = length(rel);
		float ang = atan(rel.y, rel.x);
		float estrela = abs(sin(ang * 4.0 + 0.4));
		float anel = smoothstep(0.55, 0.45, abs(rd - 4.4)) + smoothstep(0.26, 0.2, abs(rd - 5.4));
		float miolo = smoothstep(4.3, 4.0, rd) * smoothstep(2.2, 2.6, rd) * step(rd * 0.18, estrela * 1.0 + 0.0);
		float borda = 1.0 - smoothstep(0.0, 0.1, min(min(p.x - praca.x, praca.z - p.x), min(p.y - praca.y, praca.w - p.y)) - 0.55);
		vec3 c_mos = tom(vec3(0.36, 0.24, 0.18));
		c_laj = mix(c_laj, tom(vec3(0.95, 0.90, 0.78)), miolo * 1.0);
		c_laj = mix(c_laj, c_mos, clamp(anel + borda * 0.8, 0.0, 1.0) * 0.9);
		c_laj *= 0.93 + 0.1 * pd.z;
		vec3 c_ped = mix(c_par, c_laj, na_praca) * (0.9 + 0.14 * r.c.b) * mix(1.0, td.r, 0.5);
		// envelhecimento: manchas largas de tom, sujeira de terra e, na sombra das beiras, musgo.
		// A praça é varrida: pega bem menos.
		float uso = mix(1.0, 0.45, na_praca);
		c_ped *= mix(vec3(1.0), mix(vec3(0.84, 0.83, 0.82), vec3(1.16, 1.10, 1.0), smoothstep(0.3, 0.7, r.a.g * 0.5 + r.b.r * 0.5)), uso);
		float sujo = smoothstep(0.46, 0.70, r.b.g * 0.45 + r.b.b * 0.25 + r.c.r * 0.30);
		c_ped = mix(c_ped, c_ped * vec3(0.74, 0.62, 0.46), sujo * 0.7 * uso);
		float beirada = 1.0 - smoothstep(0.42, 0.85, m.g);
		float musgo = smoothstep(0.56, 0.72, r.a.b * 0.40 + r.b.b * 0.30 + r.c.g * 0.30 + beirada * 0.16);
		// junta: terra, com grama e musgo que às vezes sobem na pedra
		vec3 junta = mix(vec3(0.33, 0.28, 0.21), grama_fechada * 0.9, max(smoothstep(0.5, 0.72, r.b.g * 0.5 + r.c.b * 0.5), musgo));
		c_ped = mix(junta, c_ped, smoothstep(-0.002, 0.014 + 0.035 * musgo * uso * (0.4 + r.c.a), pd.x));
		c_ped = mix(c_ped, grama_fechada * (0.6 + 0.5 * r.c.a), musgo * 0.22 * uso);
		// meio-fio: beirada mais clara
		c_ped = mix(c_ped, vec3(0.60, 0.57, 0.52), beirada * 0.25);
		cor = mix(cor, c_ped, calc);
	}

	// ---- geada: pega menos na trilha pisada e na pedra, quase nada no barranco úmido
	float n_geada = 0.0;
	if (geada > 0.0) {
		n_geada = peso_geada(geada, (1.0 - trilha * 0.55 * centro) * (1.0 - calc * 0.5) * (1.0 - ba * 0.6) * (1.0 - d_mix * 0.35), r);
		cor = com_geada(cor, p, n_geada, mix(0.5 + 0.6 * gd.b, 0.6 + 0.5 * td.b, max(trilha, calc)), r);
	}

	// ---- molhado: terra e pedra escurecem mais que a grama; poças nas baixadas da terra e do calçamento
	float duro = calc;
	float barro_m = max(max(trilha, d_mix), ba);
	float poca = smoothstep(0.55, 0.65, 1.0 - r.b.g * 0.8 - r.c.b * 0.2) * max(trilha, duro) * smoothstep(0.45, 1.0, molhado);
	cor *= mix(1.0, mix(mix(0.90, 0.68, barro_m), 0.74, duro), molhado) * mix(1.0, 0.82, poca);
	ALBEDO = cor * luz_nuvem(wpos.xz, TIME);
	ROUGHNESS = mix(0.97, 0.62, n_geada);
	SPECULAR = mix(0.25, 0.5, max(n_geada, molhado * max(barro_m, duro)));
	ROUGHNESS = mix(ROUGHNESS, mix(mix(0.80, 0.55, barro_m), 0.48, duro), molhado);
	ROUGHNESS = mix(ROUGHNESS, 0.3, poca);

	// ---- altura: um campo só. Formas largas em metros (trilha abaixo da grama), rachadura
	// e torrão da imagem, folha e pedrisco do detalhe, quina e assento das pedras
	vec2 largo = vec2(0.0);
	if (qualidade > 1) {
		float tl = m.r + (r.c.b - 0.5) * 0.14 + (r.b.g - 0.5) * 0.14;   // a borda sem o grão
		largo = beira_trilha(mascara, p, tamanho, m.r, tl) * (1.0 - calc);
		// areia não racha; debaixo das árvores a terra não seca
		vec3 rac = rachaduras(p, r, fora_da_beira(tl) * max(d_mix, trilha * 0.6) * (1.0 - calc) * (1.0 - ba) * (1.0 - areia) * (1.0 - mata), molhado);
		largo += rac.xy;
		fresta = max(fresta, rac.z);
	}
	float k = relevo * (0.35 + 0.65 * max(trilha, max(d_mix, ba)));
	vec2 inc = largo + micro_relevo(p, r, gd.a, td.a, terra_peso, k, 0.02 * (1.0 - n_geada * 0.3)) + inc_calc * calc * 0.7;
	inc *= 1.0 - max(smoothstep(0.0, 0.4, poca), molhado * 0.4 * max(barro_m, duro));   // a água alisa o relevo
	NORMAL = normalize((VIEW_MATRIX * vec4(normal_chao((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, inc), 0.0)).xyz);
	// fresta: o fundo pega menos luz. No AO (e não na cor) sai igual nos dois renderizadores
	AO = 1.0 - clamp(fresta, 0.0, 1.0) * 0.75;
	AO_LIGHT_AFFECT = 0.8;
}
