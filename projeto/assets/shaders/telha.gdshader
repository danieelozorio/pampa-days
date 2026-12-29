shader_type spatial;
// Telha da Vila e da fazenda: o mesmo padrão da textura, mas com o tom variando por faixa/telha
// em coordenada do mundo (quebra a repetição) e com o granulado fino atenuado.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// ruído do chão (terreno_ruido.png); graficos/ruido.gd põe como padrão do shader, para valer em todo telhado
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float normal_scale = 0.45;
// valores postos por scripts/graficos/rugosidade.gd (os daqui são os de fábrica)
uniform sampler2D rugosidade_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rugosidade = 0.88;
uniform float especular = 0.5;
uniform float molhado = 0.0;     // chuva: 0 seco, 1 encharcado
uniform float fade = 1.0;        // < 1: some em pontinhos quando o Juca passa atrás do prédio
uniform float granulado = 0.3;   // 0 = textura crua, 1 = só a cor média

varying vec3 mundo;
varying flat vec3 cor_canto;  // cor de um canto do triângulo, sem interpolar

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cor_canto = COLOR.rgb; }

void fragment() {
	if (fade < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) { discard; }
	vec3 t = texture(albedo_tex, UV).rgb;
	float lum = max(dot(t, vec3(0.333)), 0.05);
	vec3 c = t * mix(1.0, 0.5 / lum, granulado * 0.5);
	// faixa por telha (célula de ~0.45 m no mundo) e mancha larga
	vec2 q = mundo.xz * 2.2 + vec2(mundo.y * 1.6);
	float por_telha = h21(floor(q)) - 0.5;
	// uma leitura, quatro escalas (r 3 m, g 1,5 m, b 0,75 m, a 0,4 m)
	vec4 n = texture(ruido, mundo.xz / 12.0 + vec2(mundo.y * 0.11, mundo.y * 0.07));
	float tom = 1.0 + por_telha * 0.26 + (n.r - 0.5) * 0.5;
	// Com MSAA, a cor na beira da telha é calculada fora do triângulo e estoura (ponto preto ou branco nas emendas).
	// Numa telha a cor varia no máximo 2,6 vezes de um canto ao outro: fora disso vale a do canto.
	vec3 cs = COLOR.rgb;
	if (any(greaterThan(cs, min(cor_canto * 2.7 + 0.02, vec3(0.96)))) || any(lessThan(cs, cor_canto * 0.37 - 0.02))) { cs = cor_canto; }
	cs = clamp(cs, 0.0, 1.0);
	// no Compatibility o ALBEDO é lido em sRGB: converter aqui escurecia o telhado duas vezes
	vec3 base = OUTPUT_IS_SRGB ? cs : mix(cs / 12.92, pow((cs + 0.055) / 1.055, vec3(2.4)), step(0.04045, cs));
	vec3 cor = c * base * tom * (OUTPUT_IS_SRGB ? 1.15 : 1.35);
	// envelhecimento: telha queimada de sol (clara e sem cor), fuligem de chuva e líquen em manchas
	float l = dot(cor, vec3(0.30, 0.59, 0.11));
	cor = mix(cor, mix(vec3(l), cor, 0.88) * 1.15, smoothstep(0.45, 0.75, n.g * 0.6 + por_telha * 0.4 + 0.2) * 0.35);
	float gasto = n.g * 0.35 + n.b * 0.40 + n.a * 0.25;
	cor *= mix(vec3(1.0), vec3(0.62, 0.60, 0.60), smoothstep(0.52, 0.68, 1.0 - gasto) * 0.5);
	cor = mix(cor, l * vec3(1.05, 1.10, 0.72) + vec3(0.02, 0.025, 0.01), smoothstep(0.62, 0.74, gasto) * 0.14);
	ALBEDO = cor;
	ALBEDO *= mix(1.0, 0.76, molhado);
	ROUGHNESS = min(1.0, texture(rugosidade_tex, UV).r * rugosidade) * mix(1.0, 0.42, molhado);
	SPECULAR = mix(especular, 0.5, molhado);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
}
