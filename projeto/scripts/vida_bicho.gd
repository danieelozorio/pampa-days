class_name VidaBicho
extends SkeletonModifier3D
## Camada de vida dos bichos (esqueleto de quadrúpede ou da galinha), por cima das animações:
## respira, o rabo balança (cão abana forte, mais ainda quando o Juca está perto) e a cabeça
## acompanha o Juca de perto. A frente do bicho vem da posição da cabeça em relação ao corpo,
## então não depende dos eixos dos ossos.

var abanar := 0.18        # amplitude do rabo (rad)
var rapidez := 2.2        # velocidade do rabo
var alcance := 5.0
var limite := .9
var _esq: Skeleton3D
var _corpo := -1
var _cabeca := -1
var _rabos: Array = []
var _yaw := 0.0
var _fase := randf() * TAU
var _animo := 0.0         # 0 calmo, 1 animado (Juca perto)

func _ready() -> void:
	_esq = get_parent() as Skeleton3D
	if _esq == null:
		return
	_corpo = _esq.find_bone("corpo")
	_cabeca = _esq.find_bone("cabeca")
	for n in ["cauda", "cauda1", "cauda2"]:
		var i := _esq.find_bone(n)
		if i >= 0:
			_rabos.append(i)

func _girar_global(osso: int, q: Quaternion) -> void:
	var pai := _esq.get_bone_parent(osso)
	var g := _esq.get_bone_global_pose(osso)
	var gp := _esq.get_bone_global_pose(pai) if pai >= 0 else Transform3D.IDENTITY
	_esq.set_bone_pose_rotation(osso, (gp.basis.inverse() * (Basis(q) * g.basis)).get_rotation_quaternion())

func _process_modification() -> void:
	if _esq == null or _corpo < 0:
		return
	var dt := get_process_delta_time()
	var t := Time.get_ticks_msec() * 0.001 + _fase
	var frente := _esq.get_bone_global_pose(_cabeca).origin - _esq.get_bone_global_pose(_corpo).origin
	frente.y = 0
	var lado := Vector3.ZERO
	var perto := false
	var yaw_alvo := 0.0
	if frente.length() > .01:
		frente = frente.normalized()
		lado = Vector3.UP.cross(frente)     # direita do ponto de vista do bicho no espaço do esqueleto
		var j := Vida.juca
		if j != null and is_instance_valid(j):
			var d := _esq.global_transform.affine_inverse() * j.global_position - _esq.get_bone_global_pose(_cabeca).origin
			d.y = 0
			if d.length() < alcance:
				perto = true
				var a := frente.signed_angle_to(d.normalized(), Vector3.UP)
				if absf(a) < 2.3:
					yaw_alvo = clampf(a, -limite, limite)
	_animo = lerpf(_animo, 1.0 if perto else 0.0, minf(1.0, dt * 3.0))
	# respiração: o corpo sobe e desce um pouquinho (balança em torno do eixo do lado)
	if lado != Vector3.ZERO:
		_girar_global(_corpo, Quaternion(lado.normalized(), sin(t * 1.9) * .012))
	# rabo
	var k := 0
	for r in _rabos:
		var ang := sin(t * rapidez * (1.0 + _animo * 1.6) - k * .7) * abanar * (1.0 + _animo * .8) * (1.0 + k * .4)
		_girar_global(r, Quaternion(Vector3.UP, ang))
		k += 1
	# cabeça
	_yaw = lerpf(_yaw, yaw_alvo, minf(1.0, dt * 3.5))
	if absf(_yaw) > .003 and _cabeca >= 0:
		_girar_global(_cabeca, Quaternion(Vector3.UP, _yaw))

static func instalar(raiz: Node, nome: String) -> void:
	for e in raiz.find_children("*", "Skeleton3D", true, false):
		if (e as Skeleton3D).find_bone("corpo") < 0:
			continue
		var v := VidaBicho.new()
		v.name = "VidaBicho"
		if nome in ["PastorAdulto", "PastorFilhote", "Pingo"]:
			v.abanar = .55
			v.rapidez = 6.0
		elif nome == "Galinha":
			v.abanar = .08
		elif nome == "Cavalo":
			v.abanar = .22
			v.rapidez = 1.6
		e.add_child(v)
