shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// Contorno de personagem (casco invertido) como material_overlay: acompanha o esqueleto.
// A largura é em pixels da tela (cresce com a distância da câmera), então o Juca não some de longe.
uniform vec4 cor : source_color = vec4(0.16, 0.09, 0.05, 1.0);
uniform float pixels = 2.5;
uniform float pixel_mundo = 0.0011;   // tamanho de 1 pixel a 1 m da câmera (fov ~40°, 720p)

uniform bool na_tela = false;          // gente: largura em pixels de verdade, também na câmera sem perspectiva do jogo

void vertex() {
	float d = max(0.5, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	float escala = length(MODEL_MATRIX[0].xyz);
	float larg = pixels * pixel_mundo * d;
	if (na_tela) {
		larg = pixels * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : d);
	}
	// alfa 0 na cor do vértice (rosto pintado, Rostos.modelar): o casco encolhe para dentro e não risca o rosto
	VERTEX += normalize(NORMAL) * (COLOR.a < 0.5 ? -0.004 : larg / escala);
}

void fragment() {
	ALBEDO = cor.rgb;
}
