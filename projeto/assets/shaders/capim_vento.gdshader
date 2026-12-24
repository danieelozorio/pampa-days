// Capim com balanço ao vento. A ponta (vértice mais alto) balança mais que a
// base, e cada tufo tem a fase pela posição no mundo (MODEL_MATRIX já é a
// transformação de cada cópia no MultiMesh), então o campo ondula.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform float forca = 0.07;
uniform float velocidade = 1.6;
uniform vec2 direcao = vec2(0.8, 0.35);
// cor da estação (Calendario.CAMPO): branco no verão, dourado no outono, palha no inverno
uniform vec3 tinta : source_color = vec3(1.0);
// geada: as pontas do capim ficam brancas de cristal (0 a 1)
uniform float geada = 0.0;
// posição do Juca (x, z, raio): o capim se deita para longe dele ao ser pisado
uniform vec3 pe = vec3(0.0, 0.0, -1.0);
varying float altura;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	altura = h;
	float fase = w.x * 0.35 + w.z * 0.22;
	float onda = sin(TIME * velocidade + fase) * 0.7 + sin(TIME * velocidade * 2.3 + fase * 1.7) * 0.3;
	vec3 d = (inverse(mat3(MODEL_MATRIX)) * vec3(direcao.x, 0.0, direcao.y));
	VERTEX += d * onda * forca * h * h * 4.0;
	vec2 fora = w.xz - pe.xy;
	float perto = smoothstep(pe.z, 0.0, length(fora)) * step(0.0, pe.z);
	vec3 empurra = inverse(mat3(MODEL_MATRIX)) * vec3(normalize(fora + vec2(0.001)).x, -0.35, normalize(fora + vec2(0.001)).y);
	VERTEX += empurra * perto * h * 0.9;
}

void fragment() {
	float g = geada * (0.35 + 0.55 * smoothstep(0.05, 0.5, altura));
	ALBEDO = mix(texture(textura, UV).rgb * tinta, vec3(0.82, 0.87, 0.92), g * 0.8);
	ROUGHNESS = mix(0.9, 0.6, g);
	SPECULAR = mix(0.2, 0.45, g);
}
