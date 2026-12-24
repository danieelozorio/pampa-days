extends SceneTree
## Canteiro de verdade na câmera normal: cada fileira uma cultura, o Juca mirando um pé colhido
## (letreiro "dá de novo em 2 dias") e 3 quadros seguidos para ver o vento.
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_canteiro.gd
var m: Node
var passo := 0
const CULT := ["cenoura", "milho", "abobora", "tomate", "morango", "trigo"]

func _initialize() -> void:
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
		for z in 6:
			for x in 6:
				m.roca.arar(Vector2i(19 + x, 17 + z))
		for z in 6:
			for x in 6:
				var c: String = CULT[z]
				var est: int = [0, 1, 2, 3, 2, 1][x]
				if est == 3 and not Itens.CULTURAS[c].has("rebrota"):
					est = 2
				m.roca.plantas[Vector2i(19 + x, 17 + z)] = {"cultura": c, "dias": 1 if est == 3 else 0, "estagio": est, "no": null}
				m.roca._montar_planta(Vector2i(19 + x, 17 + z))
		m.pl.x = 22.5; m.pl.z = 21.4; m.pl.f = PI
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
	if passo == 12:
		m.hud.visible = false
		root.get_texture().get_image().save_png("/tmp/capt/canteiro_normal.png")
		m.hud.visible = true
		# o pé da frente do Juca vira tomate colhido, a 1 dia de ter tomatinho
		var q: Vector2i = m.quadrado_sel
		print("mira ", q)
		m.roca.plantas[q] = {"cultura": "tomate", "dias": 1, "estagio": 3, "no": null}
		m.roca._montar_planta(q)
	if passo == 18:
		root.get_texture().get_image().save_png("/tmp/capt/canteiro_letreiro.png")
		m.hud.visible = false
	for k in 3:
		if passo == 24 + k * 4:
			OS.delay_msec(350)
		if passo == 25 + k * 4:
			root.get_texture().get_image().save_png("/tmp/capt/vento_%d.png" % k)
	if passo == 40:
		Salvar.apagar()
		quit()
	return false
