// Raios de luz de tela (agente 14): passa direto, de propósito. O sol nunca está na tela (a câmera olha 50° para
// baixo), então o borrão radial clássico não tem de onde sair; o clarão do lado do sol já é do véu de ar
// (veu_ar.gdshader) e os feixes são malhas ou névoa de verdade (scripts/graficos/volumetrica.gd), que passam por trás
// das casas e das pessoas. Um terceiro clarão aqui só lavaria a imagem e custaria uma tela cheia no navegador.
vec3 raios(vec3 c, vec2 uv, vec2 px) {
	return c;
}
