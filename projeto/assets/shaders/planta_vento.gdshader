// Folhas das plantas da roça: degradê da base escura à ponta clara, um tom por planta
// (varia pela posição no mundo) e balanço leve ao vento, mais forte na ponta.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform vec3 base : source_color = vec3(0.16, 0.36, 0.12);
uniform vec3 ponta : source_color = vec3(0.45, 0.72, 0.22);
uniform float altura_ref = 0.5;
uniform float forca = 0.1;
uniform float velocidade = 1.7;
uniform float rugosidade = 0.9;   // folha lustrosa (erva-mate) usa valor baixo
varying float h;
varying float tom;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	h = clamp(VERTEX.y / altura_ref, 0.0, 1.0);
	tom = fract(sin(dot(floor(w.xz), vec2(12.9898, 78.233))) * 43758.5453);
	float fase = w.x * 0.9 + w.z * 0.7;
	float onda = sin(TIME * velocidade + fase) + 0.4 * sin(TIME * velocidade * 2.7 + fase * 1.6);
	VERTEX.x += onda * forca * h * h;
	VERTEX.z += onda * forca * 0.5 * h * h;
}

void fragment() {
	vec3 c = mix(base, ponta, smoothstep(0.0, 1.0, h));
	c *= mix(0.88, 1.12, tom);
	ALBEDO = c;
	ROUGHNESS = rugosidade;
	SPECULAR = mix(0.3, 0.7, 1.0 - rugosidade);
}
