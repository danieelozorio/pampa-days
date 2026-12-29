extends SceneTree
## Teste sem tela: todos os adultos têm a cabeça e o corpo na proporção do Juca e altura parecida; as crianças são menores.
## Também confere o pala: vem na malha, com textura, e preso ao peito e aos dois braços.
## godot --headless --path projeto --script res://ferramentas/teste_proporcao.gd
const Rostos_ := preload("res://ferramentas/captura_rostos.gd")
var falhas := 0

func _conferir(nome: String, ok: bool) -> void:
	print(("ok    " if ok else "FALHOU ") + nome)
	if not ok:
		falhas += 1

const DE_PALA := ["peao", "patrao", "pecuarista", "pescador", "gaiteiro", "guia", "vovo", "dona_cida"]

## Ossos com peso de verdade no pala da pessoa (vazio = sem pala, ou pala sem textura).
func _ossos_do_pala(o: Node) -> Dictionary:
	var r := {}
	for n in o.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var esq := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if esq == null or mi.skin == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if mt == null or not mt.resource_name.begins_with("pala_") or mt.albedo_texture == null:
				continue
			var a := mi.mesh.surface_get_arrays(s)
			for i in a[Mesh.ARRAY_BONES].size():
				if a[Mesh.ARRAY_WEIGHTS][i] > .3:
					var b: int = a[Mesh.ARRAY_BONES][i]
					var osso := mi.skin.get_bind_bone(b)
					r[esq.get_bone_name(osso) if osso >= 0 else String(mi.skin.get_bind_name(b))] = true
	return r

func _vida(o: Node) -> Node:
	for n in o.find_children("*", "", true, false):
		if n is Vida:
			return n
	return null

func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	root.add_child(m)
	await create_timer(.3).timeout
	var ref: float = m.lugares._altura_osso(m.jogador)
	_conferir("o Juca usa a mesma cabeça dos moradores", is_equal_approx(_vida(m.jogador).cabeca_maior, m.lugares.CABECA))
	for g in Rostos_.GENTE:
		if g[0] == "juca":
			continue
		var o: Node3D = m.lugares.pessoa(g[0], g[1])
		var crianca: bool = g[0] in ["guri", "guria"]
		var alt: float = m.lugares._altura_osso(o) / ref
		var esc := (o.get_node("Juca") as Node3D).scale
		var quem := "%s %s" % g
		var faixa := [.6, .75] if crianca else ([1.1, 1.25] if g[1] == "Anita" else [.92, 1.06])      # a Anita (Tripo) tem corpo de adulta sobre os ossos do Juca: o osso fica mais alto
		_conferir("%s: altura %.2f do Juca" % [quem, alt], alt > faixa[0] and alt < faixa[1])
		_conferir("%s: largura %.2f" % [quem, esc.x / esc.y], esc.x / esc.y > .95 and esc.x / esc.y < 1.1)
		if not crianca:
			if g[1] != "Anita":      # a Anita (Tripo) já tem a cabeça no tamanho certo: sem aumento
				_conferir("%s: cabeça igual à do Juca" % quem, is_equal_approx(_vida(o).cabeca_maior, m.lugares.CABECA))
		var pala := _ossos_do_pala(o)
		if g[0] in DE_PALA and g[1] == "":      # as moças têm malha própria, sem pala
			_conferir("%s: pala acompanha o peito e os braços" % quem, pala.has("chest") and pala.has("upperarm.l") and pala.has("upperarm.r"))
		else:
			_conferir("%s: sem pala" % quem, pala.is_empty())
		o.free()
	print("FALHAS ", falhas)
	quit(1 if falhas > 0 else 0)
