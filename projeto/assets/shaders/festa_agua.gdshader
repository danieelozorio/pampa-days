// Água dos minijogos das festas (natação, pesca, virada): ondinhas que se cruzam, fundo que aparece perto da câmera
// e o céu refletido de longe. Mundo próprio, sem a máscara nem o espelho d'água dos mapas.
shader_type spatial;
render_mode blend_mix, diffuse_lambert, specular_schlick_ggx;

uniform vec4 cor = vec4(0.25, 0.52, 0.72, 0.82);   // em sRGB
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

varying vec2 p;

void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	vec4 a = texture(ruido, p * vec2(0.055, 0.11) + TIME * vec2(0.013, 0.021));
	vec4 b = texture(ruido, p * vec2(0.13, 0.21) - TIME * vec2(0.024, 0.011));
	vec2 onda = vec2(a.g + b.b - 1.0, a.b + b.a - 1.0);
	float crista = a.a * 0.5 + b.g * 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(onda.x * 0.9, 1.0, onda.y * 0.9, 0.0)).xyz);
	float longe = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(cor.rgb * vec3(0.78, 0.94, 0.97), cor.rgb * vec3(1.02, 1.10, 1.06), smoothstep(0.30, 0.70, crista));
	c = mix(c, cor.rgb * 0.6 + vec3(0.30, 0.34, 0.36) * (cor.r + cor.g + cor.b) * 0.66, longe * 0.55);
	// filete claro na crista da ondinha
	c += (cor.r + cor.g + cor.b) * 0.10 * smoothstep(0.60, 0.66, crista) * (1.0 - smoothstep(0.66, 0.72, crista));
	c = clamp(c, 0.0, 1.0);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = clamp(mix(cor.a, 1.0, longe * 0.7), 0.0, 1.0);
	ROUGHNESS = 0.16;
	SPECULAR = 0.5;
}
