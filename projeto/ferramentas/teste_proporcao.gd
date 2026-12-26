extends SceneTree
## Teste sem tela: todos os adultos têm a cabeça e o corpo na proporção do Juca e altura parecida; as crianças são menores.
## godot --headless --path projeto --script res://ferramentas/teste_proporcao.gd
const Rostos_ := preload("res://ferramentas/captura_rostos.gd")
var falhas := 0

func _conferir(nome: String, ok: bool) -> void:
	print(("ok    " if ok else "FALHOU ") + nome)
	if not ok:
		falhas += 1

func _vida(o: Node) -> Node:
	for n in o.find_children("*", "", true, false):
		if n is Vida:
			return n
	return null

func _initialize() -> void:
	Salvar.apagar()
	var m: Node = load("res://cenas/Main.tscn").instantiate()
	root.add_child(m)
	await create_timer(.3).timeout
	var ref: float = m.lugares._altura_osso(m.jogador)
	_conferir("o Juca usa a mesma cabeça dos moradores", is_equal_approx(_vida(m.jogador).cabeca_maior, m.lugares.CABECA))
	for g in Rostos_.GENTE:
		if g[0] == "juca":
			continue
		var o: Node3D = m.lugares.pessoa(g[0], g[1])
		var crianca: bool = g[0] in ["guri", "guria"]
		var alt: float = m.lugares._altura_osso(o) / ref
		var esc := (o.get_node("Juca") as Node3D).scale
		var quem := "%s %s" % g
		_conferir("%s: altura %.2f do Juca" % [quem, alt], alt > .6 and alt < .75 if crianca else alt > .92 and alt < 1.06)
		_conferir("%s: largura %.2f" % [quem, esc.x / esc.y], esc.x / esc.y > .95 and esc.x / esc.y < 1.1)
		if not crianca:
			_conferir("%s: cabeça igual à do Juca" % quem, is_equal_approx(_vida(o).cabeca_maior, m.lugares.CABECA))
		o.free()
	print("FALHAS ", falhas)
	quit(1 if falhas > 0 else 0)
