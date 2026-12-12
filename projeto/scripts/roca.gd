extends Node3D
## A roça: quadrados de 1 m afofados, molhados e plantados, e o crescimento das culturas.
## Cada pé ocupa 1 quadrado; um saco de semente planta 3 × 3.

const M := "res://assets/malhas/malha_%s.res"
const MAT := "res://assets/materiais/%s.tres"

var jogo: Node
var arado := {}      # Vector2i -> true
var molhado := {}    # Vector2i -> true
var plantas := {}    # Vector2i -> {cultura, dias, estagio, no}
var tiles := {}      # Vector2i -> MeshInstance3D
var mato := {}       # Vector2i -> [[MultiMesh, índice], ...]

var malha_tile: ArrayMesh
var mats := {}

func iniciar(j: Node) -> void:
	jogo = j
	_preparar_materiais()
	_indexar_mato()
	# o primeiro canteiro já vem afofado
	for l in jogo.mapa.get("lavouras", []):
		if l.get("arado", false):
			var r: Array = l.r
			for x in range(int(r[0]), int(r[0] + r[2])):
				for z in range(int(r[1]), int(r[1] + r[3])):
					_afofar(Vector2i(x, z))

func _preparar_materiais() -> void:
	var cores := {"seco": "#6A3F25", "seco_leira": "#764830", "molhado": "#432513", "molhado_leira": "#4F2E1A", "talo": "#6F9A35"}
	for k in cores:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(cores[k])
		m.roughness = 1.0
		mats[k] = m
	# quadrado afofado: base e duas leiras (sulcos de 0,5 m, como o canteiro pintado no chão)
	var st := SurfaceTool.new()
	var base := BoxMesh.new(); base.size = Vector3(1.0, .03, 1.0)
	var leira := BoxMesh.new(); leira.size = Vector3(1.0, .035, .2)
	malha_tile = ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(base, 0, Transform3D(Basis(), Vector3(0, .0, 0)))
	malha_tile = st.commit()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(leira, 0, Transform3D(Basis(), Vector3(0, .025, -.25)))
	st.append_from(leira, 0, Transform3D(Basis(), Vector3(0, .025, .25)))
	st.commit(malha_tile)

## A ponte abriu a lavoura de lá: o capim de lá também passa a sumir ao afofar.
func reindexar_mato() -> void:
	mato.clear()
	_indexar_mato()
	for q in arado:
		mato.erase(q)

## Guarda quais cópias de capim e plantinhas ficam em cada quadrado de lavoura
## (para sumirem quando o Juca afofa a terra).
func _indexar_mato() -> void:
	var veg: Node = jogo.mundo.find_child("Vegetacao", true, false)
	if veg == null:
		return
	for n in veg.get_children():
		var mmi := n as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		var mm := mmi.multimesh
		for i in mm.instance_count:
			var p := mm.get_instance_transform(i).origin
			var q := Vector2i(int(floor(p.x)), int(floor(p.z)))
			if jogo.lavoura_em(q.x + .5, q.y + .5).is_empty():
				continue
			if not mato.has(q):
				mato[q] = []
			mato[q].append([mm, i])

# ---------------------------------------------------------------- consultas
func tem_planta(q: Vector2i) -> bool:
	return plantas.has(q)

func pronta(q: Vector2i) -> bool:
	return plantas.has(q) and plantas[q].estagio == 2

func esta_arado(q: Vector2i) -> bool:
	return arado.has(q)

func esta_molhado(q: Vector2i) -> bool:
	return molhado.has(q)

## Motivo para não poder afofar (vazio se pode).
func erro_arar(q: Vector2i) -> String:
	if jogo.lavoura_em(q.x + .5, q.y + .5).is_empty():
		return "Só dá para afofar a terra dentro da lavoura."
	if jogo.limpeza.tem(q):
		var ob: Dictionary = jogo.limpeza.em(q)
		var info: Dictionary = Itens.OBSTACULOS[ob.tipo]
		return "Tem %s aqui: tire com %s primeiro." % [info.nome.to_lower(), "o machado" if info.ferramenta == "machado" else "a picareta"]
	if arado.has(q):
		return "Esta terra já está afofada."
	return ""

# ---------------------------------------------------------------- ações
func arar(q: Vector2i) -> void:
	for c in mato.get(q, []):
		(c[0] as MultiMesh).set_instance_transform(c[1], Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -5, 0)))
	mato.erase(q)
	_afofar(q)

func _afofar(q: Vector2i) -> void:
	arado[q] = true
	var t := MeshInstance3D.new()
	t.mesh = malha_tile
	t.position = Vector3(q.x + .5, .012, q.y + .5)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t)
	tiles[q] = t
	_pintar_tile(q)

func regar(q: Vector2i) -> bool:
	if not arado.has(q) or molhado.has(q):
		return false
	molhado[q] = true
	_pintar_tile(q)
	return true

func _pintar_tile(q: Vector2i) -> void:
	var t: MeshInstance3D = tiles[q]
	var w := "molhado" if molhado.has(q) else "seco"
	t.set_surface_override_material(0, mats[w])
	t.set_surface_override_material(1, mats[w + "_leira"])

## Planta um saco em volta do quadrado (3 × 3). Devolve quantos pés pegaram.
func plantar_saco(centro: Vector2i, cultura: String) -> int:
	var n := 0
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q := centro + Vector2i(dx, dz)
			if arado.has(q) and not plantas.has(q):
				plantas[q] = {"cultura": cultura, "dias": 0, "estagio": 0, "no": null}
				_montar_planta(q)
				n += 1
	return n

## Quantos quadrados do 3 × 3 aceitam semente.
func vagas_saco(centro: Vector2i) -> int:
	var n := 0
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q := centro + Vector2i(dx, dz)
			if arado.has(q) and not plantas.has(q):
				n += 1
	return n

## Colhe o pé pronto e devolve o item (vazio se não havia o que colher).
func colher(q: Vector2i) -> String:
	if not pronta(q):
		return ""
	var p: Dictionary = plantas[q]
	if p.no:
		p.no.queue_free()
	plantas.erase(q)
	return Itens.CULTURAS[p.cultura].item

## Virada do dia: o que foi regado cresce um dia; a terra seca; com chuva, tudo amanhece molhado.
## virou: índice da estação nova quando a estação muda hoje (-1 se não muda). O que não
## serve para a estação nova murcha antes de crescer (pronta ou não: colha antes da virada).
## geada_forte: milho e abóbora (Calendario.SENSIVEIS_GEADA) não crescem esta noite.
func nova_manha(chuva: bool, virou: int = -1, geada_forte := false) -> Dictionary:
	var prontas := 0
	var secas := 0
	var queimadas := 0
	var murchas := {}   # cultura -> quantos pés
	if virou >= 0:
		for q in plantas.keys():
			var p: Dictionary = plantas[q]
			if not Calendario.cultura_serve(p.cultura, virou):
				murchas[p.cultura] = int(murchas.get(p.cultura, 0)) + 1
				if p.no:
					p.no.queue_free()
				plantas.erase(q)
	for q in plantas:
		var p: Dictionary = plantas[q]
		if molhado.has(q):
			if p.estagio < 2:
				if geada_forte and p.cultura in Calendario.SENSIVEIS_GEADA:
					queimadas += 1
				else:
					p.dias += 1
		elif p.estagio < 2:
			secas += 1
		var total: int = Itens.CULTURAS[p.cultura].dias
		var e := 2 if p.dias >= total else (1 if p.dias * 3 >= total else 0)
		if e != p.estagio:
			p.estagio = e
			_montar_planta(q)
			if e == 2:
				prontas += 1
	molhado.clear()
	if chuva:
		for q in arado:
			molhado[q] = true
	for q in tiles:
		_pintar_tile(q)
	return {"prontas": prontas, "secas": secas, "murchas": murchas, "queimadas": queimadas}

# ---------------------------------------------------------------- modelos das plantas
func _peca(pai: Node3D, malha: String, mat, pos := Vector3.ZERO, esc := 1.0, rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load(M % malha)
	mi.material_override = mat if mat is Material else load(MAT % mat)
	mi.position = pos
	mi.scale = Vector3.ONE * esc
	mi.rotation.y = rot
	pai.add_child(mi)
	return mi

func _montar_planta(q: Vector2i) -> void:
	var p: Dictionary = plantas[q]
	if p.no:
		p.no.queue_free()
	var n := Node3D.new()
	n.position = Vector3(q.x + .5, .04, q.y + .5)
	n.rotation.y = float(hash(q) % 628) / 100.0
	add_child(n)
	p.no = n
	montar_cultura(n, p.cultura, p.estagio)

## Também usado nos ícones da barra.
func montar_cultura(n: Node3D, cultura: String, estagio: int) -> void:
	match cultura:
		"cenoura":
			if estagio == 2:
				_peca(n, "crop_carrot", "mat_lavouras_crop_pumpkin_2", Vector3(0, .08, 0), 1.25)
				_peca(n, "crop_carrot_2", "mat_lavouras_crop_pumpkin", Vector3(0, -.24, 0), 1.25)
			else:
				_peca(n, "crop_carrot", "mat_lavouras_crop_pumpkin_2", Vector3.ZERO, .55 if estagio == 0 else .9)
		"abobora":
			if estagio == 2:
				_peca(n, "crop_carrot", "mat_lavouras_crop_pumpkin_2", Vector3(-.2, 0, .15), .9, 1.0)
				_peca(n, "crop_pumpkin", "mat_lavouras_crop_pumpkin", Vector3(.05, 0, -.05), 1.15)
				_peca(n, "crop_pumpkin_2", "mat_lavouras_crop_pumpkin_2", Vector3(.05, 0, -.05), 1.15)
			else:
				_peca(n, "crop_carrot", "mat_lavouras_crop_pumpkin_2", Vector3.ZERO, .55 if estagio == 0 else .8, 0.0)
				if estagio == 1:
					_peca(n, "crop_carrot", "mat_lavouras_crop_pumpkin_2", Vector3(.18, 0, .1), .6, 2.0)
		"trigo":
			if estagio == 0:
				_peca(n, "crop_carrot", mats.talo, Vector3.ZERO, .45)
			else:
				# pronto: três touceiras douradas, para o canteiro parecer cheio
				var e := .6 if estagio == 1 else 1.1
				var lugares := [Vector3.ZERO] if estagio == 1 else [Vector3(-.18, 0, -.12), Vector3(.2, 0, -.05), Vector3(0, 0, .2)]
				for k in lugares.size():
					_peca(n, "crops_wheatstageb", mats.talo if estagio == 1 else "mat_lavouras_crops_wheatstageb", lugares[k], e, k * 2.1)
					_peca(n, "crops_wheatstageb_2", mats.talo if estagio == 1 else "mat_lavouras_crops_wheatstageb_2", lugares[k], e, k * 2.1)
		"milho":
			if estagio == 0:
				_peca(n, "crop_carrot", mats.talo, Vector3.ZERO, .5)
			else:
				var e := .45 if estagio == 1 else .88
				_peca(n, "crops_cornstaged", mats.talo, Vector3.ZERO, e)
				if estagio == 2:
					for i in range(2, 10):
						# pares: palha verde (par) e espiga amarela (ímpar)
						_peca(n, "crops_cornstaged_%d" % i, mats.talo if i % 2 == 0 else "mat_lavouras_crops_cornstaged", Vector3.ZERO, e)
