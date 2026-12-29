extends Node
## Vegetação e cópias: capim mais denso, a cor do capim igual à do chão e menos chamadas de desenho.
##
## 1. Densidade (opção "vegetacao"): em Densa e Muito densa nascem tufos e florezinhas por código, em
##    moitas, só onde a máscara do chão diz que é grama, longe de lavoura, construção, porta e do que se
##    usa. São só visuais (sem colisão, fora do nó Vegetacao: a roça e as borboletas não sabem delas) e
##    saem sempre no mesmo lugar (semente fixa). Rala e Normal não criam nada.
## 2. Cor: passa para o capim_vento.gdshader as cores do chão da estação e do lugar onde o Juca está.
## 3. Chamadas: ao chegar num lugar, junta as espécies que usam a mesma malha e, aos poucos,
##    troca a sombra de várias superfícies por uma malha só (a sombra não tem cor: dá no mesmo).
##
## Medir: ferramentas/medir_chamadas.gd.

const PASSO := 0.35           # distância entre os candidatos a tufo, em metros
## Chance de um candidato virar tufo no meio da moita e fora dela, em cada nível.
const CHEIO := {2: 0.62, 3: 1.0}
const VAZIO := {2: 0.16, 3: 0.42}
const FLOR := 0.13            # parte dos tufos que é florezinha, onde a mancha é de flor
const CORES := ["grama_quente", "grama", "grama_fechada"]

var jogo: Node
var graficos: Node
var nivel := 1
var _lugar := "?"             # último lugar tratado ("" é o sítio)
var _capim: ShaderMaterial
var _malha_tufo: ArrayMesh
var _malha_flor: ArrayMesh
var _feitos := {}             # "lugar/nivel" -> Node3D com as plantas
var _otimizados := {}
var _fila: Array = []         # nós à espera da sombra unida
var _cor_vista := []
var _cortina := 5             # quadros que ainda podem demorar mais
var _predios := {}            # construção do sítio -> id do modelo já tratado

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	_capim = load("res://assets/materiais/mat_capim_vento.tres") as ShaderMaterial
	var dep: Node = jogo.mundo.get_node_or_null("DepositoTrato")
	if dep != null:
		fundir_caixas(dep)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	nivel = int(cfg.get("vegetacao", 1))
	_mostrar()

func atualizar(_dt: float) -> void:
	var id: String = jogo.lugares.ativo if jogo.lugares != null else ""
	if id != _lugar:
		_lugar = id
		_chegou(id)
	_cores()
	if Engine.get_process_frames() % 40 == 0:
		_olhar_predios()
	var t0 := Time.get_ticks_usec()
	_cortina = maxi(_cortina - 1, 0)
	for i in _fila.size():   # um pouco por quadro, para não engasgar; mais na chegada, com a cortina fechada
		if Time.get_ticks_usec() - t0 > (40000 if _cortina > 0 else 3000):
			break
		var n = _fila.pop_front()
		if is_instance_valid(n) and (n as Node).is_inside_tree():
			unir_sombra(n)

# ---------------------------------------------------------------- cor do chão no capim
func _cores() -> void:
	var t := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	var agora := CORES.map(func(c): return t.get_shader_parameter(c))
	if agora == _cor_vista:
		return
	_cor_vista = agora
	for i in CORES.size():
		if agora[i] != null:
			_capim.set_shader_parameter(CORES[i], agora[i])
	for k in _feitos:   # no inverno as florezinhas somem
		_estacao_das_flores(_feitos[k])

func _estacao_das_flores(no: Node3D) -> void:
	for n in no.get_children():
		if n.has_meta("flor"):
			(n as Node3D).visible = Calendario.estacao_idx(jogo.dia) != 2

func _chegou(id: String) -> void:
	var dentro := id != ""
	var o: Vector2 = jogo.lugares.origem if dentro else Vector2.ZERO
	_capim.set_shader_parameter("origem", o)
	_capim.set_shader_parameter("fora", 1.0 if dentro else 0.0)
	_capim.set_shader_parameter("mata", float(jogo.lugares.d.get("tom_mata", 0.0)) if dentro else 0.0)
	if dentro and not _otimizados.has(id):
		_otimizados[id] = true
		_cortina = 5
		_otimizar(jogo.lugares.get_node("Lugar_" + id))
	_mostrar()

# ---------------------------------------------------------------- capim denso
func _mostrar() -> void:
	if _lugar == "?":
		return
	for n in [2, 3]:
		var k := "%s/%d" % [_lugar, n]
		if nivel >= n and not _feitos.has(k):
			_feitos[k] = _plantar(n)
		if _feitos.has(k):
			(_feitos[k] as Node3D).visible = nivel >= n

## Planta o que o nível `n` acrescenta ao anterior no lugar onde o Juca está.
func _plantar(n: int) -> Node3D:
	var fora := _lugar != ""
	var pai: Node3D = jogo.lugares.get_node("Lugar_" + _lugar) if fora else jogo.mundo
	var no := Node3D.new()
	no.name = "CapimDenso%d" % n
	pai.add_child(no)
	var o: Vector2 = jogo.lugares.origem if fora else Vector2.ZERO
	var tam := Vector2(jogo.lugares.W, jogo.lugares.H) if fora else Vector2(jogo.MW, jogo.MH)
	var arq := "res://assets/texturas/lugares/mascara_%s.png" % _lugar if fora else "res://assets/texturas/terreno_mascara.png"
	var img := (load(arq) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var px := img.get_data()
	var w := img.get_width()
	var escala := Vector2(w / tam.x, img.get_height() / tam.y)
	var livre := func(x: float, z: float) -> bool:
		if x < 0.3 or z < 0.3 or x > tam.x - 0.3 or z > tam.y - 0.3:
			return false
		var i := (int(z * escala.y) * w + int(x * escala.x)) * 4
		return px[i] < 60 and px[i + 1] < 20 and px[i + 2] < 60 and px[i + 3] < 30
	var proibido := _proibidos(fora)
	var moita := _ruido(0.16, 15)
	var campo := _ruido(0.035, 16)
	var flores := _ruido(0.09, 17)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1515 + _lugar.length() * 97
	var tufos := PackedFloat32Array()
	var flor := PackedFloat32Array()
	for j in int(tam.y / PASSO):
		for i in int(tam.x / PASSO):
			# sorteia sempre o mesmo tanto por ponto: o nível 3 tem os mesmos tufos do 2 e mais alguns
			var x := (i + rng.randf()) * PASSO
			var z := (j + rng.randf()) * PASSO
			var sorte := rng.randf()
			var giro := rng.randf() * TAU
			var cresce := rng.randf()
			var eh_flor := rng.randf()
			var mo := smoothstep(-0.12, 0.38, moita.get_noise_2d(x, z) + campo.get_noise_2d(x, z) * 0.55)
			if sorte >= lerpf(VAZIO[n], CHEIO[n], mo) or (n == 3 and sorte < lerpf(VAZIO[2], CHEIO[2], mo)):
				continue
			if not (livre.call(x, z) and livre.call(x + .3, z) and livre.call(x - .3, z) and livre.call(x, z + .3) and livre.call(x, z - .3)):
				continue
			var gx := o.x + x
			var gz := o.y + z
			if jogo.celula(gx, gz) != 0 or jogo.celula(gx + .3, gz) != 0 or jogo.celula(gx - .3, gz) != 0 or jogo.celula(gx, gz + .3) != 0 or jogo.celula(gx, gz - .3) != 0:
				continue
			var p := Vector2(x, z)
			if proibido.any(func(r): return (r as Rect2).has_point(p)):
				continue
			var y: float = jogo.altura_chao(gx, gz) - 0.01
			var e := lerpf(0.22, 0.36, cresce) * lerpf(0.75, 1.15, mo)
			var alto := e * lerpf(0.85, 1.25, fposmod(cresce * 7.0, 1.0))
			var destino := flor if eh_flor < FLOR and flores.get_noise_2d(x, z) > 0.0 else tufos
			var c := cos(giro)
			var s := sin(giro)
			destino.append_array([c * e, 0.0, s * e, x, 0.0, alto, 0.0, y, -s * e, 0.0, c * e, z])
	if _malha_tufo == null:
		_malha_tufo = _tufo(false)
		_malha_flor = _tufo(true)
	for q in [[tufos, _malha_tufo, false], [flor, _malha_flor, true]]:
		if (q[0] as PackedFloat32Array).is_empty():
			continue
		var f := InstanciasFixas.new()
		f.name = "Florezinhas" if q[2] else "Tufos"
		f.material_override = _capim
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.dados = q[0]
		f.malha = q[1]
		no.add_child(f)
		for d in f.dividir(jogo.PEDACO):
			if q[2]:
				(d as Node).set_meta("flor", true)
	_estacao_das_flores(no)
	return no

func _ruido(freq: float, semente: int) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.fractal_type = FastNoiseLite.FRACTAL_NONE
	r.frequency = freq
	r.seed = semente
	return r

## Retângulos (nas coordenadas do lugar) onde não nasce nada: portas, o que se usa, lavouras, todas as
## obras possíveis (mesmo as que ainda não foram feitas) e o que o jogo já escondeu (valas da irrigação).
func _proibidos(fora: bool) -> Array:
	var r: Array = []
	var o: Vector2 = jogo.lugares.origem if fora else Vector2.ZERO
	for q in jogo.predios:
		r.append(Rect2(q.x - o.x, q.z - o.y, q.w, q.d).grow(.4))
	if fora:
		var d: Dictionary = jogo.lugares.d
		for q in d.get("portas", []):
			r.append(Rect2(q.x - 1.4, q.z - 1.0, 2.8, 2.8))
		for q in d.get("coisas", []):
			r.append(Rect2(q.x - .9, q.z - .9, 1.8, 1.8))
		for q in d.get("coleta", []):
			r.append(Rect2(q.x - .7, q.z - .7, 1.4, 1.4))
		return r
	for l in jogo.mapa.get("lavouras", []):
		r.append(Rect2(l.r[0], l.r[1], l.r[2], l.r[3]).grow(.6))
	for g in jogo.OBRAS.GEOMETRIA.values():
		for q in g.get("esconder", []):
			r.append(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
	for q in jogo.mapa.get("sul", {}).get("esconder", []):
		r.append(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
	for lista in jogo.mundo.get_meta("escondidos", []):
		r.append_array(lista)
	return r

## Tufo de nove lâminas (27 triângulos), ou três florezinhas de cabo fino com três lâminas em volta.
## UV: ver capim_vento.gdshader.
func _tufo(com_flor: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in (6 if com_flor else 9):
		var haste := com_flor and k < 3
		var a := k * 2.4 + rng.randf() * .6
		var dir := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-dir.z, 0, dir.x)
		var pe := dir * rng.randf_range(.04, .26)
		var alto := rng.randf_range(.85, 1.15) if haste else rng.randf_range(.55, 1.15)
		var cai := .15 if haste else rng.randf_range(.2, .55)
		var larg := .02 if haste else rng.randf_range(.055, .085)
		var meio := pe + dir * cai * .3 + Vector3(0, alto * .55, 0)
		var ponta := pe + dir * cai + Vector3(0, alto, 0)
		var b := v.size()
		v.append_array([pe - lado * larg, pe + lado * larg, meio - lado * larg * .75, meio + lado * larg * .75, ponta])
		uv.append_array([Vector2(.2, 1), Vector2(.2, 1), Vector2(.2, .42), Vector2(.2, .42), Vector2(.2, 0)])
		for i in 5:
			nr.append((dir * .4 + Vector3.UP).normalized())
		ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2, b + 2, b + 3, b + 4])
		if haste:   # cinco pétalas em leque e o miolo, virados para cima
			var gira := rng.randf() * TAU
			for q in 5:
				var c0 := gira + q * TAU / 5.0
				b = v.size()
				v.append_array([ponta, ponta + Vector3(cos(c0 - .5) * .2, .05, sin(c0 - .5) * .2), ponta + Vector3(cos(c0 + .5) * .2, .05, sin(c0 + .5) * .2)])
				uv.append_array([Vector2(.7, .4), Vector2(.7, 0), Vector2(.7, 0)])
				nr.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
				ix.append_array([b, b + 1, b + 2])
			b = v.size()
			for q in 3:
				v.append(ponta + Vector3(cos(q * TAU / 3.0) * .08, .055, sin(q * TAU / 3.0) * .08))
				uv.append(Vector2(.95, 0))
				nr.append(Vector3.UP)
			ix.append_array([b, b + 1, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.resource_name = "florezinha" if com_flor else "tufo"
	return m

# ---------------------------------------------------------------- menos chamadas de desenho
func _otimizar(no: Node3D) -> void:
	# espécies diferentes com a mesma malha (as araucárias entram com quatro nomes): um conjunto só
	var iguais := {}
	var manchas: Array = []
	for n in no.find_children("*", "MultiMeshInstance3D", true, false):
		if n is InstanciasFixas:
			var g := n.get_parent()
			var k := [n.malha, n.material_override, n.cast_shadow, n.usa_cor, g.is_in_group("capim_lugar")]
			if not iguais.has(k):
				iguais[k] = []
			(iguais[k] as Array).append(n)
		elif n.get_parent() == no and n.multimesh != null and n.multimesh.mesh is PlaneMesh:
			manchas.append(n)
	for k in iguais:
		var l: Array = iguais[k]
		var g: Node = l[0].get_parent()
		if l.all(func(n): return n.get_parent() == g):
			continue
		var d := PackedFloat32Array()
		for n in l:
			d.append_array(n.dados)
			n.get_parent().remove_child(n)
			n.queue_free()
		var junto := InstanciasFixas.new()
		junto.usa_cor = k[3]
		junto.material_override = k[1]
		junto.cast_shadow = k[2]
		junto.dados = d
		junto.malha = k[0]
		g.add_child(junto)
		for n in junto.dividir(jogo.PEDACO):
			if k[4] and graficos.capim_ralo():
				(n as InstanciasFixas).rarear(true)
	_juntar_manchas(manchas)
	for n in no.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		if n is InstanciasFixas or (n is MeshInstance3D and n.get_parent() == no):
			# chão plano não faz sombra em ninguém; o barranco da cascata faz
			if n is MeshInstance3D and n.mesh is ArrayMesh and n.mesh.get_surface_count() == 1 and _eh_chao(n.mesh):
				if n.mesh.get_aabb().size.y < 0.8:
					gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			_fila.append(n)

func _eh_chao(m: Mesh) -> bool:
	var mt := m.surface_get_material(0) as ShaderMaterial
	return mt != null and mt.shader != null and mt.shader.resource_path.ends_with("/lugar.gdshader")

## Manchas de sombra de contato das árvores: um MultiMesh por espécie vira um só.
func _juntar_manchas(l: Array) -> void:
	if l.size() < 2:
		return
	var b := PackedFloat32Array()
	for n in l:
		var mm: MultiMesh = n.multimesh
		if mm.mesh.surface_get_material(0) != l[0].multimesh.mesh.surface_get_material(0) or mm.buffer.size() != mm.instance_count * 12:
			return   # sem tela o buffer vem vazio
		b.append_array(mm.buffer)
	var novo := MultiMesh.new()
	novo.transform_format = MultiMesh.TRANSFORM_3D
	novo.mesh = l[0].multimesh.mesh
	novo.instance_count = b.size() / 12
	novo.buffer = b
	l[0].multimesh = novo
	for i in range(1, l.size()):
		l[i].queue_free()

## As construções do sítio trocam de modelo nas obras: confere de vez em quando se há modelo novo.
func _olhar_predios() -> void:
	var c: Node = jogo.mundo.get_node_or_null("Construcoes")
	if c == null:
		return
	for p in c.get_children():
		for m in p.get_children():
			if _predios.has(m.get_instance_id()):
				continue
			_predios[m.get_instance_id()] = true
			var l: Array = m.find_children("*", "MeshInstance3D", true, false)
			if m is MeshInstance3D:
				l.append(m)
			for n in l:
				if (n as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
					_fila.append(n)

static var _sombras := {}     # malha -> malha de uma superfície só (ou null se não dá)
static var _opacos := {}      # material da sombra, de um e de dois lados

## Troca a sombra de uma peça de várias superfícies (reboco, telha, madeira...) por uma cópia invisível
## com tudo numa superfície só: uma chamada de sombra em vez de uma por material.
func unir_sombra(n: GeometryInstance3D) -> void:
	var malha: Mesh = n.malha if n is InstanciasFixas else (n as MeshInstance3D).mesh
	if malha == null or malha.get_surface_count() < 2 or n.material_override != null or (n is MeshInstance3D and n.skin != null):
		return
	var mats: Array = []
	for i in malha.get_surface_count():   # os prédios têm materiais próprios por cima dos da malha
		var mt: Material = n.get_active_material(i) if n is MeshInstance3D else malha.surface_get_material(i)
		if mt is BaseMaterial3D and mt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mt.albedo_color.a < 1.0:
			_fila.append(n)   # o Juca está atrás do prédio: tenta de novo quando ele voltar a ser opaco
			return
		mats.append(mt)
	if not _sombras.has(malha):
		_sombras[malha] = _malha_de_sombra(malha, mats)
	var ms: Mesh = _sombras[malha]
	if ms == null:
		return
	var s: GeometryInstance3D
	if n is InstanciasFixas:
		var f := InstanciasFixas.new()
		f.usa_cor = n.usa_cor
		f.dados = n.dados
		f.malha = ms
		f.custom_aabb = n.custom_aabb
		s = f
	else:
		s = MeshInstance3D.new()
		s.mesh = ms
	s.name = "SombraUnida"
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.add_child(s)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Só junta superfícies opacas. Copa de árvore (folhagem.gdshader) empresta o material, para a sombra
## balançar junto; shader com recorte (discard, ALPHA) fica como está.
static func _malha_de_sombra(m: Mesh, mats: Array) -> Mesh:
	var folha: Material = null
	var dois_lados := false
	for i in m.get_surface_count():
		var mt: Material = mats[i]
		if m is ArrayMesh and m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		if mt is BaseMaterial3D:
			if mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mt.cull_mode == BaseMaterial3D.CULL_FRONT or mt.billboard_mode != 0:
				return null
			dois_lados = dois_lados or mt.cull_mode == BaseMaterial3D.CULL_DISABLED
		elif mt is ShaderMaterial and mt.shader != null:
			if mt.shader.resource_path.ends_with("/telha.gdshader"):
				continue   # só recorta quando o prédio fica transparente
			var cod: String = mt.shader.code
			if cod.contains("discard") or cod.contains("ALPHA") or (folha != null and folha != mt):
				return null
			folha = mt
		else:
			return null
	if folha == null:
		return _sombra_de_predio(m, dois_lados)
	var st := SurfaceTool.new()
	for i in m.get_surface_count():
		st.append_from(m, i, Transform3D.IDENTITY)
	var arr := st.commit_to_arrays()
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_TEX_UV2] = null
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, folha, "sombra")
	if arr[Mesh.ARRAY_INDEX].size() < 45000:   # na igreja das Missões levaria 45 ms, no meio do jogo
		im.generate_lods(25.0, 60.0, [])
	var r := im.get_mesh()
	r.resource_name = "sombra_unida"
	return r

## Prédio: só posições e normais, e as superfícies grandes (telhas) no primeiro nível de detalhe que
## veio na importação do .glb, que é o que o motor já usava na sombra. Gerar os níveis de novo é lento.
static func _sombra_de_predio(m: Mesh, dois_lados: bool) -> Mesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var b := v.size()
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		if a[Mesh.ARRAY_NORMAL] == null:
			return null
		v.append_array(a[Mesh.ARRAY_VERTEX])
		nr.append_array(a[Mesh.ARRAY_NORMAL])
		if ind.size() > 3000:
			var dados: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), i)
			var lods: Array = dados.get("lods", [])
			if not lods.is_empty():
				var by: PackedByteArray = lods[0].index_data
				if int(dados.vertex_count) > 65536:
					ind = by.to_int32_array()
				else:
					ind = PackedInt32Array()
					ind.resize(by.size() / 2)
					for k in ind.size():
						ind[k] = by.decode_u16(k * 2)
		var o := ix.size()
		ix.resize(o + ind.size())
		for k in ind.size():
			ix[o + k] = ind[k] + b
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if not _opacos.has(dois_lados):
		_opacos[dois_lados] = StandardMaterial3D.new()
		_opacos[dois_lados].cull_mode = BaseMaterial3D.CULL_DISABLED if dois_lados else BaseMaterial3D.CULL_BACK
	r.surface_set_material(0, _opacos[dois_lados])
	r.resource_name = "sombra_unida"
	return r

## Caixinhas soltas de uma cor (a tulha do trato: onze) viram uma malha só, com a cor no vértice.
static func fundir_caixas(no: Node) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var velhas: Array = []
	for n in no.get_children():
		if not (n is MeshInstance3D and n.mesh is BoxMesh and n.material_override is StandardMaterial3D and n.get_child_count() == 0):
			return
		velhas.append(n)
	if velhas.is_empty():
		return
	for n in velhas:
		var a: Array = (n.mesh as BoxMesh).get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX]:
			st.set_color(n.material_override.albedo_color)
			st.set_normal(n.transform.basis * a[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(n.transform * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
		n.queue_free()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = velhas[0].material_override.roughness
	var mi := MeshInstance3D.new()
	mi.name = "Pecas"
	mi.mesh = st.commit()
	mi.material_override = m
	no.add_child(mi)
