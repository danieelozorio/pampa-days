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
## No Compatibility o ambiente "do céu" ignora a energia (fica igual dia e noite)
## e era ~metade da luz, por isso as sombras quase não apareciam. Agora o
## ambiente é uma cor (tirada do céu e do chão da hora) e o sol pesa mais.
const GANHO_SOL := 7.8
const GANHO_AMB := 0.25
## No Forward+ (versão de Windows, gráfico completo) a mesma luz sai mais escura:
## estes fatores deixam a cena com o brilho do Compatibility (calibrado por captura).
const FP_SOL := 1.6
const FP_AMB := 1.6
var ganho_sol := GANHO_SOL
var ganho_amb := GANHO_AMB

## [hora, cor do sol, energia do sol, céu em cima, céu no horizonte, chão, ambiente, opacidade da sombra]
## Energias na escala do three.js (main.gd multiplica por K_LUZ / K_AMB).
const CORES := [
	[0.0,  "9aaee6", .62, "24335e", "33467a", "1a2440", .68, 0.70],
	[4.8,  "9aaee6", .62, "24335e", "33467a", "1a2440", .68, 0.70],
	[5.6,  "c9a6cf", .45, "4d5690", "d39aa2", "3a3848", .76, 0.50],
	[6.4,  "ffaa66", 1.55, "a7c3ea", "ffc694", "7a6a40", .92, 0.80],
	[8.0,  "fff0d2", 2.45, "cfe6ff", "e6f1ff", "6e7f3a", 1.12, 0.92],
	[12.0, "fffaf0", 2.7,  "cfe6ff", "e9f3ff", "6e7f3a", 1.15, 0.95],
	[15.5, "ffeccb", 2.6,  "d3e6fb", "fff1db", "70803a", 1.13, 0.94],
	[17.6, "ffc47e", 2.15, "d9d9ea", "ffd6a4", "7a7240", 1.02, 0.90],
	[18.7, "ff8c58", 1.35, "b8a7cb", "ffa676", "6a5238", .92, 0.80],
	[19.5, "8f9cdc", .6,   "4a5592", "8a7caa", "2a3048", .80, 0.60],
	[20.5, "9aaee6", .62, "24335e", "33467a", "1a2440", .68, 0.70],
	[24.0, "9aaee6", .62, "24335e", "33467a", "1a2440", .68, 0.70],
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

func iniciar(l: DirectionalLight3D, ambiente: Environment, juca: Node3D, kl: float, ka: float) -> void:
	luz = l
	env = ambiente
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		ganho_sol = GANHO_SOL * FP_SOL
		ganho_amb = GANHO_AMB * FP_AMB
		env.adjustment_saturation = 0.95
		# o Forward+ reflete o céu nas folhas e no chão (brilho esbranquiçado): desliga
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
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
	luz.light_energy = energia * k_luz * ganho_sol * (.55 if subterraneo else 1.0)
	luz.shadow_opacity = k[7]
	luz.visible = energia > 0.01
	luz.shadow_enabled = not abafado
	luz.look_at_from_position(alvo + direcao * 40.0, alvo, Vector3.UP if absf(direcao.y) < .99 else Vector3.FORWARD)
	ceu.sky_top_color = k[3]
	ceu.sky_horizon_color = k[4]
	ceu.ground_bottom_color = k[5]
	ceu.ground_horizon_color = k[5]
	env.ambient_light_color = (k[3] as Color).lerp(k[5], .35)
	env.ambient_light_energy = k[6] * ganho_amb * (.55 if subterraneo else 1.0)
	noite = 1.0 if (h < 5.8 or h > 19.2) else ((6.8 - h) if h < 6.8 else ((h - 18.4) / .8 if h > 18.4 else 0.0))
	noite = minf(1.0, noite)
	if chuva:
		luz.light_energy *= .45
		luz.shadow_opacity *= .5
		var cinza := Color("#9aa3a8")
		ceu.sky_top_color = ceu.sky_top_color.lerp(cinza, .6)
		ceu.sky_horizon_color = ceu.sky_horizon_color.lerp(cinza, .6)
		env.ambient_light_energy *= .95
		env.ambient_light_color = env.ambient_light_color.lerp(cinza, .5)
	# preenchimento do Juca: fraco ao meio-dia, mais forte no fim da tarde e de noite
	var baixo := 1.0 - clampf((direcao.y - .34) / .5, 0, 1)   # 1 com sol baixo
	if not (h >= NASCE and h < POE):
		baixo = 0.0
	preench.light_color = Color("#ffe2c0").lerp(Color("#b8c8ff"), noite)
	preench.light_energy = (.35 + .9 * baixo + 1.3 * noite) * k_luz * 4.0 * (.9 if subterraneo else 1.0)
