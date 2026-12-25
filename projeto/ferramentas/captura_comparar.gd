extends SceneTree
## Compara os bichos do campo com a vaca e a ovelha, de dia, no zoom normal (com tela: xvfb-run + opengl3).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_comparar.gd -- <pasta>
var m: Node
var passo := 0
var saida := "/tmp/capt"
var fixos: Array = []

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		saida = a[0]
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(saida + "/" + nome + ".png")
	print("ok ", nome)

func _process(_dt: float) -> bool:
	passo += 1
	var s: Node = m.silvestres
	if passo == 3:
		m.obras.abrir_campo_sul()
		m.pl.x = 36.4; m.pl.z = 62.6; m.pl.f = 0.0
		m.alvo = Vector3(36.4, 0, 62.0)
		m.set_zoom(1.25)
		for v in [["vaca", -3.2, -2.6], ["ovelha", -1.6, -2.6]]:
			var o: Node3D = m._cena(m.CENAS_ANIMAIS[v[0]])
			m.add_child(o)
			o.position = Vector3(34.0 + v[1], m.altura_chao(34.0 + v[1], 62.0 + v[2]), 62.0 + v[2])
			o.rotation.y = PI / 2
			var ap := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap:
				ap.play("parado")
		var k := 0
		for t in ["quero_quero", "tatu", "capivara", "ema"]:
			var p := Vector2(34.0 + [0.0, 1.5, 3.0, 5.2][k], 62.0 - 2.6 + (1.8 if t == "ema" else 0.0))
			var a: Dictionary = s.nascer(t, p)
			a.face = PI / 2
			fixos.append([a, p])
			k += 1
	if passo >= 3 and passo < 200:
		m.clock_m = 12.0 * 60.0
		for f in fixos:
			var a: Dictionary = f[0]
			a.estado = "anda"
			a.t = 9.0
			a.alvo = f[1]
			a.x = f[1].x; a.z = f[1].y; a.face = PI / 2
			for fi in a.get("filhotes", []):
				fi.x = f[1].x - 1.0; fi.z = f[1].y + 1.0
	if passo == 80: _salvar("comparar_1_lado_a_lado")
	if passo == 81:
		m.set_zoom(2.2)
		m.pl.x = 37.6; m.pl.z = 62.9
		m.alvo = Vector3(37.6, 0, 61.4)
	if passo == 120: _salvar("comparar_2_perto")
	if passo == 121: quit()
	return false
