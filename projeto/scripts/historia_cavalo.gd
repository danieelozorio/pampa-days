class_name HistoriaCavalo
## A visita do Patrão Valdomiro, que traz quatro cavalos ao sítio para o Juca escolher
## (cena "valdomiro_visita" em historia_dados.gd). Se o Juca disser que não agora, o Valdomiro
## repete a oferta quando ele o encontrar no CTG ("valdomiro_cavalo").

const _FALA := "Patrão Valdomiro"

const ENC := {
	"valdomiro_visita": [
		{"t": "sitio"}, {"t": "musica", "faixa": "musica_casa"},
		{"t": "por", "quem": "juca", "x": 23.8, "z": 16.6, "f": 0.0},
		{"t": "visita", "on": true},
		{"t": "camera", "foco": Vector2(28.4, 16.4), "zoom": 1.65, "s": 1.5},
		{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "Bom dia, Juca! Passei pra ver o sítio do teu avô. Ouvi dizer que tu consertaste o estábulo."},
		{"t": "camera", "foco": Vector2(30.0, 17.0), "zoom": 1.45, "s": 1.5},
		{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "Baia vazia é tristeza. Trouxe quatro cavalos mansos do CTG: o baio, o alazão, o tordilho e o preto. Leva um, sem pagar nada. É só tratar bem."},
		{"t": "camera", "foco": Vector2(30.0, 25.4), "zoom": 1.0, "s": 0.8},
		{"t": "escolha", "nome": _FALA, "quem": "patrao", "texto": "Qual deles tu queres?", "opcoes": [
			{"t": "O baio", "passos": [
				{"t": "faz", "f": {"acao": "cavalo_baio", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O baio foi para o piquete. F perto dele para montar."}},
				{"t": "visita", "on": true, "so_patrao": true}, {"t": "camera", "foco": Vector2(26.0, 16.4), "zoom": 2.2, "s": 1.0},
				{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "O baio! Manso que nem criança. Já levo pro teu piquete. Aperta F perto dele pra montar."}, {"t": "visita", "on": false}]},
			{"t": "O alazão", "passos": [
				{"t": "faz", "f": {"acao": "cavalo_alazao", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O alazão foi para o piquete. F perto dele para montar."}},
				{"t": "visita", "on": true, "so_patrao": true}, {"t": "camera", "foco": Vector2(26.0, 16.4), "zoom": 2.2, "s": 1.0},
				{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "O alazão! Esse tem fogo no sangue. Já levo pro teu piquete. Aperta F perto dele pra montar."}, {"t": "visita", "on": false}]},
			{"t": "O tordilho", "passos": [
				{"t": "faz", "f": {"acao": "cavalo_tordilho", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O tordilho foi para o piquete. F perto dele para montar."}},
				{"t": "visita", "on": true, "so_patrao": true}, {"t": "camera", "foco": Vector2(26.0, 16.4), "zoom": 2.2, "s": 1.0},
				{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "O tordilho! Cavalo de gaúcho velho, firme na lida. Já levo pro teu piquete. Aperta F perto dele pra montar."}, {"t": "visita", "on": false}]},
			{"t": "O preto", "passos": [
				{"t": "faz", "f": {"acao": "cavalo_preto", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O preto foi para o piquete. F perto dele para montar."}},
				{"t": "visita", "on": true, "so_patrao": true}, {"t": "camera", "foco": Vector2(26.0, 16.4), "zoom": 2.2, "s": 1.0},
				{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "O preto! Um capricho de cavalo. Já levo pro teu piquete. Aperta F perto dele pra montar."}, {"t": "visita", "on": false}]},
			{"t": "Agora não", "passos": [
				{"t": "faz", "f": {"fato": {"cavalo_oferta": "recusou"}}},
				{"t": "visita", "on": true, "so_patrao": true}, {"t": "camera", "foco": Vector2(26.0, 16.4), "zoom": 2.2, "s": 1.0},
				{"t": "fala", "nome": _FALA, "quem": "patrao", "texto": "Sem pressa, Juca. Pensa com calma. Quando quiseres, me procura no CTG que os cavalos continuam lá."}, {"t": "visita", "on": false}]}]},
		{"t": "musica", "faixa": ""}],
}
