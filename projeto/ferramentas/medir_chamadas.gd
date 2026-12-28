extends SceneTree
## De onde vêm as chamadas de desenho: em cada cena esconde um grupo de peças por vez e anota quanto cai.
## Janela pequena de propósito: o número de chamadas não depende do tamanho dela.
## xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --path projeto --script res://ferramentas/medir_chamadas.gd -- [cenas] [preset]
## Cenas: sitio, vila, mata, ctg, lagoa, missoes, acampamento (separadas por vírgula).
var m: Node
var cenas: Array = ["sitio", "vila", "mata"]
var preset := "alto"
const ONDE := {"sitio": [28, 13, .9], "vila": [39, 41, .85], "mata": [36, 31, 1.0], "lagoa": [31, 44, .95],
	"acampamento": [47, 29, .8], "ctg": [30, 25, .9], "missoes": [30, 25, .9]}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "": cenas = Array(a[0].split(","))
	if a.size() > 1: preset = a[1]
	Salvar.apagar()
	seed(7)
	root.size = Vector2i(320, 180)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)
	_rodar()

func _quadros(n: int) -> void:
	for i in n:
		await process_frame

func _conta() -> Vector2i:
	await _quadros(2)
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

## Nome do grupo de uma peça: a malha (cópias), o personagem ou o nó logo abaixo do lugar.
func _grupo(n: GeometryInstance3D) -> String:
	var p: Node = n
	while p != null and p != m:
		if p.find_child("Skeleton3D", true, false) != null and not String(p.name).begins_with("Lugar_") and p != m.lugares:
			return "personagens"
		p = p.get_parent()
	var malha: Mesh = null
	if n is MultiMeshInstance3D and n.multimesh != null:
		malha = n.multimesh.mesh
	elif n is MeshInstance3D:
		malha = n.mesh
	var nome := ""
	if malha != null:
		nome = malha.resource_path.get_file()
		if nome == "": nome = malha.resource_name
		if nome == "" and n.has_meta("peca"): nome = str(n.get_meta("peca"))
	var pai := String(n.get_parent().name).rstrip("0123456789")
	var s := "sombra" if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "-"
	return "%s|%s|%s|%s" % [n.get_class().left(9), pai, nome if nome != "" else String(n.name).rstrip("0123456789_-"), s]

func _rodar() -> void:
	await _quadros(4)
	m.graficos.escolhido = true
	m.graficos._medindo = false
	m.graficos.aplicar(preset)
	root.msaa_3d = Viewport.MSAA_DISABLED   # só para a medição andar mais depressa: não muda a contagem
	RenderingServer.directional_shadow_atlas_set_size(512, true)
	m.dormindo = false
	m.historia._ocupado = true
	for c in m.hud.find_children("*", "Control", true, false):
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
			c._entrar()
			c.visible = false
	for cena in cenas:
		var q: Array = ONDE[cena]
		if cena == "sitio":
			m.pl.x = q[0]; m.pl.z = q[1]
		else:
			m.lugares.viajar(cena, true)
			m.pl.x = m.lugares.origem.x + q[0]; m.pl.z = m.lugares.origem.y + q[1]
		m.hud.fechar_painel()
		m.hud.visible = false
		m.clock_m = 11 * 60.0
		m.set_zoom(q[2])
		m.interiores._parar_juca()
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		await _quadros(6)
		for i in 60:   # a sombra unida é feita aos poucos
			if m.graficos.modulos.has("vegetacao") and not m.graficos.modulos.vegetacao._fila.is_empty():
				await _quadros(1)
		paused = true
		var base: Vector2i = await _conta()
		print("== %s: %d chamadas, %d triângulos" % [cena, base.x, base.y])
		var luzes := m.find_children("*", "DirectionalLight3D", true, false)
		var tinha: Array = luzes.map(func(l): return l.shadow_enabled)
		for l in luzes: l.shadow_enabled = false
		var sem: Vector2i = await _conta()
		print("   sombra do sol: %d chamadas, %d triângulos" % [base.x - sem.x, base.y - sem.y])
		for i in luzes.size(): luzes[i].shadow_enabled = tinha[i]
		_oclusao()
		var grupos := {}
		for n in m.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			var cx: AABB = gi.global_transform * (gi.custom_aabb if gi.custom_aabb.size != Vector3.ZERO else gi.get_aabb())
			if gi.is_visible_in_tree() and cx.grow(45.0).has_point(m.alvo):
				var g := _grupo(n)
				if not grupos.has(g): grupos[g] = []
				grupos[g].append(n)
		var r: Array = []
		for g in grupos:
			for n in grupos[g]: n.set_layer_mask_value(1, false); n.set_meta("_l", n.layers); n.layers = 0
			var c: Vector2i = await _conta()
			for n in grupos[g]: n.layers = n.get_meta("_l"); n.set_layer_mask_value(1, true)
			if base.x != c.x:
				r.append([base.x - c.x, base.y - c.y, (grupos[g] as Array).size(), g])
		r.sort_custom(func(a, b): return a[0] > b[0])
		for e in r:
			print("   %4d ch %8d tri  %4d nós  %s" % e)
		paused = false
	quit()

## Quanto o occlusion culling pouparia no melhor caso: peças na tela com a caixa inteira atrás de um prédio.
func _oclusao() -> void:
	var cam: Camera3D = root.get_camera_3d()
	var volta := cam.global_basis.z * 60.0
	var caixas: Array = m.predios.map(func(p): return AABB(Vector3(p.x, 0, p.z), Vector3(p.w, p.h, p.d)))
	var na_tela := 0
	var atras := 0
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree() or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var cx: AABB = gi.global_transform * (gi.custom_aabb if gi.custom_aabb.size != Vector3.ZERO else gi.get_aabb())
		var fora := false
		for p in cam.get_frustum():
			var perto := cx.position + Vector3(cx.size.x if (p as Plane).normal.x < 0 else 0.0, cx.size.y if (p as Plane).normal.y < 0 else 0.0, cx.size.z if (p as Plane).normal.z < 0 else 0.0)
			fora = fora or (p as Plane).is_point_over(perto)
		if fora:
			continue
		var sup := 1
		if gi is MeshInstance3D and gi.mesh != null: sup = gi.mesh.get_surface_count()
		if gi is MultiMeshInstance3D and gi.multimesh != null and gi.multimesh.mesh != null: sup = gi.multimesh.mesh.get_surface_count()
		na_tela += sup
		if caixas.any(func(b): return range(8).all(func(i): return b.grow(-.1).intersects_segment(cx.get_endpoint(i), cx.get_endpoint(i) + volta) != null and not b.has_point(cx.get_endpoint(i)))):
			atras += sup
	print("   oclusão: %d superfícies na tela, %d inteiras atrás de um prédio" % [na_tela, atras])
