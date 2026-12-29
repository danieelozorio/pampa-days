// Densidade do ar perto do chão para a névoa volumétrica do Forward+ (scripts/graficos/volumetrica.gd). Mora numa caixa
// que acompanha a câmera: os 30 m vazios entre a câmera e as copas ficam sem névoa nenhuma e não lavam a imagem.
shader_type fog;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float densidade = 0.0;
uniform float piso = 0.0;
uniform float altura = 5.0;       // a densidade cai para um terço a cada tantos metros
uniform vec3 juca = vec3(0.0);
uniform vec3 sol = vec3(0.7, 0.5, -0.5);   // do chão para o sol
uniform float riscas = 0.0;       // 1: a densidade corre em faixas na direção do sol
uniform float tempo = 0.0;
uniform vec4 fogos[4];            // fogueiras: posição no mundo e força da fumaça

void fog() {
	vec3 p = WORLD_POSITION;
	float y = max(p.y - piso, 0.0);
	float n = textureLod(ruido, p.xz / 21.0 + vec2(tempo * 0.006 + y * 0.03, tempo * 0.002), 2.0).r;
	float d = densidade * exp(-y / altura) * mix(0.55, 1.35, n);
	// o mesmo ponto da "peneira" para todo o caminho de um raio: as faixas ficam alinhadas com o sol
	vec2 peneira = p.xz - sol.xz * (p.y - piso) / sol.y;
	float f = textureLod(ruido, peneira / 26.0 + vec2(tempo * 0.0012), 1.0).g;
	d *= mix(1.0, smoothstep(0.42, 0.68, f) * 2.6, riscas);
	d *= mix(0.35, 1.0, smoothstep(1.0, 4.0, distance(p, juca)));
	for (int i = 0; i < 4; i++) {
		// a fumaça sobe e abre; a luz do próprio fogo a acende por baixo
		vec3 q = p - fogos[i].xyz;
		q.xz -= vec2(0.25, 0.0) * max(q.y, 0.0);
		float r = 0.5 + 0.28 * max(q.y, 0.0);
		d += fogos[i].w * exp(-dot(q.xz, q.xz) / (r * r)) * smoothstep(-0.6, 0.3, q.y) * exp(-max(q.y, 0.0) * 0.45);
	}
	DENSITY = d;
	ALBEDO = vec3(1.0);
}
