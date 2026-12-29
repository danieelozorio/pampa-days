// Poça de luz no chão: o clarão das janelas acesas e o dos postes que ficaram fora do orçamento de luzes
// (scripts/graficos/luzes.gd). Barata: um MultiMesh por lugar, sem textura e sem conta de luz, só soma.
// COLOR.rgb = cor já com a força; COLOR.a = 0 janela (UV.y 0 na parede, 1 longe), 1 poste (redonda).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float forca = 0.0;

void vertex() {
	// puxa a poça para perto da câmera: na ortogonal ela não muda de lugar na tela e não afunda no relevo,
	// no degrau nem no piso da varanda
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.3, 0.0));
}

void fragment() {
	float l;
	if (COLOR.a > 0.5) {
		// E ~ h / (h² + r²)^1,5, com a borda da poça zerada
		float r = length(UV - 0.5) * 2.0;
		float q = 1.0 + r * r * 5.0;
		float w = max(1.0 - r * r, 0.0);
		l = w * w / (q * sqrt(q));
	} else {
		float v = UV.y;
		float x = abs(UV.x - 0.5) * 2.0;
		l = smoothstep(0.0, 0.12, v) * (1.0 - v) * (1.0 - v);
		l *= 1.0 - smoothstep(mix(0.35, 0.40, v), mix(0.62, 1.0, v), x);
	}
	vec3 c = COLOR.rgb * l * forca;
	// no Compatibility a soma é feita já em sRGB; no Forward+ é linear e a mesma cor sairia clara e lavada
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.75));
}
