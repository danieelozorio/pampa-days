shader_type canvas_item;
// Acabamento de tela cheia: vinheta suave e leve calor nas luzes / frio nas sombras.
uniform float vinheta : hint_range(0.0, 1.0) = 0.32;
uniform sampler2D tela : hint_screen_texture, filter_linear;
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c += vec3(0.035, 0.015, -0.03) * smoothstep(0.45, 0.9, l);
	c += vec3(-0.015, 0.0, 0.03) * (1.0 - smoothstep(0.0, 0.4, l));
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - vinheta * smoothstep(0.35, 0.85, length(d * vec2(1.1, 1.0)));
	COLOR = vec4(c, 1.0);
}
