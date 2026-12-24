shader_type spatial;
// Telha da Vila e da fazenda: o mesmo padrão da textura, mas com o tom variando por faixa/telha
// em coordenada do mundo (quebra a repetição) e com o granulado fino atenuado.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 0.45;
uniform float fade = 1.0;        // < 1: some em pontinhos quando o Juca passa atrás do prédio
uniform float granulado = 0.3;   // 0 = textura crua, 1 = só a cor média

varying vec3 mundo;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (fade < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) { discard; }
	vec3 t = texture(albedo_tex, UV).rgb;
	float lum = max(dot(t, vec3(0.333)), 0.05);
	vec3 c = t * mix(1.0, 0.5 / lum, granulado * 0.5);
	// faixa por telha (célula de ~0.45 m no mundo) e mancha larga
	vec2 q = mundo.xz * 2.2 + vec2(mundo.y * 1.6);
	float por_telha = h21(floor(q)) - 0.5;
	float faixa = ruido(mundo.xz * 0.35 + mundo.y * 0.8) - 0.5;
	float tom = 1.0 + por_telha * 0.22 + faixa * 0.3;
	vec3 cs = COLOR.rgb; vec3 base = mix(cs / 12.92, pow((cs + 0.055) / 1.055, vec3(2.4)), step(0.04045, cs));
	ALBEDO = c * base * tom * 1.35;
	ROUGHNESS = 0.88;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
}
