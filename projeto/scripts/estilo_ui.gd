class_name EstiloUi
extends RefCounted
## Cara da interface: couro curtido com costura de linha, rebites dourados e guarda-pampa (a grega
## gaúcha). Tudo é desenhado aqui, em código, uma vez, e vira StyleBoxTexture de 9 fatias.

const SOMBRA := 6          # folga transparente em volta, onde mora a sombra
const BORDA_FATIA := 14    # largura da moldura (borda + costura + rebite)
const MIOLO := 32          # miolo que se repete (múltiplo do passo da costura)
const PASSO := 8           # costura: 5 de linha, 3 de vão

static var _cache := {}
static var _grega_tex: Texture2D

# cor do fundo, cor da borda, cor da linha da costura, rebite
const TIPOS := {
	"couro": [Color("#5c3a21"), Color("#24140a"), Color("#e8cf9a"), true],
	"claro": [Color("#7a4e2c"), Color("#24140a"), Color("#f4dfae"), true],
	"escuro": [Color("#3a2416"), Color("#1c0f07"), Color("#b79a6a"), false],
	"ouro": [Color("#7a4e2c"), Color("#ffd36b"), Color("#ffe7a8"), true],
	"vermelho": [Color("#8c2b22"), Color("#3a0f0b"), Color("#ffd36b"), true],
	"apagado": [Color("#33261b"), Color("#1c0f07"), Color("#6e5a43"), false],
}

static func _ruido(x: int, y: int) -> float:
	var n := (x * 374761393 + y * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 1023) / 1023.0

## Distância (com sinal, negativa por dentro) a um retângulo de cantos redondos.
static func _sd(px: float, py: float, w: float, h: float, r: float) -> float:
	var qx := absf(px - w / 2.0) - (w / 2.0 - r)
	var qy := absf(py - h / 2.0) - (h / 2.0 - r)
	return Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - r

static func _imagem(tipo: String) -> Image:
	var cfg: Array = TIPOS[tipo]
	var fundo: Color = cfg[0]
	var borda: Color = cfg[1]
	var linha: Color = cfg[2]
	var rebite: bool = cfg[3]
	var tam := 2 * (SOMBRA + BORDA_FATIA) + MIOLO
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var w := float(tam - 2 * SOMBRA)
	var h := w
	for y in tam:
		for x in tam:
			var lx := x - SOMBRA + .5
			var ly := y - SOMBRA + .5
			var sd := _sd(lx, ly, w, h, 11.0)
			var c := Color(0, 0, 0, 0)
			# sombra suave, deslocada para baixo
			var ss := _sd(lx, ly - 3.0, w, h, 11.0)
			if ss < SOMBRA:
				c = Color(0, 0, 0, .34 * clampf(1.0 - maxf(ss, 0.0) / SOMBRA, 0, 1))
			if sd < 0.5:
				var prof := -sd   # profundidade a partir da borda
				# grão do couro (ruído em dois tamanhos) e um escurecer leve para baixo
				var g := _ruido(x, y) * .07 + _ruido(x / 3, y / 3) * .06 - .065
				var cor := Color(fundo.r + g, fundo.g + g * .8, fundo.b + g * .6)
				cor = cor.darkened(clampf(ly / h, 0, 1) * .16)
				if prof < 2.0:
					cor = borda
				elif prof < 3.2 and ly < h * .5:
					cor = fundo.lightened(.28)   # brilho da quina de cima
				# costura: linha tracejada a 6 px da borda, só nos trechos retos
				if absf(prof - 6.0) < .75:
					var em_x := lx > BORDA_FATIA and lx < w - BORDA_FATIA
					var em_y := ly > BORDA_FATIA and ly < h - BORDA_FATIA
					if (em_x and int(lx) % PASSO < 5) or (em_y and int(ly) % PASSO < 5):
						cor = linha
				if rebite:
					for cx in [8.0, w - 8.0]:
						for cy in [8.0, h - 8.0]:
							var d := Vector2(lx - cx, ly - cy).length()
							if d < 2.6:
								cor = Color("#8a5a14") if d > 2.0 else (Color("#fff3c4") if d < 1.0 else Color("#ffd36b"))
				c = c.blend(Color(cor.r, cor.g, cor.b, clampf(.5 - sd, 0, 1)))
			img.set_pixel(x, y, c)
	return img

## Moldura de couro. tipo: couro, claro, escuro, ouro, vermelho ou apagado.
static func caixa(tipo: String = "couro", pad_x: float = 14.0, pad_y: float = 8.0) -> StyleBoxTexture:
	if not _cache.has(tipo):
		_cache[tipo] = ImageTexture.create_from_image(_imagem(tipo))
	var s := StyleBoxTexture.new()
	s.texture = _cache[tipo]
	var m := float(SOMBRA + BORDA_FATIA)
	s.texture_margin_left = m; s.texture_margin_right = m
	s.texture_margin_top = m; s.texture_margin_bottom = m
	s.expand_margin_left = SOMBRA; s.expand_margin_right = SOMBRA
	s.expand_margin_top = SOMBRA; s.expand_margin_bottom = SOMBRA
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = pad_x; s.content_margin_right = pad_x
	s.content_margin_top = pad_y; s.content_margin_bottom = pad_y
	return s

## Textura de um meandro (a grega do pampa).
static func grega() -> Texture2D:
	if _grega_tex:
		return _grega_tex
	var cel := ["XXXXXXX.", "X.....X.", "X.XXX.X.", "X.X.X.X.", "X.X.XXX.", "X.X....."]
	var esc := 2
	var img := Image.create(8 * esc, 6 * esc, false, Image.FORMAT_RGBA8)
	for j in 6:
		for i in 8:
			if cel[j][i] == "X":
				for dy in esc:
					for dx in esc:
						img.set_pixel(i * esc + dx, j * esc + dy, Color("#c9a24a"))
	_grega_tex = ImageTexture.create_from_image(img)
	return _grega_tex

## Fita de grega que se repete na largura, para separar o título do corpo da janela.
static func fita_grega() -> TextureRect:
	var t := TextureRect.new()
	t.texture = grega()
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.custom_minimum_size = Vector2(0, 12)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate = Color(1, 1, 1, .85)
	return t
