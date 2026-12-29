extends Node
## Céu para reflexos e luz ambiente (a câmera nunca o vê). Opção Reflexos: 0 = ambiente liso do sol.gd e nada refletido;
## 1 a 3 = o céu do pampa (ceu.gdshader) vira um cubo de luz pequeno: azul de cima, rebote quente do campo por baixo.
##
## As cores e forças vêm do sol.gd (topo, horizonte, chao, cor_astro). O cubo só é refeito quando a luz mudou de verdade
## (MUDA) e no máximo uma vez por ESPERA; num salto (dormir, viajar, sair de casa, começar a chover) é na hora.
##
## Dois fatos do motor (medidos no Godot 4.8, iguais nos dois renderizadores): o ambiente vindo do céu ignora
## ambient_light_energy, então quem dosa é ambient_light_sky_contribution (sol.PARTE_CEU); e no Compatibility o
## cubo guarda sRGB de 0 a 1, então o shader converte a cor (uniform navegador).
##
## Também acerta a cor pintada nos vértices no Forward+ (_acertar): o navegador lê essa cor como sRGB e o Forward+ lia
## como linear, e telhado, madeira e parede saíam desbotados no Windows. Vale em todos os níveis e não custa por quadro.

const TAMANHO := [Sky.RADIANCE_SIZE_32, Sky.RADIANCE_SIZE_32, Sky.RADIANCE_SIZE_64, Sky.RADIANCE_SIZE_128]
const MUDA := 0.012
const SALTO := 0.12
const ESPERA := 1.5

var jogo: Node
var graficos: Node
var nivel := 0
var refeitos := 0            # quantas vezes o cubo foi refeito (medição e testes)
var _mat: ShaderMaterial
var _env: Environment
var _de_antes: Material      # o ProceduralSkyMaterial da cena: segue recebendo as cores (névoa, festas)
var _feito: PackedFloat32Array = []
var _t := 0.0
var _ligado := false

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	_env = j.sol.env
	_de_antes = _env.sky.sky_material
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/ceu.gdshader")
	_mat.set_shader_parameter("navegador", not g.completo())
	if g.completo():
		get_tree().node_added.connect(_entrou)
		for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			_acertar(n)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	nivel = clampi(int(cfg.get("reflexos", 0)), 0, 3)
	jogo.sol.com_sombra = int(cfg.get("sombras", 3)) > 0
	if nivel > 0:
		_env.sky.radiance_size = TAMANHO[nivel]
		_env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
		_env.sky.sky_material = _mat
		_feito.clear()
	else:
		_env.sky.sky_material = _de_antes
	_ligar(nivel > 0 and not jogo.sol.abafado)

## Nas salas e na mina o céu não chega: volta a luz lisa de sempre.
func _ligar(on: bool) -> void:
	_ligado = on
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if on else Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_sky_contribution = jogo.sol.PARTE_CEU if on else 0.0
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if on else Environment.REFLECTION_SOURCE_DISABLED

func atualizar(dt: float) -> void:
	var on: bool = nivel > 0 and not jogo.sol.abafado
	if on != _ligado:
		_ligar(on)
	if not on:
		return
	_t += dt
	var s: Node = jogo.sol
	var agora: PackedFloat32Array = [s.topo.x, s.topo.y, s.topo.z, s.horizonte.x, s.horizonte.y, s.horizonte.z,
		s.chao.x, s.chao.y, s.chao.z, s.direcao.x * .25, s.direcao.y * .25, s.direcao.z * .25, s.nublado * .5, s.forca_astro * .25]
	var muda := 1.0 if _feito.is_empty() else 0.0
	if muda == 0.0:
		for i in agora.size():
			muda = maxf(muda, absf(agora[i] - _feito[i]))
	if muda < MUDA or (muda < SALTO and _t < ESPERA):
		return
	_t = 0.0
	_feito = agora
	refeitos += 1
	_mat.set_shader_parameter("topo", s.topo)
	_mat.set_shader_parameter("horizonte", s.horizonte)
	_mat.set_shader_parameter("chao", s.chao)
	_mat.set_shader_parameter("cor_astro", s.linear(s.cor_sol))
	_mat.set_shader_parameter("astro", s.direcao)
	_mat.set_shader_parameter("forca_astro", s.forca_astro)
	_mat.set_shader_parameter("noite", s.noite)
	_mat.set_shader_parameter("nublado", s.nublado)
	_mat.set_shader_parameter("vento", Vector2(.31, .12) * fmod(jogo.clock_m / 60.0, 24.0) + Vector2(float(jogo.dia % 17), 0) * 3.7)

func _entrou(n: Node) -> void:
	if n is GeometryInstance3D:
		_acertar.call_deferred(n)    # adiado: a malha e o material chegam logo depois do add_child

# sem tipo no argumento: se o nó já foi liberado, o Godot recusaria a chamada com erro
func _acertar(n) -> void:
	if not is_instance_valid(n):
		return
	_cor_vertice(n.material_override)
	var malha: Mesh = null
	if n is MeshInstance3D:
		malha = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh != null:
		malha = n.multimesh.mesh
	if malha == null:
		return
	for i in malha.get_surface_count():
		_cor_vertice(malha.surface_get_material(i))
		if n is MeshInstance3D:
			_cor_vertice(n.get_surface_override_material(i))

func _cor_vertice(m: Material) -> void:
	var b := m as BaseMaterial3D
	if b != null and b.vertex_color_use_as_albedo and not b.vertex_color_is_srgb:
		b.vertex_color_is_srgb = true
