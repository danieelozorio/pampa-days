extends SceneTree
## Teste sem tela do desfoque de movimento: parado e andando não borra, correndo e a galope sim, o rastro não
## depende dos quadros por segundo, corte de câmera zera, zoom de tecla não borra, desligado larga a tela.
## godot --headless --fixed-fps 60 --path projeto --script res://ferramentas/teste_desfoque.gd
var m: Node
var b: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

## Leva a câmera a v m/s durante s segundos, a fps quadros por segundo, só no módulo. Devolve o rastro (px em 1280).
func _levar(v: float, fps := 60, s := 1.0) -> float:
	for i in int(s * fps):
		m.alvo.x += v / fps
		b._process(1.0 / fps)
	return _px()

func _px() -> float:
	return ((b.vetor.abs() + b.cresce.abs() * .5) * Vector2(1280, 720)).length()

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	var g = m.graficos
	b = g.modulos.movimento
	m.set_process(false)
	root.size = Vector2i(1280, 720)   # sem tela a janela é quadrada e mostra outra largura de mundo
	m._ajustar_camera()
	g.cfg.movimento = 1
	b.aplicar(g.cfg, false)
	m.alvo = Vector3(20, 0, 15)
	b._process(1.0 / 60)
	_ok(_levar(0.0) == 0.0 and not b.usando, "câmera parada: sem rastro e sem tela cheia")
	_ok(_levar(2.8) < .05 and not b.usando, "andando: nítido")
	var corre := _levar(6.0)
	_ok(corre > 1.0 and corre < 2.5 and b.usando, "correndo: leve (%.2f px)" % corre)
	var galope := _levar(8.4)
	_ok(galope > corre and galope < 5.0, "a galope: mais (%.2f px)" % galope)
	for fps in [30, 144]:
		var r := _levar(8.4, fps)
		_ok(absf(r - galope) < .1, "a %d quadros por segundo o rastro é o mesmo (%.2f px)" % [fps, r])
	_ok(_levar(23.0) <= 1280 * b.LIMITE + .01, "rastro tem teto")
	_levar(8.4)
	m.alvo.x += 30.0
	b._process(1.0 / 60)
	_ok(_px() == 0.0, "corte de câmera zera na hora")
	_ok(_levar(15.0, 60, .2) == 0.0, "e só volta depois de a câmera assentar")
	_levar(0.0)
	_ok(_levar(8.4) > 3.0, "assentou: volta")
	var antes := _px()
	m.set_zoom(m.zoom_u * 1.2)
	m.alvo.x += 8.4 / 60
	b._process(1.0 / 60)
	_ok(b.cresce.length() < .0001 and antes > 0.0, "degrau de zoom não borra")
	_levar(0.0)
	_ok(not b.usando, "parou: larga a tela cheia")
	_levar(8.4)
	g.cfg.movimento = 2
	b.aplicar(g.cfg, false)
	_levar(0.0, 60, .1)
	_ok(_levar(8.4) > 5.5, "forte: o dobro")
	g.cfg.movimento = 0
	b.aplicar(g.cfg, false)
	_ok(not b.usando and not b.is_processing() and g._usos.get("movimento", false) == false
		and float(g.tela().get_shader_parameter("mov_forca")) == 0.0, "desligado: custo zero")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
