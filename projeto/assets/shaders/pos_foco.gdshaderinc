// Profundidade de campo (agente 16). foco() devolve a cor já desfocada no ponto uv.
vec3 foco(vec2 uv, vec2 px) {
	return textureLod(tela, uv, 0.0).rgb;
}
