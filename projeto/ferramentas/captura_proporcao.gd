extends SceneTree
## Todos os personagens de corpo inteiro, lado a lado, na mesma escala do mapa, com as medidas (altura, cabeça e rosto).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_proporcao.gd -- <arquivo.png>
const Rostos_ := preload("res://ferramentas/captura_rostos.gd")
var q := 0
var m: Node
var vps := []

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _boneco(g: Array) -> Node3D:
	if g[0] != "juca":
		return m.lugares.pessoa(g[0], g[1])
	return m.jogador.duplicate()

## Vértices na pose atual (a cabeça aumentada por Vida conta), em metros do mapa.
func _medir(o: Node3D) -> Dictionary:
	var sk := o.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mi := o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var ossos := []
	for i in mi.skin.get_bind_count():
		var n := mi.skin.get_bind_name(i)
		var b := sk.find_bone(n) if n != "" else mi.skin.get_bind_bone(i)
		ossos.append([sk.global_transform * sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(i), n])
	var r := {"topo": -9.0, "queixo": 9.0, "x0": 9.0, "x1": -9.0}
	for s in mi.mesh.get_surface_count():
		var ar := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var pe: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
		var nb := bo.size() / v.size()
		var mt := mi.mesh.surface_get_material(s)
		var rosto: bool = mt != null and (mt.resource_name.begins_with("rosto_") or mt.resource_name.begins_with("pele_moca") or (mt.resource_name.begins_with("pele_") and mt.resource_name.trim_prefix("pele_") in ["helena", "anita", "lucia", "jandira", "ligia", "isadora"]))
		for i in v.size():
			var p := Vector3.ZERO
			for k in nb:
				if pe[i * nb + k] > 0.0:
					p += (ossos[bo[i * nb + k]][0] as Transform3D) * v[i] * pe[i * nb + k]
			r.topo = maxf(r.topo, p.y)
			if rosto:
				r.queixo = minf(r.queixo, p.y)
				r.x0 = minf(r.x0, p.z)
				r.x1 = maxf(r.x1, p.z)
	return r

func _process(_dt: float) -> bool:
	q += 1
	var gente: Array = Rostos_.GENTE
	if q == 5:
		for g in gente:
			var vp := SubViewport.new()
			vp.size = Vector2i(200, 330)
			vp.own_world_3d = true
			vp.msaa_3d = Viewport.MSAA_4X
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			root.add_child(vp)
			var o := _boneco(g)
			vp.add_child(o)
			o.position = Vector3.ZERO
			o.rotation = Vector3.ZERO
			(o.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("parado")
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 2.7
			vp.add_child(cam)
			cam.look_at_from_position(Vector3(6, 1.25, 0), Vector3(0, 1.25, 0))
			var sol := DirectionalLight3D.new()
			vp.add_child(sol)
			sol.look_at_from_position(Vector3(1.4, 1.2, .5), Vector3.ZERO)
			var amb := WorldEnvironment.new()
			amb.environment = Environment.new()
			amb.environment.background_mode = Environment.BG_COLOR
			amb.environment.background_color = Color("#8fae7a")
			amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			amb.environment.ambient_light_color = Color("#fff4e2")
			amb.environment.ambient_light_energy = .7
			vp.add_child(amb)
			vps.append([vp, o])
	if q == 12:
		for p in vps:
			(p[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if q == 15:
		var folha := Image.create(200 * 16, 330 * 2, false, Image.FORMAT_RGBA8)
		for i in vps.size():
			var im := (vps[i][0] as SubViewport).get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			folha.blit_rect(im, Rect2i(0, 0, 200, 330), Vector2i(i % 16 * 200, i / 16 * 330))
			var r := _medir(vps[i][1])
			print("%-26s topo %.2f  queixo %.2f  rosto larg %.2f  osso %.2f" % [str(gente[i][0]) + " " + str(gente[i][1]), r.topo, r.queixo, r.x1 - r.x0, m.lugares._altura_osso(vps[i][1])])
		folha.save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
