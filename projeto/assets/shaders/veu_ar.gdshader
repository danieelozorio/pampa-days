// Véu de ar perto do chão (scripts/graficos/atmosfera.gd): a neblina baixa da manhã e a bruma dourada do fim
// da tarde. São de uma a três folhas deitadas, numa malha só, que acompanham a câmera. Cada folha lê uma vez o
// ruído do chão e uma vez o mapa de "perto da água". Perto do Juca o véu abre. Só é desenhado quando há véu.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D umido : filter_linear, repeat_disable, hint_default_black;   // 1 na água, 0 a 9 m dela
uniform vec4 umido_area = vec4(0.0, 0.0, 64.0, 36.0);   // x, z do canto e tamanho em metros
uniform vec3 cor_neblina : source_color = vec3(0.85, 0.9, 0.95);
uniform vec3 cor_halo : source_color = vec3(1.0, 0.75, 0.45);
uniform float neblina = 0.0;       // cobertura da neblina, já dividida pelas folhas
uniform float halo = 0.0;          // força da bruma do lado do sol, idem
uniform vec2 rumo_sol = vec2(1.0, 0.0);   // para onde está o sol, no chão
uniform vec2 centro = vec2(0.0);
uniform float raio = 14.0;         // meia largura do que a câmera vê
uniform vec3 juca = vec3(0.0);
uniform float tempo = 0.0;

varying vec3 mundo;
varying float v_halo;
varying float v_folha;

// Mie de verdade espalha para a frente: o brilho cresce para o lado do sol (Henyey-Greenstein, de 0 a 1; g menor que o
// do ar de verdade, para o brilho não virar um risco na beirada da tela).
float mie(float mu) {
	const float g = 0.35;
	return 0.309 * (pow(1.0 + g * g - 2.0 * g * mu, -1.5) - 0.406);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_folha = UV2.x;
	v_halo = dot(mundo.xz - centro, rumo_sol) / raio;
}

void fragment() {
	vec2 p = mundo.xz;
	// cada folha anda num passo, senão as três se mexem como uma placa só
	vec2 q = p / 34.0 + vec2(tempo * 0.0045, tempo * 0.0016) * (1.0 + v_folha * 0.6) + v_folha * vec2(0.37, 0.61);
	vec4 n = texture(ruido, q);
	float fiapo = smoothstep(0.30, 0.72, n.r * 0.55 + n.g * 0.30 + n.b * 0.15);
	float agua = texture(umido, (p - umido_area.xy) / umido_area.zw).r;
	float aberto = smoothstep(1.2, 4.6, distance(vec3(p.x, mundo.y * 0.5, p.y), vec3(juca.x, juca.y, juca.z)));
	float a_neb = neblina * mix(0.22, 1.0, fiapo) * mix(0.62, 1.35, agua) * mix(0.12, 1.0, aberto);
	float a_halo = halo * mie(clamp(v_halo, -1.0, 1.0)) * mix(0.75, 1.0, fiapo) * mix(0.3, 1.0, aberto);
	float a = a_neb + a_halo;
	ALBEDO = mix(cor_neblina, cor_halo, a_halo / max(a, 0.0001));
	ALPHA = clamp(a, 0.0, 0.8);
}
