// Chão dos lugares de fora do sítio (Vila, CTG, Mata, Lagoa, Missões): mesmo desenho do
// terreno.gdshader (grama, trilha, terra batida), com calçamento de pedra e areia no lugar da
// lavoura. O relevo já vem na malha (lugares.gd). A máscara sai de sitio/lugares.py:
//   R = trilhas   G = calçamento   B = terra batida / areia   A = água (sobe para o fundo)
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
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
// detalhe de perto (ferramentas/texturas_chao.py): folhas de grama e pedrisco/torrões
uniform sampler2D grama_det : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_det : filter_linear_mipmap, repeat_enable;
uniform float forca_detalhe = 0.85;

// grama
uniform vec3 grama_quente : source_color = vec3(0.588, 0.686, 0.243);   // #96AF3E
uniform vec3 grama : source_color = vec3(0.498, 0.596, 0.192);          // #7F9831
uniform vec3 grama_fechada : source_color = vec3(0.388, 0.482, 0.173);  // #637B2C
// terra
uniform vec3 terra_centro : source_color = vec3(0.820, 0.690, 0.478);   // #D1B07A
uniform vec3 terra_borda : source_color = vec3(0.682, 0.541, 0.290);    // #AE8A4A
uniform vec3 terra_umida : source_color = vec3(0.494, 0.365, 0.227);    // #7E5D3A
uniform vec3 batida : source_color = vec3(0.718, 0.659, 0.427);         // #B7A86D
uniform vec3 barranco : source_color = vec3(0.651, 0.486, 0.282);       // #A67C48

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 sorteio(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Pedras em fiada: x = distância até a junta (m), yz = sorteio da pedra. torto: quanto cada uma foge da linha
vec3 pedras(vec2 p, vec2 tam, float torto) {
	vec2 q = p / tam;
	float fila = floor(q.y);
	q.x += 0.5 * mod(fila, 2.0) + (sorteio(vec2(fila, 3.0)).x - 0.5) * torto;
	vec2 c = vec2(floor(q.x), fila);
	vec2 f = fract(q) - 0.5;
	vec2 s = sorteio(c);
	vec2 d = (0.5 - abs(f) - (sorteio(c + 9.1) * 0.06) * torto) * tam;
	float r = 0.03;                                   // quina arredondada
	vec2 m = max(vec2(r) - d, vec2(0.0));
	return vec3(min(min(d.x, d.y), r) - length(m) + (d.x > r && d.y > r ? min(d.x, d.y) - r : 0.0), s);
}

float altura(vec2 p) {
	return texture(ruido, p / 2.6).b * 0.6 + texture(ruido, p / 0.9).a * 0.4;
}

void fragment() {
	vec2 p = wpos.xz - origem;
	vec4 m = texture(mascara, p / tamanho);
	float n_grande = texture(ruido, p / 46.0).r;
	float n_medio = texture(ruido, p / 11.0).g;
	float n_fino = texture(ruido, p / 2.6).b;
	float n_grao = texture(ruido, p / 0.9).a;

	// ---- detalhe de perto: duas escalas giradas, para a repetição não aparecer
	vec2 pr = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec4 gd = texture(grama_det, p / 1.5);
	vec4 gd2 = texture(grama_det, pr / 0.85 + 0.37);
	vec4 td = texture(terra_det, p / 1.2);
	vec4 td2 = texture(terra_det, pr / 2.3 + 0.61);
	float g_lum = mix(1.0, mix(gd.r, gd2.r, 0.35) * 2.0, forca_detalhe);
	float g_tom = mix(gd.g, gd2.g, 0.35);
	float t_lum = mix(1.0, mix(td.r, td2.r, 0.3) * 2.0, forca_detalhe);
	float t_pedra = max(td.g, td2.g * 0.7);

	// ---- grama: manchas grandes quentes e fechadas, mais um grão miúdo
	vec3 areia_c = vec3(0.86, 0.77, 0.58);
	vec3 tinta_t = mix(vec3(1.0), vec3(1.12, 0.74, 0.60), vermelha);
	float manchas = smoothstep(0.25, 0.75, n_grande * 0.6 + n_medio * 0.4);
	vec3 cor = mix(grama_fechada * 0.92, grama, smoothstep(0.0, 0.55, manchas));
	cor = mix(cor, grama_quente, smoothstep(0.6, 1.0, manchas) * 0.85);
	cor *= 0.9 + 0.16 * n_fino;
	// faixas grandes de tom (mais seco e dourado x mais viçoso), e sombras de copa em manchas
	cor *= mix(vec3(0.84, 0.92, 0.72), vec3(1.14, 1.08, 0.88), smoothstep(0.28, 0.72, n_grande));
	cor *= 1.0 - 0.18 * smoothstep(0.55, 0.85, n_medio) * (1.0 - smoothstep(0.35, 0.7, n_fino));
	cor *= 0.96 + 0.08 * step(0.72, n_grao);
	// folhas: claras em pé, sombra entre elas; umas amareladas, outras azuladas
	// mata: folhas secas e sombra entre as árvores
	cor = mix(cor, mix(vec3(0.30, 0.24, 0.13), vec3(0.27, 0.36, 0.13), smoothstep(0.3, 0.7, n_medio)), mata * (0.35 + 0.35 * smoothstep(0.45, 0.7, n_fino)));
	cor *= g_lum * mix(vec3(1.07, 1.03, 0.82), vec3(0.9, 1.0, 1.05), g_tom);

	// ---- terra batida (pátios, currais, porteiras, pé das cercas): em retalhos
	float des = m.b + (n_medio - 0.5) * 0.45 + (n_grao - 0.5) * 0.18;
	float d_mix = smoothstep(0.32, 0.55, des);
	vec3 c_batida = mix(terra_borda, batida, n_fino * 0.7) * (0.88 + 0.12 * n_grao) * t_lum;
	c_batida = mix(c_batida, vec3(0.70, 0.66, 0.58) * t_lum, t_pedra * 0.5);
	c_batida = mix(c_batida * tinta_t, areia_c * (0.92 + 0.1 * n_fino) * mix(1.0, t_lum, 0.45), areia);
	float retalho = smoothstep(0.3, 0.6, n_fino * 0.7 + n_grao * 0.3 + m.b * 0.35);
	cor = mix(cor, c_batida, d_mix * mix(mix(0.35, 0.8, retalho), 1.0, areia));

	// ---- barranco do arroio (a água cobre o leito)
	float ba = smoothstep(0.15, 0.45, m.a + (n_fino - 0.5) * 0.3);
	vec3 c_barr = mix(barranco, terra_umida, smoothstep(0.55, 0.9, m.a)) * t_lum;
	c_barr = mix(c_barr, vec3(0.55, 0.52, 0.47) * t_lum, t_pedra * 0.45);
	c_barr = mix(c_barr, mix(areia_c, vec3(0.55, 0.50, 0.36), smoothstep(0.2, 0.6, m.a)) * mix(1.0, t_lum, 0.4), areia);
	cor = mix(cor, c_barr, ba);

	// ---- trilhas: borda roída pelo ruído, borda úmida e centro claro
	float t = m.r + (n_fino - 0.5) * 0.2 + (n_medio - 0.5) * 0.12 + (n_grao - 0.5) * 0.09;
	float trilha = smoothstep(0.47, 0.525, t);
	float centro = smoothstep(0.52, 0.8, t);
	vec3 c_terra = mix(terra_borda, terra_centro, centro);
	c_terra = mix(terra_umida, c_terra, smoothstep(0.49, 0.56, t) * 0.75 + 0.25);
	c_terra *= (0.93 + 0.12 * n_fino) * t_lum;
	c_terra = mix(c_terra, vec3(0.74, 0.70, 0.62) * t_lum, t_pedra * 0.55);
	// pedrisco claro e escuro
	c_terra = mix(c_terra, terra_centro * 1.08, step(0.86, n_grao) * 0.5);
	c_terra = mix(c_terra, terra_umida, step(n_grao, 0.1) * 0.35);
	c_terra *= tinta_t;
	c_terra = mix(c_terra, areia_c * (0.86 + 0.12 * n_fino) * t_lum, areia * 0.55);
	cor = mix(cor, c_terra, trilha);

	// ---- calçamento: paralelepípedo nas ruas, lajota grande na praça, com grama nas juntas
	float g = m.g + (n_fino - 0.5) * 0.16 + (n_grao - 0.5) * 0.08;
	float calc = smoothstep(0.44, 0.52, g);
	float h_calc = 0.0;
	vec2 gp = vec2(0.0);
	if (calc > 0.0) {
		float na_praca = step(praca.x, p.x) * step(p.x, praca.z) * step(praca.y, p.y) * step(p.y, praca.w);
		vec2 tam = mix(vec2(0.34, 0.22), vec2(0.8, 0.8), na_praca);
		float torto = mix(1.0, 0.12, na_praca);
		vec3 pd = pedras(p, tam, torto);
		float ep = 0.012;
		h_calc = smoothstep(0.0, 0.05, pd.x);
		gp = vec2(smoothstep(0.0, 0.05, pedras(p + vec2(ep, 0.0), tam, torto).x), smoothstep(0.0, 0.05, pedras(p + vec2(0.0, ep), tam, torto).x)) - h_calc;
		vec3 c_par = mix(vec3(0.44, 0.42, 0.40), vec3(0.62, 0.59, 0.54), pd.y);
		c_par = mix(c_par, vec3(0.56, 0.45, 0.37), step(0.82, pd.z) * 0.6);
		// praça: xadrez discreto de lajota clara e rosada
		vec3 c_laj = mix(vec3(0.76, 0.70, 0.60), vec3(0.67, 0.53, 0.44), step(0.5, fract((floor(p.x / 0.8 + 0.25) + floor(p.y / 0.8)) * 0.5)) * 0.55) * (0.94 + 0.1 * pd.y);
		// mosaico da praça: borda escura em volta, anel de pedra com estrela de oito pontas ao redor do chafariz
		vec2 rel = p - fonte;
		float rd = length(rel);
		float ang = atan(rel.y, rel.x);
		float estrela = abs(sin(ang * 4.0 + 0.4));
		float anel = smoothstep(0.3, 0.2, abs(rd - 4.4)) + smoothstep(0.14, 0.08, abs(rd - 5.2));
		float miolo = smoothstep(4.3, 4.0, rd) * smoothstep(2.2, 2.6, rd) * step(rd * 0.18, estrela * 1.0 + 0.0);
		float borda = 1.0 - smoothstep(0.0, 0.1, min(min(p.x - praca.x, praca.z - p.x), min(p.y - praca.y, praca.w - p.y)) - 0.55);
		vec3 c_mos = vec3(0.50, 0.37, 0.30);
		c_laj = mix(c_laj, vec3(0.86, 0.80, 0.68), miolo * 1.0);
		c_laj = mix(c_laj, c_mos, clamp(anel + borda * 0.8, 0.0, 1.0) * 0.9);
		c_laj *= 0.93 + 0.1 * sorteio(floor(p / 0.8)).x;
		vec3 c_ped = mix(c_par, c_laj, na_praca) * (0.9 + 0.14 * n_fino) * mix(1.0, t_lum, 0.5);
		vec3 junta = mix(vec3(0.33, 0.28, 0.21), grama_fechada * 0.9, smoothstep(0.5, 0.72, n_medio * 0.5 + n_fino * 0.5));
		c_ped = mix(junta, c_ped, smoothstep(-0.002, 0.014, pd.x));
		// meio-fio: beirada mais clara
		c_ped = mix(c_ped, vec3(0.72, 0.69, 0.63) * (0.9 + 0.12 * n_grao), (1.0 - smoothstep(0.52, 0.64, m.g)) * 0.75);
		cor = mix(cor, c_ped, calc);
	}

	// ---- geada: cristais brancos azulados nas pontas das folhas. Some aos poucos,
	// em manchas (as últimas a sumir ficam nas baixadas do ruído); pega menos na
	// trilha pisada e na terra arada, quase nada no barranco úmido.
	float onde = (1.0 - trilha * 0.55 * centro) * (1.0 - calc * 0.5) * (1.0 - ba * 0.6) * (1.0 - d_mix * 0.35);
	float limiar = mix(n_medio, n_fino, 0.35);
	float n_geada = smoothstep(limiar - 0.32, limiar + 0.08, geada * 1.1) * onde * clamp(geada * 8.0, 0.0, 1.0);
	float pontas = mix(0.5 + 0.6 * mix(gd.b, gd2.b, 0.35), 0.6 + 0.5 * td.b, max(trilha, calc));
	vec3 c_geada = vec3(0.80, 0.86, 0.93) * (0.94 + 0.08 * n_grao);
	cor = mix(cor, c_geada, clamp(n_geada * pontas, 0.0, 0.86));
	// brilhinhos dos cristais
	vec2 cel = floor(p * 48.0);
	float brilho = step(0.992, fract(sin(dot(cel, vec2(12.9898, 78.233))) * 43758.5453)) * n_geada;
	cor += vec3(0.22, 0.24, 0.26) * brilho;

	// sombras de nuvem passando devagar sobre o chão
	float nuv = texture(ruido, wpos.xz / 70.0 + vec2(TIME * 0.006, TIME * 0.003)).r * 0.6 + texture(ruido, wpos.xz / 31.0 - vec2(TIME * 0.004, 0.0)).g * 0.4;
	cor *= 1.0 - 0.2 * smoothstep(0.45, 0.68, nuv) + 0.05 * (1.0 - smoothstep(0.3, 0.45, nuv));
	ALBEDO = cor;
	ROUGHNESS = mix(0.97, 0.62, n_geada);
	SPECULAR = mix(0.25, 0.5, n_geada);

	// ---- micro-relevo: normal a partir do ruído (mais forte na terra e no sulco)
	float e = 0.06;
	float h0 = altura(p);
	float hx = altura(p + vec2(e, 0.0));
	float hz = altura(p + vec2(0.0, e));
	float k = relevo * (0.35 + 0.65 * max(trilha, max(d_mix, ba)));
	vec3 nm = normalize(vec3(-(hx - h0) / e * k * 0.08, -(hz - h0) / e * k * 0.08, 1.0));
	// relevo do detalhe (folhas na grama, pedrinhas e torrões na terra)
	float terra_peso = clamp(max(max(trilha, d_mix * 0.8), max(ba, calc * 0.6)), 0.0, 1.0);
	float ed = 0.004;
	float gh0 = texture(grama_det, p / 1.5).b, ghx = texture(grama_det, (p + vec2(ed, 0.0)) / 1.5).b, ghz = texture(grama_det, (p + vec2(0.0, ed)) / 1.5).b;
	float th0 = td.b, thx = texture(terra_det, (p + vec2(ed, 0.0)) / 1.2).b, thz = texture(terra_det, (p + vec2(0.0, ed)) / 1.2).b;
	vec2 gdh = vec2(ghx - gh0, ghz - gh0) * 0.35;
	vec2 tdh = vec2(thx - th0, thz - th0) * 0.5;
	vec2 dh = mix(gdh, tdh, terra_peso) / ed * 0.02 * forca_detalhe * (1.0 - n_geada * 0.3);
	nm = normalize(nm + vec3(-dh.x, -dh.y, 0.0));
	nm = normalize(nm + vec3(-gp.x, -gp.y, 0.0) * calc * 0.7);
	NORMAL_MAP = normalize(nm) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
