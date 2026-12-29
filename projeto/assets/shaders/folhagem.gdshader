// Copas, arbustos e samambaias de folhas soltas (modelos natureza/graficos.glb) e trepadeiras dos lugares.
// A forma e o degradê vêm do modelo: folha por folha, com a normal da massa e a sombra de dentro da copa na cor.
// Aqui: tom que muda de árvore para árvore, sol mais quente nas pontas de cima, luz que atravessa a folha e
// vento (a copa balança; a ponta de cada folha treme conforme o alfa da cor). Sem textura e sem recorte de
// transparência, para pesar pouco no navegador.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float suavizar : hint_range(0.0, 1.0) = 0.25;   // quanto a normal é puxada para cima
uniform float forca_vento = 0.045;
uniform float velocidade = 1.1;
uniform float tremor = 0.0;      // m que a ponta da folha anda (só nos modelos com alfa de folha)
uniform float ganho = 1.0;
uniform bool cor_srgb = true;   // kit dos lugares grava a cor em sRGB; natureza/graficos.glb, em luz linear
uniform vec3 tinta = vec3(1.0);      // em luz linear
varying float variacao;
#ifdef SOME
uniform float fade = 1.0;        // trepadeira: some em pontinhos junto com o prédio (lugares.gd liga o SOME)
#endif

// No navegador (Compatibility) o motor lê ALBEDO como sRGB; no Forward+, como luz linear. As contas são em
// luz linear nos dois, para a árvore ter a mesma cor (antes ela saía quase preta no navegador).
vec3 para_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	variacao = fract(sin(dot(floor(w.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453);
	float h = max(VERTEX.y, 0.0);
	float fase = w.x * 0.21 + w.z * 0.17;
	float onda = sin(TIME * velocidade + fase) * 0.65 + sin(TIME * velocidade * 2.1 + fase * 1.9 + VERTEX.x) * 0.35;
	float treme = sin(TIME * 3.3 + dot(VERTEX, vec3(5.1, 3.7, 4.3)) + fase * 6.0) * tremor * COLOR.a;
	// cópias só giram e mudam de tamanho por igual: a transposta serve de inversa
	mat3 m = mat3(MODEL_MATRIX);
	vec3 d = transpose(m) * vec3(0.8, 0.0, 0.4) / max(dot(m[1], m[1]), 0.0001);
	VERTEX += d * onda * forca_vento * h * 0.35 + vec3(0.3, 1.0, 0.2) * treme;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), suavizar));
}

void fragment() {
#ifdef SOME
	if (fade < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) { discard; }
#endif
	// a normal é a da massa de folhas: o verso da folha recebe a mesma luz da frente
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = (cor_srgb ? para_linear(max(COLOR.rgb, vec3(0.0))) : max(COLOR.rgb, vec3(0.0))) * mix(vec3(0.88, 0.97, 0.9), vec3(1.14, 1.04, 0.82), variacao);
	c = min(c * tinta * ganho, vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? para_srgb(c) : c;
	ROUGHNESS = 1.0;
}

void light() {
	float nl = max(dot(NORMAL, LIGHT) * 0.85 + 0.15, 0.0);
	// contraluz: folha fina deixa passar a luz do lado oposto, em verde-amarelado
	float atravessa = pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 3.0) * (1.0 - nl * 0.5);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (nl + 0.3 * atravessa * vec3(0.85, 1.0, 0.35)) / PI;
}
