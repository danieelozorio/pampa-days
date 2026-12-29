// Mancha de sombra macia no chão (contato). Barata: sem luz e sem textura, só mistura.
// sombras.gd põe a força, o tamanho e o lado (oposto ao sol) todo quadro; o material é o mesmo para todas.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
uniform float forca = 0.5;
uniform vec2 lado = vec2(0.0);      // para onde a mancha estica, em raios
uniform float raio = 1.0;
uniform bool predio = false;        // mancha retangular: a planta do prédio mais BEIRA de cada lado
const float BEIRA = 0.9;            // metros (igual a sombras.gd)
varying vec2 lugar;                 // metros a partir do centro
varying flat vec2 meia;             // metade da peça, em metros
void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec2 p = VERTEX.xz - centro.xz;
	if (!predio) {
		float r = max(length(p) * 0.7071, 0.001);   // os quatro cantos ficam a r * raiz de 2, com qualquer giro
		p *= raio;
		// a beira do lado do sol fica no lugar e a oposta anda
		p += lado * r * (0.5 + 0.5 * dot(p, normalize(lado + vec2(1e-5, 0.0))) / r);
	}
	lugar = p;
	meia = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX.xz = centro.xz + p;
}
void fragment() {
	float a;
	if (predio) {
		// escura até a parede e some em volta
		vec2 q = max(abs(lugar) - meia + BEIRA, 0.0) / BEIRA;
		a = 1.0 - smoothstep(0.0, 1.0, length(q));
	} else {
		float d = length(UV - 0.5) * 2.0;
		a = 1.0 - smoothstep(0.1, 1.0, d);
	}
	ALBEDO = vec3(0.05, 0.04, 0.03);
	ALPHA = a * forca;
}
