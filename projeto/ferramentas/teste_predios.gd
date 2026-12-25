extends SceneTree
## Prédios que ficam transparentes quando o Juca passa atrás, inclusive os da Vila e dos outros
## lugares (telha com shader): godot --headless --path projeto --script res://ferramentas/teste_predios.gd
var m: Node
var falhas := 0
var t := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok    " if c else "FALHOU ") + txt)
	if not c:
		falhas += 1

func _process(_dt: float) -> bool:
	t += 1
	if t == 4:
		m.dormindo = false
		for id in m.lugares.INFO:
			if id != "sitio":
				m.lugares.viajar(id, true)
				m.lugares.voltar_para_casa()
	if t == 8:
		var com_shader := 0
		for b in m.predios:
			# põe o Juca bem atrás do prédio (acima dele no mapa, na linha do telhado)
			var cx: float = b.x + b.w / 2.0
			var cz: float = b.z + b.d / 2.0
			var achou := false
			for dz in [-b.h * .5, -b.h * .6, -b.h * .4, -b.d / 2.0 - 1.0]:
				m.pl.x = cx; m.pl.z = cz + dz
				b.fade = 1.0
				m._transparencia_predios()
				if float(b.fade) < 1.0:
					achou = true
					break
			if not achou:
				continue
			for mt in b.mats:
				if mt is ShaderMaterial:
					com_shader += 1
					_ok(is_equal_approx(float(mt.get_shader_parameter("fade")), float(b.fade)), "prédio em (%.0f, %.0f): a telha acompanha a transparência (%.2f)" % [b.x, b.z, b.fade])
			m.pl.x = cx + 100.0; m.pl.z = cz + 100.0
			m._transparencia_predios()
			for mt in b.mats:
				if mt is ShaderMaterial:
					_ok(is_equal_approx(float(mt.get_shader_parameter("fade")), 1.0), "prédio em (%.0f, %.0f): a telha volta inteira" % [b.x, b.z])
		_ok(com_shader > 0, "há prédios com telha de shader no teste (%d)" % com_shader)
		print("FALHAS: %d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false
