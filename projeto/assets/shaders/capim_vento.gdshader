// Vegetação rasteira: capins, trevos, flores do campo, samambaias, plantas do banhado (natureza/rasteira.glb).
// O capim nasce com a cor do chão naquele ponto (a mesma conta das manchas do terreno.gdshader e do
// lugar.gdshader), clareia até a ponta e cada cópia tem o seu tom, com uns tufos secos no meio. As outras plantas
// trazem a cor no vértice. O vento é o do campo todo (vento.gdshaderinc): a rajada passa e deita uma faixa por vez.
// Tudo por vértice: o fragmento não lê textura nenhuma. MODEL_MATRIX já é a transformação de cada cópia.
//   COLOR.a = altura na planta (0 no pé, que não sai do lugar, 1 na ponta); COLOR.rgb em sRGB;
//   UV.x = cor própria (0 = cor do chão, 1 = cor do vértice); UV.y = flexibilidade; de 0,95 em diante é pétala.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "vento.gdshaderinc"

uniform float forca = 1.0;
// cor da estação (Calendario.CAMPO): branco no verão, dourado no outono, palha no inverno
uniform vec3 tinta : source_color = vec3(1.0);
// quanto do campo está florido (0 a 1, por estação: vegetacao.gd)
uniform float flores = 1.0;
// quanto capim passou e virou palha (por estação)
uniform float palha_quanto = 0.35;
// geada: as pontas do capim ficam brancas de cristal (0 a 1)
uniform float geada = 0.0;
// orvalho: grama molhada de manhã, mais escura e brilhante (0 a 1)
uniform float orvalho = 0.0;
// quem anda no capim (x, z, raio): o Juca e os bichos mais perto da câmera; raio 0 = ninguém
uniform vec3 pes[6];
// cores do chão, copiadas do material do terreno por vegetacao.gd quando a estação muda
uniform sampler2D ruido : filter_linear, repeat_enable, hint_default_black;
uniform vec3 grama_quente : source_color = vec3(0.588, 0.686, 0.243);
uniform vec3 grama : source_color = vec3(0.498, 0.596, 0.192);
uniform vec3 grama_fechada : source_color = vec3(0.388, 0.482, 0.173);
uniform vec3 palha : source_color = vec3(0.80, 0.71, 0.38);
// lugar de fora (lugar.gdshader): canto dele no mundo, 1 = está num lugar, e o tom de mata
uniform vec2 origem = vec2(0.0);
uniform float fora = 0.0;
uniform float mata = 0.0;

varying vec3 cor;
varying vec2 jeito;     // altura na planta, cor própria

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
vec3 para_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	mat3 m = mat3(MODEL_MATRIX);
	float esc = max(length(m[1]), 0.0001);
	float t = clamp(COLOR.a, 0.0, 1.0);
	float h = max(VERTEX.y, 0.0) * esc;          // metros acima do chão
	float s = sorteio(w.xz);
	float s2 = sorteio(w.zx + 7.3);

	// ---- vento: a rajada do campo, o balanço de cada tufo e o tremor de cada folha
	float rajada = vento_rajada(w.xz, TIME);
	float balanco = vento_balanco(w.xz, TIME, 1.7 + s * 0.5);
	float folha = sin(TIME * mix(2.4, 5.5, UV.y) + dot(VERTEX, vec3(7.1, 3.3, 8.7)) + s * 6.28);
	float solto = t * sqrt(t) * min(h, 1.6) * forca;
	vec2 anda = VENTO_DIR * (balanco * (0.07 + 0.09 * rajada) + rajada * 0.3) * solto;
	anda += vec2(-VENTO_DIR.y, VENTO_DIR.x) * folha * (0.015 + 0.03 * UV.y) * solto;
	// pisado: deita para fora em volta de quem passa
	float perto = 0.0;
	vec2 foge = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		vec2 longe = w.xz - pes[i].xy + vec2(0.001);
		float k = smoothstep(pes[i].z, 0.0, length(longe)) * step(0.001, pes[i].z);
		perto = max(perto, k);
		foge += normalize(longe) * k;
	}
	anda = mix(anda, foge * min(h, 0.9) * 0.75, perto * step(0.001, t));
	vec3 d = vec3(anda.x, 0.0, anda.y);
	VERTEX.xz += vec2(dot(m[0], d), dot(m[2], d)) / (esc * esc);
	VERTEX.y *= 1.0 - 0.5 * perto * t - 0.1 * rajada * solto;

	// ---- cor do chão aqui (manchas do terreno)
	vec2 p = w.xz - origem;
	float n_grande = textureLod(ruido, p / 46.0, 0.0).r;
	float n_medio = textureLod(ruido, p / 11.0, 0.0).g;
	float manchas = smoothstep(0.25, 0.75, n_grande * 0.6 + n_medio * 0.4);
	vec3 chao = mix(grama_fechada * 0.92, grama, smoothstep(0.0, 0.55, manchas));
	chao = mix(chao, grama_quente, smoothstep(0.6, 1.0, manchas) * 0.85);
	chao *= mix(vec3(1.0), mix(vec3(0.84, 0.92, 0.72), vec3(1.14, 1.08, 0.88), smoothstep(0.28, 0.72, n_grande)), fora);
	chao = mix(chao, vec3(0.28, 0.32, 0.13), mata * 0.45);

	// ---- capim: do tom do chão, no pé, à ponta clara; em manchas, uns tufos passam e ficam de palha
	vec3 tom = mix(vec3(0.84, 1.0, 0.92), vec3(1.14, 1.03, 0.78), s) * (0.9 + 0.22 * s2);
	float seco = smoothstep(1.0 - palha_quanto, 1.3 - palha_quanto, s2 + (n_grande - 0.5) * 0.7) * (1.0 - 0.6 * mata);
	vec3 pe_dele = chao * mix(vec3(1.0), tom, 0.5) * 0.74;
	vec3 ponta = mix(chao * tom * vec3(1.28, 1.36, 0.95), palha, seco * 0.8) * tinta * (1.0 + 0.2 * rajada);
	vec3 capim = mix(pe_dele, ponta, smoothstep(0.0, 0.85, t)) * mix(vec3(1.0), COLOR.rgb * 2.0, 0.6);

	// ---- cor própria (folha larga, flor, pluma), com o tom da estação; a pétala não pega a tinta do campo
	float petala = step(0.95, UV.y);
	vec3 minha = para_linear(clamp(COLOR.rgb, vec3(0.0), vec3(1.0))) * mix(vec3(0.88, 0.95, 0.94), vec3(1.12, 1.06, 0.94), s);
	float clara = max(petala, smoothstep(0.2, 0.5, min(minha.r, min(minha.g, minha.b)) * 1.3));      // pluma e semente clara também não
	minha *= mix(mix(vec3(1.0), tinta, 0.75) * vec3(0.66, 0.8, 0.42), vec3(1.08, 1.02, 0.9), clara) * mix(1.0, 0.72, mata * (1.0 - petala));
	minha *= 1.0 + 0.12 * rajada * t;
	cor = mix(capim, OUTPUT_IS_SRGB ? para_srgb(minha) : minha * 1.2, clamp(UV.x, 0.0, 1.0));
	jeito = vec2(t, UV.x);
	// fora da estação a flor não abre: a pétala some no pé da planta
	if (petala > 0.5 && s2 > flores) { VERTEX = vec3(0.0, -0.4, 0.0); }
}

void fragment() {
	float t = clamp(jeito.x, 0.0, 1.0);
	float g = geada * (0.35 + 0.55 * smoothstep(0.05, 0.5, t));
	vec3 c = mix(clamp(cor, vec3(0.0), vec3(1.0)), vec3(0.82, 0.87, 0.92), g * 0.8);
	// luz do campo e não da lâmina: sem isso metade de cada tufo fica preta
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, mix(0.75, 0.45, jeito.y)));
	float ov = orvalho * (0.4 + 0.6 * smoothstep(0.1, 0.8, t));
	ALBEDO = c * (1.0 - 0.14 * orvalho);
	ROUGHNESS = mix(mix(0.9, 0.6, g), 0.38, ov);
	SPECULAR = mix(mix(0.2, 0.45, g), 0.6, ov);
}
