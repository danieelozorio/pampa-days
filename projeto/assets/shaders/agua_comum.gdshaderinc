// Água: o que o sítio (agua.gdshader) e os lugares (agua_lugar.gdshader) têm em comum.
//
// NIVEL (opção "Água"; graficos/agua.gd troca o número e recompila):
//   0 simples   sem ler a tela: a transparência mistura com o fundo; ondas, espuma fina e absorção por igual
//   1 baixa     + cáusticas, reflexo da cena, anéis de chuva
//   2 média     + refração: o fundo é lido da tela, entortado pela onda e escurecido cor por cor (Beer-Lambert)
//   3 alta      + as três cores entortam diferente (dispersão); no Forward+, o que está na frente da água não vaza
//
// Contas em luz linear. O Compatibility entrega ALBEDO, EMISSION e a tela em sRGB e o Forward+ em linear: as funções
// `lin` e `tinta` fazem a ponte (e a exposição, que no Compatibility já está dentro da tela lida).

uniform sampler2D ondas_tex : filter_linear_mipmap, repeat_enable;   // ferramentas/ondas_agua.py
uniform float chuva = 0.0;          // 0 a 1: anéis dos pingos
uniform float sol_forca = 1.0;      // força das cáusticas: 1 sol a pino, 0 noite ou céu fechado
uniform float exposicao = 1.12;     // tonemap_exposure do ambiente

#include "res://assets/shaders/reflexo.gdshaderinc"

#if NIVEL >= 2
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
#if NIVEL >= 3 && CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D fundura_tela : hint_depth_texture, repeat_disable, filter_nearest;
#endif
#endif

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 tinta(vec3 l) { return pow(max(l, vec3(0.0)), vec3(0.4545)); }
vec3 tom(vec3 c) { return c; }                       // cor escrita em sRGB no código -> espaço do ALBEDO
const float TELA_EXPOSTA = 1.0;
const float LISA = 0.27;
const float BRILHO = 0.28;                           // o brilho do sol é somado em sRGB e sai mais forte: espalha mais
#else
vec3 lin(vec3 c) { return c; }
vec3 tinta(vec3 l) { return l; }
vec3 tom(vec3 c) { return pow(c, vec3(2.2)); }
const float TELA_EXPOSTA = 0.0;
const float LISA = 0.17;
const float BRILHO = 0.42;
#endif

// inclinação da onda (R, G da textura, de -1 a 1)
vec2 onda(vec2 p) { return texture(ondas_tex, p).rg * 2.0 - 1.0; }

// rede de luz no fundo: duas camadas que andam para lados diferentes; só acende onde as duas se cruzam
float causticas(vec2 p, float t) {
	float a = texture(ondas_tex, p / 2.9 + vec2(t * 0.021, -t * 0.013)).a;
	float b = texture(ondas_tex, p.yx / 2.3 + vec2(-t * 0.017, t * 0.019) + 0.37).a;
	return min(a, b) * 1.6 + a * b + max(a, b) * 0.30;
}

vec2 sorteio2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// pingos: um anel por casa da grade, que abre e some. xy = inclinação da água, z = brilho da crista
vec3 pingos(vec2 p, float casa, float semente) {
	vec2 q = p / casa;
	vec2 c = floor(q);
	vec2 s = sorteio2(c + semente);
	float t = TIME * (1.1 + s.x * 0.5) + s.y * 9.0;
	float f = fract(t);
	vec2 s2 = sorteio2(c + floor(t) * 1.7 + semente);
	vec2 d = fract(q) - 0.3 - 0.4 * s2;
	float r = length(d);
	float x = (r - f * 0.30) / 0.045;
	float anel = exp(-x * x) * (1.0 - f) * (1.0 - f) * step(s2.x, chuva);
	return vec3(d / (r + 0.001) * -x * anel, anel);
}

// quanto do céu e da cena a água devolve: a câmera olha a 50°, então a inclinação da onda é que faz variar
float fresnel(vec3 normal, vec3 olhar) {
	float c = 1.0 - clamp(dot(normal, olhar), 0.0, 1.0);
	return clamp(0.10 + 2.4 * c * c, 0.0, 0.75);
}

struct Agua {
	vec3 corpo;       // cor da água turva (espaço do ALBEDO)
	vec3 absorve;     // quanto cada cor some por metro de água
	float prof;       // metros de água até o fundo
	vec2 inclina;     // inclinação da superfície em x e z do mundo
	float espuma;     // 0 a 1
	vec3 cor_espuma;
	float cau;        // cáusticas (0 a 1)
	float opaca;      // 1: não se vê o fundo (gelo)
	float some;       // 1 na beirinha: a lâmina acaba sem contorno
	float refrata;    // exagero do desvio (1 = o da física)
};

