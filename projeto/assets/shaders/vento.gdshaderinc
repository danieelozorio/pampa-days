// O vento do Pampa: um só para o campo todo (capim, lavouras, copas), para a rajada atravessar o cenário inteiro
// em sequência. A rajada é uma faixa que anda no rumo VENTO_DIR; o lugar da planta diz quando a faixa chega nela.
const vec2 VENTO_DIR = vec2(0.916, 0.401);

// 0 = calmaria, 1 = no meio da rajada. p: posição do pé da planta no mundo (x, z).
float vento_rajada(vec2 p, float t) {
	float ao_longo = dot(p, VENTO_DIR);
	float de_lado = dot(p, vec2(-VENTO_DIR.y, VENTO_DIR.x));
	float larga = 0.5 + 0.5 * sin(ao_longo * 0.24 - t * 1.15 + sin(de_lado * 0.17) * 1.5);
	float curta = 0.5 + 0.5 * sin(ao_longo * 0.71 - t * 2.1 + sin(de_lado * 0.43 + 1.3) * 1.2);
	return smoothstep(0.42, 1.0, larga * 0.8 + curta * 0.2);
}

// -1 a 1: balanço próprio de cada planta, fora de fase com as vizinhas. ritmo: 1 = arbusto; maior = mais leve.
float vento_balanco(vec2 p, float t, float ritmo) {
	float fase = p.x * 0.83 + p.y * 0.61 + sin(p.x * 1.7 + p.y * 2.3) * 0.9;
	return sin(t * ritmo + fase) * 0.68 + sin(t * ritmo * 2.3 + fase * 1.7) * 0.32;
}
