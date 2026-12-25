extends SceneTree
## Teste sem tela: planta que rebrota fica sem fruta e volta a dar; a outra some na colheita.
## godot --headless --path projeto --script res://ferramentas/teste_plantio.gd
var m: Node
var quadros := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5:
		return false
	var r = m.roca
	var falhas := 0
	for c in Itens.CULTURAS.keys():
		var q := Vector2i(30 + Itens.CULTURAS.keys().find(c) * 3, 20)
		r.plantas[q] = {"cultura": c, "dias": Itens.CULTURAS[c].dias, "estagio": 2, "no": null}
		r.colher(q)
		var ficou: bool = r.plantas.has(q)
		print(c, " ficou depois de colher: ", ficou)
		if ficou != Itens.CULTURAS[c].has("rebrota"):
			falhas += 1
	var q := Vector2i(30 + Itens.CULTURAS.keys().find("abobora") * 3, 20)
	if r.pronta(q):
		falhas += 1
	for i in 4:
		r.molhado[q] = true
		r.nova_manha(false)
	print("estágio da abóbora após 4 dias regados: ", r.plantas[q].estagio)
	if r.plantas[q].estagio != 2:
		falhas += 1
	print("FALHAS: ", falhas)
	quit(falhas)
	return true
