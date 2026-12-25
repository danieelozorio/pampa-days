extends SceneTree
## Capturas da abertura do jogo: xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_abertura.gd -- /pasta
var m: Node
var pasta := "/mnt/project-files/capturas/abertura"
var n := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("vazio", true)
	root.add_child(m)
	_rodar()
func _foto_a_cada(seg: float) -> void:
	while m.cena.ativa:
		await create_timer(seg).timeout
		n += 1
		root.get_texture().get_image().save_png("%s/abertura_%02d.png" % [pasta, n])
func _avanca() -> void:
	while m.cena.ativa:
		await create_timer(1.0).timeout
		m.cena.avancou.emit()
		m.cena._escolher(0)
func _rodar() -> void:
	for i in 40: await process_frame
	var ti = m.hud.find_child("TelaInicial", true, false)
	if ti != null:
		ti._entrar()
	m.hud.fechar_painel()
	for i in 30: await process_frame
	m.historia.ver_cena("abertura_jogo")
	_foto_a_cada(1.1)
	_avanca()
	while m.cena.ativa or n == 0:
		await create_timer(.3).timeout
	for i in 20: await process_frame
	root.get_texture().get_image().save_png(pasta + "/depois.png")
	print("pronto ", n)
	quit()
