// Halo do ar em volta de lampiões, velas e fogueiras (scripts/graficos/volumetrica.gd): um cartão redondo virado para
// a câmera por luz, num MultiMesh só. COLOR.rgb = cor já com a força; INSTANCE_CUSTOM: raio (m), quanto sobe (fumaça).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

varying float v_sobe;

void vertex() {
	vec4 o = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float r = INSTANCE_CUSTOM.x;
	v_sobe = INSTANCE_CUSTOM.y;
	vec2 q = UV * r;
	q.y *= 1.0 + v_sobe * step(0.0, UV.y);
	// um pouco para a câmera: na ortogonal não muda de lugar na tela e o poste não corta o halo ao meio
	POSITION = PROJECTION_MATRIX * (o + vec4(q, 0.8, 0.0));
}

void fragment() {
	float r2 = min(dot(UV, UV), 1.0);
	// miolo claro e cauda larga, zerada na beira do cartão
	float w = 1.0 - r2;
	float l = w * w * (0.35 + 0.65 / (1.0 + r2 * 14.0));
	vec3 c = COLOR.rgb * l;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.75)) * 1.5;
}
