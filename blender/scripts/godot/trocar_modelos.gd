## Troca as construções feitas de caixas pelos modelos do Blender (.glb)
## e o jogador pelo gaúcho. Rodar uma vez: godot --headless --path projeto -s trocar_modelos.gd
extends SceneTree

const TROCAS := [
	# nó do Mundo, modelo, posição (centro no chão), índice do prédio (transparência) ou -1
	["Casa", "res://assets/modelos/casa.glb", Vector3(31.5, 0, 4.25), 0],
	["Galpao", "res://assets/modelos/galpao.glb", Vector3(30.4, 0, 15.0), 1],
	["Silos", "res://assets/modelos/silos.glb", Vector3(30.4, 0, 15.0), -1],
]

func _init() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	var mundo: Node3D = (load("res://cenas/Mundo.tscn") as PackedScene).instantiate()
	for t in TROCAS:
		var no: Node3D = mundo.get_node(t[0])
		for c in no.get_children():
			no.remove_child(c)
			c.free()
		var m: Node3D = (load(t[1]) as PackedScene).instantiate()
		m.name = "Modelo"
		m.position = t[2]
		if t[3] >= 0:
			m.set_meta("predio", t[3])
		no.add_child(m)
		m.owner = mundo
	var ps := PackedScene.new()
	print("Mundo: ", ps.pack(mundo))
	print("salvo: ", ResourceSaver.save(ps, "res://cenas/Mundo.tscn"))
	# jogador: cena herdada do gaucho.glb (PernaE, PernaD, BracoE, BracoD na raiz)
	var j: Node3D = (load("res://assets/modelos/gaucho.glb") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	j.name = "Jogador"
	var pj := PackedScene.new()
	print("Jogador: ", pj.pack(j))
	print("salvo: ", ResourceSaver.save(pj, "res://cenas/personagens/Jogador.tscn"))
	quit()
