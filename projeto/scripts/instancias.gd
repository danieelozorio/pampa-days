@tool
class_name InstanciasFixas
extends MultiMeshInstance3D
## Muitas cópias da mesma peça (grama, flores, tábuas, pedras...).
## `dados` guarda, para cada cópia, a transformação (12 números, no formato
## de buffer do MultiMesh) e, se `usa_cor` estiver ligado, a cor (4 números).

@export var malha: Mesh:
	set(v):
		malha = v
		_montar()
@export var usa_cor := false
@export var dados := PackedFloat32Array():
	set(v):
		dados = v
		if not _sem_montar:
			_montar()
var _sem_montar := false

func _ready() -> void:
	_montar()

func _montar() -> void:
	if malha == null or dados.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = usa_cor
	mm.mesh = malha
	var passo := 16 if usa_cor else 12
	mm.instance_count = dados.size() / passo
	mm.buffer = dados
	multimesh = mm

## Some com as cópias cuja origem cai num dos retângulos (Rect2 em x, z do mundo;
## o nó fica na origem). Usado quando uma construção ampliada ocupa o lugar.
func esconder_em(rets: Array) -> void:
	if dados.is_empty():
		return
	var passo := 16 if usa_cor else 12
	var d := dados
	var mudou := false
	for i in range(0, d.size() - 11, passo):
		var p := Vector2(d[i + 3], d[i + 11])
		for r in rets:
			if (r as Rect2).has_point(p):
				for k in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
					d[i + k] = 0.0
				# muda a cópia no MultiMesh que já existe (a roça guarda referência a ele)
				if multimesh and i / passo < multimesh.instance_count:
					multimesh.set_instance_transform(i / passo, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(d[i + 3], d[i + 7], d[i + 11])))
				mudou = true
				break
	if mudou:
		_sem_montar = true
		dados = d
		_sem_montar = false

## Modo leve dos gráficos: some com uma de cada duas cópias (o capim é o que mais pesa
## na placa de vídeo, porque cobre a tela toda). A cópia some no lugar (escala zero),
## então quem guarda o índice dela (a roça) continua achando. Desligar devolve o que
## está em `dados`, menos o que a roça ou a limpeza já tiraram (essas ficam em y = -5).
var _rareado := false
func rarear(on: bool) -> void:
	if on == _rareado or multimesh == null or dados.is_empty():
		return
	_rareado = on
	var passo := 16 if usa_cor else 12
	var mm := multimesh
	var d := dados
	for j in range(1, mini(mm.instance_count, d.size() / passo), 2):
		if mm.get_instance_transform(j).origin.y < -4.0:
			continue
		var k := j * passo
		var o := Vector3(d[k + 3], d[k + 7], d[k + 11])
		var b := Basis.from_scale(Vector3.ZERO)
		if not on:
			b = Basis(Vector3(d[k], d[k + 4], d[k + 8]), Vector3(d[k + 1], d[k + 5], d[k + 9]), Vector3(d[k + 2], d[k + 6], d[k + 10]))
		mm.set_instance_transform(j, Transform3D(b, o))

## Divide as cópias em pedaços de `tam` metros (nós irmãos, um por pedaço), para a
## câmera só desenhar os pedaços que aparecem na tela. Um MultiMesh só tem uma caixa
## para o mapa inteiro, então sem dividir o jogo desenha todas as cópias sempre.
## Chamar depois de tudo que mexe em `dados` pela ordem (barranco, pedras do arroio).
## `min_tris`: pedaço com poucos triângulos não vale uma chamada de desenho (e outra na
## sombra): se a média por pedaço ficar abaixo disso, o pedaço dobra de lado até valer.
## Árvores esparsas na Vila viravam pedaços de 1 ou 2 cópias (mil nós para 15 mil cópias).
static var _tris := {}
static func _triangulos(m: Mesh) -> int:
	if not _tris.has(m):
		_tris[m] = m.get_faces().size() / 3
	return _tris[m]

func dividir(tam: float, lod := false, min_tris := 0) -> Array:
	var pai := get_parent()
	if pai == null or dados.is_empty() or malha == null:
		return [self]
	var passo := 16 if usa_cor else 12
	var celas := {}
	var copias := dados.size() / passo
	while true:
		celas.clear()
		for i in range(0, dados.size() - passo + 1, passo):
			var c := Vector2i(int(floor((dados[i + 3] + position.x) / tam)), int(floor((dados[i + 11] + position.z) / tam)))
			if not celas.has(c):
				celas[c] = []
			(celas[c] as Array).append(i)
		if celas.size() <= 1 or min_tris <= 0 or tam > 80.0:
			break
		if float(copias) * _triangulos(malha) / celas.size() >= min_tris:
			break
		tam *= 2.0
	if celas.size() <= 1:
		return [self]
	var novos: Array = []
	var idx := get_index()
	for c in celas:
		var n := InstanciasFixas.new()
		n.name = "%s_%d_%d" % [name, c.x, c.y]
		n.transform = transform
		n.cast_shadow = cast_shadow
		n.material_override = material_override
		n.layers = layers
		n.usa_cor = usa_cor
		n._sem_montar = true
		var d := PackedFloat32Array()
		d.resize((celas[c] as Array).size() * passo)
		var j := 0
		for i in celas[c]:
			for k in passo:
				d[j + k] = dados[i + k]
			j += passo
		n.dados = d
		n._sem_montar = false
		n.malha = InstanciasFixas.com_lod(malha) if lod else malha
		# caixa do pedaço (com folga para a peça e a escala); a do MultiMesh pode vir vazia
		var r := malha.get_aabb()
		var folga := maxf(maxf(r.size.x, r.size.z), r.size.y) * 2.0 + 1.0
		n.custom_aabb = AABB(Vector3(c.x * tam - position.x - folga, -4.0, c.y * tam - position.z - folga), Vector3(tam + folga * 2.0, 12.0 + folga * 2.0, tam + folga * 2.0))
		pai.add_child(n)
		pai.move_child(n, idx)
		novos.append(n)
	pai.remove_child(self)
	queue_free()
	return novos

static var _lods := {}
## A mesma malha com níveis de detalhe (LOD): de longe a placa de vídeo desenha
## versões com menos triângulos. As malhas .res vêm sem LOD.
static func com_lod(m: Mesh) -> Mesh:
	if m == null or not (m is ArrayMesh):
		return m
	if _lods.has(m):
		return _lods[m]
	var am := m as ArrayMesh
	var im := ImporterMesh.new()
	for s in am.get_surface_count():
		im.add_surface(am.surface_get_primitive_type(s), am.surface_get_arrays(s), [], {}, am.surface_get_material(s), am.surface_get_name(s))
	im.generate_lods(25.0, 60.0, [])
	var nova := im.get_mesh()
	_lods[m] = nova
	return nova
