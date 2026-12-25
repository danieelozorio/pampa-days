class_name EstiloUi
extends RefCounted
## Cara da interface: caixas lisas e limpas, em três temas. O tema vem da variável de ambiente
## PAMPA_TEMA (vidro, erva ou pala); sem ela vale "vidro". Tudo é StyleBoxFlat, sem textura.

static var tema: String = OS.get_environment("PAMPA_TEMA") if OS.get_environment("PAMPA_TEMA") in ["vidro", "erva", "pala"] else "vidro"

# painel, linha (borda do painel), botão, botão em cima, card, linha do card, destaque, faixa (título/aba ativa),
# texto do título, raio, usa fonte rústica nos títulos
const TEMAS := {
	"vidro": {
		"painel": Color(.20, .13, .08, .86), "linha": Color(1, .83, .42, .42),
		"botao": Color(.29, .20, .12, .93), "botao_alto": Color(.42, .29, .16, .97),
		"card": Color(1, .92, .75, .07), "linha_card": Color(1, .92, .75, .14),
		"destaque": Color("#ffd36b"), "faixa": Color(0, 0, 0, 0), "titulo": Color("#ffd36b"),
		"raio": 14, "rye": false, "sublinhado": true,
	},
	"erva": {
		"painel": Color("#1f3a2a"), "linha": Color("#0d1d13"),
		"botao": Color("#2f5640"), "botao_alto": Color("#3b6b4f"),
		"card": Color("#18301f"), "linha_card": Color("#2f5640"),
		"destaque": Color("#f2c230"), "faixa": Color("#b8312b"), "titulo": Color("#fff4dc"),
		"raio": 6, "rye": true, "sublinhado": false,
	},
	"pala": {
		"painel": Color("#1d2a3a"), "linha": Color("#0d1520"),
		"botao": Color("#2b3f57"), "botao_alto": Color("#385273"),
		"card": Color("#16212e"), "linha_card": Color("#2b3f57"),
		"destaque": Color("#ecc98a"), "faixa": Color("#2f5d8c"), "titulo": Color("#ffffff"),
		"raio": 20, "rye": false, "sublinhado": false,
	},
}

## Destaque de cada estação (verão, outono, inverno, primavera); só o tema vidro muda com a estação.
const ACENTOS := [Color("#ffd36b"), Color("#ffa24d"), Color("#a9d9ff"), Color("#b9e46e")]
static var estacao: int = 0

static func t() -> Dictionary:
	if tema != "vidro" or estacao == 0:
		return TEMAS[tema]
	var d: Dictionary = TEMAS[tema].duplicate()
	d.destaque = ACENTOS[estacao]
	d.titulo = ACENTOS[estacao]
	d.linha = Color(ACENTOS[estacao], .42)
	return d

## Cor de destaque de agora (a do tema; no vidro muda com a estação).
static func cor_destaque() -> Color:
	return t().destaque

static func cor(nome: String) -> Color:
	return t()[nome]

static func _base(bg: Color, borda: Color, largura: int, raio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(raio)
	s.anti_aliasing = true
	return s

## Caixa da interface. tipo: couro (painel), claro (botão), ouro (botão em cima, foco, escolhido),
## escuro (card, vaga), vermelho (faixa de título e aba ativa) ou apagado (desligado).
## Os nomes são os de antes da troca de visual: quem chama não muda.
static func caixa(tipo: String = "couro", pad_x: float = 14.0, pad_y: float = 8.0) -> StyleBoxFlat:
	var c: Dictionary = t()
	var r: int = c.raio
	var s: StyleBoxFlat
	match tipo:
		"claro":
			s = _base(c.botao, c.linha_card, 1, maxi(r - 4, 4))
		"ouro":
			s = _base(c.botao_alto, c.destaque, 2, maxi(r - 4, 4))
		"escuro":
			s = _base(c.card, c.linha_card, 1, maxi(r - 4, 4))
		"vermelho":
			s = _base(c.faixa, c.destaque if c.sublinhado else c.faixa, 0, 0 if c.sublinhado else maxi(r - 6, 3))
			if c.sublinhado:
				s.border_width_bottom = 3
		"apagado":
			s = _base(Color(0, 0, 0, .28), Color(c.linha_card.r, c.linha_card.g, c.linha_card.b, c.linha_card.a * .5), 1, maxi(r - 4, 4))
		_:
			s = _base(c.painel, c.linha, 1, r)
			s.shadow_color = Color(0, 0, 0, .4)
			s.shadow_size = 12
			s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = pad_x; s.content_margin_right = pad_x
	s.content_margin_top = maxf(pad_y, 4.0); s.content_margin_bottom = maxf(pad_y, 4.0)
	return s

## Grega fina sob o título das janelas (vetor, discreta).
static func fita_grega() -> Control:
	return GregaUi.new()
