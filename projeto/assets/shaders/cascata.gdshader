// Cortina da cascata: fios de água caindo. UV.x atravessa a queda, UV.y desce em metros.
shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float altura_m = 4.4;

void fragment() {
	float desce = UV.y * altura_m;
	float t = TIME * 2.6;
	float f1 = texture(ruido, vec2(UV.x * 1.9, desce * 0.10 - t * 0.10)).g;
	float f2 = texture(ruido, vec2(UV.x * 4.3 + 0.4, desce * 0.17 - t * 0.19)).r;
	float fio = f1 * 0.55 + f2 * 0.45;
	float beira = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	float branco = smoothstep(0.40, 0.66, fio + UV.y * 0.16);
	ALBEDO = mix(vec3(0.36, 0.60, 0.66), vec3(0.94, 0.97, 0.97), branco);
	ALPHA = clamp(beira * (0.62 + 0.45 * branco) - (1.0 - beira) * smoothstep(0.55, 0.3, fio), 0.0, 1.0);
	ROUGHNESS = 0.45;
	EMISSION = vec3(0.05, 0.06, 0.065) * branco;
}
