// Plantas da roça e da horta (assets/modelos/culturas/*.glb, blender/scripts/culturas): folha, caule e fruto numa
// superfície só. O modelo traz tudo no vértice:
//   COLOR.rgb  cor em sRGB, com o degradê da base escura à ponta clara;
//   COLOR.a    quanto o vento mexe (0 = raiz, madeira e fruto pesado; 1 = ponta da folha);
//   UV.x       brilho (0 fosco, 1 fruto lustroso);  UV.y  flexibilidade (0 folha pesada, 1 broto que tremula).
// Cada pé tem um tom um pouco diferente, pela posição no mundo. A rajada é a mesma do capim (vento.gdshaderinc).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "vento.gdshaderinc"

uniform float forca = 0.1;        // metros que a ponta anda no balanço
uniform float curva_rajada = 0.12;  // metros que a ponta deita na rajada
uniform float ritmo = 1.7;        // balanços por tempo: milho baixo, trigo alto
uniform float altura_ref = 1.0;   // altura em que o vento pega inteiro
uniform float geada : hint_range(0.0, 1.0) = 0.0;
uniform float brilho_rajada = 0.0;  // trigo: a onda clareia ao passar
varying vec3 cor;
varying vec2 jeito;     // brilho, altura do vértice

vec3 para_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float mexe = COLOR.a;
	float alto = clamp(VERTEX.y / altura_ref, 0.0, 1.0);
	float rajada = vento_rajada(w.xz, TIME);
	float balanco = vento_balanco(w.xz, TIME, ritmo);
	// cada folha treme no seu tempo; broto novo treme mais e mais depressa
	float folha = sin(TIME * mix(2.6, 6.5, UV.y) + dot(VERTEX, vec3(9.1, 5.3, 7.7)) + w.x * 2.1) * mix(0.25, 0.55, UV.y);
	float anda = (balanco * (0.55 + 0.65 * rajada) * forca + rajada * curva_rajada) * mexe * (0.35 + 0.65 * alto);
	vec2 d = VENTO_DIR * anda + vec2(-VENTO_DIR.y, VENTO_DIR.x) * folha * forca * 0.45 * mexe;
	mat3 m = mat3(MODEL_MATRIX);
	vec3 local = transpose(m) * vec3(d.x, 0.0, d.y) / max(dot(m[1], m[1]), 0.0001);
	VERTEX += local;
	VERTEX.y -= (abs(anda) * 0.35 + folha * forca * 0.12 * mexe) * alto;
	float tom = fract(sin(dot(floor(w.xz * 1.01), vec2(12.9898, 78.233))) * 43758.5453);
	float mancha = 0.5 + 0.5 * sin(w.x * 0.37 + sin(w.z * 0.29) * 2.0);
	cor = para_linear(clamp(COLOR.rgb, vec3(0.0), vec3(1.0))) * mix(vec3(0.88, 0.94, 0.95), vec3(1.12, 1.07, 0.96), tom * 0.65 + mancha * 0.35);
	// a luz do jogo é clara e a névoa puxa para o azul; o fruto lustroso fica com a cor cheia, para se ler de longe
	cor *= mix(vec3(0.74, 0.76, 0.56), vec3(1.1, 1.0, 0.9), clamp(UV.x * 1.6, 0.0, 1.0));
	cor *= 1.0 + brilho_rajada * rajada * mexe;
	jeito = vec2(UV.x, VERTEX.y);
}

void fragment() {
	// a normal é a da massa de folhas: o verso recebe a mesma luz da frente
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = clamp(cor * (OUTPUT_IS_SRGB ? 1.0 : 1.22), vec3(0.0), vec3(1.0));
	float gelo = geada * smoothstep(0.02, 0.25, jeito.y) * 0.6;
	c = mix(c, vec3(0.66, 0.74, 0.82), gelo * 0.75);
	BACKLIGHT = c * vec3(0.42, 0.45, 0.2) * (1.0 - clamp(jeito.x, 0.0, 1.0));
	ALBEDO = OUTPUT_IS_SRGB ? para_srgb(c) : c;
	ROUGHNESS = mix(0.92, 0.32, clamp(jeito.x, 0.0, 1.0));
	SPECULAR = mix(0.25, 0.5, clamp(jeito.x, 0.0, 1.0));
}
