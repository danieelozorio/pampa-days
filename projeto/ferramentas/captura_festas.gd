extends SceneTree
## Capturas do cenário das festas (festa_cena.gd), com tela (xvfb-run + opengl3):
## xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path projeto --script res://ferramentas/captura_festas.gd -- <pasta> [id id ...]
## ids: saco natacao tomate cavalo pinhao rodeio churrasco fandango pesca chula natal virada
var m: Node
var saida := "/tmp/festas"
var ids: Array = ["pinhao", "chula", "virada"]
var fila: Array = []
var t := 0
## id: [dia, lugar, x, z, hora]
const CASOS := {
	"saco": [7, "vila", 39, 34.5, 15.0], "natacao": [14, "lagoa", 36.5, 21.6, 15.0], "tomate": [21, "vila", 39, 34.5, 16.0],
	"cavalo": [35, "ctg", 37, 25.0, 15.0], "pinhao": [42, "mata", 36.5, 45.0, 15.0], "rodeio": [49, "ctg", 37, 25.0, 15.0],
	"churrasco": [63, "ctg", 37, 25.0, 14.0], "fandango": [70, "vila", 39, 34.5, 20.5], "pesca": [77, "lagoa", 36.5, 21.6, 10.0],
	"chula": [104, "ctg", 37, 25.0, 20.5], "natal": [109, "vila", 39, 34.5, 20.5], "virada": [112, "lagoa", 36.5, 21.6, 22.5]}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	if a.size() > 1:
		ids = a.slice(1)
	DirAccess.make_dir_recursive_absolute(saida)
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)
	fila = ids.duplicate()
	fila.reverse()

func _em(c: Array) -> void:
	m.dia = c[0]
	if m.lugares.ativo != c[1]:
		m.lugares.viajar(c[1], true)
	m.clock_m = float(c[4]) * 60.0
	m.pl.x = m.lugares.origem.x + c[2]; m.pl.z = m.lugares.origem.y + c[3]; m.pl.f = -PI / 2
	m.set_zoom(.8)
	m.interiores._parar_juca()
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)
	m.metas.cena.atualizar()

func _process(_dt: float) -> bool:
	t += 1
	if t < 20 or fila.is_empty():
		return false
	var id: String = fila.back()
	var passo := (t - 20) % 40
	# o aquecimento roda sem desenhar (precisa de --fixed-fps 60); se o jogo ganhar GPUParticles, tirar
	RenderingServer.render_loop_enabled = passo >= 34 or fila.is_empty()
	if passo == 0:
		if t == 20:   # a medição automática baixaria o preset no meio das fotos
			m.graficos.escolhido = true
			m.graficos.aplicar("alto")
			m.dormindo = false
			m.historia._ocupado = true
			for c in m.hud.find_children("*", "Control", true, false):
				if c.get_script() != null and str(c.get_script().resource_path).ends_with("tela_inicial.gd"):
					c._entrar()
					c.visible = false
			m.hud.visible = false
		_em(CASOS[id])
	elif passo == 38:
		root.get_texture().get_image().save_png("%s/festa_%s.png" % [saida, id])
		fila.pop_back()
		if fila.is_empty():
			quit()
			return true
	return false
