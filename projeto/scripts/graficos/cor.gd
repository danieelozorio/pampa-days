extends Node
## Cor final: contraste, balanço de branco, saturação e brilho (bloom) da hora, iguais em todas as cenas.
##
## 1. GRADUAÇÃO (sempre ligada, em todos os presets). Uma curva por canal numa textura de 256 x 1, entregue ao
##    ambiente em adjustment_color_correction. O ajuste de saturação do Main.tscn já obrigava o motor a passar a
##    tela por esse estágio, então a curva custa uma leitura pequena por canal, sem passe novo no navegador nem no Windows.
##    O tonemap do ambiente continua LINEAR com a exposição de sempre: a água dos níveis 2 e 3 lê a tela antes
##    daqui e conta com isso. O ombro nos claros e o pé nos escuros moram na curva.
## 2. BRILHO (opção "bloom"): janela acesa, lâmpada e chama. Só existe de noite, nas salas e na mina. De dia foi
##    medido no Forward+ (jogo congelado, com e sem): pasto, parede branca e até o sol na água ficam abaixo do limiar
##    e a foto sai igual, então os passes dele nem rodam. Limiar menor de dia acenderia a areia e a parede. Os halos
##    em volta das chamas são da volumetrica.gd: aqui é só a beira da luz.
## 3. VINHETA (pos_cor.gdshaderinc): bem leve, só com bloom completo e foco ligado (Ultra e Cinematográfico),
##    que já usam o acabamento de tela. Nas salas não: o fundo em volta delas já é escuro.
##
## O sol.gd não escreve em nenhum destes campos do ambiente, então não há briga; a curva só é refeita quando muda.

const PONTOS := 256
const PIVO := .42        # tom que o contraste não mexe (sRGB)

## Climas. k: contraste (1 = nenhum), luz: quanto abre os escuros, sat: saturação; cada um [navegador, Forward+],
## porque o Forward+ sai com menos contraste e cor quando a névoa entra. sombra e claro: cor somada nos escuros e
## nos claros (R, G, B), pequena para a pele e a lã branca não mudarem de cor.
const NOITE := {"k": [1.0, 1.16], "luz": [.022, .022], "sat": [.85, 1.0], "sombra": Vector3(-.006, -.002, .014), "claro": Vector3(.012, .004, -.008)}
const MANHA := {"k": [1.0, 1.16], "luz": [.010, .0], "sat": [.84, .95], "sombra": Vector3(-.008, .002, .014), "claro": Vector3(-.008, .0, .016)}
const DIA := {"k": [1.0, 1.04], "luz": [.012, .008], "sat": [.84, .93], "sombra": Vector3(-.004, .0, .010), "claro": Vector3(.008, .003, -.006)}
const TARDE := {"k": [1.02, 1.18], "luz": [.012, .0], "sat": [.83, .92], "sombra": Vector3(.002, -.004, .012), "claro": Vector3(.016, .004, -.014)}
const SALA := {"k": [1.0, 1.04], "luz": [.038, .028], "sat": [.83, .90], "sombra": Vector3.ZERO, "claro": Vector3.ZERO}
## Hora da tabela do sol.gd (nasce às 6h, põe-se às 19h) em que cada clima está cheio.
const HORAS := [[0.0, NOITE], [5.2, NOITE], [6.4, MANHA], [7.6, MANHA], [9.6, DIA], [15.0, DIA], [17.4, TARDE], [18.6, TARDE], [19.8, NOITE], [24.0, NOITE]]
const CHUVA_SAT := .88
const CHUVA_COR := Vector3(-.006, .0, .008)

const VINHETA := .10     # quanto o canto da tela escurece

var jogo: Node
var graficos: Node
var nivel := 0
var completo := false
var clima := {}          # o clima em uso (já misturado)
var _tex: ImageTexture
var _chave := []
var _vinheta_cfg := false
var _tela := false

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g

func aplicar(cfg: Dictionary, fp: bool) -> void:
	nivel = int(cfg.get("bloom", 0))
	completo = fp
	_vinheta_cfg = nivel >= 2 and int(cfg.get("foco", 0)) > 0
	_chave = []
	var env: Environment = jogo.amb.environment
	env.adjustment_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_normalized = false
	env.glow_bloom = 0.0
	env.glow_strength = 1.0
	# poucos degraus: brilho curto, na beira da luz (o halo largo é da volumetrica.gd)
	var degraus := [0.0, 1.0, .7, 0.0, 0.0, 0.0, 0.0] if nivel < 2 else [0.0, 1.0, .8, .5, 0.0, 0.0, 0.0]
	for i in 7:
		env.set_glow_level(i, degraus[i])
	if nivel == 0:
		env.glow_enabled = false
	atualizar(0.0)

func atualizar(_dt: float) -> void:
	if jogo == null or jogo.sol == null or jogo.sol.env == null:
		return
	var x: Dictionary = graficos.contexto()
	var coberto: bool = x.dentro or x.mina
	var h: float = snappedf(jogo.sol.hora_padrao(x.hora), .05)
	var chave := [h, x.chuva, coberto, x.noite]
	if chave == _chave:
		return
	_chave = chave
	clima = clima_em(h, x.chuva, coberto, completo)
	var env: Environment = jogo.amb.environment
	env.adjustment_saturation = clima.sat
	_curva(env)
	_brilho(env, x.noite, coberto)
	_vinheta(_vinheta_cfg and not coberto, x.noite)

# ---------------------------------------------------------------- graduação
static func clima_em(h: float, chuva: bool, coberto: bool, fp: bool) -> Dictionary:
	var a: Dictionary = SALA
	var b: Dictionary = SALA
	var t := 0.0
	if not coberto:
		var i := 0
		while i < HORAS.size() - 2 and HORAS[i + 1][0] <= h:
			i += 1
		a = HORAS[i][1]
		b = HORAS[i + 1][1]
		t = smoothstep(HORAS[i][0], HORAS[i + 1][0], h)
	var r := 1 if fp else 0
	var c := {
		"k": lerpf(a.k[r], b.k[r], t), "luz": lerpf(a.luz[r], b.luz[r], t), "sat": lerpf(a.sat[r], b.sat[r], t),
		"sombra": (a.sombra as Vector3).lerp(b.sombra, t), "claro": (a.claro as Vector3).lerp(b.claro, t),
	}
	if chuva and not coberto:
		c.sat *= CHUVA_SAT
		c.sombra += CHUVA_COR
		c.claro = c.claro * .3 + CHUVA_COR
	return c

## A curva de um tom (0 a 1, sRGB) no clima `c`. Preto e branco ficam no lugar: nada estoura nem some.
static func tom(v: float, c: Dictionary) -> Vector3:
	var k: float = c.k
	var y := PIVO * pow(v / PIVO, k) if v < PIVO else 1.0 - (1.0 - PIVO) * pow((1.0 - v) / (1.0 - PIVO), k)
	var u := 1.0 - v
	y += c.luz * 9.48 * v * u * u * u         # abre os escuros, com o máximo em 1/4
	return Vector3.ONE * y + c.sombra * (6.75 * v * u * u) + c.claro * (6.75 * v * v * u)

func _curva(env: Environment) -> void:
	var d := PackedFloat32Array()
	d.resize(PONTOS * 3)
	for i in PONTOS:
		var p := tom((i + .5) / PONTOS, clima)
		d[i * 3] = p.x
		d[i * 3 + 1] = p.y
		d[i * 3 + 2] = p.z
	var img := Image.create_from_data(PONTOS, 1, false, Image.FORMAT_RGBF, d.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)   # meia precisão: o WebGL2 filtra, e a noite não ganha degraus
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	if env.adjustment_color_correction != _tex:
		env.adjustment_color_correction = _tex

# ---------------------------------------------------------------- brilho
func _brilho(env: Environment, noite: float, coberto: bool) -> void:
	if nivel == 0:
		return
	var luzes := 1.0 if coberto else noite     # lâmpadas e chamas acesas
	env.glow_enabled = luzes > .02
	var forca := luzes * (1.0 if nivel >= 2 else .7)
	if completo:
		# nas salas a parede encostada na lâmpada passa do branco: limiar maior e força menor
		env.glow_hdr_threshold = 1.3 if coberto else .85
		env.glow_hdr_scale = 1.0
		env.glow_hdr_luminance_cap = 4.0
		env.glow_intensity = (.18 if coberto else .5) * forca
	else:
		env.glow_hdr_threshold = .95
		env.glow_hdr_scale = .3
		env.glow_hdr_luminance_cap = 1.0
		env.glow_intensity = .2 * forca

# ---------------------------------------------------------------- vinheta
func _vinheta(usa: bool, noite: float) -> void:
	if usa != _tela:
		_tela = usa
		graficos.usar_tela("cor", usa)
		if not usa:
			graficos.tela().set_shader_parameter("cor_vinheta", 0.0)
	if usa:
		graficos.tela().set_shader_parameter("cor_vinheta", VINHETA * (1.0 - .5 * noite))
