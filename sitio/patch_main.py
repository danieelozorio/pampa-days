# Ajusta main.gd e hud.gd do Pampa Days para o sítio (croqui de 2026-12-09).
# uso: python3 -I patch_main.py <pasta_projeto>
import sys
P = sys.argv[1]
p = P + '/scripts/main.gd'; s = open(p).read()
def R(a, b, n=1):
    global s
    assert s.count(a) == n, (s.count(a), a)
    s = s.replace(a, b)
R("## Pampa Days: laço principal do mapa da estância.\n## Jogador, câmera, colisão, relógio e ciclo de dia/noite, NPCs, animais e\n## os pequenos movimentos do cenário (roda d'água, cata-vento, água, fumaça...).",
  "## Pampa Days: laço principal do sítio.\n## Jogador, câmera, colisão, relógio e ciclo de dia/noite, NPCs, animais,\n## o quadrado marcado na lavoura e os pequenos movimentos do cenário (água, fumaça, roupas no varal).")
R('var pingo_s := {"x": 42.6, "z": 10.0, "f": 0.0, "casa": Vector2(41.6, 10.0)}\nvar mimosa: Node3D\nvar patos: Array = []\n',
  'var pingo_s := {"x": 32.6, "z": 7.4, "f": 0.0, "casa": Vector2(31.8, 7.0)}\n')
R('var aspersores: Array = []\nvar roupas: Array = []\nvar roda: Node3D\nvar pas: Node3D\nvar boia: Node3D\nvar linha: Node3D\n',
  'var roupas: Array = []\nvar boia: Node3D\nvar linha: Node3D\n# quadrado da lavoura na frente do Juca (grade de 1 m; um saco de semente cobre 3 × 3)\nvar cursor: Node3D\nvar quadrado_sel := Vector2i(-1, -1)\n')
R('var mat_arroio: StandardMaterial3D\nvar mat_acude: StandardMaterial3D\n', 'var mat_arroio: StandardMaterial3D\n')
R('const CENAS_NPC := {"vendedor": "SeuBento", "colhedor": "DonaCida", "tratador": "Tonho", "pescador": "SeuLauro"}',
  'const CENAS_NPC := {"vendedor": "SeuBento", "colhedor": "DonaCida", "tratador": "Tonho", "pescador": "SeuLauro", "mae": "DonaCida"}')
R('const FALAS := {\n', 'const FALAS := {\n\t"mae": "A mãe do Juca. Cuida da horta como dá e fica feliz cada vez que vê um pedaço do sítio voltar a funcionar.",\n')
R('''	roda = mundo.find_child("RodaDagua", true, false)
	pas = mundo.find_child("Pas", true, false)
	for i in 5:
		roupas.append(mundo.find_child("Roupa%d" % i, true, false))
	for i in 3:
		aspersores.append({"no": mundo.find_child("Aspersor%d" % i, true, false), "gotas": []})
	mat_arroio = (mundo.find_child("Arroio", true, false) as GeometryInstance3D).material_override
	mat_acude = (mundo.find_child("Acude", true, false) as GeometryInstance3D).material_override
''', '''	for i in 5:
		var r := mundo.find_child("Roupa%d" % i, true, false)
		if r:
			roupas.append(r)
	mat_arroio = (mundo.find_child("Arroio", true, false) as GeometryInstance3D).material_override
	# ponte: as tábuas novas só aparecem depois do conserto
	var conserto := mundo.find_child("Conserto", true, false)
	if conserto:
		conserto.visible = not _ponte_quebrada()
''')
R('luz_casa.position = Vector3(31.5, 1.8, 8.4)', 'luz_casa.position = Vector3(26.5, 1.9, 9.4)')
R('''	boia = _cena("Boia"); add_child(boia)
	linha = _cena("LinhaDePesca"); add_child(linha)
''', '''	boia = _cena("Boia"); add_child(boia)
	linha = _cena("LinhaDePesca"); add_child(linha)
	boia.visible = false; linha.visible = false
''')
R('''	pingo = _cena("Pingo"); add_child(pingo)
	mimosa = _cena("Mimosa"); add_child(mimosa)
	mimosa.position = Vector3(29.4, .3, 8.1); mimosa.rotation.y = .4
	for k in 3:
		var p := _cena("Pato"); add_child(p)
		patos.append({"o": float(k) * 2.1, "m": p})
''', '''	pingo = _cena("Pingo"); add_child(pingo)
''')
R('''	for a in aspersores:
		for k in 10:
			var g := _cena("Gota"); add_child(g)
			a.gotas.append(g)
''', '''	_criar_cursor()
''')
R('''## Altura do piso das pontes e do trapiche (0 fora delas).
func deck_y(x: float, z: float) -> float:
	for b in mapa.bridges:
''', '''func _ponte_quebrada() -> bool:
	for b in mapa.bridges:
		if b.get("quebrada", false):
			return true
	return false

## Altura do piso das pontes (0 fora delas). Ponte quebrada não tem piso.
func deck_y(x: float, z: float) -> float:
	for b in mapa.bridges:
		if b.get("quebrada", false):
			continue
''')
R('return ["Pingo", "O Pingo, cachorro da estância. Vai atrás de você por perto da casa.", "Fazer carinho no Pingo"]',
  'return ["Pingo", "O Pingo, cachorro da família, já velhinho. Vai atrás do Juca por perto da casa.", "Fazer carinho no Pingo"]')
R('return ["Arroio", "O arroio desce da coxilha, gira o moinho e enche o açude. Na beira dá para pescar e juntar pedrinhas.", "Pescaria e coleta"]',
  'return ["Arroio", "O arroio corta a lavoura no meio. Com a ponte quebrada, o lado de lá fica fora de alcance.", "Juntar pedrinhas na beira"]')
R('''	mimosa.scale.y = 1 + sin(tm * 3) * .04
	var pond: Dictionary = mapa.pond
	for d in patos:
		var t: float = tm * .12 + d.o
		d.m.position = Vector3(pond.x + cos(t) * (pond.rx - 2.4), .03, pond.y + sin(t) * (pond.ry - 1.4))
		d.m.rotation.y = atan2(cos(t) * (pond.ry - 1.4), sin(t) * (pond.rx - 2.4))
	roda.rotation.z = -tm * 1.25
	pas.rotation.z = -tm * (2.2 + sin(tm * .3) * .6)
	# água: no three.js a textura corre pelo offset; aqui pelo uv1_offset (v invertido)
	mat_arroio.uv1_offset.y = 1.0 + tm * .125
	mat_acude.uv1_offset = Vector3(tm * .01, 1.0 - sin(tm * .2) * .02, 0)
	for s in aspersores:
		var no: Node3D = s.no
		no.rotation.y = tm * 3
		for k in s.gotas.size():
			var a: float = tm * 3 + k * .63
			var p: float = fmod(tm * 1.2 + k * .1, 1.0)
			var r: float = p * 1.4
			s.gotas[k].position = Vector3(no.position.x + cos(a) * r, .55 + sin(p * PI) * .5, no.position.z + sin(a) * r)
''', '''	# água: a textura corre pelo uv1_offset (v invertido)
	mat_arroio.uv1_offset.y = 1.0 + tm * .125
''')
R('s.m.position = Vector3(34.9 + t * 1.2 + sin(tm + i) * .1, 6.3 + t * 3, 4.7 - t * .6)',
  's.m.position = Vector3(28.4 + t * 1.2 + sin(tm + i) * .1, 5.0 + t * 3, 5.4 - t * .6)')
R('''	hud.atualizar(zona_em(pl.x, pl.z))''', '''	_atualizar_cursor()
	hud.atualizar(zona_em(pl.x, pl.z))''')
R('''		match n.kind:
			"vendedor":''', '''		match n.kind:
			"mae":
				# de dia na horta, de noite dentro de casa
				o.visible = hora >= 6.5 and hora < 19
				n.f = PI / 2
				o.get_node("BracoD").rotation.x = sin(tm * 1.6) * .25 - .6
			"vendedor":''')
s += '''
# ---------------------------------------------------------------- grade da lavoura
## Contorno de 1 × 1 m que marca o quadrado na frente do Juca.
func _criar_cursor() -> void:
	cursor = Node3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#fbefd5")
	for i in 4:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, .03, .07) if i < 2 else Vector3(.07, .03, 1.0)
		b.mesh = bm
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.position = [Vector3(0, 0, -.465), Vector3(0, 0, .465), Vector3(-.465, 0, 0), Vector3(.465, 0, 0)][i]
		cursor.add_child(b)
	cursor.visible = false
	add_child(cursor)

## Lavoura (não bloqueada) que contém o ponto, ou vazio.
func lavoura_em(x: float, z: float) -> Dictionary:
	for l in mapa.get("lavouras", []):
		var r: Array = l.r
		if not l.bloqueada and x >= r[0] and x < r[0] + r[2] and z >= r[1] and z < r[1] + r[3]:
			return l
	return {}

func _atualizar_cursor() -> void:
	var fx := cos(float(pl.f))
	var fz := -sin(float(pl.f))
	var q := Vector2i(int(floor(pl.x + fx * .85)), int(floor(pl.z + fz * .85)))
	if lavoura_em(q.x + .5, q.y + .5).is_empty():
		quadrado_sel = Vector2i(-1, -1)
		cursor.visible = false
		return
	quadrado_sel = q
	cursor.visible = true
	cursor.position = Vector3(q.x + .5, .05, q.y + .5)
	cursor.scale = Vector3.ONE * (1.0 + sin(tm * 5) * .03)
'''
open(p, 'w').write(s)

h = P + '/scripts/hud.gd'; t = open(h).read()
for a, b in [('''	var W := minf(tam.x * .94, tam.y * .82 * 16.0 / 9.0)
	var H := W * 9.0 / 16.0''', '''	var prop := float(m.altura) / float(m.largura)
	var W := minf(tam.x * .94, tam.y * .82 / prop)
	var H := W * prop'''),
 ('''	var p: Dictionary = m.pond
	var pts := PackedVector2Array()
	for i in 48:
		var a := i / 48.0 * TAU
		pts.append(o + Vector2(p.x + cos(a) * p.rx, p.y + sin(a) * p.ry) * s)
	c.draw_colored_polygon(pts, Color("#36758F"))
''', '''	if m.get("pond") != null:
		var p: Dictionary = m.pond
		var pts := PackedVector2Array()
		for i in 48:
			var a := i / 48.0 * TAU
			pts.append(o + Vector2(p.x + cos(a) * p.rx, p.y + sin(a) * p.ry) * s)
		c.draw_colored_polygon(pts, Color("#36758F"))
'''),
 ('if nome.contains("Casinha") or nome.contains("Trapiche") or nome.contains("Poço") or nome.contains("Estrada"):',
  'if nome.contains("Casinha") or nome.contains("Poço") or nome.contains("Caixa") or nome.contains("Saída") or nome.contains("Capão") or nome.contains("Primeiro"):')]:
    assert a in t, a
    t = t.replace(a, b)
open(h, 'w').write(t)
print('ok')
