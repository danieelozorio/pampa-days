extends SceneTree
## Quatro quadros seguidos (3 s de jogo entre eles) da gente da festa, e confere que ninguém desliza parado
## nem pisa em mesa, cerca ou fogueira (colisão do lugar). Com tela:
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_movimento.gd -- <pasta> [id id ...]
var m: Node
var saida := "/tmp/movimento"
var ids: Array = ["fandango", "pinhao"]
var fila: Array = []
var t := 0
var quadro := 0
var falhas := 0
var anterior := {}
const CASOS := {"pinhao": [42, "mata", 36.5, 45.0, 15.0], "fandango": [70, "vila", 39, 34.5, 20.5], "churrasco": [63, "ctg", 37, 25.0, 14.0]}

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
	root.add_child(m)
	fila = ids.duplicate()
	fila.reverse()

func _em(c: Array) -> void:
	for cn in m.historia.D.CENAS:
		m.historia.vistas[cn.id] = 1   # sem cenas da história na frente da câmera
	m.dia = c[0]
	if m.lugares.ativo != c[1]:
		m.lugares.viajar(c[1], true)
	m.clock_m = float(c[4]) * 60.0
	m.pl.x = m.lugares.origem.x + c[2]; m.pl.z = m.lugares.origem.y + c[3]; m.pl.f = -PI / 2
	m.set_zoom(.8)
	m.interiores._parar_juca()
	m.alvo = Vector3(m.pl.x, 0, m.pl.z)
	m.metas.cena.atualizar()

## Anda 3 s de jogo em passos de 0,1 s, conferindo cada passo.
func _avanca(id: String) -> void:
	for q in 30:
		m.lugares.atualizar(0.1)
		for g in m.lugares.gente:
			if not g.n.get("festa", false) or not g.o.visible:
				continue
			var pos := Vector2(g.x, g.z)
			var d: float = (anterior[g] as Vector2).distance_to(pos) if anterior.has(g) else 0.0
			if d > 0.001 and g.atual != "andar":
				falhas += 1
				print("FALHA %s: %s desliza (%s) %.3f m" % [id, g.n.id, g.atual, d])
			if d > 0.0 and m.lugares.hit(g.x, g.z) != 0:
				falhas += 1
				print("FALHA %s: %s pisa em obstáculo em %.1f,%.1f" % [id, g.n.id, g.x, g.z])
			anterior[g] = pos
			if d > 0.0:
				var cfg: Dictionary = m.metas.cena.PRACA[m.lugares.ativo]
				var loc: Vector2 = pos - (m.lugares.origem as Vector2)
				for b in cfg.barracas:
					if loc.distance_to(Vector2(b[0], b[1])) < 1.5:
						falhas += 1
						print("FALHA %s: %s atravessa barraca em %.1f,%.1f" % [id, g.n.id, loc.x, loc.y])
				for fg in cfg.fogos:
					if loc.distance_to(Vector2(fg[0], fg[1])) < 1.2:
						falhas += 1
						print("FALHA %s: %s atravessa fogueira em %.1f,%.1f" % [id, g.n.id, loc.x, loc.y])

func _process(_dt: float) -> bool:
	t += 1
	if t == 10:
		var ti = m.hud.raiz.get_node_or_null("TelaInicial")
		if ti != null:
			ti._entrar()
			ti.queue_free()
			m.hud.tela_inicial_aberta = false
	if t < 20 or fila.is_empty():
		return false
	var id: String = fila.back()
	var passo := (t - 20) % 30
	if passo == 0:
		if quadro == 0:
			_em(CASOS[id])
			anterior.clear()
		else:
			_avanca(id)
	elif passo == 25:
		root.get_texture().get_image().save_png("%s/mov_%s_%d.png" % [saida, id, quadro])
		quadro += 1
		if quadro == 4:
			quadro = 0
			fila.pop_back()
			if fila.is_empty():
				print("FALHAS: %d" % falhas)
				quit()
				return true
	return false
