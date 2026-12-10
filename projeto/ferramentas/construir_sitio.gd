# Monta o cenário do sítio (cenas/Mundo.tscn) a partir de ferramentas/cena_sitio.json,
# que é gerado pelo gerar.py (layout do croqui de 2026-12-09).
# Uso (linha de comando):
#   godot --headless --path . --script res://ferramentas/construir_sitio.gd
# Depois disso o cenário pode ser editado direto no editor do Godot.
extends SceneTree

const INST := preload("res://scripts/instancias.gd")
var criados: Array[Node] = []
var pecas := {}

func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ferramentas/cena_sitio.json"))
	var W: float = d.largura
	var H: float = d.altura
	var mundo := _no(Node3D.new(), "Mundo", null)
	# ------------------------------------------------ chão
	var ter := _no(Node3D.new(), "Terreno", mundo)
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_texture = load("res://assets/texturas/chao.png")
	mat_chao.roughness = 1.0
	mat_chao.resource_name = "mat_sitio_chao"
	ResourceSaver.save(mat_chao, "res://assets/materiais/mat_sitio_chao.tres")
	var chao := _no(MeshInstance3D.new(), "Chao", ter) as MeshInstance3D
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, H)
	chao.mesh = pm
	chao.position = Vector3(W / 2, 0, H / 2)
	chao.material_override = load("res://assets/materiais/mat_terreno_sitio.tres")
	chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fora := _no(MeshInstance3D.new(), "ChaoFora", ter) as MeshInstance3D
	var pf := PlaneMesh.new()
	pf.size = Vector2(220, 220)
	fora.mesh = pf
	fora.position = Vector3(W / 2, -0.02, H / 2)
	fora.material_override = load("res://assets/materiais/mat_terreno_chaofora.tres")
	fora.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ------------------------------------------------ arroio (faixa de água)
	var agua := _no(Node3D.new(), "Agua", mundo)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var comp := 0.0
	var ant := Vector2.INF
	for i in d.agua.size():
		var a: Array = d.agua[i]
		var meio := Vector2(a[0], (a[1] + a[3]) / 2.0)
		if ant != Vector2.INF:
			comp += meio.distance_to(ant)
		ant = meio
		v.append(Vector3(a[0], 0, a[1])); v.append(Vector3(a[2], 0, a[3]))
		n.append(Vector3.UP); n.append(Vector3.UP)
		uv.append(Vector2(0, comp / 4.0)); uv.append(Vector2(1, comp / 4.0))
		if i > 0:
			var b: int = (i - 1) * 2
			idx.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ResourceSaver.save(am, "res://assets/malhas/malha_sitio_arroio.res")
	var rio := _no(MeshInstance3D.new(), "Arroio", agua) as MeshInstance3D
	rio.mesh = load("res://assets/malhas/malha_sitio_arroio.res")
	rio.position.y = 0.03
	rio.material_override = load("res://assets/materiais/mat_agua_arroio.tres")
	rio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ------------------------------------------------ construções (.glb do Blender)
	var cons := _no(Node3D.new(), "Construcoes", mundo)
	for m in d.modelos:
		var grupo := _no(Node3D.new(), m.no, cons)
		var ps := load(m.glb) as PackedScene
		var inst := ps.instantiate() as Node3D
		inst.name = "Modelo"
		inst.position = Vector3(m.pos[0], m.pos[1], m.pos[2])
		if m.predio != null:
			inst.set_meta("predio", int(m.predio))
		grupo.add_child(inst)
		criados.append(inst)
	# ------------------------------------------------ peças repetidas
	var pc := (load("res://assets/modelos/sitio/pecas.glb") as PackedScene).instantiate()
	for mi in pc.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name)
		var malha: Mesh = (mi as MeshInstance3D).mesh.duplicate()
		var cam := "res://assets/malhas/malha_sitio_%s.res" % nome.to_lower()
		ResourceSaver.save(malha, cam)
		pecas[nome] = cam
	pc.free()
	var pintado := load("res://assets/modelos/mat_pintado.tres")
	for g in d.grupos:
		var gn := _no(Node3D.new(), g, mundo)
		for it in d.grupos[g]:
			var mm := MultiMeshInstance3D.new()
			mm.set_script(INST)
			mm.usa_cor = false
			if it.has("peca"):
				mm.malha = load(pecas[it.peca])
				mm.material_override = pintado
				mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				mm.malha = load(it.malha)
				mm.material_override = load(it.mat)
				mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (g == "Arvores" or g == "Lavouras" or g == "Natureza") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm.dados = PackedFloat32Array(it.dados)
			mm.multimesh = null
			_no(mm, it.nome, gn)
	# ------------------------------------------------ varal da mãe (as roupas balançam no main.gd)
	var vr: Dictionary = d.varal
	var varal := _no(Node3D.new(), "Varal", mundo)
	var madeira := StandardMaterial3D.new()
	madeira.albedo_color = Color("#5E5246")
	madeira.roughness = 0.9
	for x in [vr.x1, vr.x2]:
		var p := _no(MeshInstance3D.new(), "Poste", varal) as MeshInstance3D
		var bm := BoxMesh.new(); bm.size = Vector3(0.08, 1.9, 0.08)
		p.mesh = bm; p.material_override = madeira
		p.position = Vector3(x, 0.95, vr.z)
	var fio := _no(MeshInstance3D.new(), "Fio", varal) as MeshInstance3D
	var fm := BoxMesh.new(); fm.size = Vector3(vr.x2 - vr.x1, 0.015, 0.015)
	fio.mesh = fm; fio.material_override = madeira
	fio.position = Vector3((vr.x1 + vr.x2) / 2.0, 1.78, vr.z)
	var cores := ["#E9DCC0", "#5D8FB0", "#B3A28F", "#D9453A", "#E9DCC0"]
	for i in 5:
		var r := _no(Node3D.new(), "Roupa%d" % i, varal) as Node3D
		r.position = Vector3(vr.x1 + 0.3 + i * (vr.x2 - vr.x1 - 0.6) / 4.0, 1.77, vr.z)
		var pano := _no(MeshInstance3D.new(), "Pano", r) as MeshInstance3D
		var pb := BoxMesh.new(); pb.size = Vector3(0.34, 0.42 if i % 2 else 0.3, 0.02)
		pano.mesh = pb
		var mc := StandardMaterial3D.new(); mc.albedo_color = Color(cores[i]); mc.roughness = 1.0
		pano.material_override = mc
		pano.position.y = -0.22 if i % 2 else -0.16
	for c in criados:
		if c != mundo:
			c.owner = mundo
	var ps2 := PackedScene.new()
	print("pack: ", ps2.pack(mundo))
	print("Mundo: ", ResourceSaver.save(ps2, "res://cenas/Mundo.tscn"))
	quit()

func _no(n: Node, nome: String, pai: Node) -> Node:
	n.name = nome
	if pai:
		pai.add_child(n, true)
	criados.append(n)
	return n
