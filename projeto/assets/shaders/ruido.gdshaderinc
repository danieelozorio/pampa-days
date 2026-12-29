// Ruído e cores do chão, comuns ao sítio (terreno.gdshader) e aos lugares de fora (lugar.gdshader).
//
// Nada de hash por pixel: tudo sai de terreno_ruido.png (sitio/gerar.py), que guarda quatro ruídos que
// repetem sem emenda, cada canal com o dobro da frequência do anterior (4, 8, 16 e 32 células por volta).
// Cada leitura já traz quatro oitavas, então três leituras cobrem de 11 m a 8 cm:
//   ra (46 m)   r 11 m    g 5,7 m   b 2,9 m   a 1,4 m   manchas de campo
//   rb (11 m)   r 2,8 m   g 1,4 m   b 0,7 m   a 0,34 m  touceiras e retalhos (com domain warping)
//   rc (2,6 m)  r 0,65 m  g 0,33 m  b 0,16 m  a 0,08 m  borda roída, falhas, torrões
// O warping (rb deslocado por ra) entorta as manchas e faz a volta de 11 m não aparecer.
// graficos/ruido.gd repete `campo_seco` e `campo_vicoso` para quem planta o capim.

// (sem filtro anisotrópico: são manchas macias e a leitura fica bem mais barata)
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
// detalhe de perto (ferramentas/texturas_chao.py): folhas de grama e pedrisco/torrões.
// São lidas com textureLod, dentro de um if (ali a derivada automática não vale): o nível do mipmap sai de
// Ruidos.passo. De longe as folhas menores que um pixel viram a cor média em vez de cintilar.
uniform sampler2D grama_det : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_det : filter_linear_mipmap, repeat_enable;
uniform float forca_detalhe = 0.85;
// opção "Texturas" (graficos/ruido.gd): 0 baixa (sem micro-relevo nem segunda escala), 1 média, 2 alta
uniform int qualidade = 2;
// rachaduras e torrões da terra seca (ferramentas/texturas_altura.py): RG = inclinação, B = fresta.
// Só na opção 2; graficos/micro.gd carrega a imagem.
uniform sampler2D terra_seca : hint_default_black, filter_linear_mipmap, repeat_enable;

// grama (main.aplicar_estacao troca as três a cada estação)
uniform vec3 grama_quente : source_color = vec3(0.588, 0.686, 0.243);   // #96AF3E
uniform vec3 grama : source_color = vec3(0.498, 0.596, 0.192);          // #7F9831
uniform vec3 grama_fechada : source_color = vec3(0.388, 0.482, 0.173);  // #637B2C
// terra
uniform vec3 terra_centro : source_color = vec3(0.820, 0.690, 0.478);   // #D1B07A
uniform vec3 terra_borda : source_color = vec3(0.682, 0.541, 0.290);    // #AE8A4A
uniform vec3 terra_umida : source_color = vec3(0.494, 0.365, 0.227);    // #7E5D3A
uniform vec3 batida : source_color = vec3(0.718, 0.659, 0.427);         // #B7A86D
uniform vec3 barranco : source_color = vec3(0.651, 0.486, 0.282);       // #A67C48

const mat2 GIRO = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

struct Ruidos {
	vec4 a;
	vec4 b;
	vec4 c;
	float grao;
	float passo;   // tamanho de um pixel no chão, em metros
};

Ruidos ler_ruidos(vec2 p) {
	Ruidos r;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	r.passo = sqrt(abs(dx.x * dy.y - dx.y * dy.x)) + 1e-5;
	r.a = texture(ruido, p / 46.0);
	r.b = texture(ruido, p / 11.0 + (r.a.ba - 0.5) * 0.09);
	r.c = texture(ruido, p / 2.6);
	r.grao = r.c.a;
	if (qualidade > 0) {
		r.grao = texture(ruido, p / 0.9).a;
	}
	return r;
}

// nível do mipmap de uma imagem de 512 que cobre `metros`; meio nível mais nítida que o normal
float nivel_mip(float passo, float metros) {
	return max(log2(passo * 512.0 / metros) - 0.5, 0.0);
}

// o mipmap também tira contraste: devolve parte (nunca mais do que a imagem tinha de perto)
float contraste_mip(float passo) {
	return 1.0 + 0.22 * clamp(log2(passo / 0.004), 0.0, 4.0);
}

// ---- detalhe em duas escalas giradas. O peso de cada uma varia com o ruído: onde uma repetiria, entra a outra.
// devolve (brilho, tom ou pedra, altura, altura só da primeira escala: micro_relevo parte dela)
vec4 detalhe_grama(vec2 p, Ruidos r) {
	vec3 d = textureLod(grama_det, p / 1.5, nivel_mip(r.passo, 1.5)).rgb;
	float h = d.b;
	if (qualidade > 0) {
		d = mix(d, textureLod(grama_det, GIRO * p / 0.85 + 0.37, nivel_mip(r.passo, 0.85)).rgb, mix(0.12, 0.72, smoothstep(0.35, 0.65, r.b.b)));
	}
	d.r = mix(1.0, 1.0 + (d.r - 0.5) * 2.0 * contraste_mip(r.passo), forca_detalhe);
	return vec4(d, h);
}

vec4 detalhe_terra(vec2 p, Ruidos r) {
	vec3 d = textureLod(terra_det, p / 1.2, nivel_mip(r.passo, 1.2)).rgb;
	float h = d.b;
	if (qualidade > 0) {
		vec3 d2 = textureLod(terra_det, GIRO * p / 2.3 + 0.61, nivel_mip(r.passo, 2.3)).rgb;
		float s = mix(0.1, 0.65, smoothstep(0.35, 0.65, r.b.b));
		d = vec3(mix(d.r, d2.r, s), max(d.g * (1.0 - s * 0.6), d2.g * (0.4 + s)), d.b);
	}
	d.r = mix(1.0, 1.0 + (d.r - 0.5) * 2.0 * contraste_mip(r.passo), forca_detalhe);
	return vec4(d, h);
}

// ---- manchas do campo: capim seco nas partes altas, viçoso nas baixadas (0 a 1)
float campo_seco(vec4 a, vec4 b) {
	return smoothstep(0.50, 0.70, a.g * 0.55 + b.r * 0.30 + b.b * 0.15);
}
float campo_vicoso(vec4 a, vec4 b) {
	return smoothstep(0.52, 0.72, (1.0 - a.g) * 0.45 + a.b * 0.25 + b.g * 0.30);
}

// Tudo parte das cores da estação: seco e viçoso só puxam o tom.
vec3 cor_grama(Ruidos r, vec4 det) {
	float manchas = smoothstep(0.25, 0.75, r.a.r * 0.6 + r.b.g * 0.4);
	vec3 cor = mix(grama_fechada * 0.92, grama, smoothstep(0.0, 0.55, manchas));
	cor = mix(cor, grama_quente, smoothstep(0.6, 1.0, manchas) * 0.7);
	float l = dot(cor, vec3(0.30, 0.59, 0.11));
	cor = mix(vec3(l), cor, 0.92);
	cor = mix(cor, l * vec3(1.32, 1.04, 0.42), campo_seco(r.a, r.b) * 0.55);
	cor *= mix(vec3(1.0), vec3(0.74, 0.86, 0.70), campo_vicoso(r.a, r.b));
	cor *= 0.86 + 0.24 * r.c.b;
	cor *= 0.96 + 0.08 * step(0.72, r.grao);
	// folhas: claras em pé, sombra entre elas; umas amareladas, outras azuladas
	cor *= det.r * mix(vec3(1.07, 1.03, 0.82), vec3(0.9, 1.0, 1.05), det.g);
	// falhas: a terra aparece em manchinhas entre as touceiras
	float falha = smoothstep(0.60, 0.70, r.b.b * 0.45 + r.c.r * 0.35 + r.c.g * 0.20);
	return mix(cor, terra_umida * (0.75 + 0.45 * r.c.b) * det.r, falha * 0.5);
}

// ---- trilha: borda roída, borda úmida, centro claro; poças secas, poeira e pedrisco no caminho todo
float borda_trilha(float m, Ruidos r) {
	return m + (r.c.b - 0.5) * 0.16 + (r.c.r - 0.5) * 0.12 + (r.b.g - 0.5) * 0.14 + (r.grao - 0.5) * 0.09;
}

vec3 cor_trilha(float t, Ruidos r, vec4 det) {
	vec3 c = mix(terra_borda, terra_centro, smoothstep(0.52, 0.8, t));
	c = mix(terra_umida, c, smoothstep(0.49, 0.56, t) * 0.75 + 0.25);
	// manchas largas: terra mais úmida e escura, poeira mais clara
	float umida = smoothstep(0.48, 0.70, r.b.r * 0.5 + r.b.b * 0.3 + r.c.r * 0.2);
	float po = smoothstep(0.52, 0.75, (1.0 - r.b.r) * 0.55 + r.a.a * 0.45);
	c = mix(c, terra_umida * 1.12, umida * 0.34);
	c = mix(c, terra_centro * 1.05, po * 0.35);
	c *= (0.88 + 0.20 * r.c.b) * det.r;
	c = mix(c, vec3(0.74, 0.70, 0.62) * det.r, det.g * 0.5);
	// pedrisco claro e escuro
	c = mix(c, terra_centro * 1.08, step(0.86, r.grao) * 0.4);
	return mix(c, terra_umida, step(r.grao, 0.1) * 0.35);
}

// ---- geada: some aos poucos, em manchas (as últimas a sumir ficam nas baixadas do ruído)
float peso_geada(float geada, float onde, Ruidos r) {
	float limiar = mix(r.b.g, r.c.b, 0.35);
	return smoothstep(limiar - 0.32, limiar + 0.08, geada * 1.1) * onde * clamp(geada * 8.0, 0.0, 1.0);
}

vec3 com_geada(vec3 cor, vec2 p, float peso, float pontas, Ruidos r) {
	cor = mix(cor, vec3(0.80, 0.86, 0.93) * (0.94 + 0.08 * r.grao), clamp(peso * pontas, 0.0, 0.86));
	// brilhinhos dos cristais
	vec2 cel = floor(p * 48.0);
	float brilho = step(0.992, fract(sin(dot(cel, vec2(12.9898, 78.233))) * 43758.5453)) * peso;
	return cor + vec3(0.22, 0.24, 0.26) * brilho;
}

// ---- sombras de nuvem passando devagar sobre o chão
float luz_nuvem(vec2 mundo, float tempo) {
	float n = texture(ruido, mundo / 70.0 + vec2(tempo * 0.006, tempo * 0.003)).r;
	if (qualidade > 0) {
		n = n * 0.6 + texture(ruido, mundo / 31.0 - vec2(tempo * 0.004, 0.0)).g * 0.4;
	}
	return 1.0 - 0.2 * smoothstep(0.45, 0.68, n) + 0.05 * (1.0 - smoothstep(0.3, 0.45, n));
}

// ---- micro-relevo do chão: inclinação (x, z) para somar no NORMAL_MAP. Só esta função mexe no relevo
// fino; `h_grama` e `h_terra` = o .a do detalhe já lido; `terra` = 0 folhas, 1 terra; `k` = força da ondulação miúda; `forca` = força do detalhe.
vec2 micro_relevo(vec2 p, Ruidos r, float h_grama, float h_terra, float terra, float k, float forca) {
	if (qualidade == 0) {
		return vec2(0.0);
	}
	vec2 inc = vec2(0.0);
	if (qualidade > 1) {
		const float e = 0.06;
		inc = (vec2(texture(ruido, (p + vec2(e, 0.0)) / 2.6).b, texture(ruido, (p + vec2(0.0, e)) / 2.6).b) - r.c.b) / e * k * 0.06;
	}
	// a diferença é tirada entre pixels, não entre texels: o relevo fica do tamanho que a tela mostra
	float ed = max(0.004, r.passo * 0.7);
	forca *= 1.0 + 60.0 * (ed - 0.004);   // o mipmap achata a altura; devolve parte
	float lg = nivel_mip(r.passo, 1.5);
	float lt = nivel_mip(r.passo, 1.2);
	vec2 g = vec2(0.0);
	vec2 t = vec2(0.0);
	if (terra < 0.98) {
		g = vec2(textureLod(grama_det, (p + vec2(ed, 0.0)) / 1.5, lg).b, textureLod(grama_det, (p + vec2(0.0, ed)) / 1.5, lg).b) - h_grama;
	}
	if (terra > 0.02) {
		t = vec2(textureLod(terra_det, (p + vec2(ed, 0.0)) / 1.2, lt).b, textureLod(terra_det, (p + vec2(0.0, ed)) / 1.2, lt).b) - h_terra;
	}
	return inc + mix(g * 0.35, t * 0.5, terra) / ed * forca * forca_detalhe;
}

// ---- terra seca rachada: devolve (inclinação x, z, fresta). `onde` = quanto de terra firme há no pixel.
// Só aparece nas manchas mais secas (as mesmas de poeira clara da trilha); a chuva fecha as rachaduras.
vec3 rachaduras(vec2 p, Ruidos r, float onde, float molhado) {
	float seca = smoothstep(0.46, 0.60, (1.0 - r.b.r) * 0.6 + r.a.a * 0.25 + r.c.r * 0.15);
	float peso = onde * seca * (1.0 - 0.75 * molhado);
	if (qualidade < 2 || peso < 0.02) {
		return vec3(0.0);
	}
	vec3 d = textureLod(terra_seca, p / 3.2, nivel_mip(r.passo, 3.2)).rgb;
	return vec3((d.rg - 0.5) * 2.0, d.b) * peso;
}

// ---- derivada do smoothstep(a, b, x)
float rampa(float a, float b, float x) {
	float u = clamp((x - a) / (b - a), 0.0, 1.0);
	return 6.0 * u * (1.0 - u) / (b - a);
}

// ---- beira da trilha: 7 cm abaixo da grama. `t` = máscara da trilha roída, sem o grão. A inclinação sai da
// máscara lida 12 cm adiante (duas leituras, só nesta faixa); dFdx/dFdy mostraria em listras os degraus
// de 8 bits da imagem.
const float BEIRA_A = 0.42;
const float BEIRA_B = 0.58;
vec2 beira_trilha(sampler2D masc, vec2 p, vec2 tam, float m, float t) {
	float d = rampa(BEIRA_A, BEIRA_B, t);
	if (d < 0.05) {
		return vec2(0.0);
	}
	vec2 g = vec2(textureLod(masc, (p + vec2(0.12, 0.0)) / tam, 0.0).r, textureLod(masc, (p + vec2(0.0, 0.12)) / tam, 0.0).r) - m;
	return clamp(g / 0.12 * d * -0.07, vec2(-0.6), vec2(0.6));
}
// 0 na faixa da beira, para rachadura e beira nunca lerem no mesmo pixel
float fora_da_beira(float t) {
	return 1.0 - smoothstep(BEIRA_A - 0.08, BEIRA_A, t) * (1.0 - smoothstep(BEIRA_B, BEIRA_B + 0.08, t));
}

// ---- normal do chão no mundo já com a inclinação. Não passa pelo NORMAL_MAP: a tangente das malhas do
// chão deixa a binormal em -z, e o relevo saía com a luz trocada no eixo z.
vec3 normal_chao(vec3 n, vec2 inc) {
	return normalize(n - vec3(inc.x, 0.0, inc.y) * n.y);
}
