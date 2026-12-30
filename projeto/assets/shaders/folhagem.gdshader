// Copas, arbustos e samambaias de folhas soltas (modelos natureza/graficos.glb) e trepadeiras dos lugares.
// A forma e o degradê vêm do modelo: folha por folha, com a normal da massa e a sombra de dentro da copa na cor.
// Aqui: tom que muda de árvore para árvore, sol mais quente nas pontas de cima, luz que atravessa a folha e
// vento (a copa balança; a ponta de cada folha treme conforme o alfa da cor). Sem textura e sem recorte de
// transparência, para pesar pouco no navegador.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://assets/shaders/vento.gdshaderinc"

uniform float suavizar : hint_range(0.0, 1.0) = 0.25;   // quanto a normal é puxada para cima
uniform float forca_vento = 0.045;
uniform float velocidade = 1.1;
// estação nas árvores que perdem folha (material folha_c, modelos.gd): quanto dourou, quantas folhas caíram, e o
// verde novo da primavera. As de folha perene ficam em zero. UV.x é o sorteio de cada folha (0 no miolo da copa).
uniform float dourado : hint_range(0.0, 1.0) = 0.0;
uniform float queda : hint_range(0.0, 1.0) = 0.0;
uniform float broto : hint_range(0.0, 1.0) = 0.0;
uniform float geada : hint_range(0.0, 1.0) = 0.0;
uniform float tremor = 0.0;      // m que a ponta da folha anda (só nos modelos com alfa de folha)
uniform float ganho = 1.0;
uniform bool cor_srgb = true;   // kit dos lugares grava a cor em sRGB; natureza/graficos.glb, em luz linear
uniform vec3 tinta = vec3(1.0);      // em luz linear
varying float variacao;
varying float sorte_folha;
#ifdef SOME
uniform float fade = 1.0;        // trepadeira: some em pontinhos junto com o prédio (lugares.gd liga o SOME)
#endif

#ifdef VER_JUCA
uniform vec3 juca = vec3(0.0, -100.0, 0.0);   // meio do corpo dele: a folha que o tapa sai da frente, em pontinhos
#endif

// No navegador (Compatibility) o motor lê ALBEDO como sRGB; no Forward+, como luz linear. As contas são em
// luz linear nos dois, para a árvore ter a mesma cor (antes ela saía quase preta no navegador).
vec3 para_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	variacao = fract(sin(dot(floor(w.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453);
	float h = max(VERTEX.y, 0.0);
	// a rajada é a mesma do capim e da lavoura; a copa pesada atende devagar, cada folha treme no seu tempo
	float rajada = vento_rajada(w.xz, TIME);
	float onda = vento_balanco(w.xz * 0.35, TIME, velocidade) * (0.7 + 0.6 * rajada) + rajada * 0.7;
	float treme = sin(TIME * (3.1 + UV.x) + dot(VERTEX, vec3(5.1, 3.7, 4.3)) + UV.x * 40.0) * tremor * COLOR.a * (0.7 + 1.6 * rajada);
	// cópias só giram e mudam de tamanho por igual: a transposta serve de inversa
	mat3 m = mat3(MODEL_MATRIX);
	vec3 d = transpose(m) * vec3(VENTO_DIR.x, 0.0, VENTO_DIR.y) / max(dot(m[1], m[1]), 0.0001);
	VERTEX += d * onda * forca_vento * (h * 0.3 + COLOR.a * 0.9) + vec3(0.3, 1.0, 0.2) * treme;
	if (UV.x < 0.02) { VERTEX -= NORMAL * queda * 0.9 * step(0.001, 1.0 - COLOR.a); }   // o miolo encolhe quando a copa rareia
	sorte_folha = UV.x;
	if (UV.x > 0.02 && fract(UV.x * 7.31 + variacao) < queda) { VERTEX = vec3(0.0, 0.5, 0.0); }
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), suavizar));
}

void fragment() {
#ifdef SOME
	if (fade < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) { discard; }
#endif
#ifdef VER_JUCA
	if (!IN_SHADOW_PASS) {
		vec3 j = (VIEW_MATRIX * vec4(juca, 1.0)).xyz;
		vec2 aqui = PROJECTION_MATRIX[2][3] != 0.0 ? VERTEX.xy * (j.z / VERTEX.z) : VERTEX.xy;
		float vao = (1.0 - smoothstep(0.55, 1.25, length((aqui - j.xy) * vec2(1.0, 0.8)))) * step(j.z + 0.5, VERTEX.z);
		if (vao > 0.02 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < vao * 0.9) { discard; }
	}
#endif
	// a normal é a da massa de folhas: o verso da folha recebe a mesma luz da frente
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = (cor_srgb ? para_linear(max(COLOR.rgb, vec3(0.0))) : max(COLOR.rgb, vec3(0.0))) * mix(vec3(0.88, 0.97, 0.9), vec3(1.14, 1.04, 0.82), variacao);
	// outono: cada árvore e cada folha douram no seu tempo, do oliva ao ocre e à ferrugem
	float virou = clamp(dourado * 1.5 - 0.7 * fract(variacao * 5.7) + (sorte_folha - 0.5) * 0.5, 0.0, 1.0) * step(0.001, dourado);
	float luz_c = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 ocre = mix(vec3(1.5, 0.98, 0.22), vec3(1.75, 0.62, 0.17), fract(sorte_folha * 3.7 + variacao) * 0.8);
	c = mix(c, luz_c * ocre, virou);
	c = mix(c, c * vec3(1.18, 1.16, 0.72), broto);
	c = mix(c, vec3(0.62, 0.7, 0.76), geada * 0.4 * smoothstep(0.2, 0.9, sorte_folha));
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
