// Erva-mate antiga, até o modelo novo dela entrar (roca.gd: _folha).
// Folhas das plantas da roça: degradê da base escura à ponta clara, um tom por planta
// (varia pela posição no mundo) e balanço leve ao vento, mais forte na ponta e nas rajadas
// (a mesma faixa que varre o capim, capim_vento.gdshader).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform vec3 base : source_color = vec3(0.16, 0.36, 0.12);
uniform vec3 ponta : source_color = vec3(0.45, 0.72, 0.22);
uniform float altura_ref = 0.5;
uniform float forca = 0.1;
uniform float velocidade = 1.7;
uniform float rugosidade = 0.9;   // folha lustrosa (erva-mate) usa valor baixo
varying vec3 cor;

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float h = clamp(VERTEX.y / altura_ref, 0.0, 1.0);
	float tom = fract(sin(dot(floor(w.xz), vec2(12.9898, 78.233))) * 43758.5453);
	float fase = w.x * 0.9 + w.z * 0.7;
	float onda = sin(TIME * velocidade + fase) + 0.4 * sin(TIME * velocidade * 2.7 + fase * 1.6);
	vec2 dir = vec2(0.916, 0.401);
	float rajada = smoothstep(0.45, 1.0, 0.5 + 0.5 * sin(dot(w.xz, dir) * 0.24 - TIME * 1.15 + sin(dot(w.xz, vec2(-dir.y, dir.x)) * 0.17) * 1.5));
	VERTEX.xz += vec2(1.0, 0.5) * (onda * (0.8 + 0.7 * rajada) + rajada * 0.6) * forca * h * h;
	cor = mix(base, ponta, h * h * (3.0 - 2.0 * h)) * mix(vec3(0.86, 0.90, 0.92), vec3(1.14, 1.10, 1.0), tom);
}

void fragment() {
	ALBEDO = cor;
	ROUGHNESS = rugosidade;
	SPECULAR = mix(0.3, 0.7, 1.0 - rugosidade);
}
