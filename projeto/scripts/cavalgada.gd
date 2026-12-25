extends Node
## O cavalo do Juca. Compra-se com o estábulo consertado (caixa de remessa, aba Bichos,
## ou pecuária da Vila). F perto do cavalo monta; F montado desce. Montado, o Juca anda
## VEL vezes mais rápido, pelos mesmos caminhos livres (cerca, água e portas valem igual),
## e o cavalo vai junto na estrada e na Vila. Nas portas o Juca desce sozinho. O cavalo
## deixado para trás volta ao piquete na manhã seguinte. O modelo é o cavalo do estábulo.

## Ninguém vende o cavalo: o Patrão Valdomiro oferece um (historia_dados.gd, "valdomiro_cavalo")
## e o Juca escolhe a pelagem. Ele só aparece no piquete depois disso.
const PELAGENS := {
	"baio": Color(1, 1, 1), "alazao": Color(1.0, .62, .45),
	"tordilho": Color(.95, 1.05, 1.3), "preto": Color(.42, .36, .34)}
const VEL_ANDAR := 1.5   # montado, o passo normal rende 1,5x (4,2 m/s)
const VEL_CORRER := 1.4   # e a corrida 1,4x (8,4 m/s)
const VEL := 1.5          # (teste e texto)
## Sela: onde o quadril do Juca fica em relação ao osso "corpo" do cavalo, seguindo o
## sobe e desce dele (m: para cima, para a frente do cavalo).
const SELA_CIMA := .26
const SELA_FRENTE := .14
## O cavalo é um pouco maior que o modelo (vista de cima, o chapéu do Juca cobria quase tudo).
const ESCALA := 1.2
## Passada: a animação "galope" do cavalo tem passadas curtas (feita para ele andar
## devagar no piquete). Montado, cópias com as pernas balançando K vezes mais; a
## velocidade da animação acompanha a do chão: velocidade = RENDE * K * velocidade_da_animação
## (medido em teste_cavalo: o casco em apoio anda para trás na velocidade do chão).
const RENDE := 2.0
const GAITOS := {"trote_m": 2.0, "galope_m": 3.0}

var jogo: Node
var meu := false
var pelagem := "baio"
var vaga: Dictionary = {}   # entrada do cavalo no mapa.json (onde e em que piquete ele nasce)
var montado := false
var _incl := 0.0   # inclinação do tronco do Juca para a frente (rad), suavizada

func iniciar(j: Node) -> void:
	jogo = j
	vaga = j.vaga_cavalo

func fator(correndo: bool) -> float:
	return VEL_CORRER if correndo else VEL_ANDAR

## Cria no AnimationPlayer do cavalo os passos largos (uma vez só).
func preparar(ap: AnimationPlayer) -> void:
	if ap == null or ap.has_animation("trote_m") or not ap.has_animation("galope") or not ap.has_animation("parado"):
		return
	var lib := ap.get_animation_library("")
	var ref := ap.get_animation("parado")
	for nome in GAITOS:
		var k: float = GAITOS[nome]
		var an := ap.get_animation("galope").duplicate() as Animation
		for ti in an.get_track_count():
			if an.track_get_type(ti) != Animation.TYPE_ROTATION_3D:
				continue
			var osso := str(an.track_get_path(ti)).get_slice(":", 1)
			if not (osso.begins_with("coxa") or osso.begins_with("canela") or osso.begins_with("casco")):
				continue
			var rt := _trilha(ref, an.track_get_path(ti))
			if rt < 0:
				continue
			var q0: Quaternion = ref.track_get_key_value(rt, 0)
			for ki in an.track_get_key_count(ti):
				var dq: Quaternion = (q0.inverse() * (an.track_get_key_value(ti, ki) as Quaternion)).normalized()
				var ang := dq.get_angle()
				var eixo := dq.get_axis().normalized() if ang > .0001 else Vector3.UP
				an.track_set_key_value(ti, ki, q0 * Quaternion(eixo, ang * k))
		lib.add_animation(nome, an)

func _trilha(an: Animation, caminho: NodePath) -> int:
	for ti in an.get_track_count():
		if an.track_get_path(ti) == caminho and an.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			return ti
	return -1

func cavalo() -> Dictionary:
	for a in jogo.animais:
		if a.get("type", "") == "cavalo":
			if meu and a.o.scale.x != ESCALA:
				a.o.scale = Vector3.ONE * ESCALA   # o cavalo seu cresce (o do estábulo sem dono não)
			return a
	return {}

## O cavalo passa a ser do Juca, com a pelagem escolhida, e aparece no piquete.
func dar(nome_pelagem: String) -> void:
	if meu or vaga.is_empty():
		return
	pelagem = nome_pelagem if PELAGENS.has(nome_pelagem) else "baio"
	meu = true
	_criar()

func _criar() -> void:
	if vaga.is_empty() or not cavalo().is_empty():
		return
	var o: Node3D = jogo._cena("Cavalo")
	jogo.add_child(o)
	o.rotation.y = vaga.face
	var a: Dictionary = jogo.criar_animal(vaga, o)
	for z in jogo.mapa.zones:   # o piquete pode já ter sido ampliado
		if z.nome == "Piquete":
			a.b = [z.ret[0], z.ret[1], z.ret[0] + z.ret[2], z.ret[1] + z.ret[3]]
	jogo.animais.append(a)
	pintar(o, pelagem)
	cavalo()

## Veste o modelo do cavalo com a pelagem (também usado na cena em que o Valdomiro mostra os cavalos).
func pintar(o: Node3D, nome_pelagem: String) -> void:
	var tom: Color = PELAGENS[nome_pelagem]
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "SombraContato":
			continue
		var base := (mi as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		if base == null:
			continue
		var m := base.duplicate() as StandardMaterial3D
		m.albedo_color = tom
		(mi as MeshInstance3D).material_override = m

## F: montado, desce (e entra na porta, se estiver perto de uma); a pé, monta se o cavalo é seu.
## Devolve true se o F foi usado aqui.
func usar() -> bool:
	if montado:
		apear()
		var porta: String = jogo.interiores.porta_perto(jogo.pl.x, jogo.pl.z)
		if porta != "":
			jogo.interiores.entrar(porta)
		return true
	var a := cavalo()
	if a.is_empty() or not a.o.visible:
		return false
	var fx := cos(float(jogo.pl.f)) * .45
	var fz := -sin(float(jogo.pl.f)) * .45
	if Vector2(a.x - jogo.pl.x - fx, a.z - jogo.pl.z - fz).length() > 1.6:
		return false
	montar(a)
	return true

func montar(a: Dictionary) -> void:
	if a.has("fora"):
		return   # dormindo dentro do estábulo
	montado = true
	a["montado"] = true
	a["w"] = 1e9
	jogo.hud.aviso("Montado! Mais rápido pelo caminho. F para descer.")

func apear() -> void:
	if not montado:
		return
	montado = false
	_incl = 0.0
	if jogo.anim_jogador != null:
		jogo.anim_jogador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	var a := cavalo()
	if a.is_empty():
		return
	a.erase("montado")
	# o cavalo fica atrás, ou de um lado, ou na frente: no primeiro lugar onde cabe inteiro
	# e o Juca ainda tem para onde andar. Sem lugar, fica no mesmo ponto (quem está
	# encostado sempre consegue sair).
	var f := float(jogo.pl.f)
	var ok := false
	for ang in [PI, PI / 2, -PI / 2, 0.0]:
		var d := Vector2(cos(f + ang), -sin(f + ang)) * .9
		a.x = jogo.pl.x + d.x
		a.z = jogo.pl.z + d.y
		a.o.rotation.y = jogo.jogador.rotation.y
		if _cabe(a) and _juca_sai():
			ok = true
			break
	if not ok:
		a.x = jogo.pl.x
		a.z = jogo.pl.z
	a.tx = a.x; a.tz = a.z
	a.w = 1e9   # espera aqui até a manhã seguinte
	jogo.jogador.position.y = jogo.deck_y(jogo.pl.x, jogo.pl.z)
	if a.anim != null:
		a.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		a.anim.speed_scale = 1.0
		a.anim.play("parado", .25)

## O cavalo inteiro (cabeça e garupa) está em chão livre?
func _cabe(a: Dictionary) -> bool:
	var h := Vector2(cos(float(a.o.rotation.y)), -sin(float(a.o.rotation.y))) * .7
	for k in [-1.0, 0.0, 1.0]:
		if jogo.hit(a.x + h.x * k, a.z + h.y * k):
			return false
	return true

## Com o cavalo onde está, o Juca tem ao menos um passo livre?
func _juca_sai() -> bool:
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var nx: float = jogo.pl.x + dir.x * .15
		var nz: float = jogo.pl.z + dir.y * .15
		if jogo._livre(nx, nz) and not jogo.esbarra_em_alguem(jogo.pl.x, jogo.pl.z, nx, nz):
			return true
	return false

## Todo quadro, depois de o Juca ser posto: leva o cavalo e senta o Juca na sela, com o
## quadril seguindo o sobe e desce do lombo.
func atualizar(dt: float) -> void:
	if not montado:
		return
	var a := cavalo()
	if a.is_empty():
		montado = false
		return
	var y: float = jogo.deck_y(jogo.pl.x, jogo.pl.z)
	a.x = jogo.pl.x; a.z = jogo.pl.z
	a.tx = a.x; a.tz = a.z
	a.o.position = Vector3(a.x, y, a.z)
	a.o.rotation.y = jogo.jogador.rotation.y
	a.face = a.o.rotation.y
	if a.anim != null:
		preparar(a.anim)
		a.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var v: float = jogo.mov.v.length()
		var nome := "parado"
		var escala := 1.0
		if jogo.mov.movendo():
			nome = "galope_m" if jogo.mov.correndo else "trote_m"
			escala = clampf(v / (RENDE * float(GAITOS[nome])), .4, 3.5)
		if a.anim.current_animation != nome:
			a.anim.play(nome, .25)
		a.anim.speed_scale = escala
		a.anim.advance(dt)   # manual: a pose já vale neste quadro, o quadril não fica um quadro atrás
	_sentar(a, dt)

## Põe o quadril do Juca no ponto da sela (osso "corpo" do cavalo + SELA_*).
func _sentar(a: Dictionary, dt := 0.016) -> void:
	var j: Node3D = jogo.jogador
	var sh := a.o.find_child("Skeleton3D", true, false) as Skeleton3D
	var sj := j.find_child("Skeleton3D", true, false) as Skeleton3D
	if sh == null or sj == null:
		j.position.y = a.o.position.y + .35
		return
	var ap_j: AnimationPlayer = jogo.anim_jogador
	if ap_j != null:
		ap_j.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if ap_j.current_animation != "sentado_cadeira":
			ap_j.play("sentado_cadeira", .2)
		ap_j.advance(dt)
	var osso_c := sh.find_bone("corpo")
	var osso_q := sj.find_bone("hips")
	var alvo: Vector3 = (sh.global_transform * sh.get_bone_global_pose(osso_c)).origin
	alvo += (Vector3.UP * SELA_CIMA + (a.o.global_transform.basis.z).normalized() * SELA_FRENTE) * a.o.scale.x
	var quadril: Vector3 = (sj.global_transform * sj.get_bone_global_pose(osso_q)).origin
	j.global_position += alvo - quadril
	_pose_montada(a, sj, dt)

## Pose de quem cavalga: coxas abertas para os lados e para a frente, canelas penduradas,
## mãos juntas na frente segurando a rédea e o tronco inclinado para a frente conforme a
## velocidade (reto parado, bem inclinado no galope).
func _pose_montada(a: Dictionary, sj: Skeleton3D, dt: float) -> void:
	var fr: Vector3 = a.o.global_transform.basis.z.normalized()
	var lado: Vector3 = a.o.global_transform.basis.x.normalized()
	var alvo_inc := 0.0
	if jogo.mov.movendo():
		alvo_inc = .36 if jogo.mov.correndo else .12
	_incl = lerpf(_incl, alvo_inc, clampf(dt * 5.0, 0.0, 1.0))
	_apontar(sj, "spine", "chest", Vector3.UP * cos(_incl) + fr * sin(_incl))
	var quadril := sj.find_bone("hips")
	var h0 := (sj.global_transform * sj.get_bone_global_pose(quadril)).origin
	for l in ["l", "r"]:
		var ul := sj.find_bone("upperleg." + l)
		var pos := (sj.global_transform * sj.get_bone_global_pose(ul)).origin
		var sg: Vector3 = lado * signf((pos - h0).dot(lado))
		if sg == Vector3.ZERO:
			sg = lado
		_apontar(sj, "upperleg." + l, "lowerleg." + l, fr * .55 + sg * .5 - Vector3.UP * .6)
		_apontar(sj, "lowerleg." + l, "foot." + l, -Vector3.UP + sg * .12 - fr * .15)
		_apontar(sj, "upperarm." + l, "lowerarm." + l, fr * .35 - Vector3.UP * .9 + sg * .12)
		_apontar(sj, "lowerarm." + l, "hand." + l, fr * .85 - Vector3.UP * .35 - sg * .1)

## Gira o osso (em torno da própria base) até o filho apontar na direção do mundo dada.
func _apontar(sj: Skeleton3D, osso: String, filho: String, dir_mundo: Vector3) -> void:
	var i := sj.find_bone(osso)
	var c := sj.find_bone(filho)
	if i < 0 or c < 0:
		return
	sj.force_update_all_bone_transforms()
	var gp := sj.get_bone_global_pose(i)
	var gc := sj.get_bone_global_pose(c)
	var atual := (gc.origin - gp.origin).normalized()
	var quer := (sj.global_transform.basis.inverse() * dir_mundo).normalized()
	if atual.length() < .001 or quer.length() < .001:
		return
	var eixo := atual.cross(quer)
	if eixo.length() < .00001:
		return
	var q := Quaternion(eixo.normalized(), atual.angle_to(quer))
	var nova := (Basis(q) * gp.basis).orthonormalized()
	var pai := sj.get_bone_parent(i)
	var base_pai := sj.get_bone_global_pose(pai).basis if pai >= 0 else Basis.IDENTITY
	sj.set_bone_pose_rotation(i, (base_pai.orthonormalized().inverse() * nova).orthonormalized().get_rotation_quaternion())
	sj.force_update_all_bone_transforms()

## De manhã, o cavalo que ficou na rua volta ao piquete.
func nova_manha() -> void:
	apear()
	var a := cavalo()
	if a.is_empty() or a.has("fora"):
		return
	var b: Array = a.b
	if jogo.lugares.contem(a.x) or Vector2(a.x - (b[0] + b[2]) / 2, a.z - (b[1] + b[3]) / 2).length() > 14.0:
		a.x = (b[0] + b[2]) / 2
		a.z = (b[1] + b[3]) / 2
		a.tx = a.x; a.tz = a.z
	a.w = 1.0

func coletar() -> Dictionary:
	return {"meu": meu, "pelagem": pelagem}

func restaurar(d: Dictionary) -> void:
	meu = bool(d.get("meu", false))
	pelagem = str(d.get("pelagem", "baio"))
	if not PELAGENS.has(pelagem):
		pelagem = "baio"
	if meu:
		_criar()
