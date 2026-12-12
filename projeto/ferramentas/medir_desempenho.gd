extends SceneTree
## Mede quanto custa cada parte do cenário (ms por quadro, chamadas de desenho, triângulos).
## xvfb-run -a godot --rendering-driver opengl3 --path projeto --resolution 1280x720 --script res://ferramentas/medir_desempenho.gd
## No llvmpipe (CPU) os números são lentos; vale a comparação entre as linhas.
var m: Node
var passo := 0
var cfg := 0
var t0 := 0
var CONFIGS := ["base", "sem_agua", "chao_simples", "sem_sombra", "sem_vegetacao", "sem_arvores", "sem_msaa", "fxaa", "escala_075", "modo_leve", "tudo_simples"]
var guard := {}
const AQUEC := 15
const MEDE := 40

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ligar(nome: String, on: bool) -> void:
	var mundo := m.find_child("Mundo", true, false)
	match nome:
		"sem_agua":
			mundo.find_child("Agua", true, false).visible = not on
		"chao_simples":
			var c := mundo.find_child("Chao", true, false) as MeshInstance3D
			if on:
				guard.chao = c.material_override
				var s := StandardMaterial3D.new(); s.albedo_color = Color(.4,.5,.2)
				c.material_override = s
			else:
				c.material_override = guard.chao
		"sem_sombra":
			for l in m.find_children("*", "DirectionalLight3D", true, false):
				l.shadow_enabled = not on
		"sem_vegetacao":
			mundo.find_child("Vegetacao", true, false).visible = not on
			var n = mundo.find_child("Natureza", true, false)
			if n: n.visible = not on
		"sem_arvores":
			mundo.find_child("Arvores", true, false).visible = not on
		"sem_msaa":
			root.msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_2X
		"sem_construcoes":
			mundo.find_child("Construcoes", true, false).visible = not on
		"sem_personagens":
			for ch in m.get_children():
				if ch is Node3D and ch != mundo and not (ch is Camera3D) and not (ch is Light3D) and not (ch is WorldEnvironment):
					if not guard.has(ch): guard[ch] = ch.visible
					ch.visible = guard[ch] if not on else false
		"escala_075":
			root.scaling_3d_scale = 0.75 if on else 1.0
		"msaa_off_escala":
			_ligar("sem_msaa", on); _ligar("escala_075", on)
		"fxaa":
			root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if on else Viewport.SCREEN_SPACE_AA_DISABLED
			_ligar("sem_msaa", on)
		"modo_leve":
			m.graficos.aplicar("leve" if on else "alto")
		"tudo_simples":
			for k in ["sem_agua", "chao_simples", "sem_sombra", "sem_vegetacao", "sem_arvores", "sem_construcoes"]:
				_ligar(k, on)

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 5:
		m.graficos._medindo = false   # sem trocar sozinho para o modo leve no meio da medição
		m.dormindo = false
		m.clock_m = 11 * 60.0
		m.set_zoom(0.9)
	if passo < 20:
		return false
	var k := (passo - 20) % (AQUEC + MEDE)
	var c := (passo - 20) / (AQUEC + MEDE)
	if c >= CONFIGS.size():
		quit(); return false
	if k == 0:
		_ligar(CONFIGS[c], true)
	if k == AQUEC:
		t0 = Time.get_ticks_usec()
	if k == AQUEC + MEDE - 1:
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (MEDE - 1)
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("PERF %-16s %7.1f ms  draws=%d  tris=%d proc=%.1fms fis=%.1fms" % [CONFIGS[c], ms, dc, pr, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		_ligar(CONFIGS[c], false)
	return false
