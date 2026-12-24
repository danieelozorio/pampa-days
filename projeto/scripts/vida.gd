class_name Vida
extends SkeletonModifier3D
## Camada de vida por cima das animações do esqueleto do Juca (serve nele e nas pessoas da Vila e do CTG).
## Roda depois do AnimationPlayer, em espaço do esqueleto (a frente do modelo é +Z), então não depende dos eixos dos ossos.
## - Parado: respira fundo, passa o peso de um pé para o outro e olha em volta (pessoas olham para o Juca quando ele chega).
## - Andar e correr: o corpo sobe e desce a cada passo, se inclina para a frente e balança de lado.
## - Ferramenta e trabalho: o corpo se joga para dentro do golpe (antecipa, bate, volta).
## - Cabeça maior (chibi): a cara fica legível na câmera alta.

static var juca: Node3D            # quem as pessoas olham (main.gd preenche)

const TRABALHO := ["golpe", "martelar", "serrar", "regar", "cavar", "cavando", "cortando", "martelando", "serrando",
	"colher", "trabalhando", "trabalhar", "usar_item", "interagir", "jogar", "pescar_lancar", "pescar_recolher", "pescar_fisgar"]

var olhar_juca := false            # pessoas: ligado; o Juca não fica olhando para si mesmo
var alcance := 5.5
var limite := 1.1                  # máximo que a cabeça vira (rad, ~63°)
var cabeca_maior := 1.15
var barriga := 1.0                 # largura da barriga (osso spine; o peito compensa)
var inclinar_cabeca := -.1         # cabeça um pouco erguida: com a câmera alta o rosto aparece
var _esq: Skeleton3D
var _ap: AnimationPlayer
var _cabeca := -1
var _peito := -1
var _costas := -1
var _quadril := -1
var _yaw := 0.0
var _pitch := 0.0
var _w_andar := 0.0
var _w_correr := 0.0
var _w_trab := 0.0
var _fase := randf() * TAU
var _olhar_t := 0.0
var _olhar_yaw := 0.0
var _olhar_alvo := 0.0

func _ready() -> void:
	_esq = get_parent() as Skeleton3D
	if _esq == null:
		return
	_cabeca = _esq.find_bone("head")
	_peito = _esq.find_bone("chest")
	_costas = _esq.find_bone("spine")
	_quadril = _esq.find_bone("hips")
	var p: Node = _esq
	while p != null and _ap == null:
		_ap = p.find_child("AnimationPlayer", true, false) as AnimationPlayer
		p = p.get_parent()

func _girar_global(osso: int, q: Quaternion) -> void:
	## gira o osso por q no espaço do esqueleto (por cima da pose que a animação deixou)
	var pai := _esq.get_bone_parent(osso)
	var g := _esq.get_bone_global_pose(osso)
	var gp := _esq.get_bone_global_pose(pai) if pai >= 0 else Transform3D.IDENTITY
	_esq.set_bone_pose_rotation(osso, (gp.basis.inverse() * (Basis(q) * g.basis)).get_rotation_quaternion())

func _mover_global(osso: int, d: Vector3) -> void:
	var pai := _esq.get_bone_parent(osso)
	var g := _esq.get_bone_global_pose(osso)
	var gp := _esq.get_bone_global_pose(pai) if pai >= 0 else Transform3D.IDENTITY
	_esq.set_bone_pose_position(osso, (gp.affine_inverse() * Transform3D(g.basis, g.origin + d)).origin)

func _process_modification() -> void:
	if _esq == null or _cabeca < 0:
		return
	var dt := get_process_delta_time()
	var t := Time.get_ticks_msec() * 0.001 + _fase
	var nome := ""
	var fase_anim := 0.0
	if _ap != null:
		nome = _ap.current_animation
		# sem animação tocando, ler comprimento e posição dá o erro "no current animation"
		if nome != "" and _ap.current_animation_length > 0.0:
			fase_anim = _ap.current_animation_position / _ap.current_animation_length
	var k := minf(1.0, dt * 8.0)
	_w_andar = lerpf(_w_andar, 1.0 if nome.begins_with("andar") or nome.begins_with("Walking") else 0.0, k)
	_w_correr = lerpf(_w_correr, 1.0 if nome == "correr" else 0.0, k)
	_w_trab = lerpf(_w_trab, 1.0 if nome in TRABALHO else 0.0, k)
	var parado := clampf(1.0 - _w_andar - _w_correr - _w_trab, 0.0, 1.0)
	var mov := _w_andar + _w_correr
	# --- passos: sobe e desce duas vezes por ciclo, inclina para a frente, balança de lado
	var passo := fase_anim * TAU * 2.0
	if _quadril >= 0 and _w_trab > .01:
		_mover_global(_quadril, Vector3(0, -.08 * _w_trab * clampf(_golpe(fase_anim) / .6, 0.0, 1.0), 0))
	if _quadril >= 0 and mov > .01:
		var alt := (_w_andar * .035 + _w_correr * .085) * absf(sin(passo * .5 + .6))
		_mover_global(_quadril, Vector3(0, alt - (_w_andar * .02 + _w_correr * .04), 0))
	var incl := _w_andar * .07 + _w_correr * .2 + _w_trab * _golpe(fase_anim) + parado * sin(t * 1.7) * .035
	var balanco := sin(passo * .5) * (_w_andar * .05 + _w_correr * .09) + parado * sin(t * .55) * .04
	if _quadril >= 0:
		_girar_global(_quadril, Quaternion(Vector3.FORWARD, balanco * .6))
	if _costas >= 0:
		_girar_global(_costas, Quaternion(Vector3.RIGHT, incl * .5) * Quaternion(Vector3.FORWARD, -balanco * .5))
	if _peito >= 0:
		_girar_global(_peito, Quaternion(Vector3.RIGHT, incl * .6 + sin(t * 1.7) * .035 * parado) * Quaternion(Vector3.UP, sin(passo * .5) * mov * .1))
	# --- olhar
	var yaw_alvo := 0.0
	var pitch_alvo := inclinar_cabeca - incl * .7           # a cabeça levanta para compensar a inclinação
	var olhando := false
	if olhar_juca and juca != null and is_instance_valid(juca) and _w_trab < .5:
		var cab := _esq.get_bone_global_pose(_cabeca).origin
		var d := _esq.global_transform.affine_inverse() * (juca.global_position + Vector3(0, 1.3, 0)) - cab
		var hor := Vector2(d.x, d.z).length()
		if hor < alcance and absf(atan2(d.x, d.z)) < 2.4:
			yaw_alvo = clampf(atan2(d.x, d.z), -limite, limite)
			pitch_alvo += clampf(-atan2(d.y, hor), -.4, .4) * .6
			olhando = true
	if not olhando:
		# olha em volta de vez em quando
		_olhar_t -= dt
		if _olhar_t <= 0.0:
			_olhar_t = randf_range(1.5, 4.5)
			_olhar_alvo = randf_range(-.6, .6) if randf() < .7 else 0.0
		yaw_alvo = _olhar_alvo * parado
	_yaw = lerpf(_yaw, yaw_alvo, minf(1.0, dt * 5.0))
	_pitch = lerpf(_pitch, pitch_alvo, minf(1.0, dt * 5.0))
	_girar_global(_cabeca, Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, _pitch))
	_esq.set_bone_pose_scale(_cabeca, Vector3.ONE * cabeca_maior)
	if absf(barriga - 1.0) > .01 and _costas >= 0 and _peito >= 0:
		_esq.set_bone_pose_scale(_costas, Vector3(barriga, 1, barriga))
		_esq.set_bone_pose_scale(_peito, Vector3(1.0 / barriga, 1, 1.0 / barriga))

static func instalar(raiz: Node, pessoa := false, cabeca := 1.15, barriga_ := 1.0) -> void:
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var v := Vida.new()
		v.name = "Vida"
		v.olhar_juca = pessoa
		v.cabeca_maior = cabeca
		v.barriga = barriga_
		e.add_child(v)

## Inclinação do corpo ao longo de um golpe (0 a 1 do movimento): puxa para trás, bate para a frente rápido e volta devagar.
static func _golpe(f: float) -> float:
	if f < .35:
		return -.2 * sin(f / .35 * PI * .5)
	if f < .5:
		return lerpf(-.2, .62, smoothstep(.35, .5, f))
	return lerpf(.62, 0.0, smoothstep(.5, .95, f))
