extends SceneTree
## Faixa de quadros do Juca com a camada de vida: andar, correr e golpe, de lado (saída: capturas/vida/faixa.png).
const ANIMS := ["parado", "andar", "correr", "golpe"]
var o: Node3D
var ap: AnimationPlayer
var n := 0
var quadros: Array = []

func _initialize() -> void:
	o = (load("res://cenas/personagens/Jogador.tscn") as PackedScene).instantiate()
	root.add_child(o)
	Contorno.tamanho(o, 1.3)
	Vida.instalar(o, false, 1.12)
	Acessorios.equipar_juca(o)
	Contorno.aplicar(o, 1.3)
	var c := Camera3D.new()
	root.add_child(c)
	c.position = Vector3(0, 1.1, 5.0)
	c.fov = 30
	var l := DirectionalLight3D.new()
	root.add_child(l)
	l.rotation_degrees = Vector3(-40, 30, 0)
	ap = o.find_child("AnimationPlayer", true, false)
	for a in ["andar", "correr", "parado", "golpe"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	o.rotation.y = 0.0

func _process(_dt: float) -> bool:
	n += 1
	var k := (n - 1) / 40
	if k < ANIMS.size():
		if (n - 1) % 40 == 0:
			ap.play(ANIMS[k])
		var passo := (n - 1) % 40
		if passo in [6, 14, 22, 30, 38]:
			quadros.append(root.get_texture().get_image())
	else:
		var w: int = quadros[0].get_width() / 2
		var h: int = quadros[0].get_height() / 2
		var f := Image.create(w * 5, h * ANIMS.size(), false, Image.FORMAT_RGBA8)
		for i in quadros.size():
			var im: Image = quadros[i]
			im.resize(w, h)
			im.convert(Image.FORMAT_RGBA8)
			f.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
		f.save_png("D:/Pama days/personagens/capturas/vida/faixa.png")
		quit()
	return false
