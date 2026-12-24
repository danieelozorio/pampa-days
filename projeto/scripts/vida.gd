class_name Vida
extends SkeletonModifier3D
## Camada de vida por cima das animações do esqueleto do Juca (serve nele e nas pessoas da Vila e do CTG):
## respiração no peito e nas costas e cabeça que acompanha quem está perto (as pessoas olham para o Juca).
## Roda depois do AnimationPlayer, em espaço do esqueleto, então não depende dos eixos de cada osso.

static var juca: Node3D            # quem as pessoas olham (main.gd preenche)

var olhar_juca := false            # pessoas: ligado; o Juca não fica olhando para si mesmo
var alcance := 5.0
var limite := 1.0                  # máximo que a cabeça vira (rad, ~57°)
var _esq: Skeleton3D
var _cabeca := -1
var _peito := -1
var _costas := -1
var _yaw := 0.0
var _pitch := 0.0
var _fase := randf() * TAU

func _ready() -> void:
	_esq = get_parent() as Skeleton3D
	if _esq:
		_cabeca = _esq.find_bone("head")
		_peito = _esq.find_bone("chest")
		_costas = _esq.find_bone("spine")

func _girar_global(osso: int, q: Quaternion) -> void:
	## gira o osso por q no espaço do esqueleto (por cima da pose que a animação deixou)
	var pai := _esq.get_bone_parent(osso)
	var g := _esq.get_bone_global_pose(osso)
	var gp := _esq.get_bone_global_pose(pai) if pai >= 0 else Transform3D.IDENTITY
	var nova := Basis(q) * g.basis
	_esq.set_bone_pose_rotation(osso, (gp.basis.inverse() * nova).get_rotation_quaternion())

func _process_modification() -> void:
	if _esq == null or _cabeca < 0:
		return
	var dt := get_process_delta_time()
	var t := Time.get_ticks_msec() * 0.001 + _fase
	# respiração: o peito sobe e desce devagar, as costas acompanham menos
	var r := sin(t * 1.7)
	if _peito >= 0:
		_girar_global(_peito, Quaternion(Vector3.RIGHT, -r * .022))
	if _costas >= 0:
		_girar_global(_costas, Quaternion(Vector3.RIGHT, -r * .01))
	# olhar
	var yaw_alvo := 0.0
	var pitch_alvo := 0.0
	if olhar_juca and juca != null and is_instance_valid(juca):
		var d := _esq.global_transform.affine_inverse() * (juca.global_position + Vector3(0, 1.1, 0))
		var cab := _esq.get_bone_global_pose(_cabeca).origin
		d -= cab
		if Vector2(d.x, d.z).length() < alcance:
			yaw_alvo = clampf(atan2(d.x, d.z), -limite, limite)
			pitch_alvo = clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -.35, .35) * .5
			if absf(atan2(d.x, d.z)) > 2.2:     # Juca atrás: não torce o pescoço
				yaw_alvo = 0.0
				pitch_alvo = 0.0
	_yaw = lerpf(_yaw, yaw_alvo, minf(1.0, dt * 4.0))
	_pitch = lerpf(_pitch, pitch_alvo, minf(1.0, dt * 4.0))
	if absf(_yaw) > .003 or absf(_pitch) > .003:
		_girar_global(_cabeca, Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, _pitch))

static func instalar(raiz: Node, pessoa := false) -> void:
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		var v := Vida.new()
		v.name = "Vida"
		v.olhar_juca = pessoa
		e.add_child(v)
