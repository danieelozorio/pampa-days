// Reflexo da cena na água (agente 10). Quem inclui este arquivo ganha três uniforms; graficos/reflexos.gd os
// preenche sozinho em todo material de água do sítio e dos lugares (não precisa de [shader_globals]).
// `uv` = SCREEN_UV, `desvio` = quanto a ondulação empurra a leitura (em fração da tela; 0.01 a 0.02 já balança bem).
// Devolve rgb já no espaço do ALBEDO (a luz da cena já está nele: ponha em EMISSION) e a = quanto há de reflexo
// ali (0 = nada refletido ou opção desligada: use só o céu). Uma leitura de textura; nenhuma quando desligado.
uniform sampler2D reflexo_tex : repeat_disable, filter_linear, hint_default_transparent;
uniform vec4 reflexo_mapa = vec4(1.0, 1.0, 0.0, 0.0);   // SCREEN_UV -> uv do espelho (escala, deslocamento)
uniform vec2 reflexo_liga = vec2(0.0);                    // x = força (0 desliga), y = 1: converter para luz linear

vec4 reflexo_cena(vec2 uv, vec2 desvio) {
	if (reflexo_liga.x <= 0.0) {
		return vec4(0.0);
	}
	vec2 p = (uv + desvio) * reflexo_mapa.xy + reflexo_mapa.zw;
	vec2 beira = smoothstep(vec2(0.0), vec2(0.02), min(p, 1.0 - p));   // some antes de acabar a imagem
	vec4 c = textureLod(reflexo_tex, p, 0.0);
	vec3 cor = c.rgb / max(c.a, 0.02);   // a borda vem misturada com o vazio
	if (reflexo_liga.y > 0.5) {
		cor = mix(cor / 12.92, pow((cor + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), cor));
	}
	return vec4(cor, c.a * beira.x * beira.y * reflexo_liga.x);
}
