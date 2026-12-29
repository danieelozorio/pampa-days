extends SceneTree
## Desfoque de movimento com a câmera andando de verdade: o Juca parado, andando, correndo e a galope,
## com a opção desligada (_0), suave (_1) e forte (_2), e os números do módulo a cada foto.
## xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 --path projeto
##   --script res://ferramentas/captura_desfoque.gd -- <pasta> [filtro] [preset] [níveis, ex.: 0,2]
## (no Forward+: --rendering-method forward_plus --fixed-fps 60)
const EMBALO := 55   # quadros até a câmera pegar a velocidade
var m: Node
var saida := "/tmp/desfoque"
var filtro := ""
var preset := "alto"
var niveis: PackedStringArray = ["0", "1", "2"]
var fila: Array = []
var t := 0
var faixa := Vector2(18, 15)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: saida = a[0]
	if a.size() > 1: filtro = a[1]
	if a.size() > 2: preset = a[2]
	if a.size() > 3: niveis = a[3].split(",")
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	TelaInicial.vista = true
	seed(7)
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

## Faixa livre de 24 m no sítio: ninguém para na cerca.
func _achar_faixa() -> void:
	for z0 in range(10, 24):
		for x0 in range(14, 26):
			var livre := true
			for dx in range(0, 24):
				if m.hit(float(x0 + dx), float(z0)) or m.hit(float(x0 + dx), float(z0) + .6):
					livre = false
					break
			if livre:
				faixa = Vector2(x0, z0)
				return
	print("sem faixa livre")

func _comecar(teclas: Array, monta: bool, nivel: int) -> void:
	for k in ["direita", "correr"]:
		Input.action_release(k)
	if m.cavalgada.montado:
		m.cavalgada.apear()
	m.mov.parar()
	m.clock_m = 10.0 * 60.0
	m.energia = 100.0
	m.pl.x = faixa.x; m.pl.z = faixa.y; m.pl.f = 0.0
	m.alvo = Vector3(faixa.x, 0, faixa.y)
	if monta:
		m.cavalgada.montar(m.cavalgada.cavalo())
	m.graficos.cfg.movimento = nivel
	m.graficos._aplicar_tudo()
	for k in teclas:
		Input.action_press(k)

func _montar() -> void:
	for c in [["parado", [], false], ["andando", ["direita"], false], ["correndo", ["direita", "correr"], false],
			["trote", ["direita"], true], ["galope", ["direita", "correr"], true]]:
		if filtro != "" and not Array(filtro.split(",")).has(c[0]):
			continue
		for nivel in niveis:
			fila.append(["%s_%s" % [c[0], nivel], _comecar.bind(c[1], c[2], int(nivel))])

func _process(_dt: float) -> bool:
	t += 1
	if t == 4:
		m.graficos.escolhido = true
		m.graficos._medindo = false
		m.graficos.aplicar(preset)
		m.historia._ocupado = true
		m.hud.visible = false
		m.obras.consertar("estabulo")
		m.cavalgada.dar("baio")
		_achar_faixa()
		_montar()
		t = 100
		fila[0][1].call()
	elif t > 100:
		RenderingServer.render_loop_enabled = t >= 100 + EMBALO - 3   # o embalo roda sem desenhar
		if t == 100 + EMBALO:
			var e: Array = fila.pop_front()
			root.get_texture().get_image().save_png("%s/%s.png" % [saida, e[0]])
			var b: Node = m.graficos.modulos.movimento
			print("%s: Juca %.1f m/s, rastro %.2f px em 1280, tela cheia %s" % [e[0], m.mov.v.length(),
				(b.vetor * Vector2(1280, 720)).length(), b.usando])
			if fila.is_empty():
				RenderingServer.render_loop_enabled = true
				quit()
				return false
			t = 100
			fila[0][1].call()
	return false
