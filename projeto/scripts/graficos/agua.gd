extends Node
## Água: arroio, açude, valas, lagoa, Guaíba, poço da mata e cascata. Opção "agua" de 0 (simples) a 3 (alta).
##
## Cada nível é o mesmo arquivo de shader com outro "#define NIVEL" (agua_comum.gdshaderinc explica o que cada um
## tem). Só os níveis 2 e 3 leem a tela; nos outros a cópia da tela nem é feita. Trocar o shader conserva os
## parâmetros do material, então as pedras, o gelo e a geada que o main.gd escreve continuam valendo.
##
## Também passa para a água a força do sol (cáusticas), a chuva (anéis dos pingos), a tonalidade de cada lugar
## (TOM) e o que está dentro d'água nos lugares de fora (pilares, barcos e pedras), para a espuma bater neles.

const PASTA := "res://assets/shaders/%s.gdshader"
const ARQS := ["agua", "agua_lugar", "cascata"]
const MAX_BATIDAS := 32
## lugar -> cores (sRGB) do corpo da água, absorção por metro (R, G, B), metros até a máscara fechar e inclinação do fundo
const TOM := {
	# areia clara no raso, azul-esverdeada para dentro
	"lagoa": {"fundo": "174652", "meio": "29686f", "raso": "5f9c88", "absorve": Vector3(2.0, .62, .72), "funda_em": 7.0, "rampa": .42},
	# água de pedra e sombra: a mais limpa
	"mata": {"fundo": "0f3d3c", "meio": "1f5f58", "raso": "4b7f66", "absorve": Vector3(1.9, .55, .72), "funda_em": 2.2, "rampa": .62},
	# o Guaíba carrega barro fino: verde-pardo, fecha depressa
	"acampamento": {"fundo": "34504c", "meio": "54706a", "raso": "6d7a5c", "absorve": Vector3(2.0, 1.25, 1.75), "funda_em": 6.0, "rampa": .42},
}
## Peças dos lugares que cortam a lâmina d'água: [raio no pé, altura do topo], em metros (medidos nas malhas).
## O trapiche tem duas estacas por módulo.
const NA_AGUA := {"rochedo_a": [.88, 1.0], "rochedo_b": [.55, .62]}
const ESTACA := [.9, .13]

var jogo: Node
var graficos: Node
var nivel := 2
var _shaders := {}            # "arquivo:nivel" -> Shader
var _mats := {}               # id do material -> [WeakRef, arquivo]
var _luz := Vector3(-1, -1, -1)
var _textura: Texture2D

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	_textura = load("res://assets/texturas/agua_ondas.png")
	get_tree().node_added.connect(_entrou)
	for n in j.find_children("*", "GeometryInstance3D", true, false):
		_no(n)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	nivel = clampi(int(cfg.get("agua", 2)), 0, 3)
	for id in _mats.keys():
		var m := _mats[id][0].get_ref() as ShaderMaterial
		if m == null:
			_mats.erase(id)
		else:
			_por_shader(m, _mats[id][1])

func atualizar(_dt: float) -> void:
	if nivel == 0:
		return
	var s: Node = jogo.sol
	# cáusticas: sol alto e céu aberto; o luar deixa só um fio
	var forca: float = clampf(s.energia / 2.4, 0.0, 1.0) * smoothstep(.25, .75, s.direcao.y) * lerpf(1.0, .35, s.noite)
	var chove: bool = jogo.chuva and not s.abafado
	if chove:
		forca = 0.0
	# em degraus, para escrever só quando muda de verdade
	var nova := Vector3(roundf(forca * 40.0) / 40.0, 1.0 if chove else 0.0, s.env.tonemap_exposure)
	if nova == _luz:
		return
	_luz = nova
	for id in _mats:
		var m := _mats[id][0].get_ref() as ShaderMaterial
		if m != null:
			_por_luz(m)

func _por_luz(m: ShaderMaterial) -> void:
	if _luz.x < 0.0:
		return
	m.set_shader_parameter("sol_forca", _luz.x)
	m.set_shader_parameter("chuva", _luz.y)
	m.set_shader_parameter("exposicao", _luz.z)

func _shader(arq: String) -> Shader:
	var chave := "%s:%d" % [arq, nivel]
	if not _shaders.has(chave):
		var base := load(PASTA % arq) as Shader
		if nivel == 2:
			_shaders[chave] = base
		else:
			var s := Shader.new()
			s.resource_name = arq
			s.code = base.code.replace("#define NIVEL 2", "#define NIVEL %d" % nivel)
			_shaders[chave] = s
	return _shaders[chave]

func _por_shader(m: ShaderMaterial, arq: String) -> void:
	var s := _shader(arq)
	if m.shader != s:
		m.shader = s

# ---------------------------------------------------------------- águas que entram em cena
func _entrou(n: Node) -> void:
	if n is GeometryInstance3D:
		_no.call_deferred(n)      # adiado: a malha e o material chegam logo depois do add_child

# sem tipo no argumento: se o nó já foi liberado, o Godot recusaria a chamada com erro
func _no(n) -> void:
	if not is_instance_valid(n):
		return
	_material(n.material_override)
	if n is MeshInstance3D and n.mesh is PlaneMesh:
		_material((n.mesh as PlaneMesh).material)

func _material(mat: Material) -> void:
	var m := mat as ShaderMaterial
	if m == null or m.shader == null or _mats.has(m.get_instance_id()):
		return
	var arq := m.shader.resource_path.get_file().get_basename()
	if arq == "":
		arq = m.shader.resource_name      # cópia de um material que já trocou de nível (valas)
	if not ARQS.has(arq):
		return
	_mats[m.get_instance_id()] = [weakref(m), arq]
	m.set_shader_parameter("ondas_tex", _textura)
	if arq == "agua_lugar":
		_tonalidade(m)
	_por_shader(m, arq)
	_por_luz(m)

func _tonalidade(m: ShaderMaterial) -> void:
	var masc := m.get_shader_parameter("mascara") as Texture2D
	if masc == null:
		return
	var id := masc.resource_path.get_file().get_basename().trim_prefix("mascara_")
	if TOM.has(id):
		for k in TOM[id]:
			var v = TOM[id][k]
			m.set_shader_parameter(k, Color("#" + v) if v is String else v)
	var lista := _batidas(id)
	m.set_shader_parameter("n_batidas", lista.size())
	lista.resize(MAX_BATIDAS)
	m.set_shader_parameter("batidas", lista)

## O que está dentro d'água no lugar: [x, z, raio] na altura da lâmina, para a espuma bater.
func _batidas(id: String) -> PackedVector4Array:
	var lista := PackedVector4Array()
	var arq := "res://dados/lugar_%s.json" % id
	if not FileAccess.file_exists(arq):
		return lista
	var dd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arq))
	if (dd.aguas as Array).is_empty():
		return lista
	var lamina: float = dd.aguas[-1].y
	for q in dd.pecas:
		var c := Vector2(q.x, q.z)
		if q.n == "trapiche":
			for lado in [-1.0, 1.0]:
				var e: Vector2 = c + Vector2(ESTACA[0] * lado, 0).rotated(-deg_to_rad(q.get("r", 0.0)))
				lista.append(Vector4(e.x, e.y, ESTACA[1], 0))
		elif NA_AGUA.has(q.n):
			var esc: float = q.get("e", 1.0)
			var alto: float = (lamina - float(q.get("y", 0.0))) / (float(NA_AGUA[q.n][1]) * esc)   # 0 no pé, 1 no topo
			if alto < 1.0 and alto > -.2:
				lista.append(Vector4(c.x, c.y, float(NA_AGUA[q.n][0]) * esc * sqrt(1.0 - maxf(alto, 0.0) ** 2), 0))
	if lista.size() > MAX_BATIDAS:
		lista.resize(MAX_BATIDAS)
	return lista
