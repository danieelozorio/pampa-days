// Água do arroio: correnteza animada, fundo mais escuro no meio e raso claro na
// beira (deixa ver o barranco embaixo), espuma na margem, riscos de correnteza e
// brilho do sol nas ondinhas. Sem textura própria: usa o mesmo ruído do terreno.
// A malha do arroio tem UV.x de uma margem à outra (0 a 1) e UV.y ao longo da
// correnteza (cerca de 0,25 por metro).
// gelo = 1 congela: a água para, fica azul-clara, com rachaduras e geada.
// Cores frias da prancha de tom (a água é o único frio do conceito).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 fundo : source_color = vec3(0.180, 0.392, 0.478);   // #2E647A
uniform vec3 meio : source_color = vec3(0.271, 0.502, 0.584);    // #458095 (a cor antiga)
uniform vec3 raso : source_color = vec3(0.412, 0.616, 0.596);    // #699D98 (esverdeado na beira)
uniform vec3 espuma : source_color = vec3(0.886, 0.925, 0.910);
uniform float largura = 2.4;        // metros de uma margem à outra
uniform float metros_por_v = 3.97;  // metros por 1 de UV.y
uniform float velocidade = 0.55;    // m/s
uniform float gelo = 0.0;

float n(vec2 p, int c) {
	vec4 t = texture(ruido, p);
	return c == 0 ? t.r : (c == 1 ? t.g : (c == 2 ? t.b : t.a));
}

void fragment() {
	// coordenadas em metros: x atravessa, y desce o arroio
	vec2 m = vec2(UV.x * largura, UV.y * metros_por_v);
	float t = TIME * velocidade * (1.0 - gelo);
	float borda = abs(UV.x * 2.0 - 1.0);          // 0 no meio, 1 na margem
	float fundura = 1.0 - smoothstep(0.15, 0.95, borda);

	// ondinhas: duas camadas que andam em velocidades diferentes (normal do relevo)
	vec2 p1 = m / 7.0 + vec2(0.0, -t * 0.6);
	vec2 p2 = m / 3.5 + vec2(0.31, -t * 1.05);
	float e = 0.02;
	float h1 = n(p1, 1), h1x = n(p1 + vec2(e, 0.0), 1), h1y = n(p1 + vec2(0.0, e), 1);
	float h2 = n(p2, 0), h2x = n(p2 + vec2(e, 0.0), 0), h2y = n(p2 + vec2(0.0, e), 0);
	vec2 inc = vec2(h1x - h1, h1y - h1) * 1.3 + vec2(h2x - h2, h2y - h2) * 0.8;
	inc *= (0.6 + 0.4 * fundura) * (1.0 - gelo * 0.85);
	vec3 nm = normalize(vec3(-inc.x * 6.0, -inc.y * 6.0, 1.0));

	// cor: fundo escuro no meio, raso claro e esverdeado na beira, manchas lentas
	float mancha = n(m / 9.0 + vec2(0.0, -t * 0.05), 0);
	vec3 cor = mix(raso, meio, smoothstep(0.0, 0.45, fundura));
	cor = mix(cor, fundo, smoothstep(0.45, 1.0, fundura) * (0.75 + 0.25 * mancha));
	// riscos da correnteza: ruído esticado ao longo do arroio
	float risco = n(vec2(m.x / 0.35, m.y / 4.0 - t * 0.28), 1);
	risco = smoothstep(0.62, 0.8, risco) * fundura;
	cor = mix(cor, raso * 1.12, risco * 0.25);
	// espuma na margem: franja recortada pelo ruído, que anda com a água
	float f_r = n(m / 0.9 + vec2(0.0, -t * 0.8), 0) * 0.6 + n(m / 0.35 + vec2(0.0, -t * 1.2), 3) * 0.4;
	float franja = smoothstep(0.78, 0.97, borda + (f_r - 0.5) * 0.22);
	float pontos = step(0.7, n(m / 0.22 + vec2(0.0, -t * 1.3), 2)) * smoothstep(0.6, 0.85, borda);
	float esp = clamp(franja * 0.85 + pontos * 0.35, 0.0, 1.0) * (1.0 - gelo);
	cor = mix(cor, espuma, esp);

	// gelo: azul claro, placas com rachaduras finas e geada esbranquiçada
	vec3 c_gelo = mix(vec3(0.42, 0.60, 0.70), vec3(0.56, 0.71, 0.79), n(m / 3.0, 0));
	float rach = 1.0 - smoothstep(0.0, 0.025, abs(n(m / 1.4, 1) - 0.5));
	rach = max(rach, 1.0 - smoothstep(0.0, 0.02, abs(n(m / 0.6 + 3.1, 2) - 0.5)) * 0.6);
	c_gelo = mix(c_gelo, vec3(0.80, 0.86, 0.90), rach * 0.6);
	float geada = smoothstep(0.55, 0.85, n(m / 1.2, 3) * 0.7 + borda * 0.5);
	c_gelo = mix(c_gelo, vec3(0.74, 0.80, 0.85), geada * 0.5);
	cor = mix(cor, c_gelo, gelo);

	ALBEDO = cor;
	ROUGHNESS = mix(mix(0.07, 0.35, esp), 0.18, gelo);
	SPECULAR = mix(0.65, 0.5, gelo);
	METALLIC = 0.0;
	NORMAL_MAP = nm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// beira rasa um pouco transparente: aparece o barranco embaixo
	ALPHA = mix(mix(0.62, 0.97, smoothstep(0.0, 0.5, fundura)) + esp * 0.3, 1.0, gelo);
	ALPHA = clamp(ALPHA, 0.0, 1.0);
}
