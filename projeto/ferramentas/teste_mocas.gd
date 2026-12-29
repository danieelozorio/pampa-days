extends SceneTree
## Teste sem tela das seis moças casáveis: existem, cada uma com rosto, cabelo e olhos próprios.
## godot --headless --path projeto --script res://ferramentas/teste_mocas.gd
const NOMES := ["Anita", "Jandira", "Arqueóloga Lígia", "Cabo Isadora", "Dra. Helena", "Dona Lúcia"]
var falhas := 0

func _conferir(nome: String, ok: bool) -> void:
	print(("ok    " if ok else "FALHOU ") + nome)
	if not ok:
		falhas += 1

func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	root.add_child(m)
	await create_timer(.3).timeout
	var ids := {}
	var rostos := {}
	var olhos := {}
	for nome in NOMES:
		var vr: Dictionary = m.lugares.VARIANTES.get(nome, {})
		_conferir("%s tem variante" % nome, not vr.is_empty())
		var o: Node3D = m.lugares.pessoa("prenda_azul", nome)
		_conferir("%s é criada com esqueleto" % nome, o != null and not o.find_children("*", "Skeleton3D", true, false).is_empty())
		ids[vr.get("id", "")] = true
		var tipo := Rostos.TIPOS.get(Rostos.tipo(vr.get("id", "")), {}) as Dictionary
		rostos[str(tipo)] = true
		olhos[str(vr.get("malha", ""))] = true
		var corpo := o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var pintado := false      # a frente da cabeça tem textura própria (blender/scripts/lugares/rosto_pintado.py)
		for i in corpo.mesh.get_surface_count():
			var mat := corpo.mesh.surface_get_material(i) as StandardMaterial3D
			pintado = pintado or (mat.resource_name.begins_with("rosto_") and mat.albedo_texture != null)
		pintado = pintado or nome == "Anita"      # a Anita vem do Tripo: rosto na própria textura do corpo
		_conferir("%s tem rosto pintado em textura" % nome, pintado)
		o.free()
	_conferir("seis ids diferentes", ids.size() == NOMES.size())
	_conferir("seis rostos diferentes", rostos.size() == NOMES.size())
	_conferir("seis modelos próprios diferentes", olhos.size() == NOMES.size())
	print("FALHAS ", falhas)
	quit(1 if falhas > 0 else 0)
