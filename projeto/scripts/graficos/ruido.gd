extends Node
## Ruído procedural: chão (terreno.gdshader e lugar.gdshader, contas em ruido.gdshaderinc), envelhecimento
## das telhas (telha.gdshader) e sujeira nas paredes, madeiras e pedras do kit das construções.
## Obedece à opção "Texturas" (cfg.texturas):
##   0 baixa   chão sem micro-relevo e sem a segunda escala de detalhe; paredes limpas
##   1 média   chão com relevo das folhas e pedrinhas; paredes limpas
##   2 alta    tudo, com a borda dupla do mato, a ondulação miúda e as paredes gastas

const CHAO := "res://assets/materiais/mat_terreno_sitio.tres"
const TELHA := "res://assets/shaders/telha.gdshader"
const DESGASTE := "res://assets/texturas/desgaste.png"
## Materiais do lugares.gd (nome da superfície no .glb) que envelhecem, e a volta do desgaste em metros.
const GASTOS := {"reboco": 5.0, "madeira": 3.6, "pedra": 4.4}

var jogo: Node
var _telha: Shader        # guardado para não perder a imagem padrão
var nivel := 2
var _chao: ShaderMaterial
var _n_lugares := -1
var _tex: Texture2D
var _gastos := {}        # materiais que já passaram por aqui
var _varrido := false
var _ruido: Image

func iniciar(j: Node, _graficos: Node) -> void:
	jogo = j
	_chao = load(CHAO) as ShaderMaterial
	_tex = load(DESGASTE) as Texture2D
	# padrão do shader: vale para todos os telhados, inclusive os que ainda vão nascer
	_telha = load(TELHA)
	_telha.set_default_texture_parameter("ruido", _chao.get_shader_parameter("ruido"))
	get_tree().node_added.connect(_entrou)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	var antes := nivel
	nivel = int(cfg.get("texturas", 2))
	_chao.set_shader_parameter("qualidade", nivel)
	_n_lugares = -1
	atualizar(0.0)
	if not _varrido:   # o que já estava na cena; o resto chega por node_added
		_varrido = true
		for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			_ajustar(n)
	if (antes >= 2) != (nivel >= 2):
		for m in _gastos.keys():
			if is_instance_valid(m):
				(m as StandardMaterial3D).detail_enabled = nivel >= 2

## O chão de cada lugar nasce na primeira viagem.
func atualizar(_dt: float) -> void:
	if jogo.lugares == null or jogo.lugares._mats_chao.size() == _n_lugares:
		return
	_n_lugares = jogo.lugares._mats_chao.size()
	for m in jogo.lugares._mats_chao:
		(m as ShaderMaterial).set_shader_parameter("qualidade", nivel)

# ---------------------------------------------------------------- paredes, madeiras e pedras
func _entrou(n: Node) -> void:
	if n is MeshInstance3D:
		_ajustar.call_deferred(n)   # quem cria o nó põe a malha e o material logo depois

# sem tipo no argumento: o nó pode já ter sido liberado
func _ajustar(n) -> void:
	if not is_instance_valid(n) or n.mesh == null:
		return
	for i in n.mesh.get_surface_count():
		_gastar(n.mesh.surface_get_material(i))
		_gastar(n.get_surface_override_material(i))

## Desgaste preso ao mundo (triplanar): nenhuma parede repete a da casa vizinha.
func _gastar(m: Material) -> void:
	if not (m is StandardMaterial3D) or _gastos.has(m) or not GASTOS.has(m.resource_name):
		return
	var s := m as StandardMaterial3D
	if s.detail_enabled and s.detail_albedo != _tex:
		return   # outro módulo já usa o detalhe
	_gastos[m] = true
	s.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	s.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	s.detail_albedo = _tex
	s.uv2_triplanar = true
	s.uv2_world_triplanar = true
	s.uv2_scale = Vector3.ONE / float(GASTOS[m.resource_name])
	s.detail_enabled = nivel >= 2

# ---------------------------------------------------------------- mapa para quem planta
## O mesmo desenho de manchas do chão (ruido.gdshaderinc), para o capim nascer combinando com ele:
## x = seco (0 a 1: capim dourado, mais ralo) e y = viçoso (0 a 1: mais verde e fechado).
## (x, z) em metros a partir do canto do sítio ou do lugar (posição do mundo menos `origem`).
func campo(x: float, z: float) -> Vector2:
	if _ruido == null:
		_ruido = (_chao.get_shader_parameter("ruido") as Texture2D).get_image()
	var a := _ler(x / 46.0, z / 46.0)
	var b := _ler(x / 11.0 + (a.b - .5) * .09, z / 11.0 + (a.a - .5) * .09)
	return Vector2(smoothstep(.50, .70, a.g * .55 + b.r * .30 + b.b * .15),
		smoothstep(.52, .72, (1.0 - a.g) * .45 + a.b * .25 + b.g * .30))

func _ler(u: float, v: float) -> Color:
	var w := _ruido.get_width()
	var px := u * w - .5
	var pz := v * w - .5
	var x0 := floori(px)
	var z0 := floori(pz)
	var f := func(i: int, k: int) -> Color: return _ruido.get_pixel(posmod(i, w), posmod(k, w))
	return (f.call(x0, z0) as Color).lerp(f.call(x0 + 1, z0), px - x0).lerp((f.call(x0, z0 + 1) as Color).lerp(f.call(x0 + 1, z0 + 1), px - x0), pz - z0)
