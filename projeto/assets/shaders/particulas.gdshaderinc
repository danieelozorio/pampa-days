// Base das partículas (scripts/graficos/particulas.gd): placas viradas para a câmera, movidas só no vertex.
// Cada efeito é um MultiMesh desenhado de uma vez; o processador só escreve quando algo nasce. O tempo vem do jogo
// ("tempo"), não do TIME: para, volta e zera junto com ele. Uma leitura de textura por pixel.
// Mistura pré-multiplicada: `soma` 0 cobre o fundo (fumaça, terra), 1 só clareia (chama, faísca, vaga-lume).
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;   // ferramentas/textura_particulas.py, 4 x 4 quadros
uniform float tempo = 0.0;
uniform vec3 luz = vec3(1.0);              // claridade da hora sobre o que não tem luz própria (em sRGB)
uniform vec3 vento = vec3(0.9, 0.0, 0.4);  // m/s

varying vec4 cor;
varying float soma;
varying vec2 peca;

float sorte(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 quadro(vec2 uv, float n) {
	return (vec2(mod(n, 4.0), floor(n * 0.25 + 0.01)) + uv) * 0.25;
}

vec2 girar(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}

// As cores estão em sRGB: o Forward+ quer luz linear
vec3 tom(vec3 c) { return OUTPUT_IS_SRGB ? c : pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)); }

// A cor sai vezes a cobertura. No Forward+ quem faz isso é o PREMUL_ALPHA_FACTOR, depois do tom da câmera; no
// Compatibility do Godot 4.8 ele não compila (premul_alpha undeclared), então a conta vai no ALBEDO, que lá já é sRGB.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define PESO(a) (a)
#define FUMO 1.0
#else
#define PESO(a) 1.0
#define FUMO 0.72   // na mistura linear a mesma fumaça clareia mais
#define FORA_DO_GL
#endif
