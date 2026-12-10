# Ferramenta de migração: lê a cena exportada do protótipo three.js
# (cena_godot.json) e gera malhas, materiais, o cenário (cenas/Mundo.tscn)
# e as peças dos personagens (cenas/personagens/*.tscn).
# Uso (linha de comando):
#   godot --headless --path . --script res://ferramentas/importar_prototipo.gd -- /caminho/cena_godot.json
# Só é preciso rodar de novo se o protótipo antigo mudar; depois disso o
# cenário pode ser editado direto no editor do Godot.
extends SceneTree

var d: Dictionary
var malhas := {}      # uuid -> ArrayMesh
var materiais := {}   # uuid -> StandardMaterial3D
var nomes_usados := {}
var predio_por_mat := {}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	d = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	DirAccess.make_dir_recursive_absolute("res://assets/malhas")
	DirAccess.make_dir_recursive_absolute("res://assets/materiais")
	DirAccess.make_dir_recursive_absolute("res://cenas/personagens")
	for i in d.buildings.size():
		for m in d.buildings[i].mats:
			if not predio_por_mat.has(m):
				predio_por_mat[m] = i
	var mundo := Node3D.new()
	mundo.name = "Mundo"
	var secoes := {}
	var n_predio := {}
	for nd in d.world:
		var sec: String = nd.sec if nd.sec != "" else "Terreno"
		if not secoes.has(sec):
			var s := Node3D.new()
			s.name = sec
			mundo.add_child(s)
			secoes[sec] = s
		var no := construir(nd, sec)
		secoes[sec].add_child(no)
	# prédios: marca paredes/telhado/cumeeira para o efeito de transparência
	_marcar_predios(mundo)
	_dono(mundo, mundo)
	var ps := PackedScene.new()
	ps.pack(mundo)
	print("Mundo: ", ResourceSaver.save(ps, "res://cenas/Mundo.tscn"))
	var nomes_p := {"vaca": "Vaca", "porco": "Porco", "ovelha": "Ovelha", "galinha": "Galinha", "pinto": "Pintinho",
		"cao": "Pingo", "gato": "Mimosa", "pato": "Pato", "jogador": "Jogador", "vendedor": "SeuBento",
		"colhedor": "DonaCida", "tratador": "Tonho", "pescador": "SeuLauro", "boia": "Boia", "linha": "LinhaDePesca",
		"fumaca": "Fumaca", "borboleta0": "Borboleta", "gota": "Gota"}
	for k in nomes_p:
		var no := construir(d.protos[k], "Personagens")
		no.name = nomes_p[k]
		no.transform = Transform3D.IDENTITY
		_dono(no, no)
		var p := PackedScene.new()
		p.pack(no)
		ResourceSaver.save(p, "res://cenas/personagens/%s.tscn" % nomes_p[k])
	for u in materiais:
		ResourceSaver.save(materiais[u], materiais[u].resource_path)
	print("ok: ", malhas.size(), " malhas, ", materiais.size(), " materiais")
	quit()

func _dono(n: Node, raiz: Node) -> void:
	for c in n.get_children():
		c.owner = raiz
		_dono(c, raiz)

func _marcar_predios(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.has_meta("mat_uuid") and predio_por_mat.has(c.get_meta("mat_uuid")) and c.name in ["Paredes", "Telhado", "Cumeeira"]:
			c.set_meta("predio", predio_por_mat[c.get_meta("mat_uuid")])
		if c.has_meta("mat_uuid"):
			c.remove_meta("mat_uuid")
		_marcar_predios(c)

func xf(m: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10])), Vector3(m[12], m[13], m[14]))

func nome_unico(base: String) -> String:
	base = base.validate_filename().replace(" ", "_").replace("-", "_")
	if base == "":
		base = "peca"
	var n := base
	var i := 2
	while nomes_usados.has(n):
		n = "%s_%d" % [base, i]
		i += 1
	nomes_usados[n] = true
	return n

const INST := preload("res://scripts/instancias.gd")
const PRIM := {"box": "caixa", "cyl": "cilindro", "sph": "esfera", "cone": "cone", "lowsph": "esfera_baixa", "tuft": "tufo"}

func construir(nd: Dictionary, sec: String) -> Node3D:
	var no: Node3D
	if nd.has("geo"):
		var mesh := malha(nd.geo, nd.name, sec)
		var mat := material(nd.mat, nd.name, sec)
		var gi: GeometryInstance3D
		if nd.has("count"):
			var f := Marshalls.base64_to_raw(nd.im).to_float32_array()
			var com_cor: bool = nd.has("ic")
			var cor := Marshalls.base64_to_raw(nd.ic).to_float32_array() if com_cor else PackedFloat32Array()
			var buf := PackedFloat32Array()
			for i in int(nd.count):
				var o := i * 16
				# matriz do three.js (colunas) -> buffer do MultiMesh (linhas 3x4)
				buf.append_array([f[o], f[o + 4], f[o + 8], f[o + 12], f[o + 1], f[o + 5], f[o + 9], f[o + 13], f[o + 2], f[o + 6], f[o + 10], f[o + 14]])
				if com_cor:
					# o three.js guarda a cor por instância em espaço linear
					buf.append_array([cor[i * 3], cor[i * 3 + 1], cor[i * 3 + 2], 1.0])
			if com_cor:
				mat.vertex_color_use_as_albedo = true
			var mi := MultiMeshInstance3D.new()
			mi.set_script(INST)
			mi.usa_cor = com_cor
			mi.malha = mesh
			mi.dados = buf
			mi.multimesh = null
			gi = mi
			var base: String = PRIM.get(str(nd.name).split("_")[0], str(nd.name)) if nd.name != "" else "instancias"
			mi.name = base
		else:
			var m := MeshInstance3D.new()
			m.mesh = mesh
			gi = m
			m.name = nd.name if nd.name != "" else "Peca"
			m.set_meta("mat_uuid", nd.mat)
		gi.material_override = mat
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nd.get("cast", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no = gi
	else:
		no = Node3D.new()
		no.name = nd.name if nd.name != "" else "Grupo"
	no.transform = xf(nd.m)
	no.visible = nd.vis
	for k in nd.kids:
		no.add_child(construir(k, sec), true)
	return no

func malha(uuid: String, nome: String, sec: String) -> ArrayMesh:
	if malhas.has(uuid):
		return malhas[uuid]
	var g: Dictionary = d.geos[uuid]
	var pos := Marshalls.base64_to_raw(g.pos).to_float32_array()
	var n: int = int(g.n)
	var v := PackedVector3Array(); v.resize(n)
	for i in n:
		v[i] = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	if g.has("nor"):
		var nf := Marshalls.base64_to_raw(g.nor).to_float32_array()
		var nv := PackedVector3Array(); nv.resize(n)
		for i in n:
			nv[i] = Vector3(nf[i * 3], nf[i * 3 + 1], nf[i * 3 + 2])
		arr[Mesh.ARRAY_NORMAL] = nv
	if g.has("uv"):
		var uf := Marshalls.base64_to_raw(g.uv).to_float32_array()
		var uv := PackedVector2Array(); uv.resize(n)
		for i in n:
			uv[i] = Vector2(uf[i * 2], uf[i * 2 + 1])
		arr[Mesh.ARRAY_TEX_UV] = uv
	var idx := PackedInt32Array()
	if g.has("idx"):
		idx = Marshalls.base64_to_raw(g.idx).to_int32_array()
	else:
		idx.resize(n)
		for i in n:
			idx[i] = i
	# o three.js usa triângulos anti-horários; o Godot, horários
	for t in range(0, idx.size() - 2, 3):
		var a := idx[t + 1]
		idx[t + 1] = idx[t + 2]
		idx[t + 2] = a
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var base: String = nome if nome != "" else sec
	base = PRIM.get(base.split("_")[0], base)
	var arq := nome_unico("malha_" + base.to_lower())
	am.resource_name = arq
	ResourceSaver.save(am, "res://assets/malhas/%s.res" % arq)
	am = load("res://assets/malhas/%s.res" % arq)
	malhas[uuid] = am
	return am

func material(uuid: String, nome: String, sec: String) -> StandardMaterial3D:
	if materiais.has(uuid):
		return materiais[uuid]
	var m: Dictionary = d.mats[uuid]
	var s := StandardMaterial3D.new()
	s.albedo_color = Color.html(m.color)
	s.roughness = m.get("rough", 1.0)
	s.metallic = m.get("metal", 0.0)
	if m.map != null:
		var t: Dictionary = m.map
		s.albedo_texture = load("res://assets/texturas/" + d.texnames[t.src])
		var rep := Vector2(t.rep[0], t.rep[1])
		var off := Vector2(t.off[0], t.off[1])
		if t.flipY:
			# no three.js a imagem sobe invertida (flipY); no Godot, v=0 é o topo
			s.uv1_scale = Vector3(rep.x, -rep.y, 1)
			s.uv1_offset = Vector3(off.x, 1.0 - off.y, 0)
		else:
			s.uv1_scale = Vector3(rep.x, rep.y, 1)
			s.uv1_offset = Vector3(off.x, off.y, 0)
	if m.win or float(m.emI) > 0:
		s.emission_enabled = true
		s.emission = Color.html(m.emissive)
		s.emission_energy_multiplier = float(m.emI)
		s.set_meta("janela", m.win)
	if m.alphaTest > 0:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		s.alpha_scissor_threshold = m.alphaTest
	elif m.transparent:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.albedo_color.a = m.opacity
	if int(m.side) == 2:
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
	var base: String = (sec + "_" + (nome if nome != "" else m.color)).to_lower()
	var arq := nome_unico("mat_" + base)
	s.resource_name = arq
	ResourceSaver.save(s, "res://assets/materiais/%s.tres" % arq)
	s = load("res://assets/materiais/%s.tres" % arq)
	materiais[uuid] = s
	return s
