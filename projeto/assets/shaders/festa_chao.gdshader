// Chão dos minijogos das festas: capim e terra com as mesmas texturas do mapa, em manchas que se misturam.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 cor = vec3(0.4, 0.5, 0.25);       // em sRGB
uniform float terra = 0.0;                      // 0 campo, 1 terra batida
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_det : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terra_det : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 p;

void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	vec4 largo = texture(ruido, p / 31.0);
	vec4 perto = texture(ruido, p / 9.0 + 0.37);
	float capim = texture(grama_det, p / 2.6).r - 0.45;
	float barro = texture(terra_det, p / 3.4).r - 0.49;
	// a terra aparece em falhas no campo, e o capim invade a beira da terra batida
	float m = smoothstep(0.42, 0.62, terra * 0.75 + largo.g * 0.45 + (perto.b - 0.5) * 0.45 + capim * 0.25 - 0.02);
	vec3 verde = mix(cor, cor * vec3(0.80, 1.02, 0.62), terra);
	vec3 chao = mix(cor * vec3(1.22, 1.02, 0.86), cor, terra);
	vec3 c = mix(verde * (1.0 + capim * 1.5), chao * (1.0 + barro * 0.9), m);
	c *= 0.80 + 0.40 * largo.r;
	c = mix(c, c * vec3(1.10, 1.06, 0.80), smoothstep(0.5, 0.7, perto.r) * 0.6);
	c = clamp(c, 0.0, 1.0);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
	float inclina = mix(capim, barro, m);
	NORMAL = normalize((VIEW_MATRIX * vec4((perto.a - 0.5) * 0.35 + inclina * 0.25, 1.0, (perto.g - 0.5) * 0.35 - inclina * 0.25, 0.0)).xyz);
}
