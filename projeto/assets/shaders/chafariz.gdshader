// Água do chafariz: os espelhos das bacias (COLOR.a = 0) e os fios que caem (COLOR.a = 1), numa chamada de desenho só.
// Espelho: UV = (raio onde os fios caem, quantos fios), COLOR.r = giro do primeiro fio em voltas.
// Fio: UV.x atravessa, UV.y desce de 0 a 1; COLOR.r muda o desenho de um fio para o outro.
shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_schlick_ggx;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 tom(vec3 c) { return c; }
#else
vec3 tom(vec3 c) { return pow(c, vec3(2.2)); }
#endif

varying vec3 local;

void vertex() { local = VERTEX; }

void fragment() {
	if (COLOR.a < 0.5) {
		float setor = TAU / UV.y;
		float r = length(local.xz);
		float a = mod(atan(local.z, local.x) - COLOR.r * TAU + setor * 0.5, setor) - setor * 0.5;
		vec2 p = vec2(cos(a), sin(a)) * r - vec2(UV.x, 0.0);
		float d = length(p);
		// anéis que saem de onde cada fio bate, e a marola do tanque inteiro
		float fase = d * 34.0 - TIME * 7.0;
		float forca = exp(-d * 5.5) * smoothstep(0.0, 0.05, d);
		float marola = sin(local.x * 11.0 + TIME * 1.7) + sin(local.z * 13.0 - TIME * 2.1) + sin((local.x + local.z) * 7.0 + TIME * 1.3);
		float espuma = smoothstep(0.17, 0.04, d + 0.025 * sin(TIME * 9.0 + a * 25.0));
		vec3 c = mix(tom(vec3(0.30, 0.56, 0.58)), tom(vec3(0.52, 0.76, 0.74)), clamp(0.5 + 0.12 * marola + 0.45 * sin(fase) * forca, 0.0, 1.0));
		ALBEDO = mix(c, tom(vec3(0.94, 0.98, 0.97)), espuma * 0.85);
		ALPHA = mix(0.84, 0.96, espuma);
		vec2 dir = (p / max(d, 0.001)) * cos(fase) * forca * 0.7 + vec2(cos(local.x * 11.0 + TIME * 1.7), cos(local.z * 13.0 - TIME * 2.1)) * 0.05;
		NORMAL = normalize((VIEW_MATRIX * vec4(dir.x, 1.0, dir.y, 0.0)).xyz);
		ROUGHNESS = mix(0.12, 0.6, espuma);
	} else {
		// a água acelera: as gotas esticam e se separam perto do fim
		float y = sqrt(UV.y + 0.02) * 9.0 - TIME * 5.5 + COLOR.r * 17.0;
		float pulso = 0.5 + 0.5 * sin(y * 2.0 + sin(y * 0.7) * 1.5);
		float meio = 1.0 - abs(UV.x * 2.0 - 1.0);
		float corpo = smoothstep(0.0, 0.45, meio - 0.35 * UV.y * (1.0 - pulso));
		ALBEDO = mix(tom(vec3(0.62, 0.83, 0.84)), tom(vec3(0.97, 0.99, 1.0)), clamp(pulso * 0.7 + meio * 0.3, 0.0, 1.0));
		ALPHA = corpo * mix(0.78, 0.5 + 0.4 * pulso, UV.y);
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.6, 1.0, 0.0)).xyz);
		ROUGHNESS = 0.2;
	}
	SPECULAR = 0.5;
}

// A sombra das bacias entra pela metade: a água espalha a luz, e a sombra dura de pedra ficava recortada em cima dela.
void light() {
	float luz = LIGHT_IS_DIRECTIONAL ? mix(0.62, 1.0, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * luz * (clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * 0.8 + 0.2) / PI;
	float brilho = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(240.0, 30.0, ROUGHNESS));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * brilho * (1.0 - ROUGHNESS) * 0.8;
}
