# Grava as malhas de assets/modelos/natureza/*.glb como .res (para o kit.json
# do gerar.py) e os materiais. Uso: godot --headless --path . --script res://ferramentas/malhas_natureza.gd
extends SceneTree
func _mat(cam: String, tex: String) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex)
	m.roughness = 0.9
	m.resource_name = cam.get_file().get_basename()
	ResourceSaver.save(m, cam)
func _init() -> void:
	_mat("res://assets/materiais/mat_natureza_misto.tres", "res://assets/texturas/natureza_misto.png")
	_mat("res://assets/materiais/mat_natureza_umbu.tres", "res://assets/texturas/natureza_umbu.png")
	for glb in ["kit_misto", "umbu", "pampa"]:
		var c := (load("res://assets/modelos/natureza/%s.glb" % glb) as PackedScene).instantiate()
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			var malha: Mesh = (mi as MeshInstance3D).mesh.duplicate()
			for s in malha.get_surface_count():
				malha.surface_set_material(s, null)
			var cam := "res://assets/malhas/malha_natureza_%s.res" % String(mi.name).to_lower()
			ResourceSaver.save(malha, cam)
			print(cam, " ", malha.get_faces().size() / 3)
		c.free()
	quit()
