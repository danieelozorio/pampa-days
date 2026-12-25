extends SceneTree
## Captura do baú do avô: xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_bau.gd -- /pasta
var m: Node
func _initialize() -> void:
	var pasta := "/mnt/project-files/capturas/abertura"
	if OS.get_cmdline_user_args().size() > 0: pasta = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("vazio", true)
	m.set_meta("sem_abertura", true)
	root.add_child(m)
	for i in 40: await process_frame
	var ti = m.hud.find_child("TelaInicial", true, false)
	if ti != null:
		ti._entrar()
	m.hud.fechar_painel()
	for i in 30: await process_frame
	m.interiores.entrar("casa", true)
	for i in 150: await process_frame
	root.get_texture().get_image().save_png(pasta + "/bau_1_dentro_da_casa.png")
	m.pl.x = 150.0 + 1.3; m.pl.z = 20.0 + 2.7; m.pl.f = PI
	for i in 30: await process_frame
	m.interiores.usar()
	for i in 150: await process_frame
	root.get_texture().get_image().save_png(pasta + "/bau_2_depois_de_abrir.png")
	m.hud.abrir_loja("materiais")
	for i in 20: await process_frame
	root.get_texture().get_image().save_png(pasta + "/bau_3_loja.png")
	print("pronto")
	quit()
