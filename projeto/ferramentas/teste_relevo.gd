extends SceneTree
## Teste sem tela dos mapas de normais (scripts/graficos/relevo.gd): liga, desliga e confere que cada
## material volta ao que era, inclusive as cópias por prédio e os lugares montados depois.
## godot --headless --path projeto --script res://ferramentas/teste_relevo.gd
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

## Material -> tem o relevo ligado?, em todas as superfícies da cena.
func _materiais() -> Dictionary:
	var r := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var l: Array = [g.material_override]
		var malha: Mesh = null
		if g is MeshInstance3D:
			malha = g.mesh
			for i in g.get_surface_override_material_count():
				l.append(g.get_surface_override_material(i))
		elif g is MultiMeshInstance3D and g.multimesh:
			malha = g.multimesh.mesh
		if malha:
			for i in malha.get_surface_count():
				var mt := malha.surface_get_material(i)
				l.append(mt)
				if mt is BaseMaterial3D and mt.normal_enabled and not mt.uv1_triplanar and malha is ArrayMesh:
					_sem_tangente = _sem_tangente or malha.surface_get_format(i) & Mesh.ARRAY_FORMAT_TANGENT == 0
		for mt in l:
			if mt != null:
				r[mt] = mt.has_meta(&"relevo_antes")
	return r
var _sem_tangente := false

func _estado(mt: Material) -> Array:
	if mt is BaseMaterial3D:
		return [mt.normal_enabled, mt.normal_texture, mt.normal_scale, mt.uv1_triplanar, mt.uv1_scale]
	return [mt.get_shader_parameter("normal_tex")] if mt is ShaderMaterial else []

func _process(_dt: float) -> bool:
	n += 1
	var g = m.graficos
	if n == 5:
		g.aplicar("baixo")
		_ok(not _materiais().values().has(true), "texturas abaixo de Alta: nenhum material mexido")
		var antes := {}
		for mt in _materiais():
			antes[mt] = _estado(mt)
		g.aplicar("alto")
		var com := _materiais()
		_ok(com.values().count(true) > 50, "Alta: %d materiais com relevo" % com.values().count(true))
		_ok(not _sem_tangente, "toda malha com mapa de normal em UV tem tangentes")
		var casa: MeshInstance3D = m.mundo.get_node("Construcoes/Casa").find_children("*", "MeshInstance3D", true, false)[0]
		var copia: Material = null
		var original: Material = null
		var qual := 0
		for i in casa.get_surface_override_material_count():
			var mt := casa.get_surface_override_material(i)
			if mt and mt.has_meta(&"relevo_antes"):
				original = mt
				qual = i
				copia = mt.duplicate()
				casa.set_surface_override_material(i, copia)
				break
		_ok(copia != null, "a casa do sítio tem relevo")
		g.aplicar("baixo")
		_ok(copia != null and not copia.has_meta(&"relevo_antes") and _estado(copia) == antes.get(original), "a cópia feita com relevo também desliga")
		casa.set_surface_override_material(qual, original)
		g.aplicar("alto")
		g.aplicar("baixo")
		var iguais := true
		for mt in antes:
			iguais = iguais and _estado(mt) == antes[mt]
		_ok(iguais, "desligar devolve cada material ao que era")
		g.aplicar("alto")
		m.lugares.viajar("vila", true)
	elif n == 12:
		var kit: StandardMaterial3D = m.lugares.material("madeira")
		_ok(kit.has_meta(&"relevo_antes") or _materiais().keys().any(func(x): return x is BaseMaterial3D and x.resource_name == "madeira" and x.albedo_texture and x.has_meta(&"relevo_antes")), "a Vila, montada depois, entra com relevo")
		g.aplicar("baixo")
		_ok(not _materiais().values().has(true), "e desliga junto")
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false
