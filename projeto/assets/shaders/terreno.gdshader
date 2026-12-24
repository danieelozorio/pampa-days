// Chão do sítio: grama com manchas grandes de cor, trilhas de terra com borda
// irregular, terra batida sob as estruturas, lavouras e barranco do arroio.
// A máscara (terreno_mascara.png) sai do mesmo layout que gera a colisão e a
// grade de plantio (sitio/gerar.py), então o desenho nunca desalinha do jogo.
//   R = trilhas (0,5 na borda, sobe até o centro)  G = 1 canteiro arado, 0,5 lavoura com mato
//   B = desgaste / terra batida                    A = barranco do arroio
// Cores: prancha de tons do conceito (pampa-days/arte/paleta-conceito.json).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tamanho = vec2(56.0, 50.0);
uniform float estrada_z = 14.5;      // a estrada principal corre de oeste a leste nesta linha
uniform float relevo = 0.55;
// geada: 0 sem geada, 1 geada forte logo cedo (main.gd; derrete com o sol)
uniform float geada = 0.0;
// leito do arroio: o chão afunda onde a máscara marca o barranco (canal A).
// main.gd (altura_chao) repete esta conta para assentar pedras, capim e o Juca.
uniform float fundo_arroio = 0.5;   // metros abaixo do chão no meio do leito
// relevo do campo: ondulações suaves só na grama (trilhas, lavouras, terreiros e
// barranco ficam planos). main.gd (altura_chao) repete a conta.
uniform float relevo_campo = 0.14;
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
uniform vec3 solo : source_color = vec3(0.424, 0.255, 0.153);           // #6C4127
uniform vec3 solo_sulco : source_color = vec3(0.255, 0.118, 0.043);     // #411E0B
uniform vec3 mato : source_color = vec3(0.431, 0.478, 0.173);           // #6E7A2C
uniform vec3 barranco : source_color = vec3(0.651, 0.486, 0.282);       // #A67C48

varying vec3 wpos;

float afundar(vec2 p) {
	vec4 m = textureLod(mascara, p / tamanho, 0.0);
	// some nas bordas do mapa, para o chão encontrar o chão de fora no nível 0
	float borda = smoothstep(0.0, 1.2, p.x) * smoothstep(tamanho.x, tamanho.x - 1.2, p.x)
		* smoothstep(0.0, 1.2, p.y) * smoothstep(tamanho.y, tamanho.y - 1.2, p.y);
	float leito = -fundo_arroio * smoothstep(0.15, 0.8, m.a);
	// ondulação do campo, só onde é grama solta
	float livre = (1.0 - smoothstep(0.15, 0.45, m.r)) * (1.0 - smoothstep(0.1, 0.3, m.g))
		* (1.0 - smoothstep(0.1, 0.35, m.b)) * (1.0 - smoothstep(0.0, 0.2, m.a));
	float onda = (textureLod(ruido, p / 46.0, 0.0).r - 0.5) * 1.0 + (textureLod(ruido, p / 11.0, 0.0).g - 0.5) * 0.5;
	return (leito + relevo_campo * onda * livre) * borda;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = afundar(w.xz);
	VERTEX.y += h;
	// normal do barranco pela inclinação
	float e = 0.15;
	float hx = afundar(w.xz + vec2(e, 0.0)) - afundar(w.xz - vec2(e, 0.0));
	float hz = afundar(w.xz + vec2(0.0, e)) - afundar(w.xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx / (2.0 * e), 1.0, -hz / (2.0 * e)));
	wpos = w + vec3(0.0, h, 0.0);
}

float altura(vec2 p) {
	return texture(ruido, p / 2.6).b * 0.6 + texture(ruido, p / 0.9).a * 0.4;
}

void fragment() {
	vec2 p = wpos.xz;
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
	float manchas = smoothstep(0.25, 0.75, n_grande * 0.6 + n_medio * 0.4);
	vec3 cor = mix(grama_fechada * 0.92, grama, smoothstep(0.0, 0.55, manchas));
	cor = mix(cor, grama_quente, smoothstep(0.6, 1.0, manchas) * 0.85);
	cor *= 0.9 + 0.16 * n_fino;
	cor *= 0.96 + 0.08 * step(0.72, n_grao);
	// folhas: claras em pé, sombra entre elas; umas amareladas, outras azuladas
	cor *= g_lum * mix(vec3(1.07, 1.03, 0.82), vec3(0.9, 1.0, 1.05), g_tom);

	// ---- terra batida (pátios, currais, porteiras, pé das cercas): em retalhos
	float des = m.b + (n_medio - 0.5) * 0.45 + (n_grao - 0.5) * 0.18;
	float d_mix = smoothstep(0.32, 0.55, des);
	vec3 c_batida = mix(terra_borda, batida, n_fino * 0.7) * (0.88 + 0.12 * n_grao) * t_lum;
	c_batida = mix(c_batida, vec3(0.70, 0.66, 0.58) * t_lum, t_pedra * 0.5);
	float retalho = smoothstep(0.3, 0.6, n_fino * 0.7 + n_grao * 0.3 + m.b * 0.35);
	cor = mix(cor, c_batida, d_mix * mix(0.35, 0.8, retalho));

	// ---- barranco do arroio (a água cobre o leito)
	float ba = smoothstep(0.15, 0.45, m.a + (n_fino - 0.5) * 0.3);
	vec3 c_barr = mix(barranco, terra_umida, smoothstep(0.55, 0.9, m.a)) * t_lum;
	c_barr = mix(c_barr, vec3(0.55, 0.52, 0.47) * t_lum, t_pedra * 0.45);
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
	// estrada principal: dois trilhos de roda gastos e um filete de grama rala no meio
	float dz = abs(p.y - estrada_z);
	float na_estrada = step(0.8, m.r) * step(dz, 0.85);
	float trilho = 1.0 - smoothstep(0.08, 0.17, abs(dz - 0.42));
	c_terra = mix(c_terra, terra_borda * (0.9 + 0.1 * n_grao), trilho * na_estrada * 0.8);
	float filete = (1.0 - smoothstep(0.05, 0.22, dz + (n_fino - 0.5) * 0.16)) * na_estrada;
	float falhas = smoothstep(0.42, 0.7, n_medio * 0.5 + n_fino * 0.5);
	c_terra = mix(c_terra, mix(grama_fechada, grama, n_grao), filete * falhas * 0.55);
	cor = mix(cor, c_terra, trilha);

	// ---- lavouras: mato (0,5) e canteiro arado (1). Bordas retas = grade de 1 m.
	float lav = step(0.25, m.g);
	float arado = step(0.75, m.g);
	vec3 c_mato = mix(mato, grama_fechada, n_medio) * (0.92 + 0.14 * n_fino) * g_lum;
	c_mato = mix(c_mato, terra_umida, smoothstep(0.62, 0.8, n_fino) * 0.45);
	float sulco = 0.5 + 0.5 * sin(p.y * 6.2832 * 2.0);
	vec3 c_solo = mix(solo_sulco, solo, smoothstep(0.15, 0.75, sulco)) * (0.93 + 0.12 * n_grao) * mix(1.0, t_lum, 0.7);
	vec3 c_lav = mix(c_mato, c_solo, arado);
	cor = mix(cor, c_lav, lav);

	// ---- geada: cristais brancos azulados nas pontas das folhas. Some aos poucos,
	// em manchas (as últimas a sumir ficam nas baixadas do ruído); pega menos na
	// trilha pisada e na terra arada, quase nada no barranco úmido.
	float onde = (1.0 - trilha * 0.55 * centro) * (1.0 - lav * arado * 0.4) * (1.0 - ba * 0.6) * (1.0 - d_mix * 0.35);
	float limiar = mix(n_medio, n_fino, 0.35);
	float n_geada = smoothstep(limiar - 0.32, limiar + 0.08, geada * 1.1) * onde * clamp(geada * 8.0, 0.0, 1.0);
	float pontas = mix(0.5 + 0.6 * mix(gd.b, gd2.b, 0.35), 0.6 + 0.5 * td.b, max(trilha, lav * arado));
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
	float terra_peso = clamp(max(max(trilha, d_mix * 0.8), max(ba, lav * arado)), 0.0, 1.0);
	float ed = 0.004;
	float gh0 = texture(grama_det, p / 1.5).b, ghx = texture(grama_det, (p + vec2(ed, 0.0)) / 1.5).b, ghz = texture(grama_det, (p + vec2(0.0, ed)) / 1.5).b;
	float th0 = td.b, thx = texture(terra_det, (p + vec2(ed, 0.0)) / 1.2).b, thz = texture(terra_det, (p + vec2(0.0, ed)) / 1.2).b;
	vec2 gdh = vec2(ghx - gh0, ghz - gh0) * 0.35;
	vec2 tdh = vec2(thx - th0, thz - th0) * 0.5;
	vec2 dh = mix(gdh, tdh, terra_peso) / ed * 0.012 * forca_detalhe * (1.0 - n_geada * 0.3);
	nm = normalize(nm + vec3(-dh.x, -dh.y, 0.0));
	nm.y -= arado * lav * cos(p.y * 6.2832 * 2.0) * 0.35;
	NORMAL_MAP = normalize(nm) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
