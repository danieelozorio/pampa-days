// Desfoque de movimento da câmera (agente 17). Lê a imagem por foco().
// Os números vêm de graficos/movimento.gd: a câmera ortogonal dá o mesmo vetor à tela toda.
uniform float mov_forca = 0.0;            // 0: só confere o if
uniform vec2 mov_vetor = vec2(0.0);       // rastro inteiro, em uv
uniform vec2 mov_cresce = vec2(0.0);      // zoom e inclinação: rastro a mais por uv a partir do centro
uniform vec2 mov_juca = vec2(0.5);        // centro do Juca (ou do cavalo) na tela
uniform vec2 mov_raio = vec2(10.0);       // 1 / raio da elipse nítida
const int MOV_AMOSTRAS = 6;

// 0 no Juca, 1 longe dele.
float mov_solto(vec2 uv) {
	return smoothstep(1.0, 2.4, length((uv - mov_juca) * mov_raio));
}

// Custo: 1 foco() com a câmera parada; andando, mais 6 leituras de `tela`. Onde o foco borra mais que o rastro
// vale só o foco, e onde o rastro ganha não se paga o foco: as amostras nítidas não desfazem o fundo desfocado.
vec3 movimento(vec2 uv, vec2 px) {
	if (mov_forca <= 0.0) {
		return foco(uv, px);
	}
	vec2 centro = uv - 0.5;
	// as bordas borram mais que o meio, onde se joga
	float peso = mov_solto(uv) * mix(0.4, 1.0, smoothstep(0.12, 0.5, length(centro)));
	vec2 rastro = (mov_vetor + centro * mov_cresce) * peso;
	float comp = length(rastro / px);
	float a = smoothstep(0.75, 1.75, comp);   // menos de um pixel: fica nítido
#ifdef FOCO_BORRAO
	// pos_foco diz o raio (px) do seu disco: compara a largura do disco com a do rastro
	float disco = foco_borrao(uv, px);
	a *= smoothstep(0.15, 0.85, comp * comp / (comp * comp + 3.0 * disco * disco + 1e-6));
#endif
	if (a <= 0.0) {
		return foco(uv, px);
	}
	// ruído de gradiente intercalado: desencontra as amostras de pixels vizinhos
	float r = fract(52.9829189 * fract(dot(floor(uv / px), vec2(0.06711056, 0.00583715)))) - 0.5;
	vec3 soma = textureLod(tela, uv, 0.0).rgb;
	float n = 1.0;
	for (int i = 0; i < MOV_AMOSTRAS; i++) {
		vec2 p = uv + rastro * ((float(i) + 0.5 + r) / float(MOV_AMOSTRAS) - 0.5);
		float s = mov_solto(p);   // o Juca não escorre para o chão em volta
		soma += textureLod(tela, p, 0.0).rgb * s;
		n += s;
	}
	soma /= n;
	return a >= 1.0 ? soma : mix(foco(uv, px), soma, a);
}
