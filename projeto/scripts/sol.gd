extends Node
## O céu do sítio: o sol anda com a hora do jogo e as sombras mudam de lugar.
##
## De dia o sol nasce a leste, passa por cima pendendo para o norte (como no
## Rio Grande do Sul) e se põe a oeste. De noite a lua faz o mesmo caminho,
## mais alta e fraca. Perto do nascer e do pôr a luz some por alguns minutos
## para trocar sol por lua sem a sombra pular de lado.
##
## Regras de legibilidade (câmera de cima, pitch 50°):
## - o sol nunca fica mais baixo que ELEV_MIN: a sombra mais longa tem ~2,7 vezes
##   a altura do objeto, então uma casa não engole meia lavoura no fim da tarde;
## - a sombra fica mais clara (opacidade menor) quando o sol está baixo;
## - uma luz de preenchimento que só ilumina o Juca (camada 2) mantém ele
##   legível dentro da sombra e de noite.

const NASCE := 6.0
const POE := 19.0
const ELEV_MIN := 20.0      # graus: sol mais baixo que isso deixaria sombras compridas demais
const ELEV_MAX := 68.0      # graus: sol do meio-dia
const LUA_MIN := 32.0
const LUA_MAX := 55.0
const TROCA := 0.35         # horas de luz apagada em volta do nascer/pôr
const CAMADA_JUCA := 2      # camada de render só do Juca (bit 2)
## Força da luz nas salas e na mina (interiores.gd): lá o sol não faz sombra e a conta é igual nos dois renderizadores.
const GANHO_SOL := 7.8
const GANHO_AMB := 0.25
## Ao ar livre a luz é escrita para o Forward+, que soma sol e ambiente em luz linear. No Compatibility (navegador) a
## luz com sombra é desenhada num segundo passe e somada já em sRGB, o que clareia muito: _forca_gl acha a energia de sol
## que dá o mesmo brilho no fim. Antes os dois eram acertados a olho e o Windows saía lavado.
const FORA_SOL := 11.5
const FORA_LUA := 25.0
## Quanto do céu vira luz ambiente (ambient_light_sky_contribution, que serve de força: veja graficos/ceu.gd).
const PARTE_CEU := 0.36

## [hora, cor do sol, energia do sol, céu em cima, céu no horizonte, chão, ambiente, opacidade da sombra]
## Energias na escala do three.js (main.gd multiplica por K_LUZ / K_AMB).
const CORES := [
	[0.0,  "7aa0ff", .62, "4a68b2", "7898d6", "42527a", .68, 0.70],
	[4.8,  "7aa0ff", .62, "4a68b2", "7898d6", "42527a", .68, 0.70],
	[5.6,  "d3a3c8", .45, "5a68a6", "e39a98", "4a4350", .76, 0.50],
	[6.3,  "ff9a58", 1.45, "86a6dc", "ffb27e", "86663c", .92, 0.80],
	[7.2,  "ffc98c", 2.05, "9cc2f0", "ffdcb4", "82743c", 1.02, 0.88],
	[8.6,  "fff0d2", 2.45, "a4cdf8", "e6f1ff", "78803e", 1.12, 0.92],
	[12.0, "fffaf0", 2.7,  "a0ccfa", "e6f2ff", "78823e", 1.15, 0.95],
	[15.5, "ffeccb", 2.6,  "a8cdf4", "fdeedb", "7c823e", 1.13, 0.94],
	[17.4, "ffc47e", 2.2, "aabfe6", "ffd2a0", "86763e", 1.02, 0.90],
	[18.4, "ff9650", 1.6, "9a94cc", "ffa468", "80583a", .94, 0.82],
	[18.9, "ff7a4c", 1.15, "7e74b8", "f88468", "664848", .88, 0.76],
	[19.6, "949ee6", .6,   "4a5ea8", "9a88b4", "3e4668", .80, 0.60],
	[20.5, "7aa0ff", .62, "4a68b2", "7898d6", "42527a", .68, 0.70],
	[24.0, "7aa0ff", .62, "4a68b2", "7898d6", "42527a", .68, 0.70],
]

var luz: DirectionalLight3D
var ceu: ProceduralSkyMaterial
var env: Environment
var preench: OmniLight3D
var k_luz := 1.0
var subterraneo := false   # dentro da mina: o sol e o céu quase não chegam
var abafado := false   # Juca dentro de uma sala (interiores.gd): o sol não faz sombra
var k_amb := 1.0
## Nascer e pôr do sol de hoje (Calendario.nascer_por). A tabela CORES é escrita para
## um dia "padrão" de 6h às 19h; a hora de verdade é esticada ou encolhida para ela.
var nasce_hoje := NASCE
var poe_hoje := POE

func definir_dia(nasce: float, poe: float) -> void:
	nasce_hoje = nasce
	poe_hoje = poe

## Hora de verdade -> hora da tabela (6h no nascer, 19h no pôr).
func hora_padrao(h: float) -> float:
	if h >= nasce_hoje and h < poe_hoje:
		return NASCE + (h - nasce_hoje) / (poe_hoje - nasce_hoje) * (POE - NASCE)
	var hh := h if h >= poe_hoje else h + 24.0
	var noite_real := nasce_hoje + 24.0 - poe_hoje
	return fmod(POE + (hh - poe_hoje) / noite_real * (NASCE + 24.0 - POE), 24.0)

## Valores da última atualização (main.gd e hud podem ler)
var cor_sol := Color.WHITE
var energia := 1.0
var noite := 0.0           # 0 de dia, 1 de noite
var direcao := Vector3.UP  # do chão para o sol (ou lua)
## O céu da hora em luz linear, para o cubo de reflexo e ambiente (graficos/ceu.gd)
var topo := Vector3.ONE
var horizonte := Vector3.ONE
var chao := Vector3.ONE
var forca_astro := 1.0
var nublado := 0.3
var com_sombra := true     # opção Sombras (graficos/ceu.gd avisa): sem ela o navegador soma a luz como o Forward+
var _completo := false

func linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)

static func _lum(v: Vector3) -> float:
	return v.dot(Vector3(.2126, .7152, .0722))

## Energia do sol no Compatibility que dá o mesmo claro que `e` dá no Forward+ com o ambiente `amb`.
func _forca_gl(e: float, amb: float) -> float:
	if _completo or not com_sombra:
		return e
	return pow(maxf(0.0, pow(amb + e, 1.0 / 2.2) - pow(amb, 1.0 / 2.2)), 2.2)

func iniciar(l: DirectionalLight3D, ambiente: Environment, juca: Node3D, kl: float, ka: float) -> void:
	luz = l
	env = ambiente
	_completo = RenderingServer.get_current_rendering_method() == "forward_plus"
	if _completo:
		env.adjustment_saturation = 0.95
	ceu = env.sky.sky_material
	k_luz = kl
	k_amb = ka
	# sombras: suaves, mas sem borrar o contorno das cercas
	luz.shadow_enabled = true
	luz.shadow_blur = 1.6
	luz.shadow_bias = 0.04
	luz.shadow_normal_bias = 1.2
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.directional_shadow_fade_start = 1.0   # main.gd já ajusta o alcance ao que a câmera vê
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.0
	# o Juca fica numa camada a mais para receber a luz de preenchimento
	_camada(juca)
	preench = OmniLight3D.new()
	preench.name = "PreenchJuca"
	preench.light_cull_mask = 1 << (CAMADA_JUCA - 1)
	preench.omni_range = 5.0
	preench.omni_attenuation = 0.6
	preench.shadow_enabled = false
	preench.position = Vector3(0.6, 2.4, 2.2)   # na frente, do lado da câmera
	juca.add_child(preench)

func _camada(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).set_layer_mask_value(CAMADA_JUCA, true)
	for c in n.get_children():
		_camada(c)

## Reaplica a camada (ferramentas na mão aparecem depois).
func marcar_juca(n: Node) -> void:
	_camada(n)

func _chave(h: float) -> Array:
	var i := 0
	while i < CORES.size() - 2 and CORES[i + 1][0] <= h:
		i += 1
	var a: Array = CORES[i]
	var b: Array = CORES[i + 1]
	var t := clampf((h - a[0]) / maxf(b[0] - a[0], 0.0001), 0, 1)
	t = t * t * (3 - 2 * t)
	var r := [h]
	for j in range(1, 8):
		if a[j] is String:
			r.append(Color("#" + a[j]).lerp(Color("#" + b[j]), t))
		else:
			r.append(lerpf(a[j], b[j], t))
	return r

## Direção do chão para a luz. De dia é o sol, de noite a lua.
func direcao_em(h: float) -> Vector3:
	var de_dia := h >= NASCE and h < POE
	var s: float
	var e0 := ELEV_MIN
	var e1 := ELEV_MAX
	if de_dia:
		s = (h - NASCE) / (POE - NASCE)
	else:
		var hh := h if h >= POE else h + 24.0
		s = (hh - POE) / (NASCE + 24.0 - POE)
		e0 = LUA_MIN; e1 = LUA_MAX
	var a := s * PI
	# leste (+x) -> norte (-z) -> oeste (-x)
	var rumo := Vector3(cos(a), 0, -sin(a) * .6).normalized()
	var el := deg_to_rad(lerpf(e0, e1, sin(a)))
	return (rumo * cos(el) + Vector3.UP * sin(el)).normalized()

func atualizar(hora: float, alvo: Vector3, chuva: bool) -> void:
	var h := hora_padrao(hora)
	var k := _chave(h)
	# luz some perto do nascer e do pôr, para trocar sol por lua sem salto
	var troca := minf(absf(h - NASCE), absf(h - POE))
	var f := clampf(troca / TROCA, 0, 1)
	f = f * f * (3 - 2 * f)
	cor_sol = k[1]
	energia = k[2] * f
	direcao = direcao_em(h)
	luz.light_color = cor_sol
	luz.shadow_opacity = k[7]
	luz.visible = energia > 0.01
	luz.shadow_enabled = not abafado
	luz.look_at_from_position(alvo + direcao * 40.0, alvo, Vector3.UP if absf(direcao.y) < .99 else Vector3.FORWARD)
	noite = 1.0 if (h < 5.8 or h > 19.2) else ((6.8 - h) if h < 6.8 else ((h - 18.4) / .8 if h > 18.4 else 0.0))
	noite = minf(1.0, noite)
	var alto: Color = k[3]
	var beira: Color = k[4]
	var campo: Color = k[5]
	if chuva:
		# céu fechado: cinza por igual, quase sem sombra
		var cinza := Color("#a3adb4").lerp(Color("#46567a"), noite)
		alto = alto.lerp(cinza, .75)
		beira = beira.lerp(cinza, .75)
		luz.shadow_opacity *= .5
	nublado = .9 if chuva else .3
	ceu.sky_top_color = alto
	ceu.sky_horizon_color = beira
	ceu.ground_bottom_color = campo
	ceu.ground_horizon_color = campo
	topo = linear(alto)
	horizonte = linear(beira)
	chao = linear(campo)
	forca_astro = f * lerpf(1.0, .5, noite)
	if abafado:
		# salas e mina: luz lisa, com a cor da hora
		var fraco := .55 if subterraneo else 1.0
		luz.light_energy = energia * k_luz * GANHO_SOL * fraco * (.45 if chuva else 1.0)
		# de noite a sala fica na penumbra de sempre: o luar mais claro é só lá fora
		env.ambient_light_color = alto.lerp(campo, .35).lerp(Color("#212e54"), noite)
		env.ambient_light_energy = k[6] * GANHO_AMB * fraco * (.95 if chuva else 1.0)
	else:
		# a cor lisa é a média do que o céu dá para cima e para os lados (Reflexos desligados)
		var media := topo * .4 + horizonte * .4 + chao * .2
		luz.light_energy = _forca_gl(energia * k_luz * lerpf(FORA_SOL, FORA_LUA, noite) * (.35 if chuva else 1.0), _lum(media) * PARTE_CEU)
		env.ambient_light_color = Color(media.x, media.y, media.z).linear_to_srgb()
		env.ambient_light_energy = PARTE_CEU
	# preenchimento do Juca: fraco ao meio-dia, mais forte no fim da tarde e de noite
	var baixo := 1.0 - clampf((direcao.y - .34) / .5, 0, 1)   # 1 com sol baixo
	if not (h >= NASCE and h < POE):
		baixo = 0.0
	preench.light_color = Color("#ffe2c0").lerp(Color("#b8c8ff"), noite)
	preench.light_energy = (.35 + .9 * baixo + 3.0 * noite) * k_luz * 4.0 * (.9 if subterraneo else 1.0)
