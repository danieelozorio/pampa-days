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
