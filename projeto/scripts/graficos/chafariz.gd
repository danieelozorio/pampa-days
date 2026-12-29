extends RefCounted
## Água do chafariz da praça (blender/scripts/lugares/vila.py: chafariz): três espelhos d'água e os fios que caem de
## uma bacia na outra. É uma malha só com um material só (assets/shaders/chafariz.gdshader), igual nos dois desenhos.

const TANQUE := [1.47, .60]      # raio e altura de cada espelho
const BACIA := [.87, 1.70]
const TACA := [.43, 2.45]
const FIOS := 8                  # da bacia para o tanque
const FIOS_TACA := 6             # da taça para a bacia
const JATOS := 4                 # do bico para a taça

static var _malha: ArrayMesh

static func agua() -> MeshInstance3D:
	if _malha == null:
		_malha = _fazer()
	var mi := MeshInstance3D.new()
	mi.name = "AguaChafariz"
	mi.mesh = _malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _fazer() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_espelho(st, TANQUE, 1.24, FIOS, 0.0)
	_espelho(st, BACIA, .70, FIOS_TACA, .5 / FIOS_TACA)
	_espelho(st, TACA, .27, JATOS, .125)
	for k in FIOS:
		_fio(st, TAU * k / FIOS, .95, 1.76, 1.24, TANQUE[1], .03, .085, k * .37)
	for k in FIOS_TACA:
		_fio(st, TAU * (k + .5) / FIOS_TACA, .48, 2.49, .70, BACIA[1], .02, .06, k * .53 + .2)
	for k in JATOS:
		_fio(st, TAU * (k + .5) / JATOS, .02, 2.74, .27, TACA[1], .30, .05, k * .71)
	st.index()
	var m := st.commit()
	var mt := ShaderMaterial.new()
	mt.shader = load("res://assets/shaders/chafariz.gdshader")
	m.surface_set_material(0, mt)
	return m

## Disco de água; bate = raio em que os n fios caem, giro = posição do primeiro, em voltas.
static func _espelho(st: SurfaceTool, raio_alt: Array, bate: float, n: int, giro: float) -> void:
	var lados := 32
	st.set_color(Color(giro, 0, 0, 0))
	st.set_uv(Vector2(bate, n))
	st.set_normal(Vector3.UP)
	for k in lados:
		for a in [-1.0, float(k), float(k + 1)]:
			var g: float = TAU * a / lados
			st.add_vertex(Vector3(0, raio_alt[1], 0) if a < 0.0 else Vector3(cos(g) * raio_alt[0], raio_alt[1], sin(g) * raio_alt[0]))

## Fio que sai do raio r0 na altura y0, sobe `sobe` e cai no raio r1, altura y1: duas fitas cruzadas.
static func _fio(st: SurfaceTool, ang: float, r0: float, y0: float, r1: float, y1: float, sobe: float, larg: float, tom: float) -> void:
	var fora := Vector3(cos(ang), 0, sin(ang))
	var lado := Vector3(-sin(ang), 0, cos(ang))
	var n := 8
	# altura = y0 + v t - q t², com o ponto mais alto em y0 + sobe e y1 em t = 1
	var v := 2.0 * sobe + 2.0 * sqrt(sobe * (sobe + y0 - y1))
	var q := v + y0 - y1
	st.set_color(Color(fposmod(tom, 1.0), 0, 0, 1))
	st.set_normal(Vector3.UP)
	for eixo in 2:
		for i in n:
			var pts: Array = []
			for t: float in [float(i) / n, float(i + 1) / n]:
				var c := fora * lerpf(r0, r1, t) + Vector3(0, y0 + v * t - q * t * t, 0)
				var tan := (fora * (r1 - r0) + Vector3(0, v - 2.0 * q * t, 0)).normalized()
				var l: Vector3 = lado if eixo == 0 else tan.cross(lado).normalized()
				l *= larg * (.35 + .3 * t)
				pts.append([c - l, Vector2(0, t)])
				pts.append([c + l, Vector2(1, t)])
			for j in [0, 1, 2, 1, 3, 2]:
				st.set_uv(pts[j][1])
				st.add_vertex(pts[j][0])
