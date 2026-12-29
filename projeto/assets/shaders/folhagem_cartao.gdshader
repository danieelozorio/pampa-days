// Pinheiros e moitas de cartão de folhas (kit de natureza): mesma luz pintada da folhagem.gdshader
// (suave, degradê claro no topo, contraluz quente, vento) sobre a textura recortada.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
uniform float corte = 0.3;
uniform float suavizar : hint_range(0.0, 1.0) = 0.55;
uniform float forca_vento = 0.045;
uniform vec3 topo = vec3(1.23, 1.11, 0.6);     // em luz linear
uniform vec3 base = vec3(0.48, 0.75, 0.57);
varying float altura;
varying float variacao;

// No navegador (Compatibility) o motor lê ALBEDO como sRGB; no Forward+, como luz linear. As contas são em
// luz linear nos dois, para a árvore ter a mesma cor (antes ela saía quase preta no navegador).
vec3 para_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	altura = clamp(VERTEX.y / 7.0, 0.0, 1.0);
	variacao = fract(sin(dot(w.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float h = max(VERTEX.y, 0.0);
	float fase = w.x * 0.21 + w.z * 0.17;
	float onda = sin(TIME * 1.1 + fase) * 0.65 + sin(TIME * 2.3 + fase * 1.9 + VERTEX.x) * 0.35;
	vec3 d = inverse(mat3(MODEL_MATRIX)) * vec3(0.8, 0.0, 0.4);
	VERTEX += d * onda * forca_vento * h * 0.3;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), suavizar));
}

void fragment() {
	vec4 t = texture(textura, UV);
	if (t.a < corte) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;   // cartão visto por trás recebe a mesma luz
	vec3 c = (OUTPUT_IS_SRGB ? para_linear(t.rgb) : t.rgb) * 1.25 + vec3(0.015, 0.02, 0.02);
	c *= mix(0.85, 1.0, smoothstep(0.3, 0.6, t.a));   // borda mais escura: disfarça o serrilhado do recorte
	c = mix(c * base, c * topo, smoothstep(0.1, 0.9, altura));
	c *= mix(vec3(0.94, 1.0, 0.92), vec3(1.1, 1.04, 0.86), variacao);
	c = min(c, vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? para_srgb(c) : c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}

void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float atravessa = pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 3.0) * (1.0 - nl * 0.5);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (nl + 0.3 * atravessa * vec3(0.85, 1.0, 0.35)) / PI;
}
