class_name Punho
## Mãos do Juca fechadas em volta do cabo (pedido do Gabriel, 2026-12-14: "parece que o item tá voando na mão").
## A mão do modelo é aberta, sem ossos de dedo, e chata no plano errado: o cabo (eixo Z do osso handslot.r)
## atravessava a palma. Aqui a malha da mão gira 90° em volta do antebraço (a largura da mão vai para o Z,
## ao longo do cabo) e os dedos dobram em volta do cabo. A malha fechada só entra durante o gesto com item
## (main._acao); fora dele volta a mão aberta.
## Medidas nos eixos do handslot.r em repouso: X para os dedos, Y e Z o resto (a mão tem 6 cm).

const CENTRO := Vector3(0.0, -0.017, 0.008)   # meio da mão (Y e Z)
const GIRO := PI / 2                          # giro da mão em volta do X (antebraço)
const PALMA := 1.0                            # lado da palma depois do giro (+Y ou -Y)
const NO := 0.022                             # onde os dedos começam a dobrar (X)
const RAIO_CABO := 0.012                     # raio do furo do punho (cabo mais grosso entra um pouco nos dedos: lê como pegada)
const MEIA_MAO := 0.012                       # meia espessura da mão
const ESQUERDA := -1.0                        # a mão esquerda fecha igual, espelhada (ferramenta de duas mãos)

## Onde fica o eixo do cabo, nos eixos do handslot.r: as ferramentas vão aqui (main.ENCAIXE).
static func eixo() -> Vector3:
	return Vector3(NO, CENTRO.y + PALMA * (MEIA_MAO + RAIO_CABO), CENTRO.z)

## Devolve uma cópia da malha do Juca com a mão direita (e a esquerda, se as_duas) fechada; null se não der.
static func fechar(mi: MeshInstance3D, esq: Skeleton3D, as_duas: bool) -> ArrayMesh:
	var malha := mi.mesh as ArrayMesh
	if malha == null or mi.skin == null:
		return null
	var slots := {}
	for l in (["r", "l"] if as_duas else ["r"]):
		var sl: Transform3D = esq.get_bone_global_rest(esq.find_bone("handslot." + l))
		slots["hand." + l] = [sl, sl.affine_inverse(), 1.0 if l == "r" else ESQUERDA]
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var a := malha.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bo = a[Mesh.ARRAY_BONES]
		var w = a[Mesh.ARRAY_WEIGHTS]
		var k: int = bo.size() / maxi(1, v.size())
		for i in v.size():
			var peso := 0.0
			var mao := ""
			for q in k:
				var bi: int = bo[i * k + q]
				var ob: int = mi.skin.get_bind_bone(bi)
				var nome: String = esq.get_bone_name(ob) if ob >= 0 else String(mi.skin.get_bind_name(bi))
				if slots.has(nome):
					peso += float(w[i * k + q])
					mao = nome
			if peso <= 0.0:
				continue
			var slot: Transform3D = slots[mao][0]
			var inv: Transform3D = slots[mao][1]
			var p: Vector3 = inv * v[i]
			var n: Vector3 = (inv.basis * nrm[i]).normalized()
			var r := _dobrar(p, n, slots[mao][2])
			v[i] = slot * p.lerp(r[0], peso)
			nrm[i] = (slot.basis * n.slerp(r[1], peso)).normalized()
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nrm
		a[Mesh.ARRAY_TANGENT] = null
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, malha.surface_get_format(s) & ~Mesh.ARRAY_FORMAT_TANGENT)
		nova.surface_set_material(s, malha.surface_get_material(s))
	return nova

## Um ponto da mão (eixos do slot): gira em volta do antebraço e dobra os dedos em volta do cabo.
## lado -1 (mão esquerda): os eixos do handslot.l são o espelho dos da direita no Z.
static func _dobrar(p: Vector3, n: Vector3, lado: float) -> Array:
	var esp := Vector3(1, 1, lado)
	p *= esp
	n *= esp
	var giro := Basis(Vector3.RIGHT, GIRO)
	var q: Vector3 = giro * (p - CENTRO)
	var m: Vector3 = giro * n
	var s := q.x + CENTRO.x - NO
	if s > 0.0:
		# dedos: dobram em volta da linha do cabo (paralela ao Z), do lado da palma
		var ya := PALMA * (MEIA_MAO + RAIO_CABO)
		var d := (ya - q.y) * PALMA                 # distância do ponto ao eixo, na espessura
		var ang := minf(s / (MEIA_MAO + RAIO_CABO), 3.4)
		q.x = NO - CENTRO.x + d * sin(ang)
		q.y = ya - PALMA * d * cos(ang)
		m = Basis(Vector3.BACK, PALMA * ang) * m
	return [(q + CENTRO) * esp, (m * esp).normalized()]
