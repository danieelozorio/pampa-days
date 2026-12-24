shader_type spatial;
render_mode unshaded;
// Fundo da sala em corte: chão de terra batida quente que escurece suavemente para longe, com um leve brilho de lampião no centro.
uniform vec3 perto : source_color = vec3(0.30, 0.20, 0.13);
uniform vec3 longe : source_color = vec3(0.055, 0.04, 0.05);
uniform vec2 centro = vec2(0.0);
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	float d = length(wp.xz - centro);
	float t = smoothstep(4.0, 22.0, d);
	vec3 c = mix(perto, longe, t);
	c *= 1.0 + 0.08 * sin(wp.x * 3.1) * sin(wp.z * 2.7);   // manchas suaves de terra
	ALBEDO = c;
}
