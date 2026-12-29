	// Fim do fragment() das águas: recebe `Agua a` pronta e escreve cor, fundo refratado, reflexo e brilho.
	// Fica num include (e não numa função) porque lê e escreve os embutidos do fragment. Usa: a, mundo.
	{
		float chovendo = 0.0;
#if NIVEL >= 1
		if (chuva > 0.0) {
			vec3 pg = pingos(mundo.xz, 0.55, 0.0) + pingos(mundo.xz + 3.7, 0.37, 5.0);
			a.inclina = a.inclina * mix(1.0, 0.55, chuva) + pg.xy * 0.30 * (1.0 - a.opaca);
			chovendo = pg.z * (1.0 - a.opaca);
		}
#endif
		vec3 nw = normalize(vec3(-a.inclina.x, 1.0, -a.inclina.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		float fres = fresnel(NORMAL, VIEW);

		// Beer-Lambert: o que sobra da luz que foi até o fundo e voltou. O vermelho some primeiro
		vec3 passa = exp(-a.absorve * a.prof * 1.6) * (1.0 - a.opaca);
		float limpa = 1.0 - a.espuma;
		// a crista do anel do pingo aparece como um fio claro
		vec3 corpo = lin(a.corpo) * (1.0 - passa) + lin(a.cor_espuma) * chovendo * 0.30;
		float mostra = 1.0 - a.some;        // na beirinha a água acaba sem degrau

		// ---- cáusticas: no raso, onde há fundo para aparecer
		float cau = 0.0;
#if NIVEL >= 1
		if (sol_forca > 0.01 && passa.g > 0.05) {
			vec2 onde_bate = mundo.xz + a.inclina * a.prof * 1.2;
			cau = causticas(onde_bate, TIME) * a.cau * sol_forca * smoothstep(0.02, 0.22, a.prof);
		}
#endif

		// ---- reflexo da cena
		vec4 refl = vec4(0.0);
#if NIVEL >= 1
		vec2 torto = (VIEW_MATRIX * vec4(nw.x, 0.0, nw.z, 0.0)).xy * vec2(1.0, -1.0) * 0.035;
		refl = reflexo_cena(SCREEN_UV, torto);
		refl.a *= min(1.0, fres * 1.9) * limpa * mostra * (1.0 - a.opaca * 0.6);
#endif

#if NIVEL >= 2
		// ---- refração: o ponto do fundo que se vê anda com a inclinação (lei de Snell para ângulo pequeno:
		// fundura x inclinação x (1 - 1/1,33)), do mundo para a tela. Presa a poucos pixels, para o que está
		// na frente da água (ponte, Juca, barco) não vazar para dentro dela
		vec2 mv = a.inclina * a.prof * 0.25 * a.refrata * limpa * mostra;
		vec2 des = (VIEW_MATRIX * vec4(mv.x, 0.0, mv.y, 0.0)).xy * 0.5 * vec2(PROJECTION_MATRIX[0][0], -abs(PROJECTION_MATRIX[1][1]));
		des = des / max(1.0, length(des) / 0.007);
	#if NIVEL >= 3 && CURRENT_RENDERER != RENDERER_COMPATIBILITY
		vec4 atras = INV_PROJECTION_MATRIX * vec4((SCREEN_UV + des) * 2.0 - 1.0, texture(fundura_tela, SCREEN_UV + des).r, 1.0);
		if (atras.z / atras.w > VERTEX.z + 0.03) { des = vec2(0.0); }
	#endif
	#if NIVEL >= 3
		vec3 atraves = vec3(texture(tela, SCREEN_UV + des * 0.90).r, texture(tela, SCREEN_UV + des).g, texture(tela, SCREEN_UV + des * 1.12).b);
	#else
		vec3 atraves = texture(tela, SCREEN_UV + des).rgb;
	#endif
		atraves = lin(atraves) * mix(1.0, 1.0 / exposicao, TELA_EXPOSTA);
		// terra molhada: junto da margem o barro encharcado escurece
		atraves *= mix(1.0, mix(0.62, 0.84, smoothstep(0.0, 0.25, a.prof)), mostra);
		atraves *= 1.0 + cau * vec3(1.0, 1.1, 0.85);
		vec3 sai = atraves * mix(vec3(1.0), passa, mostra) * limpa;
		sai = mix(sai, lin(refl.rgb), refl.a);
		EMISSION = tinta(sai);
		ALBEDO = tinta(corpo * limpa * (1.0 - refl.a) * mostra + lin(a.cor_espuma) * a.espuma);
		ALPHA = 1.0;
#else
		// sem ler a tela: o fundo aparece pela transparência, com uma absorção só para as três cores
		corpo *= 1.45;    // sem a luz que volta do fundo a mistura escurece: compensa
		float media = dot(passa, vec3(0.3, 0.5, 0.2)) * limpa;
		float cobre = 1.0 - mix(limpa, media, mostra) * (1.0 - refl.a);
		vec3 clareia = lin(a.cor_espuma) * cau * passa * 0.35 * limpa;
		ALBEDO = tinta(min(((corpo * limpa * (1.0 - refl.a) + clareia) * mostra + lin(a.cor_espuma) * a.espuma) / max(cobre, 0.05), vec3(1.0)));
		EMISSION = tinta(lin(refl.rgb) * refl.a / max(cobre, 0.05));
		ALPHA = clamp(cobre, 0.0, 1.0);
#endif
		// brilho do sol e da lua, e o céu do cubo de reflexo (ceu.gd): água lisa brilha, espuma não
		// na chuva o céu fechado não risca o sol na água: brilho largo e fraco
		ROUGHNESS = clamp(mix(LISA + 0.22 * chuva, 0.7, a.espuma), 0.05, 1.0);
		SPECULAR = mix(BRILHO * (1.0 - 0.4 * chuva), 0.2, a.espuma) * mostra;
		METALLIC = 0.0;
	}
