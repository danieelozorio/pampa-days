extends SceneTree
## Captura de perto de todos os personagens, em fileiras (com tela: xvfb-run + opengl3).
## godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_rostos.gd -- <pasta> [normal]
## Sem "normal": cenas de perto + retratos da conversa. Com "normal": as mesmas pessoas na câmera normal do jogo (rosto de longe).
var m: Node
var q := 0
var saida := "/tmp/rostos"
var grupos := [["assador", "bolicheiro", "delegado"], ["ferreiro", "gaiteiro", "guarda"], ["padre", "patrao", "peao"], ["pecuarista", "pescador", "vovo"], ["enfermeira", "erveira", "farmaceutica"], ["medica", "padeira", "professora"], ["guri", "guria", "guia"], ["prenda_azul", "prenda_rosa", "Dra. Helena"], ["Anita", "Dona Lúcia", "Jandira"], ["Arqueóloga Lígia", "Cabo Isadora"]]
var normal := false
var gi := 0
var t0 := 400

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	normal = a.size() > 1 and a[1] == "normal"
	if a.size() > 2:      # só alguns: ... -- <pasta> normal|perto ferreiro,guarda,prenda_rosa
		grupos = [Array(a[2].split(","))]
	DirAccess.make_dir_recursive_absolute(saida)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	root.size = Vector2i(1920, 1080)

func _process(_dt: float) -> bool:
	q += 1
	if q < 400:
		if m.cena.ativa and m.cena.pulavel and not m.cena.pulando:
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			m.cena._input(ev)
		t0 = 400
		return false
	if gi >= grupos.size():
		_retratos()
		return false
	var k := q - t0
	if k == 1:
		m.historia._ocupado = true
		m.dia = 200
		m.clock_m = 11.0 * 60.0
		if m.lugares.ativo != "vila":
			m.lugares.viajar("vila", true)
	if k == 100:
		var ids: Array = grupos[gi]
		var x0: float = float(m.pl.x) - ids.size() * 0.55 + 0.45
		var z0: float = float(m.pl.z) - 1.8
		for i in ids.size():
			var nome: String = ids[i]
			var p: Node3D
			if nome.contains(" ") or nome in ["Anita", "Jandira"]:
				p = m.lugares.pessoa({"Dra. Helena": "medica", "Dona Lúcia": "farmaceutica", "Cabo Isadora": "guarda"}.get(nome, "prenda_rosa"), nome)
			else:
				p = m.lugares.pessoa(nome)
			m.lugares.add_child(p); p.set_meta("tmp", true)
			p.position = Vector3(x0 + i * 1.1, m.lugares.altura(x0 + i * 1.1, z0), z0)
			p.rotation.y = 0.0
			var ap := p.find_child("AnimationPlayer", true, false)
			if ap:
				ap.play("parado")
				m.set_zoom(1.0 if normal else 4.2)
	if k == 170:
		root.get_texture().get_image().save_png(saida + "/grupo%d.png" % gi)
		print("ok ", gi)
		gi += 1
		t0 = q
		for c in m.lugares.get_children():
			if c is Node3D and c.has_meta("tmp"):
				c.queue_free()
	return false

var _tex := {}
var _fase := 0
func _retratos() -> void:
	_fase += 1
	if _fase == 1:
		for g in grupos:
			for nome in g:
				var id: String = {"Dra. Helena": "medica", "Dona Lúcia": "farmaceutica", "Cabo Isadora": "guarda"}.get(nome, "prenda_rosa") if (nome.contains(" ") or nome in ["Anita", "Jandira"]) else nome
				_tex[nome] = m.paineis.retrato(id, nome if id != nome else "")
	elif _fase == 40:
		for nome in _tex:
			(_tex[nome] as Texture2D).get_image().save_png(saida + "/retrato_%s.png" % nome.replace(" ", "_").replace(".", ""))
		quit()
