extends SceneTree
## Mede o custo do cenário das festas: tempo por quadro, chamadas de desenho e objetos, com e sem festa,
## no mesmo lugar (xvfb-run + opengl3, vale a comparação entre os dois, não o número em si):
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/medir_festas.gd
var m: Node
var t := 0
var fila: Array = []   # [nome, dia, lugar, x, z, hora]
var soma := 0.0
var n := 0
var chamadas := 0
var objetos := 0
var ultimo := 0
const QUADROS := 50
const CASOS := [["churrasco COM festa", 63, "ctg", 37.0, 25.0, 14.0], ["churrasco SEM festa (dia seguinte)", 64, "ctg", 37.0, 25.0, 14.0],
	["natal COM festa", 109, "vila", 39.0, 34.5, 20.5], ["natal SEM festa (dia seguinte)", 110, "vila", 39.0, 34.5, 20.5]]
var caso := 0
var fase := 0   # 0 = prepara, 1 = aquece, 2 = mede

func _initialize() -> void:
	Salvar.apagar()
	root.size = Vector2i(1280, 720)
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _process(_dt: float) -> bool:
	t += 1
	if t < 20:
		return false
	var c: Array = CASOS[caso]
	if fase == 0:
		m.dia = c[1]
		if m.lugares.ativo != c[2]:
			m.lugares.viajar(c[2], true)
		m.clock_m = float(c[5]) * 60.0
		m.pl.x = m.lugares.origem.x + c[3]; m.pl.z = m.lugares.origem.y + c[4]
		m.set_zoom(.8)
		m.interiores._parar_juca()
		m.alvo = Vector3(m.pl.x, 0, m.pl.z)
		m.metas.cena.atualizar()
		fase = 1
		n = 0
		return false
	m.clock_m = float(c[5]) * 60.0
	if fase == 1:
		n += 1
		if n > 15:
			fase = 2; n = 0; soma = 0.0; chamadas = 0; objetos = 0; ultimo = Time.get_ticks_usec()
		return false
	var agora := Time.get_ticks_usec()
	soma += (agora - ultimo) / 1000.0
	ultimo = agora
	chamadas += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	objetos += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	n += 1
	if n >= QUADROS:
		print("%-36s %6.1f ms/quadro   %4d chamadas   %4d objetos   (festa montada: %s)" % [c[0], soma / n, chamadas / n, objetos / n, m.metas.cena.montado(c[2])])
		caso += 1
		fase = 0
		if caso >= CASOS.size():
			quit()
			return true
	return false
