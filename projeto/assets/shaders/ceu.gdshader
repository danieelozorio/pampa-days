// Céu do pampa em luz linear: degradê da hora, nuvens, sol ou lua, estrelas, coxilhas no horizonte e o campo embaixo.
// A câmera nunca olha para ele: só serve de reflexo (água, metal, molhado, vidro) e de luz ambiente com direção
// (azul de cima, rebote do campo por baixo). scripts/graficos/ceu.gd escreve os uniforms só quando a luz mudou de
// verdade, porque cada escrita refaz o cubo de luz. Por isso aqui não entram TIME nem LIGHT0.
shader_type sky;

uniform vec3 topo = vec3(0.3, 0.5, 0.9);        // zênite, em luz linear (0..1: no navegador o cubo corta em 1)
uniform vec3 horizonte = vec3(0.7, 0.8, 0.9);
uniform vec3 chao = vec3(0.2, 0.2, 0.1);        // o campo iluminado visto de baixo: é o rebote quente
uniform vec3 cor_astro = vec3(1.0);             // sol de dia, lua de noite
uniform vec3 astro = vec3(0.0, 1.0, 0.0);       // direção do chão para o astro
uniform float forca_astro = 1.0;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform float nublado : hint_range(0.0, 1.0) = 0.3;
uniform vec2 vento = vec2(0.0);                 // quanto as nuvens já andaram hoje
uniform bool navegador = false;                 // no Compatibility o cubo guarda a cor em sRGB

float sorteio(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorteio(i), sorteio(i + vec2(1.0, 0.0)), f.x),
		mix(sorteio(i + vec2(0.0, 1.0)), sorteio(i + vec2(1.0, 1.0)), f.x), f.y);
}

float nuvens(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.3 + 7.1) * 0.28 + ruido(p * 5.1 + 3.7) * 0.17;
}

vec3 para_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }

void sky() {
	vec3 d = EYEDIR;
	float az = atan(d.z, d.x);
	float perto = max(dot(d, astro), 0.0);
	// coxilhas: três ondas largas e baixas
	float serra = 0.035 + 0.016 * sin(az * 3.0 + 0.7) + 0.012 * sin(az * 7.0 + 2.1) + 0.006 * sin(az * 17.0);
	vec3 c;
	if (d.y > serra) {
		c = mix(horizonte, topo, pow(clamp(d.y, 0.0, 1.0), 0.5));
		// clarão em volta do astro, mais largo perto do horizonte (nascer e pôr)
		float baixo = 1.0 - smoothstep(0.3, 0.75, astro.y);
		c += cor_astro * forca_astro * (pow(perto, 24.0) * 0.16 + pow(perto, 5.0) * 0.10 * baixo) * (1.0 - 0.8 * nublado);
		vec2 estrela = d.xz / (d.y + 0.6) * 42.0;
		float brilho = sorteio(floor(estrela));
		c += vec3(0.8, 0.9, 1.0) * step(0.985, brilho) * (1.0 - smoothstep(0.1, 0.5, length(fract(estrela) - 0.5)))
			* noite * (1.0 - nublado) * 0.7;
		// nuvens: planas embaixo, claras do lado do astro
		vec2 p = d.xz / (d.y + 0.22) * 1.35 + vento;
		float n = nuvens(p);
		float cheia = smoothstep(0.68 - 0.55 * nublado, 0.86 - 0.35 * nublado, n) * smoothstep(serra, serra + 0.14, d.y);
		vec3 nuvem = mix(horizonte, vec3(dot(horizonte, vec3(0.33))), 0.45) * mix(1.12, 0.74, smoothstep(0.55, 0.95, n));
		nuvem += cor_astro * forca_astro * (0.10 + 0.22 * pow(perto, 4.0)) * (1.0 - nublado);
		c = mix(c, nuvem, cheia * 0.85);
		// o disco: grande e macio, para a água pegar o brilho mesmo com o cubo pequeno
		c += cor_astro * forca_astro * smoothstep(0.9965, 0.9988, perto) * (1.0 - cheia) * (1.0 - nublado) * mix(5.0, 1.6, noite);
	} else {
		// morro ao longe na névoa do horizonte; embaixo, o campo
		float longe = smoothstep(-0.22, serra, d.y);
		c = mix(chao, horizonte * 0.62, longe * 0.7);
	}
	COLOR = navegador ? para_srgb(clamp(c, 0.0, 1.0)) : c;
}
