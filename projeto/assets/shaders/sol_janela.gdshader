// Sol (ou luar) que entra pela janela de uma sala (scripts/graficos/volumetrica.gd): o feixe no ar e a mancha no piso
// na mesma malha. O feixe é o prisma da vidraça empurrado na direção da luz; o pixel calcula quantos metros de feixe a
// câmera atravessa (raio contra caixa, no espaço inclinado em que o prisma é um cubo), por isso a borda sai macia
// sozinha e não há cartão para aparecer de cima. Sem textura e sem ler a profundidade.
// A malha é o cubo de 0 a 1 (vidraça em x e y, caminho da luz em z) e, com UV2.x = 1, o quadrado do piso.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 canto = vec3(0.0);       // canto de baixo à esquerda da vidraça, no mundo
uniform vec2 vidraca = vec2(1.0);     // largura e altura
uniform vec3 rumo = vec3(0.0, -0.6, 0.8);   // para onde a luz vai (z sempre positivo: a janela é na parede do fundo)
uniform vec4 sala = vec4(0.0, 0.0, 7.0, 5.0);   // x0, z0, x1, z1 do piso
uniform float piso = 0.0;
uniform vec3 cor : source_color = vec3(1.0, 0.9, 0.7);
uniform float forca_ar = 0.0;
uniform float forca_piso = 0.0;
uniform float tempo = 0.0;

varying vec3 mundo;
varying float v_piso;

const float FOLGA = 0.25;   // sobra em volta da mancha do piso para a penumbra

// Do mundo para o cubo inclinado: x e y na vidraça (0 a 1), z = metros andados pela luz.
vec3 no_cubo(vec3 q) {
	float t = q.z / rumo.z;
	return vec3((q.x - rumo.x * t) / vidraca.x, (q.y - rumo.y * t) / vidraca.y, t);
}

void vertex() {
	v_piso = UV2.x;
	float puxa = 0.0;
	if (UV2.x > 0.5) {
		vec2 uv = mix(vec2(-FOLGA), vec2(1.0 + FOLGA), VERTEX.xy);
		vec3 q = canto + vec3(uv * vidraca, 0.0);
		mundo = q + rumo * ((q.y - piso) / -rumo.y);
		puxa = 0.08;   // por cima dos tapetes
	} else {
		float compr = (canto.y + vidraca.y - piso) / -rumo.y;
		mundo = canto + vec3(VERTEX.xy * vidraca, 0.0) + rumo * compr * VERTEX.z;
	}
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(mundo, 1.0) + vec4(0.0, 0.0, puxa, 0.0));
}

// Caixa macia de 0 a 1.
float macia(float x, float s) {
	return smoothstep(-s, s, x) * (1.0 - smoothstep(1.0 - s, 1.0 + s, x));
}

void fragment() {
	float a;
	if (v_piso > 0.5) {
		vec3 c = no_cubo(mundo - canto);
		float s = 0.05 + 0.03 * c.z;             // a penumbra abre com a distância
		a = macia(c.x, s) * macia(c.y, s);
		// a cruz do caixilho
		a *= 1.0 - 0.6 * (1.0 - smoothstep(0.02, 0.02 + s, abs(c.x - 0.5)));
		a *= 1.0 - 0.6 * (1.0 - smoothstep(0.02, 0.02 + s, abs(c.y - 0.5)));
		vec2 d = min(mundo.xz - sala.xy, sala.zw - mundo.xz);
		a *= step(0.0, min(d.x, d.y)) * forca_piso;
	} else {
		vec3 olhar = -INV_VIEW_MATRIX[2].xyz;
		vec3 p = no_cubo(mundo - canto);
		vec3 r = no_cubo(olhar);
		// entrada e saída em metros, a partir da face da frente do prisma
		vec2 su = (step(0.0, r.xy) - p.xy) / (r.xy + step(abs(r.xy), vec2(0.0001)) * 0.0001);
		float sai = min(su.x, su.y);
		if (r.z < 0.0) {
			sai = min(sai, p.z / -r.z);              // a parede da janela
		}
		sai = min(sai, (mundo.y - piso) / -olhar.y);   // o piso
		float vx = olhar.x + step(abs(olhar.x), 0.0001) * 0.0001;
		float x0 = (sala.x - mundo.x) / vx;            // as paredes dos lados
		float x1 = (sala.z - mundo.x) / vx;
		float entra = max(0.0, min(x0, x1));
		sai = min(sai, max(x0, x1));
		float m = max(sai - entra, 0.0);
		vec3 meio = p + r * (entra + m * 0.5);
		float risca = 0.85 + 0.15 * sin(meio.x * 17.0 + sin(tempo * 0.21) * 1.5) * sin(meio.y * 9.0 + tempo * 0.13);
		a = (1.0 - exp(-m * 1.4)) * risca * exp(-meio.z * 0.32) * forca_ar;
	}
	vec3 c = cor * a;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.75)) * 2.2;
}
