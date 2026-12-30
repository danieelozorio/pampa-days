extends SceneTree
## Assa a oclusão que cada construção e peça faz no chão (scripts/graficos/oclusao.gd usa no jogo).
## godot --headless --path projeto --script res://ferramentas/assar_oclusao.gd
## De cada ponto do chão em volta da peça saem RAIOS para o céu; o quanto bate na peça a menos de ALCANCE
## metros vira o escuro daquele ponto. Assim a mancha segue a planta de verdade: parede, varanda, degrau, poste.
## Saída: assets/texturas/oclusao/chao.png (todas as manchas numa imagem só, tons de cinza) e
## dados/oclusao.json {peça: [px, py, larg, alt, x0, z0, x1, z1]} (pixels no atlas e metros na peça).
## Rode de novo quando mudar o modelo de uma construção ou criar peça de lugar (e depois `--import`).

const RAIOS := 96
const ALCANCE := 1.7
const LARGURA := 1024
const SITIO := "res://assets/modelos/sitio/%s.glb"
## O que fica na água ou deitado no chão não faz mancha.
const FORA := ["trapiche", "pinguela", "barco_a", "barco_b", "bandeirinhas", "cancha_osso"]
const LUGARES := ["vila", "ctg", "mata", "lagoa", "missoes", "acampamento"]

func _initialize() -> void:
	var pecas := {}   # nome -> caminho
	for n in ["casa", "casa_n2", "casa_n3", "poco", "casinha", "remessa"]:
		pecas[n] = SITIO % n
	for n in ["celeiro", "chiqueiro", "estabulo", "galinheiro"]:
		for s in ["", "_ok", "_n2"]:
			pecas[n + s] = SITIO % (n + s)
	for s in ["", "_ok", "_n2", "_n3"]:
		pecas["ervateira" + s] = SITIO % ("ervateira" + s)
	pecas["bancada"] = "res://assets/modelos/conserto/bancada.glb"
	for l in LUGARES:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/lugar_%s.json" % l))
		for q in d.pecas:
			if not q.n in FORA:
				pecas[q.n] = "res://assets/modelos/lugares/%s.glb" % q.n
	var dirs := PackedVector3Array()   # metade de cima, com peso pelo cosseno (espiral de Fibonacci)
	for i in RAIOS:
		var r := sqrt((i + .5) / RAIOS)
		var a := i * 2.399963
		dirs.append(Vector3(r * cos(a), sqrt(1.0 - r * r), r * sin(a)))
	var feitas: Array = []
	for nome in pecas:
		var t := Time.get_ticks_msec()
		var f := _assar(_faces(load(pecas[nome])), dirs)
		if f.is_empty():
			print("%s: nada no chão" % nome)
			continue
		f.nome = nome
		feitas.append(f)
		print("%s: %dx%d em %d ms" % [nome, f.img.get_width(), f.img.get_height(), Time.get_ticks_msec() - t])
	# o mourão da cerca do sítio, que é uma malha repetida
	var mundo: Node = (load("res://cenas/Mundo.tscn") as PackedScene).instantiate()
	var mo := _assar((mundo.get_node("Cercas/Mourao").malha as Mesh).get_faces(), dirs)
	if not mo.is_empty():
		mo.nome = "mourao"
		feitas.append(mo)
	mundo.free()
	_gravar(feitas)
	quit()

func _faces(cena: PackedScene) -> PackedVector3Array:
	var no: Node3D = cena.instantiate()
	var fs := PackedVector3Array()
	var ms: Array = no.find_children("*", "MeshInstance3D", true, false)
	if no is MeshInstance3D:
		ms.append(no)
	for mi in ms:
		var x := Transform3D.IDENTITY
		var a: Node = mi
		while a != null and a != no:
			x = (a as Node3D).transform * x
			a = a.get_parent()
		fs.append_array(x * (mi as MeshInstance3D).mesh.get_faces())
	no.free()
	return fs

func _assar(fs: PackedVector3Array, dirs: PackedVector3Array) -> Dictionary:
	var caixa := AABB()
	var ja := false
	for v in fs:
		if v.y < 2.5:   # telhado alto não puxa o tamanho da mancha
			caixa = AABB(v, Vector3.ZERO) if not ja else caixa.expand(v)
			ja = true
	if not ja or caixa.position.y > .5:
		return {}
	var tm := TriangleMesh.new()
	tm.create_from_faces(fs)
	var x0 := caixa.position.x - ALCANCE
	var z0 := caixa.position.z - ALCANCE
	var larg := caixa.size.x + ALCANCE * 2.0
	var prof := caixa.size.z + ALCANCE * 2.0
	var passo := .125 if maxf(larg, prof) > 7.0 else .0625
	var w := ceili(larg / passo)
	var h := ceili(prof / passo)
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for j in h:
		for i in w:
			var p := Vector3(x0 + (i + .5) * passo, .02, z0 + (j + .5) * passo)
			var giro := Basis(Vector3.UP, float((i * 7 + j * 13) % 16) / 16.0 * TAU)
			var s := 0.0
			for d in dirs:
				var b := tm.intersect_ray(p, giro * d)
				if not b.is_empty():
					s += maxf(0.0, 1.0 - (b.position as Vector3).distance_to(p) / ALCANCE)
			img.set_pixel(i, j, Color.from_hsv(0, 0, s / dirs.size()))
	img = _borrar(img)
	# recorta o que é (quase) preto em volta e apaga até a borda
	var r := Rect2i()
	for j in h:
		for i in w:
			if img.get_pixel(i, j).r > .012:
				r = Rect2i(i, j, 1, 1) if r.size == Vector2i.ZERO else r.merge(Rect2i(i, j, 1, 1))
	if r.size.x < 3 or r.size.y < 3:
		return {}
	r = r.grow(1).intersection(Rect2i(0, 0, w, h))
	img = img.get_region(r)
	for i in r.size.x:
		img.set_pixel(i, 0, Color.BLACK); img.set_pixel(i, r.size.y - 1, Color.BLACK)
	for j in r.size.y:
		img.set_pixel(0, j, Color.BLACK); img.set_pixel(r.size.x - 1, j, Color.BLACK)
	var a := Vector2(x0, z0) + Vector2(r.position) * passo
	var b2 := a + Vector2(r.size) * passo
	return {"img": img, "m": [a.x, a.y, b2.x, b2.y]}

## Gaussiano 5x5: tira o grão dos raios.
func _borrar(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	for eixo in [Vector2i(1, 0), Vector2i(0, 1)]:
		var s := Image.create(w, h, false, Image.FORMAT_L8)
		for j in h:
			for i in w:
				var v := 0.0
				for k in 5:
					var q: Vector2i = Vector2i(i, j) + eixo * (k - 2)
					v += img.get_pixel(clampi(q.x, 0, w - 1), clampi(q.y, 0, h - 1)).r * [1, 4, 6, 4, 1][k] / 16.0
				s.set_pixel(i, j, Color(v, v, v))
		img = s
	return img

func _gravar(feitas: Array) -> void:
	feitas.sort_custom(func(a, b): return a.img.get_height() > b.img.get_height())
	var x := 0
	var y := 0
	var linha := 0
	var dados := {}
	for f in feitas:
		var w: int = f.img.get_width()
		if x + w > LARGURA:
			x = 0
			y += linha + 1
			linha = 0
		linha = maxi(linha, f.img.get_height())
		f.px = Vector2i(x, y)
		x += w + 1
	var alto := y + linha
	var atlas := Image.create(LARGURA, alto, false, Image.FORMAT_L8)
	for f in feitas:
		atlas.blit_rect(f.img, Rect2i(Vector2i.ZERO, f.img.get_size()), f.px)
		dados[f.nome] = [f.px.x, f.px.y, f.img.get_width(), f.img.get_height()] + (f.m as Array).map(func(v): return snappedf(v, .0001))
	DirAccess.make_dir_recursive_absolute("res://assets/texturas/oclusao")
	atlas.save_png("res://assets/texturas/oclusao/chao.png")
	var nomes := dados.keys()
	nomes.sort()
	var linhas := PackedStringArray()
	for n in nomes:
		linhas.append('"%s": %s' % [n, JSON.stringify(dados[n])])
	FileAccess.open("res://dados/oclusao.json", FileAccess.WRITE).store_string("{\n" + ",\n".join(linhas) + "\n}\n")
	print("atlas %dx%d, %d peças" % [LARGURA, alto, dados.size()])
