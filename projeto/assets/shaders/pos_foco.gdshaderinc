// Profundidade de campo (graficos/foco.gd). foco() devolve a cor já desfocada no ponto uv.
//
// Câmera ortogonal olhando o chão de cima: a altura na tela dá a distância exata do chão até o plano em foco,
// então basta a tela (o mesmo desfoque no navegador e no Windows). foco.gd manda a faixa nítida (dos pés à folga
// acima do chapéu de quem está em foco); fora dela o círculo de confusão cresce em linha reta com a distância,
// como numa lente. A subida é bem menor que 1, então o disco de um ponto borrado nunca alcança a faixa nítida:
// quem está em foco não vaza para o fundo e não precisa de máscara.
//
// Custo: 1 leitura dentro da faixa, 17 fora dela. Chamar UMA vez por ponto; quem precisar de várias amostras
// (desfoque de movimento) deve ler as vizinhas direto de `tela`.
uniform vec2 foco_faixa = vec2(0.0, 1.0);  // alto e baixo da faixa nítida (SCREEN_UV.y)
uniform float foco_subida = 0.0;           // raio por distância à faixa (abertura / tan(inclinação)), em alturas de tela
uniform float foco_raio = 0.0;             // raio máximo, em alturas de tela; 0 = desligado
uniform float foco_luzes = 0.0;            // quanto os pontos de luz dominam o disco (bokeh)

// 16 pontos num disco (espiral de Vogel), espalhados por igual
const vec2 FOCO_DISCO[16] = {
	vec2(0.177, 0.0), vec2(-0.226, 0.207), vec2(0.035, -0.394), vec2(0.285, 0.371),
	vec2(-0.522, -0.093), vec2(0.495, -0.314), vec2(-0.166, 0.615), vec2(-0.315, -0.608),
	vec2(0.685, 0.250), vec2(-0.712, 0.294), vec2(0.343, -0.733), vec2(0.253, 0.809),
	vec2(-0.765, -0.443), vec2(0.898, -0.197), vec2(-0.547, 0.779), vec2(-0.127, -0.976)
};

// Raio do disco em pixels neste ponto, 0 = nítido (o desfoque de movimento compara com o rastro)
#define FOCO_BORRAO
float foco_borrao(vec2 uv, vec2 px) {
	if (foco_raio <= 0.0) {
		return 0.0;
	}
	float d = max(max(foco_faixa.x - uv.y, uv.y - foco_faixa.y), 0.0);
	// d*d/(d+folga): sai do zero sem deixar uma linha na beira da faixa
	float r = min(foco_subida * d * d / (d + 0.04), foco_raio) / px.y;
	return r < 0.35 ? 0.0 : r;
}

vec3 foco(vec2 uv, vec2 px) {
	vec3 c = textureLod(tela, uv, 0.0).rgb;
	float r = foco_borrao(uv, px);
	if (r <= 0.0) {
		return c;
	}
	const vec3 LUMA = vec3(0.299, 0.587, 0.114);
	float claro = max(dot(c, LUMA) - 0.6, 0.0);
	float p = 1.0 + foco_luzes * claro * claro;
	vec3 soma = c * p;
	float peso = p;
	vec2 passo = r * px;
	for (int i = 0; i < 16; i++) {
		vec3 a = textureLod(tela, uv + FOCO_DISCO[i] * passo, 0.0).rgb;
		claro = max(dot(a, LUMA) - 0.6, 0.0);
		p = 1.0 + foco_luzes * claro * claro;
		soma += a * p;
		peso += p;
	}
	return soma / peso;
}
