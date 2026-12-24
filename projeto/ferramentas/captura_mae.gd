extends SceneTree
## Dona Cida (a Mãe) no sítio, andando pela horta: salva capturas/mae/mae.png
func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	root.add_child(m)
	await create_timer(.3).timeout
	var n: Dictionary = m.npcs[0]
	m.pl.x = n.x - 1.6; m.pl.z = n.z + 1.8
	pass
	m.zoom_conversa = 2.4; m._ajustar_camera()
	for i in 150:
		await process_frame
		n.o.rotation.y = PI / 4
	DirAccess.make_dir_recursive_absolute("D:/Pama days/personagens/capturas/mae")
	root.get_texture().get_image().save_png("D:/Pama days/personagens/capturas/mae/mae.png")
	print("ok mae ", n.x, " ", n.z)
	quit()
