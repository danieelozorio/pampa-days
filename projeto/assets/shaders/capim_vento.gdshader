// Capim e florezinhas do campo. A base tem a cor do chão naquele ponto (a mesma conta das manchas do
// terreno.gdshader e do lugar.gdshader), as pontas são mais claras e cada cópia tem o seu tom, com
// uns tufos secos no meio. O vento balança as pontas e passa em rajadas que varrem o campo.
// Tudo por vértice: o fragmento não lê textura nenhuma. MODEL_MATRIX já é a transformação de cada cópia.
//   UV.y = 1 na base e 0 na ponta. UV.x > 0,5 = pétala; UV.x > 0,9 = miolo da flor (vegetacao.gd).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform float forca = 0.07;
uniform float velocidade = 1.6;
uniform vec2 direcao = vec2(0.8, 0.35);
// cor da estação (Calendario.CAMPO): branco no verão, dourado no outono, palha no inverno
uniform vec3 tinta : source_color = vec3(1.0);
// geada: as pontas do capim ficam brancas de cristal (0 a 1)
uniform float geada = 0.0;
// orvalho: grama molhada de manhã, mais escura e brilhante (0 a 1)
uniform float orvalho = 0.0;
// posição do Juca (x, z, raio): o capim se deita para longe dele ao ser pisado
uniform vec3 pe = vec3(0.0, 0.0, -1.0);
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

varying vec3 cor_base;
varying vec3 cor_ponta;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y, 0.0);

	// ---- vento: balanço miúdo de cada tufo e a rajada, uma faixa que atravessa o campo
	float fase = w.x * 0.35 + w.z * 0.22;
	float onda = sin(TIME * velocidade + fase) * 0.7 + sin(TIME * velocidade * 2.3 + fase * 1.7) * 0.3;
	vec2 dir = normalize(direcao);
	float rajada = smoothstep(0.45, 1.0, 0.5 + 0.5 * sin(dot(w.xz, dir) * 0.24 - TIME * 1.15 + sin(dot(w.xz, vec2(-dir.y, dir.x)) * 0.17) * 1.5));
	vec2 puxa = direcao * (onda * forca * (2.0 + 2.6 * rajada) + rajada * 0.24) * h * h;
	// pisado: deita para fora, em volta do Juca
	vec2 longe = w.xz - pe.xy + vec2(0.001);
	float perto = smoothstep(pe.z, 0.0, length(longe)) * step(0.0, pe.z);
	puxa = mix(puxa, normalize(longe) * h * 0.85, perto);
	// do mundo para a cópia, sem a escala: o tufo pequeno balança na medida dele
	mat3 m = mat3(MODEL_MATRIX);
	vec3 d = vec3(puxa.x, 0.0, puxa.y);
	VERTEX.xz += vec2(dot(m[0], d), dot(m[2], d)) / max(length(m[0]), 0.0001);
	VERTEX.y *= 1.0 - 0.6 * perto - 0.12 * rajada * min(h, 1.0);

	// ---- cor do chão aqui (manchas do terreno)
	vec2 p = w.xz - origem;
	float n_grande = textureLod(ruido, p / 46.0, 0.0).r;
	float n_medio = textureLod(ruido, p / 11.0, 0.0).g;
	float manchas = smoothstep(0.25, 0.75, n_grande * 0.6 + n_medio * 0.4);
	vec3 chao = mix(grama_fechada * 0.92, grama, smoothstep(0.0, 0.55, manchas));
	chao = mix(chao, grama_quente, smoothstep(0.6, 1.0, manchas) * 0.85);
	chao *= mix(vec3(1.0), mix(vec3(0.84, 0.92, 0.72), vec3(1.14, 1.08, 0.88), smoothstep(0.28, 0.72, n_grande)), fora);
	chao = mix(chao, vec3(0.28, 0.32, 0.13), mata * 0.45);

	// ---- tom de cada cópia
	float s = sorteio(w.xz);
	float s2 = sorteio(w.zx + 7.3);
	vec3 tom = mix(vec3(0.84, 1.0, 0.92), vec3(1.14, 1.03, 0.78), s) * (0.9 + 0.22 * s2);
	float seco = smoothstep(0.62, 0.92, s2 + (n_grande - 0.5) * 0.7) * (1.0 - 0.6 * mata);
	cor_base = chao * mix(vec3(1.0), tom, 0.5) * 0.72;
	cor_ponta = mix(chao * tom * vec3(1.42, 1.36, 1.15), palha, seco * 0.8) * tinta * (1.0 + 0.16 * rajada);
	if (UV.x > 0.5) {
		float k = sorteio(floor(w.xz * 0.45) + 3.1) * 0.7 + s * 0.3;   // vizinhas quase da mesma cor
		vec3 petala = k < 0.3 ? vec3(0.93, 0.92, 0.86) : (k < 0.55 ? vec3(0.95, 0.77, 0.22) : (k < 0.78 ? vec3(0.66, 0.50, 0.82) : vec3(0.90, 0.50, 0.55)));
		petala = UV.x > 0.9 ? vec3(0.85, 0.55, 0.12) : petala;
		cor_base = petala * 0.85;
		cor_ponta = petala;
	}
}

void fragment() {
	float t = clamp(1.0 - UV.y, 0.0, 1.0);
	float g = geada * (0.35 + 0.55 * smoothstep(0.05, 0.5, t));
	ALBEDO = mix(mix(cor_base, cor_ponta, smoothstep(0.05, 0.95, t)), vec3(0.82, 0.87, 0.92), g * 0.8);
	// luz do campo e não da lâmina: sem isso metade de cada tufo fica preta
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
	float ov = orvalho * (0.4 + 0.6 * smoothstep(0.1, 0.8, t));
	ALBEDO *= 1.0 - 0.14 * orvalho;
	ROUGHNESS = mix(mix(0.9, 0.6, g), 0.38, ov);
	SPECULAR = mix(mix(0.2, 0.45, g), 0.6, ov);
}
