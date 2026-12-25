extends Node3D
## Modelos do Tripo de uso pessoal (não comercial) que ficam só no computador do Daniel.
##
## Os arquivos .glb ficam em ../modelos_pessoais (ao lado da pasta projeto), fora do git e do site.
## Se a pasta ou o arquivo não existir, nada acontece e o jogo usa os modelos de sempre.
## Autores e licenças: CREDITOS.md.

const PASTA := "../modelos_pessoais/%s.glb"

## Carrega um .glb de fora do projeto; devolve null se não existir ou não abrir.
static func carregar(nome: String) -> Node3D:
	var caminho: String = ProjectSettings.globalize_path("res://").path_join(PASTA % nome).simplify_path()
	if not FileAccess.file_exists(caminho):
		return null
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	if doc.append_from_file(caminho, estado) != OK:
		return null
	return doc.generate_scene(estado) as Node3D

## Poe o modelo no chão em (x, z), com a altura pedida (m) e o pé no y do terreno.
static func colocar(pai: Node3D, nome: String, x: float, z: float, y: float, altura: float, giro := 0.0) -> Node3D:
	var m := carregar(nome)
	if m == null:
		return null
	var caixa := _caixa(m)
	var e := altura / maxf(caixa.size.y, .001)
	m.scale = Vector3(e, e, e)
	m.rotation.y = giro
	m.position = Vector3(x - (caixa.position.x + caixa.size.x * .5) * e, y - caixa.position.y * e, z - (caixa.position.z + caixa.size.z * .5) * e)
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():   # menos saturado e um pouco mais escuro, para combinar com o sítio
			var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat != null:
				var novo := mat.duplicate() as StandardMaterial3D
				novo.albedo_color = Color(.82, .86, .74)
				mi.set_surface_override_material(i, novo)
	pai.add_child(m)
	return m

static func _caixa(raiz: Node3D) -> AABB:
	var r := AABB()
	var primeiro := true
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var a: AABB = mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		r = a if primeiro else r.merge(a)
		primeiro = false
	return r

## Árvore e arbustos perto de onde o Juca começa (só se os arquivos existirem).
func iniciar(main: Node3D) -> void:
	var px: float = main.pl.x
	var pz: float = main.pl.z
	var pontos := [[nome_arvore(), 9.0, 5.0, 3.6], ["arbusto_florido", 3.0, -3.0, 1.0], ["arbusto_florido", 7.5, -1.0, 1.1]]
	for p in pontos:
		var x: float = px + p[1]
		var z: float = pz + p[2]
		var m := colocar(self, p[0], x, z, main.altura_chao(x, z), p[3], randf() * TAU)
		if m != null and p[3] > 2.0:
			main.marcar_solido(x - .3, z - .3, x + .3, z + .3)

func nome_arvore() -> String:
	return "arvore_gamebae"
