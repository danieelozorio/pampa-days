extends SceneTree
## Capturas da visita do Valdomiro e do cavalo no piquete (uma pelagem por execução, 0 a 3):
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_cavalo_visita.gd -- /pasta 0
var m: Node
var pasta := "/mnt/project-files/capturas/cavalo"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("vazio", true)
	root.add_child(m)
	_rodar(int(a[1]) if a.size() > 1 else 0)
func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
func _rodar(escolha: int) -> void:
	for i in 40: await process_frame
	var ti = m.hud.find_child("TelaInicial", true, false)
	if ti != null:
		ti._entrar()
	m.hud.fechar_painel()
	for i in 30: await process_frame
	m.cena.auto = .05   # a abertura passa depressa
	for i in 60: await process_frame
	var t0 := 0
	while m.cena.ativa and t0 < 400:
		await create_timer(.3).timeout
		t0 += 1
		m.cena.avancou.emit()
	m.cena.auto = 0.0
	m.historia.vistas["abertura_jogo"] = 1
	for i in 30: await process_frame
	m.obras.feitos["estabulo"] = true
	m.dia = 8
	print("visita começou: ", m.historia.ver_cena("valdomiro_visita"))
	var nomes := ["baio", "alazao", "tordilho", "preto"]
	var tirou_visita := false
	while m.cena._escolhas.is_empty() or not m.cena._botoes.get_child_count():
		await create_timer(.5).timeout
		m.cena.avancou.emit()
		if not tirou_visita and m.cena._visita_nos.size() > 0 and m.cena.zoom > 1.6:
			tirou_visita = true
			await create_timer(2.0).timeout
			_foto("1_visita")
	await create_timer(2.0).timeout
	_foto("2_escolha")
	m.cena._escolher(escolha)
	while m.cena.ativa:
		await create_timer(.8).timeout
		m.cena.avancou.emit()
	for i in 30: await process_frame
	m.pl.x = 44.5; m.pl.z = 11.5; m.pl.f = 0.0
	m.jogador.position = Vector3(44.5, 0, 11.5)
	await create_timer(1.5).timeout
	_foto("3_piquete_" + nomes[escolha])
	print("pronto ", m.cavalgada.meu, " ", m.cavalgada.pelagem)
	quit()
