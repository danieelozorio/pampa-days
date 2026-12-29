// Vinheta do Ultra e do Cinematográfico (graficos/cor.gd). Contraste, balanço de branco, saturação e brilho não
// passam por aqui: vão no Environment, que já tem esse estágio, e funcionam em todos os presets sem outra tela cheia.
// O grão de meio degrau esconde as faixas que o escurecimento suave faria em 8 bits.
uniform float cor_vinheta = 0.0;   // quanto o canto escurece, 0 = nada

vec3 cor_final(vec3 c, vec2 uv, vec2 px) {
	if (cor_vinheta <= 0.0) {
		return c;
	}
	vec2 d = uv - 0.5;
	float q = smoothstep(0.16, 0.5, dot(d, d));   // zero no miolo, 1 só no canto
	float grao = fract(52.9829189 * fract(dot(floor(uv / px), vec2(0.06711056, 0.00583715)))) - 0.5;
	return c * (1.0 - cor_vinheta * q) + grao / 255.0;
}
