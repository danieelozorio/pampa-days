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
		if not vr.get("pintada", false):
			olhos[str(vr.get("olhos", ""))] = true
		var corpo := o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var mat := corpo.mesh.surface_get_material(0)
		if vr.get("pintada", false):      # modelo próprio com rosto pintado (textura), sem o sombreador
			_conferir("%s tem rosto pintado em textura" % nome, mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null)
		else:
			_conferir("%s usa o sombreador de pessoa" % nome, mat is ShaderMaterial)
		o.free()
	_conferir("seis ids diferentes", ids.size() == NOMES.size())
	_conferir("seis rostos diferentes", rostos.size() == NOMES.size())
	_conferir("cores de olho diferentes (fora a Helena, de rosto pintado)", olhos.size() == NOMES.size() - 1)
	print("FALHAS ", falhas)
	quit(1 if falhas > 0 else 0)
