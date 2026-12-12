class_name JucaMov
extends RefCounted
## Movimento do Juca: embalo ao sair, freada curta, virada suave com o corpo
## inclinando na curva e o ritmo das pernas casando com a velocidade.

const VEL_ANDAR := 3.2
const VEL_CORRER := 6.0
const CANSADO := 0.7       # energia baixa: anda mais devagar, curvado
const ACEL := 20.0         # m/s² para ganhar velocidade
const FREIO := 30.0        # m/s² para parar (curto, a lavoura pede precisão)
const GIRO := 11.0         # quão rápido o corpo acompanha a direção nova
const GIRO_MAX := 13.0     # rad/s, teto da virada
## Velocidade do pé de apoio em cada animação (medida no juca.glb, m/s):
## é com ela que a animação toca a 1x sem o pé patinar no chão.
const PASSO := {"andar": 1.9, "correr": 4.5}
const MOVENDO := 0.15      # abaixo disso conta como parado

var v := Vector2.ZERO      # velocidade no chão (x, z)
var giro := 0.0            # velocidade de virada do corpo (rad/s), para a inclinação
var lado := 0.0            # inclinação de lado (rad)
var frente := 0.0          # inclinação para a frente (rad)
var correndo := false      # está no ritmo de corrida (com folga entre andar e correr)
var _v_antes := 0.0

func parar() -> void:
	v = Vector2.ZERO
	giro = 0.0

## dir: direção pedida (tamanho 0 a 1). Devolve o deslocamento deste quadro.
func passo(dir: Vector2, quer_correr: bool, cansado: bool, dt: float) -> Vector2:
	var vmax := VEL_CORRER if quer_correr else VEL_ANDAR
	if cansado:
		vmax *= CANSADO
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
func animar(ap: AnimationPlayer) -> void:
	var s := v.length()
	var nome := "parado"
	if s > MOVENDO:
		# folga entre andar e correr para não ficar trocando
		correndo = s > (3.8 if correndo else 4.6)
		nome = "correr" if correndo else "andar"
	else:
		correndo = false
	if ap.current_animation != nome:
		ap.play(nome, 0.25 if nome == "parado" else 0.2)
	ap.speed_scale = clampf(s / PASSO[nome], 0.55, 2.0) if nome != "parado" else 1.0

func movendo() -> bool:
	return v.length() > MOVENDO
