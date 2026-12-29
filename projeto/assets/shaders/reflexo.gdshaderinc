// Reflexo da cena na água (agente 10): graficos/reflexos.gd põe os uniforms globais do espelho.
// `uv` = SCREEN_UV, `desvio` = quanto a ondulação empurra a leitura (em fração da tela).
// Devolve rgb já no espaço do ALBEDO e a = quanto há de reflexo (0 = desligado, use só o céu).
vec4 reflexo_cena(vec2 uv, vec2 desvio) {
	return vec4(0.0);
}
