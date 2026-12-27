class_name Banho
## Roupa de banho e nado para os minijogos de água: o corpo da pessoa ganha sunga ou maiô (as outras roupas
## viram pele, pela região do esqueleto em que cada ponto da malha está) e o nado crawl (braços em moinho,
## pernas batendo) é desenhado osso a osso, em cima da pose parada.

const SOMBREADOR := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 pele : source_color = vec4(.85, .66, .52, 1.0);
uniform vec4 traje : source_color = vec4(.1, .35, .8, 1.0);
uniform float y0 = .3;
uniform float y1 = .7;
uniform vec4 cabelo : source_color = vec4(.15, .09, .05, 1.0);
uniform float rugo = .85;
varying flat float reg;
varying flat float cort;
varying float yr;
varying float topo;
void vertex() { reg = COLOR.r; cort = COLOR.g; yr = COLOR.b * 1.6; topo = COLOR.a; }
void fragment() {
	if (cort > .5) { discard; }
	vec3 c = texture(tex, UV).rgb;
	if (reg > .75) { c = pele.rgb; }
	else if (reg > .25) {
		float m = smoothstep(y0 - .004, y0 + .004, yr) * (1.0 - smoothstep(y1 - .004, y1 + .004, yr));
		c = mix(pele.rgb, traje.rgb, m);
	}
	c = mix(c, cabelo.rgb, smoothstep(.45, .55, topo));      // alto da cabeça: cabelo liso (o chapéu some)
	ALBEDO = c;
	ROUGHNESS = rugo;
	SPECULAR = .2;
}
"""
static var _sombra: Shader

## Veste `o` (Jogador ou pessoa do lugares.pessoa) com roupa de banho da cor dada.
static func vestir(o: Node3D, cor: Color, feminino: bool, cor_cabelo := Color("#2a180c")) -> void:
	var mi := o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var esq := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if esq == null:
		esq = o.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null or mi.skin == null:
		return
	for ba in esq.get_children():      # poncho, facão, cuia e óculos ficam na toalha
		if String(ba.name).begins_with("Ac_"):
			(ba as Node3D).visible = false
	for extra in esq.find_children("*", "MeshInstance3D", true, false):      # qualquer outra peça presa ao corpo
		if extra != mi:
			(extra as Node3D).visible = false
	if _sombra == null:
		_sombra = Shader.new()
		_sombra.code = SOMBREADOR
	var malha := mi.mesh
	var nova := ArrayMesh.new()
	var pele := Color(.85, .66, .52)
	# altura de referência: quadril e pescoço, para saber onde acaba a sunga e onde começa o maiô
	var y_quadril := (esq.get_bone_global_rest(esq.find_bone("hips"))).origin.y
	var y_cabeca := (esq.get_bone_global_rest(esq.find_bone("head"))).origin.y
	var texs: Array = []
	for s in malha.get_surface_count():
		var mt := malha.surface_get_material(s) as StandardMaterial3D
		if mt != null and (mt.albedo_texture == null or mt.resource_name.begins_with("pala_")):
			continue      # peça de roupa por cima do corpo (saia, vestido, pala): fica na toalha
		var a := malha.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bo = a[Mesh.ARRAY_BONES]
		var w = a[Mesh.ARRAY_WEIGHTS]
		var uv = a[Mesh.ARRAY_TEX_UV]
		var k: int = bo.size() / maxi(1, v.size())
		var cores := PackedColorArray()
		cores.resize(v.size())
		var mao_uv := Vector2(-1, -1)
		for i in v.size():
			var melhor := ""
			var pm := -1.0
			for q in k:
				var pw := float(w[i * k + q])
				if pw > pm:
					pm = pw
					var bi: int = bo[i * k + q]
					var ob: int = mi.skin.get_bind_bone(bi)
					melhor = esq.get_bone_name(ob) if ob >= 0 else String(mi.skin.get_bind_name(bi))
			var reg := _regiao(melhor, v[i].y, y_cabeca)
			if melhor.begins_with("hand") and uv != null and mao_uv.x < 0.0:
				mao_uv = uv[i]
			var raio := Vector2(v[i].x, v[i].z).length()
			var aba := 1.0 if (melhor == "head" and raio > .28 and v[i].y > y_cabeca + .1) else 0.0      # aba do chapéu some
			var topo := 0.0
			if melhor == "head":
				if v[i].y > y_cabeca + .17:
					topo = 1.0      # alto da cabeça: pintado de cabelo
				elif v[i].z < -.04 and v[i].y > y_cabeca - .02:
					reg = 1.0      # nuca: lenço e gola viram pele
				var cen := Vector3(0, y_cabeca + .14, 0)      # a copa do chapéu encolhe até o crânio
				var d := v[i] - cen
				var n2 := Vector3(d.x / .22, d.y / .19, d.z / .22).length()
				if n2 > 1.0 and d.y > 0.0:
					v[i] = cen + d / n2
					nrm[i] = Vector3(d.x / .0484, d.y / .0361, d.z / .0484).normalized()
			cores[i] = Color(reg, aba, v[i].y / 1.6, topo)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nrm
		a[Mesh.ARRAY_COLOR] = cores
		a[Mesh.ARRAY_TANGENT] = null
		var n := nova.get_surface_count()
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, malha.surface_get_format(s) & ~Mesh.ARRAY_FORMAT_TANGENT)
		texs.append([n, mt])
	for p in texs:
		var mat := ShaderMaterial.new()
		mat.shader = _sombra
		var base := p[1] as StandardMaterial3D
		if base != null:
			mat.set_shader_parameter("tex", base.albedo_texture)
		mat.set_shader_parameter("pele", pele)
		mat.set_shader_parameter("traje", cor)
		mat.set_shader_parameter("cabelo", cor_cabelo)
		mat.set_shader_parameter("y0", (y_quadril - .08) if feminino else (y_quadril - .2))
		mat.set_shader_parameter("y1", (y_cabeca - .17) if feminino else (y_quadril + .06))
		nova.surface_set_material(int(p[0]), mat)
	mi.mesh = nova

## 0 = fica como está (rosto, mãos), .5 = corpo (a sunga ou o maiô é definida no sombreador pela altura em repouso),
## 1 = só pele (braços).
static func _regiao(osso: String, y: float, y_cabeca: float) -> float:
	if osso == "head":
		return .5 if y < y_cabeca + .1 else 0.0      # o pescoço e o lenço viram pele
	if osso.begins_with("upperarm") or osso.begins_with("lowerarm") or osso.begins_with("wrist"):
		return 1.0
	if osso.begins_with("hand"):
		return 0.0
	return .5

## Nado crawl: `fase` em radianos (um ciclo = 2π = uma braçada de cada lado). Chamar depois de avançar a
## animação parada, a cada quadro. `jogo` é o nó do jogo (para usar o `_apontar` do cavalgada). O corpo está
## deitado de bruços e vai para +X do mundo.
static func nadar(o: Node3D, jogo: Node, fase: float) -> void:
	var sj := o.find_child("Skeleton3D", true, false) as Skeleton3D
	if sj == null:
		return
	var ap = jogo.cavalgada
	for l in ["l", "r"]:
		var lado: float = 1.0 if l == "l" else -1.0
		# o osso ".l" fica do lado do Z positivo do mundo? decide pela posição do ombro
		var ombro := (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("upperarm." + l))).origin
		var centro := (sj.global_transform * sj.get_bone_global_pose(sj.find_bone("hips"))).origin
		var sg := signf(ombro.z - centro.z)
		if sg == 0.0:
			sg = lado
		var f := fase + (0.0 if l == "l" else PI)
		# braço: ângulo th a partir da frente (+X), descendo (puxada, debaixo d'água) e voltando por cima
		var d := Vector3(cos(f), -sin(f) * .9 + (.25 if sin(f) < 0.0 else .0), sg * .22).normalized()
		var rec := sin(f) < 0.0      # recuperação: braço fora d'água, cotovelo dobrado
		var dc := Vector3(cos(f - (.7 if rec else .15)), -sin(f - (.7 if rec else .15)) * .9, sg * .2).normalized()
		ap._apontar(sj, "upperarm." + l, "lowerarm." + l, d)
		ap._apontar(sj, "lowerarm." + l, "hand." + l, dc)
		# pernas: batida alternada
		var bat := sin(fase * 2.0 + (0.0 if l == "l" else PI))
		ap._apontar(sj, "upperleg." + l, "lowerleg." + l, Vector3(-1, .22 * bat, sg * .12).normalized())
		ap._apontar(sj, "lowerleg." + l, "foot." + l, Vector3(-1, .3 * sin(fase * 2.0 + (0.0 if l == "l" else PI) - .8), sg * .05).normalized())
