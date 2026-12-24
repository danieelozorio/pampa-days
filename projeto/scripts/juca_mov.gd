class_name JucaMov
extends RefCounted
## Movimento do Juca: embalo ao sair, freada curta, virada suave com o corpo
## inclinando na curva e o ritmo das pernas casando com a velocidade.

const VEL_ANDAR := 2.8
const VEL_CORRER := 6.0
const CANSADO := 0.7       # energia baixa: anda mais devagar, curvado
const ACEL := 20.0         # m/s² para ganhar velocidade
const FREIO := 30.0        # m/s² para parar (curto, a lavoura pede precisão)
const GIRO := 11.0         # quão rápido o corpo acompanha a direção nova
const GIRO_MAX := 13.0     # rad/s, teto da virada
## Velocidade em que cada animação toca a 1x. O pé de apoio anda para trás a
## 2,0 m/s no andar e 4,2 m/s no correr (blender/scripts/movimento.py); a perna
## curta do Juca não alcança a velocidade do jogo sem ficar frenética, então
## deixamos o pé deslizar ~15% (de cima, na câmera do jogo, não se nota).
const PASSO := {"andar": 2.4, "correr": 4.8}
## Gestos de quando fica parado um tempo (uma vez cada, depois volta ao parado)
const GESTOS_PARADO := ["parado_olhar", "parado_pe", "parado_alongar"]
const ESPERA_GESTO := Vector2(6.0, 11.0)   # segundos parado até o próximo gesto
const MOVENDO := 0.15      # abaixo disso conta como parado

var montaria := 1.0        # sobre o cavalo: multiplica a velocidade (cavalgada.gd)
var v := Vector2.ZERO      # velocidade no chão (x, z)
var giro := 0.0            # velocidade de virada do corpo (rad/s), para a inclinação
var lado := 0.0            # inclinação de lado (rad)
var frente := 0.0          # inclinação para a frente (rad)
var correndo := false      # está no ritmo de corrida (com folga entre andar e correr)
var _v_antes := 0.0
var _parado_t := 0.0
var _espera := 8.0
var _ultimo_gesto := ""
## Para onde o Juca mira: um dos 4 lados da grade (x, z). O quadrado marcado é
## o vizinho do quadrado onde ele pisa, nesse lado.
var mira := Vector2i(0, 1)
## Joystick/arrasto: perto de uma das 8 direções da grade (até IMA graus), gruda nela
const IMA := 20.0

func parar() -> void:
	v = Vector2.ZERO
	giro = 0.0
	_parado_t = 0.0

## dir: direção pedida (tamanho 0 a 1). Devolve o deslocamento deste quadro.
func passo(dir: Vector2, quer_correr: bool, cansado: bool, dt: float) -> Vector2:
	var vmax := VEL_CORRER if quer_correr else VEL_ANDAR
	if cansado:
		vmax *= CANSADO
	vmax *= montaria
	var alvo := dir * vmax
	var taxa := ACEL if alvo.length() > 0.01 else FREIO
	# virando para trás freia antes de embalar de novo
	if alvo.length() > 0.01 and v.length() > 0.01 and v.dot(alvo) < 0:
		taxa = FREIO
	v = v.move_toward(alvo, taxa * dt)
	return v * dt

## Gira o corpo para a direção f e inclina na curva e no embalo.
func corpo(j: Node3D, f: float, cansado: bool, dt: float) -> void:
	var d := fmod(f - j.rotation.y + PI * 3, PI * 2) - PI
	var w := clampf(d * GIRO, -GIRO_MAX, GIRO_MAX) if absf(d) > 0.001 else 0.0
	var passo_giro := w * dt
	if absf(passo_giro) > absf(d):
		passo_giro = d
	j.rotation.y += passo_giro
	giro = lerpf(giro, passo_giro / maxf(dt, 0.001), minf(1, dt * 10))
	var s := v.length()
	# de lado: para dentro da curva, mais forte quanto mais rápido (até ~10°)
	var alvo_lado := clampf(-giro * s * 0.012, -0.18, 0.18)
	# para a frente: no embalo e um pouco quando corre; cansado anda curvado
	var acel := (s - _v_antes) / maxf(dt, 0.001)
	_v_antes = s
	var alvo_frente := -clampf(acel * 0.006, -0.06, 0.08) - (0.05 if s > 4.5 else 0.0) - (0.12 if cansado and s > MOVENDO else 0.0)
	lado = lerpf(lado, alvo_lado, minf(1, dt * 8))
	frente = lerpf(frente, alvo_frente, minf(1, dt * 6))
	j.rotation.x = lado
	j.rotation.z = frente

## Escolhe andar/correr/parado e acerta o ritmo das pernas pela velocidade.
## Parado um tempo, o Juca faz um gesto (olha em volta, bate o pé, espreguiça).
func animar(ap: AnimationPlayer, dt: float) -> void:
	var s := v.length()
	var nome := "parado"
	if s <= MOVENDO:
		_parado_t += dt
		var atual := ap.current_animation
		if atual in GESTOS_PARADO:
			return   # deixa o gesto terminar
		if _parado_t > _espera and atual == "parado":
			var op: Array = GESTOS_PARADO.filter(func(g): return g != _ultimo_gesto and ap.has_animation(g))
			if not op.is_empty():
				_ultimo_gesto = op[randi() % op.size()]
				_parado_t = 0.0
				_espera = randf_range(ESPERA_GESTO.x, ESPERA_GESTO.y)
				ap.speed_scale = 1.0
				ap.play(_ultimo_gesto, 0.3)
				return
	else:
		_parado_t = 0.0
	if s > MOVENDO:
		# folga entre andar e correr para não ficar trocando
		correndo = s > (3.8 if correndo else 4.6)
		nome = "correr" if correndo else "andar"
	else:
		correndo = false
	if ap.current_animation != nome:
		ap.play(nome, 0.3 if nome == "parado" else 0.2)
	ap.speed_scale = clampf(s / PASSO[nome], 0.55, 2.0) if nome != "parado" else 1.0

func movendo() -> bool:
	return v.length() > MOVENDO

## Direção da grade mais perto (8 direções) quando o desvio é pequeno.
static func imantar(dir: Vector2) -> Vector2:
	var a := dir.angle()
	var passo := PI / 4
	var r := roundf(a / passo) * passo
	if absf(angle_difference(a, r)) <= deg_to_rad(IMA):
		return Vector2.from_angle(r)
	return dir

## Atualiza a mira pelos 4 lados a partir do ângulo do corpo (f, como pl.f).
## Na diagonal exata fica a mira de antes, para não pular de um lado ao outro.
func mira_de(f: float) -> void:
	var v := Vector2(cos(f), -sin(f))
	if absf(absf(v.x) - absf(v.y)) < 0.05:
		if (mira.x != 0 and signf(v.x) == mira.x) or (mira.y != 0 and signf(v.y) == mira.y):
			return
	if absf(v.x) >= absf(v.y):
		mira = Vector2i(int(signf(v.x)), 0)
	else:
		mira = Vector2i(0, int(signf(v.y)))

## Ângulo do corpo virado para a mira (para pl.f)
func angulo_mira() -> float:
	return atan2(-float(mira.y), float(mira.x))
