extends Node3D
## Erva-mate: o que ela tem a mais que as outras culturas. O pé do erval (fases, vento, cópias juntas) é da roca.gd;
## aqui ficam a erveira nativa da mata, o efeito da colheita e o vapor do mate.
## Modelos: blender/scripts/erva_mate/. Partículas: a piscina de graficos/particulas.gd (nenhum nó novo por folha).

const NATIVA := "res://assets/modelos/lugares/erva_nativa.glb"
const VARIANTES := ["a", "b", "c"]
const TREME := .62        # segundos do galho balançando até a copa cheia sumir
const CORES := ["#439C33", "#2B6A25", "#68B038", "#ABDB4A"]   # as da planta (planta.py)

var jogo: Node
var _nativas := {}        # nome da malha -> Mesh
var _vapor_t := 0.0       # quanto falta de vapor na cuia
var _sopro := 0.0

func iniciar(j: Node) -> void:
	jogo = j
	jogo.roca.colhido.connect(func(_q: Vector2i, cultura: String, malha: Mesh, t: Transform3D):
		if cultura == "erva_mate":
			colheita(malha, jogo.roca.global_transform * t, .62))

# ---------------------------------------------------------------- nativa
func _malha(nome: String) -> Mesh:
	if _nativas.is_empty():
		var c := (load(NATIVA) as PackedScene).instantiate()
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			_nativas[String(mi.name)] = (mi as MeshInstance3D).mesh
		c.free()
	return _nativas[nome]

func _pe(nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _malha(nome)
	mi.material_override = jogo.roca.material_de("erva_mate")
	mi.lod_bias = jogo.roca.LOD_ERVA
	return mi

## Erveira da mata no lugar da coleta `o` (com o anel), dentro de `no`: cheia enquanto dá para colher; depois fica o
## mesmo pé com menos folha, sem o anel, até a manhã seguinte. semente: escolhe a silhueta, o giro e o porte.
func plantar_nativa(no: Node3D, o: Node3D, semente: int) -> void:
	var v: String = VARIANTES[semente % 3]
	var cheia := _pe("erva_nativa_cheia_" + v)
	cheia.name = "Erveira"
	cheia.rotation.y = float((semente * 97) % 628) / 100.0
	cheia.scale = Vector3.ONE * (.92 + float((semente * 31) % 17) / 100.0)
	o.add_child(cheia)
	var colhida := _pe("erva_nativa_colhida_" + v)
	colhida.transform = o.transform * cheia.transform
	colhida.visible = not o.visible
	no.add_child(colhida)
	o.visibility_changed.connect(func(): colhida.visible = not o.visible)

## A coleta da mata acabou de sair do pé `o`.
func colheu_nativa(o: Node3D) -> void:
	var mi := o.get_node_or_null("Erveira") as MeshInstance3D
	if mi != null:
		colheita(mi.mesh, mi.global_transform, 1.35)

# ---------------------------------------------------------------- colheita
## A copa cheia balança e encolhe por cima do pé já podado, soltando folha e farelo verde. alto: altura da copa.
func colheita(malha: Mesh, t: Transform3D, alto: float) -> void:
	if malha != null:
		var copia := MeshInstance3D.new()
		copia.mesh = malha
		copia.material_override = jogo.roca.material_de("erva_mate")
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copia)
		copia.global_transform = t
		var tw := copia.create_tween()
		tw.tween_method(func(i: float):
			var forca := sin(i * PI) * .11
			var b := Basis(Vector3(1, 0, .4).normalized(), sin(i * 26.0) * forca) * Basis(Vector3(.3, 0, 1).normalized(), sin(i * 21.0 + 1.0) * forca)
			var e := 1.0 - .55 * smoothstep(.45, 1.0, i)
			copia.global_transform = Transform3D(b * t.basis.scaled(Vector3(e, lerpf(1.0, e, .7), e)), t.origin), 0.0, 1.0, TREME)
		tw.tween_callback(copia.queue_free)
	_soltar(t.origin, alto, 1.0)
	get_tree().create_timer(TREME * .55, false).timeout.connect(_soltar.bind(t.origin, alto, .8))

func _soltar(p: Vector3, alto: float, quanto: float) -> void:
	var fx: Node = _particulas()
	if fx == null:
		return
	var c := p + Vector3(0, alto, 0)
	for i in 3:
		fx.efeito("folha_erva", c, {"cor": Color(CORES[i if i < 2 else 3]), "chao": p.y, "n": quanto / 3.0})
	fx.efeito("po_erva", c, {"chao": p.y, "n": quanto})

func _particulas() -> Node:
	if jogo.graficos == null:
		return null
	return jogo.graficos.modulos.get("particulas")

# ---------------------------------------------------------------- mate
## Vapor subindo da cuia enquanto o Juca toma o mate.
func fumegar(segundos: float) -> void:
	_vapor_t = segundos
	_sopro = 0.0

func _process(dt: float) -> void:
	if _vapor_t <= 0.0:
		return
	_vapor_t -= dt
	_sopro -= dt
	var cuia: Node3D = jogo.mao_ferr.get("Cuia")
	var fx := _particulas()
	if cuia == null or fx == null or not cuia.visible or _sopro > 0.0:
		return
	_sopro = .16
	fx.efeito("vapor", cuia.global_transform * Vector3(-.01, .125, 0))
