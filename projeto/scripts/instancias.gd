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
		_montar()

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
