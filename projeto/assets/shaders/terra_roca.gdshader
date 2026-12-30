// Terra afofada da roça. Um quadrado de 1 m por cópia; roca.gd manda em INSTANCE_CUSTOM:
//   r = molhado (0 ou 1); g = vizinhos afofados; b = vizinhos molhados (bits: L O S N SE SO NE NO, sobre 255);
//   a = sombra da planta que está no quadrado (0 sem planta, 1 pé cheio).
// Um camalhão por metro, com o pé no alto. Entre quadrados afofados a terra emenda; na beira da lavoura ela
// desce, esfarela e some na grama. A saia do modelo (além de 0,5 m) só abre onde não há vizinho.
shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2D cor_terra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_terra : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float alto = 0.085;
uniform float saia = 0.2;
uniform float geada : hint_range(0.0, 1.0) = 0.0;
varying vec2 aqui;           // posição no quadrado, em metros a partir do centro
varying flat vec4 dados;
varying float altura;
varying vec3 mundo;

vec3 para_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
float bit(float v, float k) { return mod(floor(v / k), 2.0); }

// quão perto da beira livre da lavoura (0 no meio, 1 na beira do quadrado, mais de 1 na saia)
float beira(vec2 p, float viz) {
	float L = bit(viz, 1.0); float O = bit(viz, 2.0); float S = bit(viz, 4.0); float N = bit(viz, 8.0);
	vec2 q = max(vec2(p.x > 0.0 ? (1.0 - L) : (1.0 - O), p.y > 0.0 ? (1.0 - S) : (1.0 - N)) * (abs(p) - 0.3), vec2(0.0)) / 0.2;
	float b = length(q);
	// canto de dentro: os dois lados têm terra, mas a diagonal é grama
	float diag = p.x > 0.0 ? (p.y > 0.0 ? bit(viz, 16.0) : bit(viz, 64.0)) : (p.y > 0.0 ? bit(viz, 32.0) : bit(viz, 128.0));
	float dois = p.x > 0.0 ? (p.y > 0.0 ? L * S : L * N) : (p.y > 0.0 ? O * S : O * N);
	float c = max(1.0 - length(vec2(0.5) - min(abs(p), vec2(0.5))) / 0.2, 0.0);
	return max(b, dois * (1.0 - diag) * c);
}

float onda(float z) { return pow(0.5 + 0.5 * cos(z * TAU), 0.8); }

void vertex() {
	vec2 p = VERTEX.xz;
	float viz = floor(INSTANCE_CUSTOM.g * 255.0 + 0.5);
	// a saia fecha do lado que tem vizinho
	if (p.x > 0.5 && bit(viz, 1.0) > 0.5) p.x = 0.5;
	if (p.x < -0.5 && bit(viz, 2.0) > 0.5) p.x = -0.5;
	if (p.y > 0.5 && bit(viz, 4.0) > 0.5) p.y = 0.5;
	if (p.y < -0.5 && bit(viz, 8.0) > 0.5) p.y = -0.5;
	vec3 w = (MODEL_MATRIX * vec4(p.x, 0.0, p.y, 1.0)).xyz;
	float cai = 1.0 - smoothstep(0.1, 1.5, beira(p, viz));
	float torto = textureLod(ruido, w.xz * 0.37, 0.0).b - 0.5;
	float miudo = textureLod(ruido, w.xz * 0.9, 0.0).a - 0.5;
	float h = onda(p.y + torto * 0.06) * alto;
	VERTEX = vec3(p.x, (h * mix(0.3, 1.0, cai) + (torto * 0.03 + miudo * 0.028)) * cai + UV.y, p.y);
	float dz = (onda(p.y + 0.03) - onda(p.y - 0.03)) / 0.06 * alto * cai;
	NORMAL = normalize(vec3((torto + miudo) * 0.25, 1.0, -dz));
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
	aqui = p;
	dados = vec4(INSTANCE_CUSTOM.r, viz, floor(INSTANCE_CUSTOM.b * 255.0 + 0.5), INSTANCE_CUSTOM.a);
	altura = h / alto;
	mundo = w;
}

void fragment() {
	vec2 uv = mundo.xz * 0.62;
	vec4 r = texture(ruido, mundo.xz * 0.53);
	float fino = texture(ruido, mundo.xz * 1.9).a;
	float b = beira(aqui, dados.y);
	// a beira esfarela: torrões soltos em cima da grama
	if (b > 0.75 + (r.b * 0.7 + fino * 0.6)) discard;
	// molhado: escurece com a borda da poça irregular; a emenda com o quadrado seco não é uma linha reta
	float mv = dados.z;
	vec2 d = 0.5 - abs(aqui);
	float vx = aqui.x > 0.0 ? bit(mv, 1.0) : bit(mv, 2.0);
	float vz = aqui.y > 0.0 ? bit(mv, 4.0) : bit(mv, 8.0);
	float perto_x = 1.0 - smoothstep(0.0, 0.1, d.x + (r.g - 0.5) * 0.09);
	float perto_z = 1.0 - smoothstep(0.0, 0.1, d.y + (r.b - 0.5) * 0.09);
	float molha = dados.x;
	molha = mix(molha, 0.5 * (dados.x + vx), perto_x);
	molha = mix(molha, 0.5 * (molha + vz), perto_z);
	vec3 c = texture(cor_terra, uv).rgb;
	c *= mix(0.6, 1.16, smoothstep(0.0, 0.9, altura + (r.b - 0.5) * 0.3));       // fundo do sulco na sombra
	c *= mix(0.86, 1.12, r.r);
	// umidade fria no fundo, terra seca clara no alto
	c = mix(c * vec3(0.5, 0.42, 0.34), c * vec3(0.17, 0.115, 0.08), molha);
	c *= 1.0 - dados.w * 0.5 * (1.0 - smoothstep(0.05, 0.5, length(aqui * vec2(0.85, 1.0))));   // sombra de contato do pé
	// no Forward+ o acabamento da imagem escurece e avermelha: a mesma terra, compensada
	if (!OUTPUT_IS_SRGB) c *= mix(vec3(1.35, 1.62, 1.95), vec3(1.5, 1.45, 1.35), molha);
	// farelo da beira: mais claro e puxado para o verde da grama
	c = mix(c, c * vec3(0.86, 1.02, 0.7) + vec3(0.006, 0.014, 0.0), smoothstep(0.5, 1.5, b) * 0.6);
	c = mix(c, vec3(0.62, 0.68, 0.74), geada * 0.55 * smoothstep(0.45, 0.95, altura + fino * 0.3));
	ALBEDO = OUTPUT_IS_SRGB ? para_srgb(c) : c;
	NORMAL_MAP = texture(normal_terra, uv).rgb;
	NORMAL_MAP_DEPTH = mix(0.75, 0.55, molha);
	ROUGHNESS = mix(1.0, 0.5 + 0.3 * r.b, molha);
	SPECULAR = mix(0.15, 0.45, molha);
}
