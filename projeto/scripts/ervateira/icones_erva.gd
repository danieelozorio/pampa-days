class_name IconesErva
## Modelos dos ícones da expansão, para hud.icone(): ramos, montes de erva, saquinhos por variedade, pacotes com o
## rótulo da marca, embalagem e as etapas do meio (que só existem dentro da ervateira).


## Monta o modelo em n. true se este id é daqui.
static func montar(n: Node3D, id: String, jogo: Node) -> bool:
	var hud: Node = jogo.hud
	id = ItensErva.base(id)
	if ItensErva.MEIO.has(id):
		_monte(n, hud, Color(ItensErva.MEIO[id].cor), 1.0)
		if id.begins_with("sapecada"):   # em cima de uma peneira de palha
			var p := CylinderMesh.new(); p.top_radius = .56; p.bottom_radius = .44; p.height = .12
			hud._peca(n, p, Color("#c9a26b"), Vector3(0, .0, 0))
		elif id.begins_with("seca"):     # na grade do barbaquá
			for k in 5:
				var c := CylinderMesh.new(); c.top_radius = .03; c.bottom_radius = .03; c.height = 1.1
				hud._peca(n, c, Color("#7a5433"), Vector3(-.4 + k * .2, -.02, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		return true
	if id == "ramo_erva":
		var mi := MeshInstance3D.new()
		mi.mesh = jogo.lugares._malha_glb("erv_ramos")
		mi.rotation = Vector3(.2, .3, -.5)
		n.add_child(mi)
		return true
	if id == "embalagem":
		var cx := BoxMesh.new()
		for k in 5:
			hud._peca(n, cx, Color("#e9dcc0" if k % 2 == 0 else "#d3bf95"), Vector3(0, .05 + k * .07, 0), Vector3(.8, .06, .58), Vector3(0, .12 * (k % 3 - 1), 0))
		hud._peca(n, cx, Color("#a8332a"), Vector3(0, .2, 0), Vector3(.1, .37, .62))
		return true
	if not ItensErva.pronta(id):
		return false
	var v := ItensErva.variedade(id)
	if Itens.ITENS[id].has("pacote"):
		var p: MeshInstance3D = jogo.ervateira.marca.pacote(v)
		p.rotation.y = .38
		n.add_child(p)
		_de_novo(n.get_viewport())
		return true
	# a granel: saquinho de pano aberto com a erva da cor da variedade e uma fita
	var x: Dictionary = ItensErva.VARIEDADES[v]
	hud._saco(n, Color("#d9c39a"), Color("#c2a877"))
	var fita := CylinderMesh.new(); fita.top_radius = .225; fita.bottom_radius = .235; fita.height = .07
	hud._peca(n, fita, Color(x.cor), Vector3(0, .34, 0))
	var topo := SphereMesh.new(); topo.radius = .16; topo.height = .2
	hud._peca(n, topo, Color(x.cor2), Vector3(0, .54, 0))
	var g := SphereMesh.new(); g.radius = .035; g.height = .06
	var r := RandomNumberGenerator.new()
	r.seed = hash(v)
	for k in 16:
		var a := r.randf() * TAU
		var d := r.randf() * .13
		hud._peca(n, g, Color(x.cor2).lerp(Color(x.cor), r.randf()), Vector3(cos(a) * d, .62 - d * .35, sin(a) * d), Vector3(1.4, .6, .8), Vector3(0, a, 0))
	if v == "marcela":   # as florzinhas amarelas
		for k in 5:
			hud._peca(n, g, Color("#ffd84a"), Vector3(cos(k * 1.3) * .1, .64, sin(k * 1.3) * .1), Vector3.ONE * 1.5)
	elif v == "premium":
		var selo := CylinderMesh.new(); selo.top_radius = .09; selo.bottom_radius = .09; selo.height = .03
		hud._peca(n, selo, Color("#e2b23c"), Vector3(.1, .2, .235), Vector3.ONE, Vector3(PI / 2, 0, 0))
	return true

## O rótulo é desenhado numa tela à parte: na primeira vez o ícone fica pronto antes dele. Desenha de novo logo depois.
static func _de_novo(vp: Viewport) -> void:
	for k in 4:
		await vp.get_tree().process_frame
		if not is_instance_valid(vp) or not vp.is_inside_tree():
			return
	(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

static func _monte(n: Node3D, hud: Node, cor: Color, e: float) -> void:
	var g := SphereMesh.new(); g.radius = .09; g.height = .07; g.radial_segments = 8; g.rings = 4
	var r := RandomNumberGenerator.new()
	r.seed = hash(cor)
	var base := SphereMesh.new(); base.radius = .42; base.height = .5
	hud._peca(n, base, cor.darkened(.18), Vector3(0, .06, 0), Vector3(1, .9, 1) * e)
	for k in 70:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * .5
		hud._peca(n, g, cor.lerp(cor.lightened(.35) if k % 3 == 0 else cor.darkened(.25), r.randf()), Vector3(cos(a) * d, .06 + (.27 - d * d * .95) * 1.0, sin(a) * d), Vector3(1.5, .5, .7), Vector3(r.randf_range(-.4, .4), a, r.randf_range(-.5, .5)))
