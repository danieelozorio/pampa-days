extends Node
## Qualidade dos gráficos: "alto" (padrão) ou "leve" (para PC fraco).
##
## Leve: sem MSAA (usa FXAA, que custa quase nada), cena 3D desenhada em 80% da
## resolução e esticada, mapa de sombra de 1024 e sombra sem suavização extra.
## A escolha fica em user://graficos.cfg (no navegador, IndexedDB).
## Sem escolha salva, o jogo mede os primeiros segundos: se ficar abaixo de
## 40 quadros por segundo, liga o modo leve sozinho e avisa.

const ARQ := "user://graficos.cfg"
const FPS_MIN := 40.0
var modo := "alto"
var escolhido := false
var _t := 0.0
var _quadros := 0
var _medindo := true
var jogo: Node

func iniciar(j: Node) -> void:
	jogo = j
	var cfg := ConfigFile.new()
	if cfg.load(ARQ) == OK:
		modo = String(cfg.get_value("graficos", "modo", "alto"))
		escolhido = true
		_medindo = false
	aplicar(modo)

func aplicar(m: String) -> void:
	modo = m
	var vp := get_viewport()
	var leve := m == "leve"
	vp.msaa_3d = Viewport.MSAA_DISABLED if leve else Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if leve else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.8 if leve else 1.0
	RenderingServer.directional_shadow_atlas_set_size(1024 if leve else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if leve else RenderingServer.SHADOW_QUALITY_SOFT_LOW)

## Escolha do jogador (menu Jogo): fica salva e desliga a medição automática.
func escolher(m: String) -> void:
	escolhido = true
	_medindo = false
	aplicar(m)
	var cfg := ConfigFile.new()
	cfg.set_value("graficos", "modo", m)
	cfg.save(ARQ)

func _process(dt: float) -> void:
	if not _medindo:
		return
	_t += dt
	if _t < 3.0:          # carregando e esquentando: não conta
		return
	_quadros += 1
	if _t >= 8.0:
		_medindo = false
		var fps := _quadros / (_t - 3.0)
		if fps < FPS_MIN and modo == "alto":
			aplicar("leve")
			if jogo and jogo.hud:
				jogo.hud.aviso("O jogo estava pesado neste computador: liguei os gráficos leves. Dá para trocar em Jogo.")
