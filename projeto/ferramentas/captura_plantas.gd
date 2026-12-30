extends SceneTree
## Cada cultura em cada fase do desenho (colunas: recém-plantada, broto, jovem, em desenvolvimento, pronta,
## colhida, rebrotando; linhas: culturas),
## numa placa de terra em frente ao Juca, vista pela câmera do jogo. Salva /tmp/capt/folha_<zoom>.png.
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_plantas.gd
var m: Node
var passo := 0
var CULT: Array = ["cenoura", "milho", "abobora", "tomate", "morango", "trigo"]
const ZOOMS := [1.0, 1.6]

func _initialize() -> void:
	if OS.get_environment("CULTURAS") != "":
		CULT = Array(OS.get_environment("CULTURAS").split(","))   # ex.: CULTURAS=batata_doce,uva,erva_mate
	TelaInicial.vista = true   # pula o menu inicial
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		m.dia = 10
		m.aplicar_estacao()
		m.clock_m = 11.0 * 60.0
		m.pl.x = 21.0; m.pl.z = 26.0; m.hud.visible = false
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		var dir_d: Vector3 = m.cam.global_transform.basis.x
		var dir_c: Vector3 = -m.cam.global_transform.basis.z
		dir_d.y = 0; dir_c.y = 0
		dir_d = dir_d.normalized(); dir_c = dir_c.normalized()
		var centro := Vector3(m.pl.x, 1.5, m.pl.z) + dir_c * 0.2
		var chao := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(11.2, .06, CULT.size() * 1.6 + .4)
		chao.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("5a3a24")
		chao.material_override = mat
		chao.position = centro + Vector3(0, -.02, 0)
		chao.rotation.y = atan2(dir_d.x, dir_d.z) - PI / 2
		m.add_child(chao)
		for z in CULT.size():
			var c: String = CULT[z]
			var com: bool = m.roca.tem_modelo(c)   # sem modelo próprio: o desenho antigo, por estágio
			for e in (7 if com else 4):
				if e >= (5 if com else 3) and not Itens.CULTURAS[c].has("rebrota"):
					continue
				var n := Node3D.new()
				n.position = centro + dir_d * (e - 3) * 1.5 + dir_c * ((CULT.size() - 1) / 2.0 - z) * 1.55
				m.add_child(n)
				if com:
					var mi := MeshInstance3D.new()
					mi.mesh = m.roca._malhas_de(c, e)[0]
					mi.material_override = m.roca.material_de(c)
					n.add_child(mi)
				else:
					n.scale = Vector3.ONE * (m.roca.ESCALA_PE if e < 2 else m.roca.ESCALA_ADULTO)
					m.roca.montar_cultura(n, c, e)
	for k in ZOOMS.size():
		if passo == 8 + k * 8:
			m.set_zoom(ZOOMS[k])
		if passo == 14 + k * 8:
			root.get_texture().get_image().save_png("/tmp/capt/folha_%d.png" % k)
	if passo == 40:
		Salvar.apagar()
		quit()
	return false
