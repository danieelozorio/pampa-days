extends Node
## Qualidade dos gráficos: "alto" (padrão) ou "leve" (para PC fraco).
##
## Leve: sem MSAA (o que mais pesa; o renderer Compatibility não tem FXAA), cena 3D
## desenhada em 75% da resolução e esticada (o esticar disfarça o serrilhado),
## mapa de sombra de 1024 e sombra sem suavização extra.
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

## Windows (Forward+, gráfico completo): no modo alto, MSAA 4x, oclusão de ambiente
## (SSAO: sombra de contato no pé do capim, das cercas e das casas) e sombra de 4096.
func completo() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

func aplicar(m: String) -> void:
	modo = m
	var vp := get_viewport()
	var leve := m == "leve"
	if completo():
		vp.msaa_3d = Viewport.MSAA_2X if leve else Viewport.MSAA_4X
		vp.scaling_3d_scale = 1.0
		RenderingServer.directional_shadow_atlas_set_size(2048 if leve else 4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if leve else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		if jogo and jogo.amb:
			var e: Environment = jogo.amb.environment
			e.ssao_enabled = not leve
			e.ssao_radius = 0.6
			e.ssao_intensity = 1.2
			e.ssao_power = 1.4
			e.ssao_light_affect = 0.15
		return
	vp.msaa_3d = Viewport.MSAA_DISABLED if leve else Viewport.MSAA_2X
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.75 if leve else 1.0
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
