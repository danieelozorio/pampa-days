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
	_anotar(rets)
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

## Guarda no Mundo (avô deste nó) os retângulos já escondidos: a vegetação criada depois
## (graficos/vegetacao.gd) também não nasce ali.
func _anotar(rets: Array) -> void:
	var mundo := get_parent().get_parent() if get_parent() != null else null
	if mundo == null:
		return
	var l: Array = mundo.get_meta("escondidos", [])
	if l.is_empty() or not is_same(l[-1], rets):
		l.append(rets)
		mundo.set_meta("escondidos", l)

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

## Divide as cópias em pedaços (nós irmãos), para a câmera só desenhar os que aparecem na tela. Um MultiMesh
## só tem uma caixa para o mapa inteiro, então sem dividir o jogo desenha todas as cópias sempre.
## `tam` é o menor pedaço, em metros. Cada pedaço é uma chamada de desenho (duas, se faz sombra), então o que
## tem poucos triângulos (seixos, trevos, cercas) fica em pedaços de 2 x 2, 4 x 4... até somar PESO.
## Chamar depois de tudo que mexe em `dados` pela ordem (barranco, pedras do arroio).
const PESO := 4000.0      # triângulos por pedaço: menos que isso custa mais em chamada do que em vértice
const MAIOR := 8          # lado do maior pedaço, em pedaços de `tam`
func dividir(tam: float, lod := false) -> Array:
	var pai := get_parent()
	if pai == null or dados.is_empty() or malha == null:
		return [self]
	var passo := 16 if usa_cor else 12
	var celas := {}
	for i in range(0, dados.size() - passo + 1, passo):
		var c := Vector2i(int(floor((dados[i + 3] + position.x) / tam)), int(floor((dados[i + 11] + position.z) / tam)))
		if not celas.has(c):
			celas[c] = []
		(celas[c] as Array).append(i)
	var peso := triangulos(malha) * (0.5 if lod else 1.0) * (2.0 if cast_shadow != SHADOW_CASTING_SETTING_OFF else 1.0)
	var blocos := {}   # canto do bloco -> [lado em celas, celas]
	for c in celas:
		var canto := Vector2i(floori(c.x / float(MAIOR)) * MAIOR, floori(c.y / float(MAIOR)) * MAIOR)
		if not blocos.has(canto):
			blocos[canto] = []
		blocos[canto].append(c)
	var prontos: Array = []
	for canto in blocos:
		_partir(canto, MAIOR, blocos[canto], celas, peso, prontos)
	if lod:
		malha = InstanciasFixas.com_lod(malha)
	if prontos.size() <= 1:
		custom_aabb = _caixa()
		return [self]
	var novos: Array = []
	var idx := get_index()
	for bl in prontos:
		var n := InstanciasFixas.new()
		n.name = "%s_%d_%d" % [name, bl[0].x, bl[0].y]
		n.transform = transform
		n.cast_shadow = cast_shadow
		n.material_override = material_override
		n.layers = layers
		n.usa_cor = usa_cor
		n._sem_montar = true
		var d := PackedFloat32Array()
		for c in bl[1]:
			for i in celas[c]:
				d.append_array(dados.slice(i, i + passo))
		n.dados = d
		n._sem_montar = false
		n.malha = malha
		n.custom_aabb = n._caixa()
		pai.add_child(n)
		pai.move_child(n, idx)
		novos.append(n)
	pai.remove_child(self)
	queue_free()
	return novos

## Fica com o bloco inteiro se ele é leve ou já é o menor; senão divide em quatro.
static func _partir(canto: Vector2i, lado: int, cs: Array, celas: Dictionary, peso: float, saida: Array) -> void:
	var n := 0
	for c in cs:
		n += (celas[c] as Array).size()
	if lado == 1 or n * peso <= PESO:
		saida.append([canto, cs])
		return
	var meio := lado / 2
	var partes := {}
	for c in cs:
		var q := canto + Vector2i(meio if c.x >= canto.x + meio else 0, meio if c.y >= canto.y + meio else 0)
		if not partes.has(q):
			partes[q] = []
		partes[q].append(c)
	for q in partes:
		_partir(q, meio, partes[q], celas, peso, saida)

## Caixa justa em volta das cópias (com folga para o vento). Com a câmera inclinada, caixa alta demais
## faz desenhar pedaço que está fora da tela.
func _caixa() -> AABB:
	var passo := 16 if usa_cor else 12
	var r := malha.get_aabb()
	var raio := Vector2(maxf(absf(r.position.x), absf(r.end.x)), maxf(absf(r.position.z), absf(r.end.z))).length()
	var a := Vector3.INF
	var b := -Vector3.INF
	for i in range(0, dados.size() - passo + 1, passo):
		var o := Vector3(dados[i + 3], dados[i + 7], dados[i + 11])
		var ey := Vector3(dados[i + 1], dados[i + 5], dados[i + 9]).length()
		var e := maxf(Vector3(dados[i], dados[i + 4], dados[i + 8]).length(), Vector3(dados[i + 2], dados[i + 6], dados[i + 10]).length())
		# peça deitada ou inclinada: a altura também gira
		var deita := maxf(absf(r.position.y), absf(r.end.y)) * Vector2(dados[i + 1], dados[i + 9]).length()
		var sobe := raio * Vector2(dados[i + 4], dados[i + 6]).length()
		var h := Vector3(raio * e + deita, 0, raio * e + deita)
		a = a.min(o - h + Vector3(0, minf(r.position.y * ey, 0.0) - sobe, 0))
		b = b.max(o + h + Vector3(0, maxf(r.end.y * ey, 0.0) + sobe, 0))
	if a.x > b.x:
		return AABB()
	return AABB(a, b - a).grow(0.4)

static func triangulos(m: Mesh) -> int:
	if not (m is ArrayMesh):
		return m.get_faces().size() / 3
	var n := 0
	for s in m.get_surface_count():
		var ix := (m as ArrayMesh).surface_get_array_index_len(s)
		n += (ix if ix > 0 else (m as ArrayMesh).surface_get_array_len(s)) / 3
	return n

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
	nova.resource_name = m.resource_path.get_file().trim_suffix(".res")
	_lods[m] = nova
	_lods[nova] = nova   # pedir de novo não refaz
	return nova
