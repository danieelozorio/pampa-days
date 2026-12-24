// Mancha de sombra macia sob um personagem (contato com o chão). Barata: sem luz, só mistura.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float forca = 0.5;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.05, 0.04, 0.03);
	ALPHA = smoothstep(1.0, 0.15, d) * forca;
}
