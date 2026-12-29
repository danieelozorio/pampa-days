extends Node3D
## A chuva do jogo (jogo.chuva_fx): riscos inclinados pelo vento e respingos no chão, nos telhados e na água.
## Dois MultiMesh, duas chamadas. Os riscos andam no shader; cada respingo fica num ponto medido uma vez (altura do
## chão, ou raio contra a malha do telhado) e só é medido de novo quando a câmera o deixa para trás.
## `emitting` liga e desliga (main, dia novo); `visible` é das salas (interiores.gd). Quem chama é particulas.gd.

const PARTICULAS := preload("res://scripts/graficos/particulas.gd")
const RISCOS := [400, 850, 1600, 2400]
const RESPINGOS := [0, 110, 240, 400]
const LENTO := 24           # pontos medidos por quadro
const REVER := 6.0          # segundos entre uma procura de telhado novo e outra

var emitting := false:
	set(v):
		emitting = v
		_mostrar()
var riscos: MultiMeshInstance3D
var respingos: MultiMeshInstance3D
var _pontos := PackedVector2Array()
var _medido := PackedByteArray()
var _lado := 0.0
var _telhados: Array = []   # {tm: TriangleMesh ou null, no, inv: Transform3D, caixa: AABB}
var _onde := "?"
var _rever := 0.0
var _t := 0.0
var _vez := 0
var _r := RandomNumberGenerator.new()

func montar(nivel: int) -> void:
	for n in [riscos, respingos]:
		if n != null:
			n.free()
	_r.seed = 31
	var mm := PARTICULAS.multimalha(RISCOS[nivel])
	for i in mm.instance_count:
		var perto := _r.randf()   # riscos mais fortes e compridos no meio dos fracos
		mm.set_instance_transform(i, Transform3D(Vector3(_r.randf(), _r.randf(), _r.randf()),
			Vector3(lerpf(.55, 1.15, perto), lerpf(15.0, 20.0, perto), lerpf(.38, .8, perto * perto)), Vector3.ZERO, Vector3.ZERO))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	riscos = PARTICULAS.no_de(mm, "chuva", PARTICULAS.MUNDO)
	riscos.name = "Riscos"
	add_child(riscos)
	respingos = null
	_pontos = PackedVector2Array()
	if RESPINGOS[nivel] > 0:
		respingos = PARTICULAS.no_de(PARTICULAS.multimalha(RESPINGOS[nivel]), "respingo", PARTICULAS.MUNDO)
		respingos.name = "Respingos"
		add_child(respingos)
		_pontos.resize(RESPINGOS[nivel])
	_medido.resize(_pontos.size())
	_lado = 0.0
	_mostrar()

func _mostrar() -> void:
	for n in [riscos, respingos]:
		if n != null:
			n.visible = emitting

func atualizar(p: Node, x: Dictionary) -> void:
	if riscos == null:
		montar(p.nivel)
	if not emitting or not visible:
		return
	var j: Node = p.jogo
	var centro := Vector3(j.alvo.x, j.jogador.position.y, j.alvo.z)
	# o risco lá em cima aparece mais para o fundo da tela: a caixa vem um pouco para perto da câmera
	var lado: float = PARTICULAS.lado_da_caixa(j, 5.0)
	var m := PARTICULAS.material("chuva")
	m.set_shader_parameter("tempo", p.tempo)
	m.set_shader_parameter("centro", centro + Vector3(j.SY, 0, j.CY) * 4.0)
	m.set_shader_parameter("caixa", Vector3(lado, 13.0, lado))
	m.set_shader_parameter("inclina", Vector2(p.vento.x, p.vento.z) * .11)
	m.set_shader_parameter("ponto", j._meia_largura() * 2.0 / maxf(get_viewport().get_visible_rect().size.x, 1.0))
	if respingos != null:
		PARTICULAS.material("respingo").set_shader_parameter("tempo", p.tempo)
		_medir(p, x, centro, PARTICULAS.lado_da_caixa(j, 1.0))

# ---------------------------------------------------------------- onde pinga
func _medir(p: Node, x: Dictionary, centro: Vector3, lado: float) -> void:
	if lado != _lado:
		_lado = lado
		for i in _pontos.size():
			_pontos[i] = Vector2(_r.randf(), _r.randf()) * lado
		_medido.fill(0)
	if x.lugar != _onde or p.tempo - _rever > REVER or p.tempo < _rever:
		if x.lugar != _onde:
			_medido.fill(0)
		_onde = x.lugar
		_rever = p.tempo
		_achar_telhados(p.jogo)
	# um telhado por quadro ganha a malha de procura (uns 20 ms na casa), e só os que estão por perto
	var perto := AABB(centro - Vector3(lado, 40, lado) * .5, Vector3(lado, 80, lado))
	for t in _telhados:
		if t.tm == null and is_instance_valid(t.no) and perto.intersects(t.caixa):
			t.tm = (t.no as MeshInstance3D).mesh.generate_triangle_mesh()
			for i in _pontos.size():
				if (t.caixa as AABB).grow(.5).has_point(Vector3(_pontos[i].x, (t.caixa as AABB).get_center().y, _pontos[i].y)):
					_medido[i] = 0
			break
	# quem saiu da caixa entra pelo outro lado
	var ini := Vector2(centro.x, centro.z) - Vector2.ONE * lado * .5
	var feitos := 0
	for k in mini(_pontos.size(), 80):   # uma parte por quadro basta: a câmera anda devagar
		_vez = (_vez + 1) % _pontos.size()
		var q := _pontos[_vez]
		var n := Vector2(ini.x + fposmod(q.x - ini.x, lado), ini.y + fposmod(q.y - ini.y, lado))
		if n.distance_squared_to(q) > .01:
			_pontos[_vez] = n
			_medido[_vez] = 0
		if _medido[_vez] == 0:
			_por(p, _vez, n)
			_medido[_vez] = 1
			feitos += 1
			if feitos >= LENTO:
				break

func _por(p: Node, i: int, q: Vector2) -> void:
	var y: float = p.jogo.altura_chao(q.x, q.y)
	var normal := Vector3.UP
	var tipo := 0.0
	if p.jogo.celula(q.x, q.y) == 2:
		y = p.altura_agua(q.x, q.y)
		tipo = 2.0
	for t in _telhados:
		var c: AABB = t.caixa
		if t.tm == null or not is_instance_valid(t.no) or q.x < c.position.x or q.y < c.position.z or q.x > c.end.x or q.y > c.end.z:
			continue
		var de: Vector3 = t.inv * Vector3(q.x, c.end.y + 1.0, q.y)
		var bate: Dictionary = (t.tm as TriangleMesh).intersect_ray(de, (t.inv.basis * Vector3.DOWN).normalized())
		if bate.is_empty():
			continue
		var onde: Vector3 = t.inv.affine_inverse() * (bate.position as Vector3)
		if onde.y > y + .15:
			y = onde.y
			normal = (t.inv.affine_inverse().basis * (bate.normal as Vector3)).normalized()
			normal = normal if normal.y > 0.0 else -normal
			tipo = 1.0
	if normal.y < .35:
		normal = Vector3.UP
	var mm := respingos.multimesh
	mm.set_instance_transform(i, Transform3D(Vector3(_r.randf(), _r.randf_range(.75, 1.5), _r.randf_range(.20, .32)), normal, Vector3.ZERO, Vector3(q.x, y, q.y)))
	mm.set_instance_color(i, Color.WHITE)
	mm.set_instance_custom_data(i, Color(tipo, 0, 0, 0))

## Prédios à vista no lugar atual: malhas altas e largas. As sombras unidas e as invisíveis ficam de fora.
func _achar_telhados(j: Node) -> void:
	var antes := {}
	for t in _telhados:
		if is_instance_valid(t.no) and (t.no as Node3D).is_visible_in_tree():
			antes[t.no] = t
	_telhados = []
	var raizes: Array = [j.mundo.get_node_or_null("Construcoes"), j.obras] if _onde == "" else [j.lugares.get_node_or_null("Lugar_" + _onde)]
	for r in raizes:
		if r == null:
			continue
		for n in (r as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if antes.has(mi):
				_telhados.append(antes[mi])
				continue
			if mi.mesh == null or mi.name.begins_with("Sombra") or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or not mi.is_visible_in_tree():
				continue
			var c := mi.global_transform * mi.get_aabb()
			if c.size.y < 1.2 or c.end.y < 1.4 or minf(c.size.x, c.size.z) < 1.2 or c.size.x > 30.0:
				continue
			_telhados.append({"tm": null, "no": mi, "inv": mi.global_transform.affine_inverse(), "caixa": c})
