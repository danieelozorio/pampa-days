// Chão do sítio: grama com manchas grandes de cor, trilhas de terra com borda
// irregular, terra batida sob as estruturas, lavouras e barranco do arroio.
// A máscara (terreno_mascara.png) sai do mesmo layout que gera a colisão e a
// grade de plantio (sitio/gerar.py), então o desenho nunca desalinha do jogo.
//   R = trilhas (0,5 na borda, sobe até o centro)  G = 1 canteiro arado, 0,5 lavoura com mato
//   B = desgaste / terra batida                    A = barranco do arroio
// Cores: prancha de tons do conceito (pampa-days/arte/paleta-conceito.json).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://assets/shaders/ruido.gdshaderinc"

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 tamanho = vec2(56.0, 50.0);
uniform float estrada_z = 14.5;      // a estrada principal corre de oeste a leste nesta linha
uniform float relevo = 0.55;
// geada: 0 sem geada, 1 geada forte logo cedo (main.gd; derrete com o sol)
uniform float geada = 0.0;
// chuva: 0 seco, 1 encharcado (scripts/graficos/rugosidade.gd)
uniform float molhado = 0.0;
// leito do arroio: o chão afunda onde a máscara marca o barranco (canal A).
// main.gd (altura_chao) repete esta conta para assentar pedras, capim e o Juca.
uniform float fundo_arroio = 0.5;   // metros abaixo do chão no meio do leito
// relevo do campo: ondulações suaves só na grama (trilhas, lavouras, terreiros e
// barranco ficam planos). main.gd (altura_chao) repete a conta.
uniform float relevo_campo = 0.14;

uniform vec3 solo : source_color = vec3(0.424, 0.255, 0.153);           // #6C4127
uniform vec3 solo_sulco : source_color = vec3(0.255, 0.118, 0.043);     // #411E0B
uniform vec3 mato : source_color = vec3(0.431, 0.478, 0.173);           // #6E7A2C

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

void fragment() {
	vec2 p = wpos.xz;
	vec4 m = texture(mascara, p / tamanho);
	Ruidos r = ler_ruidos(p);

	// ---- pesos primeiro: assim cada pixel só lê o detalhe (folha ou terra) que vai mostrar
	float des = m.b + (r.b.g - 0.5) * 0.45 + (r.c.r - 0.5) * 0.2 + (r.grao - 0.5) * 0.18;
	float d_mix = smoothstep(0.30, 0.58, des);
	float ba = smoothstep(0.15, 0.45, m.a + (r.c.b - 0.5) * 0.3);
	float t = borda_trilha(m.r, r);
	float trilha = smoothstep(0.47, 0.525, t);
	float centro = smoothstep(0.52, 0.8, t);
	// lavouras: canteiro arado (1) com borda reta = grade de 1 m; o mato (0,5) avança e recua
	// uns 40 cm sobre a grama (máscara lida fora do lugar, empurrada pelo ruído)
	float arado = step(0.75, m.g);
	vec2 empurra = (r.c.rg - 0.5) * 1.3 + (r.b.bg - 0.5) * 1.5;
	float g_mato = texture(mascara, (p + empurra) / tamanho).g;
	float g_mato2 = g_mato;
	if (qualidade > 1) {
		g_mato2 = texture(mascara, (p - empurra.yx * 0.8) / tamanho).g;
	}
	float mato_p = (min(g_mato, 0.5) + min(g_mato2, 0.5)) * (1.0 - arado);
	float farelo = step(0.75, max(g_mato, g_mato2)) * (1.0 - arado) * smoothstep(0.45, 0.6, r.c.a);
	float terra_peso = clamp(max(max(trilha, d_mix * 0.8), max(ba, arado)), 0.0, 1.0);

	vec4 gd = vec4(1.0, 0.5, 0.5, 0.5);
	vec4 td = vec4(1.0, 0.0, 0.5, 0.5);
	if (terra_peso < 0.99) { gd = detalhe_grama(p, r); }
	if (terra_peso > 0.01) { td = detalhe_terra(p, r); }

	vec3 cor = cor_grama(r, gd);

	// ---- lavoura com mato: a mesma grama, mais escura e seca, com terra aparecendo
	vec3 c_mato = mix(cor, mix(mato, grama_fechada, r.b.g) * (0.86 + 0.2 * r.c.b) * gd.r, 0.7);
	c_mato = mix(c_mato, terra_umida * gd.r, smoothstep(0.52, 0.68, r.c.r * 0.5 + r.b.b * 0.5) * 0.45);
	cor = mix(cor, c_mato, mato_p);

	// ---- terra batida (pátios, currais, porteiras, pé das cercas): em retalhos
	vec3 c_batida = mix(terra_borda, batida, r.c.b * 0.7) * (0.88 + 0.12 * r.grao) * td.r;
	c_batida = mix(c_batida, terra_umida * td.r, smoothstep(0.5, 0.72, r.b.r * 0.5 + r.c.r * 0.5) * 0.4);
	c_batida = mix(c_batida, vec3(0.70, 0.66, 0.58) * td.r, td.g * 0.5);
	float retalho = smoothstep(0.3, 0.6, r.c.b * 0.7 + r.grao * 0.3 + m.b * 0.35);
	cor = mix(cor, c_batida, d_mix * mix(0.35, 0.8, retalho));

	// ---- barranco do arroio (a água cobre o leito)
	vec3 c_barr = mix(barranco, terra_umida, smoothstep(0.55, 0.9, m.a)) * (0.86 + 0.28 * r.b.b) * td.r;
	c_barr = mix(c_barr, vec3(0.55, 0.52, 0.47) * td.r, td.g * 0.45);
	cor = mix(cor, c_barr, ba);

	// ---- trilhas; na estrada principal, dois trilhos de roda gastos e um filete de grama rala no meio
	vec3 c_terra = cor_trilha(t, r, td);
	float dz = abs(p.y - estrada_z + (r.a.a - 0.5) * 0.3);
	float na_estrada = smoothstep(0.55, 0.7, m.r) * (1.0 - smoothstep(0.7, 0.9, dz));
	float trilho = (1.0 - smoothstep(0.06, 0.2, abs(dz - 0.42))) * smoothstep(0.25, 0.6, r.b.g);
	c_terra = mix(c_terra, terra_borda * (0.82 + 0.16 * r.grao) * td.r, trilho * na_estrada * 0.5);
	float filete = (1.0 - smoothstep(0.05, 0.22, dz + (r.c.b - 0.5) * 0.16)) * na_estrada;
	float falhas = smoothstep(0.42, 0.7, r.b.g * 0.5 + r.c.b * 0.5);
	c_terra = mix(c_terra, mix(grama_fechada, grama, r.grao), filete * falhas * 0.55);
	cor = mix(cor, c_terra, trilha);

	// ---- canteiro arado: sulcos, com torrões caídos em volta
	float sulco = 0.5 + 0.5 * sin(p.y * 6.2832 * 2.0);
	vec3 c_solo = mix(solo_sulco, solo, smoothstep(0.15, 0.75, sulco)) * (0.84 + 0.22 * r.c.g + 0.10 * r.grao) * mix(1.0, td.r, 0.7);
	cor = mix(cor, c_solo, arado);
	cor = mix(cor, solo * (0.8 + 0.3 * r.grao), farelo * 0.7 * (1.0 - trilha));

	// ---- geada: pega menos na trilha pisada e na terra arada, quase nada no barranco úmido
	float n_geada = 0.0;
	if (geada > 0.0) {
		n_geada = peso_geada(geada, (1.0 - trilha * 0.55 * centro) * (1.0 - arado * 0.4) * (1.0 - ba * 0.6) * (1.0 - d_mix * 0.35), r);
		cor = com_geada(cor, p, n_geada, mix(0.5 + 0.6 * gd.b, 0.6 + 0.5 * td.b, max(trilha, arado)), r);
	}

	// ---- molhado: terra e pedra escurecem mais que a grama; poças nas baixadas da terra e do calçamento
	float duro = 0.0;
	float barro_m = max(max(trilha, d_mix), max(ba, arado));
	float poca = smoothstep(0.55, 0.65, 1.0 - r.b.g * 0.8 - r.c.b * 0.2) * max(trilha, duro) * smoothstep(0.45, 1.0, molhado);
	cor *= mix(1.0, mix(mix(0.90, 0.68, barro_m), 0.74, duro), molhado) * mix(1.0, 0.82, poca);
	ALBEDO = cor * luz_nuvem(wpos.xz, TIME);
	ROUGHNESS = mix(0.97, 0.62, n_geada);
	SPECULAR = mix(0.25, 0.5, max(n_geada, molhado * max(barro_m, duro)));
	ROUGHNESS = mix(ROUGHNESS, mix(mix(0.80, 0.55, barro_m), 0.48, duro), molhado);
	ROUGHNESS = mix(ROUGHNESS, 0.3, poca);

	// ---- altura: um campo só. Formas largas em metros (trilha abaixo da grama, trilho de
	// roda fundo, filete do meio alto), rachadura e torrão da imagem, folha e pedrisco do detalhe, sulcos do canteiro
	float fresta = 0.0;
	vec2 largo = vec2(0.0);
	if (qualidade > 1) {
		float tl = m.r + (r.c.b - 0.5) * 0.14 + (r.b.g - 0.5) * 0.14;   // a borda sem o grão
		largo = beira_trilha(mascara, p, tamanho, m.r, tl) * (1.0 - arado);
		float lado = sign(p.y - estrada_z + (r.a.a - 0.5) * 0.3);
		float roda = rampa(0.06, 0.2, abs(dz - 0.42)) * sign(dz - 0.42) * smoothstep(0.25, 0.6, r.b.g);
		largo.y += lado * na_estrada * trilha * (0.05 * roda - 0.02 * rampa(0.05, 0.22, dz + (r.c.b - 0.5) * 0.16));
		vec3 rac = rachaduras(p, r, fora_da_beira(tl) * max(d_mix, trilha * 0.6) * (1.0 - arado) * (1.0 - ba) * (1.0 - trilho * na_estrada) * (1.0 - filete * falhas), molhado);
		largo += rac.xy;
		fresta = max(rac.z, trilho * na_estrada * trilha * 0.22);
	}
	float k = relevo * (0.35 + 0.65 * max(trilha, max(d_mix, ba)));
	vec2 inc = largo + micro_relevo(p, r, gd.a, td.a, terra_peso, k, 0.012 * (1.0 - n_geada * 0.3));
	inc.y += arado * cos(p.y * 6.2832 * 2.0) * 0.35;
	inc *= 1.0 - max(smoothstep(0.0, 0.4, poca), molhado * 0.4 * max(barro_m, duro));   // a água alisa o relevo
	NORMAL = normalize((VIEW_MATRIX * vec4(normal_chao((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, inc), 0.0)).xyz);
	// fresta: o fundo pega menos luz. No AO (e não na cor) sai igual nos dois renderizadores
	AO = 1.0 - clamp(fresta, 0.0, 1.0) * 0.75;
	AO_LIGHT_AFFECT = 0.8;
}
