shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// Contorno de personagem (casco invertido) como material_overlay: acompanha o esqueleto.
// A largura é em pixels da tela (cresce com a distância da câmera), então o Juca não some de longe.
uniform vec4 cor : source_color = vec4(0.16, 0.09, 0.05, 1.0);
uniform float pixels = 2.5;
uniform float pixel_mundo = 0.0011;   // tamanho de 1 pixel a 1 m da câmera (fov ~40°, 720p)

void vertex() {
	float d = max(0.5, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	float escala = length(MODEL_MATRIX[0].xyz);
	VERTEX += normalize(NORMAL) * (pixels * pixel_mundo * d / escala);
}

void fragment() {
	ALBEDO = cor.rgb;
}
