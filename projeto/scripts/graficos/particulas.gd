extends Node
## Partículas: impactos e passos, o que voa no ar, fogo, fumaça e chuva.
##
## Tudo se move no shader (assets/shaders/part_*.gdshader) a partir de um MultiMesh por efeito: uma chamada de desenho
## cada, uma textura só (particulas.png) e nenhuma conta por partícula no processador. Não usa GPUParticles nem
## CPUParticles: o tempo é o do jogo, então pausar, dormir e fotografar sem desenhar funcionam igual.
##
## 1. PISCINA de impactos (soltar): um anel de cópias. Quem nasce ocupa a vaga mais velha; nada é criado nem apagado
##    durante o jogo. Sem ninguém vivo, o nó se esconde (custo zero). `efeito(nome, lugar)` usa as receitas de TIPOS.
## 2. AR em volta da câmera: poeirinha dourada contra o sol, folhas (outono mais), paina (fim do inverno e primavera) e
##    vaga-lumes nas noites quentes, no capim e perto da água.
## 3. FOGO (fogo, chamine): chama, brasas, faíscas e fumaça; todo fogo divide o mesmo MultiMesh e o mesmo material.
## 4. CHUVA: riscos e respingos no chão, no telhado e na água (graficos/chuva.gd, jogo.chuva_fx).
##
## Opção "particulas": 0 mínimas (lascas, fogo e chuva ralos, sem o ar), 1 poucas, 2 normais, 3 muitas.

const SH := "res://assets/shaders/part_%s.gdshader"
const VENTO := Vector3(.92, 0, .40)          # o mesmo rumo do capim (mat_capim_vento.tres)
const PISCINA := [40, 90, 180, 300]          # vagas
const FARTURA := [.45, .7, 1.0, 1.35]        # quanto cada efeito solta
const AR := {"po": [0, 60, 130, 220], "folha": [0, 34, 80, 130], "paina": [0, 12, 26, 44], "vagalume": [0, 10, 20, 32]}
const FOGO := [.45, .7, 1.0, 1.0]
## Quadros da textura
enum {PONTO, FUMACA, LASCA, TORRAO, CAPIM, GOTA, COROA, ANEL, FOLHA, FOLHA2, FOLHA3, FOLHA4, CHAMA, PAINA, RISCO, BRILHO}
enum {MACIO, SOLIDO, PINGO, FAISCA}          # jeito (part_impacto.gdshader)
## Receitas: [quadro, jeito, quantas, vida, tamanho, sobe (m/s), espalha (m/s), gravidade, cresce, cor, opacidade, área (m)]
const TIPOS := {
	"poeira":   [FUMACA, MACIO, 3, .9, .40, .50, .55, 0.0, 1.5, "#cdb48c", .70, .20],
	"poeirao":  [FUMACA, MACIO, 7, 1.0, .46, .55, .70, 0.0, 1.5, "#c2a67c", .70, .28],
	"torrao":   [TORRAO, SOLIDO, 15, .85, .11, 2.6, 1.2, 9.0, 0.0, "#6c4127", 1.0, .22],
	"capim":    [CAPIM, SOLIDO, 3, .7, .15, 1.5, .9, 6.5, 0.0, "#7f9a3a", 1.0, .12],
	"palha":    [CAPIM, SOLIDO, 16, 1.0, .20, 1.9, 1.5, 5.0, 0.0, "#c9b450", 1.0, .9],
	"folhinha": [FOLHA, SOLIDO, 7, .9, .13, 1.5, .9, 4.0, 0.0, "#6f9a3c", 1.0, .18],
	"folha_erva": [FOLHA, SOLIDO, 13, 1.5, .15, 1.5, 1.15, 2.6, 0.0, "#3B9139", 1.0, .30],   # colheita da erva-mate
	"po_erva":  [PONTO, SOLIDO, 16, 1.0, .045, 1.2, .9, 3.0, 0.0, "#8AA534", .9, .32],
	"vapor":    [FUMACA, MACIO, 1, 1.6, .09, .28, .05, 0.0, 2.0, "#f7f7f2", .55, .015],       # da cuia
	"madeira":  [LASCA, SOLIDO, 12, .9, .16, 3.0, 1.5, 9.0, 0.0, "#b98350", 1.0, .10],
	"pedra":    [LASCA, SOLIDO, 12, .9, .15, 3.0, 1.6, 9.5, 0.0, "#a9a89a", 1.0, .10],
	"faisca":   [BRILHO, FAISCA, 5, .32, .09, 2.2, 2.6, 5.0, 0.0, "#ffd080", 1.0, .04],
	"serragem": [PONTO, SOLIDO, 9, .8, .06, 1.4, .8, 6.0, 0.0, "#d9b67e", .9, .12],
	"semente":  [TORRAO, SOLIDO, 12, .8, .05, 1.6, .9, 8.0, 0.0, "#d8b56a", 1.0, .25],
	"gota":     [GOTA, PINGO, 9, .8, .085, 2.2, .8, 9.0, 0.0, "#cfe6f2", .85, .12],
	"onda":     [ANEL, MACIO, 1, 1.0, .35, 0.0, 0.0, 0.0, 2.2, "#e2f1f7", .5, 0.0],
	"rega":     [GOTA, PINGO, 4, .7, .10, .2, .22, 9.0, 0.0, "#cfe6f2", .85, .03],
}
const CORES_FOLHA := [["#8fae4a", "#6d8f35"], ["#d8892f", "#b8522a", "#d9b03c", "#8f5a30"], ["#a08458", "#8a6b45"], ["#a9c25a", "#7fa040"]]
const QUANTO_FOLHA := [.30, 1.0, .40, .35]   # verão, outono, inverno, primavera
const QUANTO_PAINA := [0.0, 0.0, .55, 1.0]
const PASSO_CORRENDO := 0.55                 # metros entre um sopro de poeira e outro

static var _atlas: Texture2D
static var _mats := {}                       # nome -> ShaderMaterial, um por efeito
static var _malhas_fogo := {}                # "fogo"/"chamine" -> MultiMesh
static var _placa: QuadMesh

var jogo: Node
var graficos: Node
var nivel := 2
var tempo := 0.0
var vento := VENTO
var luz := Color.WHITE
var _levou := Vector3.ZERO
var piscina: MultiMeshInstance3D
var ar: MultiMeshInstance3D
var vivas_ate := 0.0                         # hora em que a última partícula da piscina some
var nascidas := 0                            # quantas já nasceram (testes e medição)
var _vaga := 0
var _rng := RandomNumberGenerator.new()
var _onde := "?"
var _dormia := false
var _andou := 0.0
var _antes := Vector2.ZERO
var _rega := 0.0
var _ar_chave := []
var _fixas := 0                              # folhas presas às árvores do sítio
var _vaga0 := 0                              # primeira cópia vaga-lume no MultiMesh do ar
var _mira_vaga := 0
var _mapas := {}                             # lugar -> [bytes RGBA, largura, altura, metros]

# ---------------------------------------------------------------- peças comuns
static func material(nome: String) -> ShaderMaterial:
	if not _mats.has(nome):
		if _atlas == null:
			_atlas = load("res://assets/texturas/particulas.png")
		var m := ShaderMaterial.new()
		m.shader = load(SH % nome)
		m.render_priority = 3
		m.set_shader_parameter("atlas", _atlas)
		m.set_shader_parameter("vento", VENTO)
		_mats[nome] = m
	return _mats[nome]

static func placa() -> QuadMesh:
	if _placa == null:
		_placa = QuadMesh.new()
		_placa.size = Vector2.ONE
	return _placa

static func multimalha(n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = placa()
	mm.instance_count = n
	return mm

static func no_de(mm: MultiMesh, nome: String, caixa: AABB) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material(nome)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.custom_aabb = caixa
	return mi

const MUNDO := AABB(Vector3(-2000, -50, -2000), Vector3(8000, 100, 8000))   # sempre à vista: acompanha a câmera

# ---------------------------------------------------------------- fogo e chaminé
## Fogo pronto para pôr na cena (lugares._fogo): `tam` é o raio da chama em metros.
static func fogo(tam: float) -> Node3D:
	var mi := no_de(_malha_fogo("fogo"), "fogo", AABB(Vector3(-4, -.5, -4), Vector3(14, 12, 12)))
	mi.name = "Fogo"
	mi.scale = Vector3.ONE * tam
	return mi

static func chamine() -> Node3D:
	var mi := no_de(_malha_fogo("chamine"), "fogo", AABB(Vector3(-1.5, -.5, -1.5), Vector3(6, 5, 5)))
	mi.name = "FumacaDaChamine"
	return mi

## A ordem no MultiMesh é a do desenho: fumaça atrás, depois brasa, chama e faísca.
static func _malha_fogo(qual: String) -> MultiMesh:
	if _malhas_fogo.has(qual):
		return _malhas_fogo[qual]
	var partes: Array = [[0, 10], [3, 5], [1, 14], [2, 11]] if qual == "fogo" else [[0, 16]]
	var total := 0
	for q in partes:
		total += int(q[1])
	var mm := multimalha(total)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var i := 0
	for q in partes:
		for k in int(q[1]):
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_color(i, Color((k + r.randf() * .6) / float(q[1]), r.randf(), r.randf(), r.randf()))
			mm.set_instance_custom_data(i, Color(q[0], (k * 7 % int(q[1]) + .5) / float(q[1]), 0, 1.0 if qual == "chamine" else 0.0))
			i += 1
	_malhas_fogo[qual] = mm
	return mm

# ---------------------------------------------------------------- contrato
func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	_rng.seed = 41

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	var n := int(cfg.get("particulas", 2))
	if n == nivel and piscina != null:
		return
	nivel = n
	if piscina != null:
		piscina.free()
	piscina = no_de(multimalha(PISCINA[nivel]), "impacto", MUNDO)
	piscina.name = "Piscina"
	add_child(piscina)
	limpar()
	material("fogo").set_shader_parameter("quanto", FOGO[nivel])
	_montar_ar()
	if jogo.chuva_fx != null:
		jogo.chuva_fx.montar(nivel)

func atualizar(dt: float) -> void:
	if jogo.sol == null or jogo.jogador == null or jogo.lugares == null:
		return
	dt = minf(dt, .1)
	var x: Dictionary = graficos.contexto()
	var onde := "%s/%s" % [x.lugar, jogo.interiores.dentro]
	if onde != _onde or jogo.dormindo != _dormia:
		# viajou, entrou, saiu ou dormiu: nada do lugar de antes continua no ar
		_onde = onde
		_dormia = jogo.dormindo
		limpar()
		_ar_chave = []
		_antes = Vector2(jogo.pl.x, jogo.pl.z)
	tempo += dt
	_levou += vento * dt
	_luz(x)
	if not (jogo.hud.painel_aberto or jogo.hud.mapa_aberto or jogo.dormindo):
		_passos(x)
		_regando(dt)
	piscina.visible = tempo < vivas_ate
	if piscina.visible:
		material("impacto").set_shader_parameter("tempo", tempo)
	material("fogo").set_shader_parameter("tempo", tempo)
	_no_ar(x)
	if jogo.chuva_fx != null:
		jogo.chuva_fx.atualizar(self, x)

## Esvazia a piscina. O tempo recomeça para a conta do shader não perder casas depois de horas de jogo.
func limpar() -> void:
	tempo = 0.0
	_levou = Vector3.ZERO
	vivas_ate = 0.0
	_vaga = 0
	if piscina == null:
		return
	var morta := Transform3D(Vector3.ZERO, Vector3(-1000, .001, 0), Vector3.ZERO, Vector3.ZERO)
	for i in piscina.multimesh.instance_count:
		piscina.multimesh.set_instance_transform(i, morta)
	piscina.visible = false

## Quantas da piscina ainda estão no ar.
func vivas() -> int:
	var n := 0
	for t in _mortes:
		if t > tempo:
			n += 1
	return n if vivas_ate > tempo else 0
var _mortes := PackedFloat32Array()

# ---------------------------------------------------------------- piscina
## Solta um efeito de TIPOS. op: cor, n (multiplica a quantidade), area, rumo (Vector3 somado à velocidade), chao (altura do chão).
func efeito(tipo: String, pos: Vector3, op := {}) -> void:
	var q: Array = TIPOS[tipo]
	var n: float = float(q[2]) * float(op.get("n", 1.0)) * FARTURA[nivel]
	var quantas := int(n) + (1 if _rng.randf() < fmod(n, 1.0) else 0)
	var c: Color = op.get("cor", Color(q[9]))
	var area: float = op.get("area", q[11])
	var rumo: Vector3 = op.get("rumo", Vector3.ZERO)
	var cai: float = maxf(0.0, pos.y - float(op.get("chao", pos.y))) + .02
	for i in quantas:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * area
		var v := Vector3(cos(a), 0, sin(a)) * float(q[6]) * _rng.randf_range(.3, 1.0) + Vector3.UP * float(q[5]) * _rng.randf_range(.55, 1.1) + rumo
		var tom := _rng.randf_range(.86, 1.12)
		_nascer(pos + Vector3(cos(a) * d, 0, sin(a) * d), v, float(q[3]) * _rng.randf_range(.75, 1.15), float(q[4]) * _rng.randf_range(.7, 1.25), float(q[7]),
			1.6 if q[1] == MACIO else .5, _rng.randf_range(-7, 7) if q[1] == SOLIDO else _rng.randf_range(-.8, .8),
			Color(c.r * tom, c.g * tom, c.b * tom, q[10]), Color(q[0] + (_rng.randi() % 4 if q[0] == FOLHA else 0), q[8], cai, q[1]))

func _nascer(pos: Vector3, v: Vector3, vida: float, tam: float, grav: float, arrasto: float, giro: float, cor: Color, resto: Color) -> void:
	var mm := piscina.multimesh
	mm.set_instance_transform(_vaga, Transform3D(v, Vector3(tempo, vida, tam), Vector3(grav, arrasto, giro), pos))
	mm.set_instance_color(_vaga, cor)
	mm.set_instance_custom_data(_vaga, resto)
	if _mortes.size() != mm.instance_count:
		_mortes.resize(mm.instance_count)
	_mortes[_vaga] = tempo + vida
	vivas_ate = maxf(vivas_ate, tempo + vida)
	_vaga = (_vaga + 1) % mm.instance_count
	nascidas += 1

## Golpe num toco, tora ou pedra (limpeza.gd).
func lascar(pos: Vector3, madeira: bool, quebrou: bool) -> void:
	var op := {"chao": pos.y - .3, "n": 1.8 if quebrou else 1.0}
	efeito("madeira" if madeira else "pedra", pos, op)
	if quebrou:
		efeito("poeirao", pos - Vector3(0, .2, 0), {"cor": Color("#b89c78") if madeira else Color("#b5b0a2")})
	elif not madeira:
		efeito("faisca", pos, op)

## O ponto do gesto em que a ferramenta encosta (main._process, junto com o efeito da ação).
func acao(anim: String) -> void:
	var p := _frente(.75)
	var q: Vector2i = jogo.quadrado_sel
	if q.x >= 0:
		p = Vector3(q.x + .5, jogo.altura_chao(q.x + .5, q.y + .5), q.y + .5)
	match anim:
		"cavando", "cavar":
			var op := {"cor": Color(TIPOS.torrao[9]) if jogo.lugares.ativo == "" else (chao_em(p.x, p.z).cor as Color).darkened(.25)}
			if q.x >= 0 and jogo.nivel_ferr("pa") >= 2:
				op.merge({"n": 1.7, "area": 1.0})   # a enxada boa pega vários quadrados
			efeito("torrao", p + Vector3(0, .06, 0), op)
			if not jogo.chuva:
				efeito("poeirao", p + Vector3(0, .1, 0), {"n": .6})
		"cortando":
			efeito("palha", p + Vector3(0, .35, 0), {"chao": p.y})
		"colher":
			efeito("folhinha", p + Vector3(0, .25, 0), {"chao": p.y})
		"martelar", "serrar":
			efeito("serragem", _frente(.5) + Vector3(0, .6, 0), {"chao": p.y})
			efeito("poeira", _frente(.6) + Vector3(0, .3, 0))
		"jogar":
			efeito("semente", _frente(.35) + Vector3(0, .75, 0), {"chao": p.y, "rumo": (p - _frente(0.0)) * .8})
		"golpe":
			if jogo.interiores.dentro == "mina":   # no sítio quem solta as lascas é a limpeza.gd
				lascar(_frente(.8) + Vector3(0, .4, 0), false, false)
		"pescar_esperar":
			molhar(1.0)

## Respingo e onda onde a boia cai (a água mais perto na frente do Juca).
func molhar(forca := 1.0) -> void:
	var f := Vector2(cos(float(jogo.pl.f)), -sin(float(jogo.pl.f)))
	for d in [1.6, 1.2, .9, 2.0, 2.5]:
		var p: Vector2 = Vector2(jogo.pl.x, jogo.pl.z) + f * d
		if jogo.celula(p.x, p.y) == 2:
			var y := altura_agua(p.x, p.y)
			efeito("gota", Vector3(p.x, y + .04, p.y), {"n": forca, "chao": y})
			efeito("onda", Vector3(p.x, y + .05, p.y))
			return

func _frente(d: float) -> Vector3:
	var x: float = jogo.pl.x + cos(float(jogo.pl.f)) * d
	var z: float = jogo.pl.z - sin(float(jogo.pl.f)) * d
	return Vector3(x, jogo.jogador.position.y, z)

# ---------------------------------------------------------------- passos e regador
func _passos(x: Dictionary) -> void:
	var p := Vector2(jogo.pl.x, jogo.pl.z)
	var andou := p.distance_to(_antes)
	_antes = p
	if x.dentro or not jogo.pl.mv or andou > 1.0:
		return
	var montado: bool = jogo.cavalgada.montado
	var corre: bool = jogo.mov.v.length() > 4.0
	if not corre and nivel < 3:
		return
	_andou += andou
	if _andou < PASSO_CORRENDO * (1.0 if corre else .8):
		return
	_andou = 0.0
	var pos := Vector3(p.x, jogo.jogador.position.y + .05, p.y)
	var chao := chao_em(p.x, p.y)
	var atras := Vector3(-jogo.mov.v.x, 0, -jogo.mov.v.y) * .12
	var n := (1.6 if montado else 1.0) * (1.0 if corre else .5)
	if x.chuva:
		if chao.tipo != "piso":
			efeito("gota", pos, {"n": .55 * n, "rumo": atras, "chao": pos.y})
	elif chao.tipo in ["terra", "areia"]:
		efeito("poeira", pos + Vector3(0, .06, 0), {"n": n, "cor": (chao.cor as Color).lerp(Color("#fbdca4"), .5), "rumo": atras})
	elif chao.tipo == "grama" and nivel >= 1:
		efeito("capim", pos, {"n": .6 * n, "rumo": atras, "cor": chao.cor})

func _regando(dt: float) -> void:
	if jogo.acao_t <= 0.0 or jogo.anim_jogador == null or jogo.anim_jogador.current_animation != "regar":
		_rega = 0.0
		return
	var ap: AnimationPlayer = jogo.anim_jogador
	var i := ap.current_animation_position / maxf(ap.current_animation_length, .01)
	_rega += dt
	if i < .24 or i > .82 or _rega < .05 or not jogo.mao_ferr.has("Regador"):
		return
	_rega = 0.0
	var rg: Node3D = jogo.mao_ferr["Regador"]
	var bico := rg.global_transform * Vector3(.41, .17, 0)
	var alvo := _frente(.95)
	var q: Vector2i = jogo.quadrado_sel
	if q.x >= 0:
		alvo = Vector3(q.x + .5, jogo.altura_chao(q.x + .5, q.y + .5), q.y + .5)
	var cai := maxf(bico.y - alvo.y, .1)
	var rumo := (alvo - bico) / sqrt(2.0 * cai / 9.0)
	rumo.y = 0.0
	efeito("rega", bico, {"chao": alvo.y + .08, "rumo": rumo})
	if _rng.randf() < .5:
		efeito("gota", alvo + Vector3(_rng.randf_range(-.25, .25), .1, _rng.randf_range(-.25, .25)), {"n": .22, "rumo": Vector3(0, -.9, 0), "chao": alvo.y})

# ---------------------------------------------------------------- chão
## O que há no chão: {tipo: terra, areia, grama, lavoura, piso ou agua, cor (sRGB)}. Lê a máscara do terreno.
func chao_em(x: float, z: float) -> Dictionary:
	if jogo.celula(x, z) == 2:
		return {"tipo": "agua", "cor": Color("#8fb4b8")}
	var lugar: String = jogo.lugares.ativo
	var m := _mascara(lugar, x, z)
	var d: Dictionary = jogo.lugares.d if lugar != "" else {}
	var seco := Color("#c9a877")
	if d.has("areia"):
		seco = Color("#dcc89a")
	elif d.has("terra_vermelha"):
		seco = Color("#b5683f")
	if m.g > .5:
		return {"tipo": "lavoura", "cor": Color("#6e7a2c")} if lugar == "" else {"tipo": "piso", "cor": Color("#a8a296")}
	if m.r > .5 or m.b > .55:
		return {"tipo": "areia" if d.has("areia") else "terra", "cor": seco}
	if m.a > .3:
		return {"tipo": "areia", "cor": seco} if d.has("areia") else {"tipo": "terra", "cor": Color("#8a6844")}
	if jogo.deck_y(x, z) > jogo.altura_chao(x, z) + .1:
		return {"tipo": "piso", "cor": Color("#8a6844")}
	return {"tipo": "grama", "cor": Color(String(Calendario.CAMPO[Calendario.estacao_idx(jogo.dia)][1]))}

func _mascara(lugar: String, x: float, z: float) -> Color:
	if not _mapas.has(lugar):
		var img := (load("res://assets/texturas/lugares/mascara_%s.png" % lugar if lugar != "" else "res://assets/texturas/terreno_mascara.png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_mapas = {lugar: [img.get_data(), img.get_width(), img.get_height(),
			Vector2(jogo.lugares.W, jogo.lugares.H) if lugar != "" else Vector2(jogo._mapa_tam), jogo.lugares.origem if lugar != "" else Vector2.ZERO]}
	var q: Array = _mapas[lugar]
	var i := clampi(int((x - q[4].x) / q[3].x * q[1]), 0, q[1] - 1)
	var j := clampi(int((z - q[4].y) / q[3].y * q[2]), 0, q[2] - 1)
	var k: int = (j * int(q[1]) + i) * 4
	var b: PackedByteArray = q[0]
	return Color(b[k] / 255.0, b[k + 1] / 255.0, b[k + 2] / 255.0, b[k + 3] / 255.0)

## Altura da lâmina d'água no ponto.
func altura_agua(x: float, z: float) -> float:
	if jogo.lugares.ativo == "":
		return -.42   # arroio e açude (agua.gdshader: 0,03 menos o "nivel" de 0,45)
	var o: Vector2 = jogo.lugares.origem
	for a in jogo.lugares.d.get("aguas", []):
		var r: Array = a.ret
		if x - o.x >= r[0] and z - o.y >= r[1] and x - o.x <= r[2] and z - o.y <= r[3]:
			return a.y
	return jogo.altura_chao(x, z)

# ---------------------------------------------------------------- luz e vento da hora
func _luz(x: Dictionary) -> void:
	var s: Node = jogo.sol
	var c := Color.WHITE.lerp(s.cor_sol, .45)
	c = c / maxf(maxf(c.r, c.g), c.b)
	c = c.lerp(Color(.40, .47, .66), x.noite)
	if x.chuva:
		c = c.lerp(Color(.72, .76, .80) * lerpf(1.0, .62, x.noite), .7)
	if x.dentro:
		c = Color(.85, .8, .74).lerp(Color(.62, .52, .44), x.noite)
	luz = c
	vento = VENTO * ((1.7 if x.chuva else 1.0) * (1.0 + .25 * sin(tempo * .21)))
	var cor := Vector3(luz.r, luz.g, luz.b)
	for nome in _mats:
		(_mats[nome] as ShaderMaterial).set_shader_parameter("luz", cor)
		(_mats[nome] as ShaderMaterial).set_shader_parameter("vento", vento)
	# o fogão puxa mais na hora do mate, do almoço e da janta
	var h: float = x.hora
	var fogao := maxf(maxf(1.0 - absf(h - 7.0) / 2.0, 1.0 - absf(h - 12.0) / 1.7), 1.0 - absf(h - 19.5) / 3.0)
	material("fogo").set_shader_parameter("cozinha", lerpf(.5, 1.0, clampf(fogao * 1.5, 0.0, 1.0)))

# ---------------------------------------------------------------- o que voa no ar
func _montar_ar() -> void:
	if ar != null:
		ar.free()
		ar = null
	_ar_chave = []
	var total := 0
	for k in AR:
		total += int(AR[k][nivel])
	if total == 0:
		return
	var mm := multimalha(total)
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var i := 0
	var classe := 0
	for k in ["po", "folha", "paina", "vagalume"]:
		var n: int = AR[k][nivel]
		if k == "vagalume":
			_vaga0 = i
		for j in n:
			var tam: float = [r.randf_range(.11, .23), r.randf_range(.26, .42), r.randf_range(.24, .36), .5][classe]
			var fig: int = [BRILHO, FOLHA + j % 4, PAINA, BRILHO][classe]
			var fixo := Vector3.ZERO
			var preso := 0.0
			if k == "folha" and j % 3 == 0:
				var l: Array = jogo.mapa.leafSpots[(j / 3) % jogo.mapa.leafSpots.size()]
				fixo = Vector3(l[0], 0, float(l[1]) + .3)
				preso = 1.0
			mm.set_instance_transform(i, Transform3D(Vector3(r.randf(), r.randf(), r.randf()), Vector3(tam, r.randf(), r.randf_range(.8, 1.2)), Vector3.ZERO, fixo))
			mm.set_instance_color(i, [Color(1, 1, 1, .8), Color.WHITE, Color("#fbf6ea"), Color(.86, 1.0, .28)][classe])
			mm.set_instance_custom_data(i, Color(fig, classe, (j + .5) / n, preso))
			i += 1
		classe += 1
	ar = no_de(mm, "ar", MUNDO)
	ar.name = "NoAr"
	ar.visible = false
	add_child(ar)

func _pintar_folhas() -> void:
	var cs: Array = CORES_FOLHA[Calendario.estacao_idx(jogo.dia)]
	var ini: int = AR.po[nivel]
	for j in int(AR.folha[nivel]):
		ar.multimesh.set_instance_color(ini + j, Color(cs[j % cs.size()]))

func _no_ar(x: Dictionary) -> void:
	if ar == null:
		return
	var est := Calendario.estacao_idx(jogo.dia)
	var fora: bool = not x.dentro
	var dia: float = 1.0 - x.noite
	var seco := 0.0 if x.chuva else 1.0
	var mod: Node = graficos.modulos.get("atmosfera")
	var dourado: float = mod.ar.get("dourado", 0.0) if mod != null else 0.0
	if x.mina or jogo.cena.ativa and x.dentro:
		ar.visible = false
		return
	# x poeirinha, y folha, z paina, w vaga-lume
	var q := Vector4(dia * seco * lerpf(.55, 1.0, dourado), 0, 0, 0)
	var f := Vector4(lerpf(.55, 1.15, dourado) * dia, 1, lerpf(.35, .85, dia), 1)
	if fora:
		q.y = QUANTO_FOLHA[est] * (.55 if x.chuva else 1.0)
		q.z = QUANTO_PAINA[est] * dia * seco
		var quente: float = [1.0, .35, 0.0, .8][est]
		q.w = clampf((x.noite - .5) * 2.0, 0.0, 1.0) * quente * seco * lerpf(.5, 1.0, jogo._agua_perto())
	else:
		f.x = .5 * dia
	ar.visible = maxf(maxf(q.x, q.y), maxf(q.z, q.w)) > .01
	if not ar.visible:
		return
	if _ar_chave != [est]:
		_ar_chave = [est]
		_pintar_folhas()
	var m := material("ar")
	var hw: float = jogo._meia_largura()
	var hd: float = jogo._meia_altura() / sin(jogo.pitch)
	var centro := Vector3(jogo.alvo.x, jogo.jogador.position.y, jogo.alvo.z)
	var caixa := Vector3.ONE * lado_da_caixa(jogo, 2.0)
	caixa.y = 3.2
	if not fora:
		var s: Dictionary = jogo.interiores.sala()
		var o: Vector2 = jogo.interiores.origem()
		centro = Vector3(o.x + s.w / 2.0, 0, o.y + s.d / 2.0)
		caixa = Vector3(s.w, 2.2, s.d)
		q.x *= clampf(s.w * s.d / 90.0, .2, 1.0)
	m.set_shader_parameter("tempo", tempo)
	m.set_shader_parameter("levou", _levou)
	m.set_shader_parameter("centro", centro)
	m.set_shader_parameter("caixa", caixa)
	m.set_shader_parameter("quanto", q)
	m.set_shader_parameter("forca", f)
	m.set_shader_parameter("raio", hw)
	m.set_shader_parameter("abrigo", 0.0 if fora else 1.0)
	m.set_shader_parameter("rumo_sol", Vector2(jogo.sol.direcao.x, jogo.sol.direcao.z).normalized())
	m.set_shader_parameter("cor_po", Vector3(1.0, lerpf(.95, .80, dourado), lerpf(.82, .46, dourado)))
	if q.w > .01:
		_vagalumes(centro, hw, hd)

## Lado da caixa que dá a volta em torno da câmera: o que ela vê do chão mais a folga, em degraus de 4 m para o
## zoom não sacudir tudo.
static func lado_da_caixa(j: Node, folga: float) -> float:
	var hw: float = j._meia_largura()
	var hd: float = j._meia_altura() / sin(j.pitch)
	return ceilf((maxf(hw * j.CY + hd * j.SY, hd * j.CY + hw * j.SY) + folga) / 2.0) * 4.0

## Um vaga-lume por quadro confere se ficou para trás; quem ficou procura outro capim (ou beira d'água) à vista.
func _vagalumes(centro: Vector3, hw: float, hd: float) -> void:
	var n: int = AR.vagalume[nivel]
	if _lugar_vaga.size() != n or _vaga_onde != _onde:
		_vaga_onde = _onde
		_lugar_vaga.resize(n)
		_lugar_vaga.fill(Vector3.INF)
	for vez in 2:
		_mira_vaga = (_mira_vaga + 1) % n
		var p: Vector3 = _lugar_vaga[_mira_vaga]
		if p != Vector3.INF and absf(p.x - centro.x) < hw + hd and absf(p.z - centro.z) < hw + hd:
			continue
		for t in 4:
			var x := centro.x + _rng.randf_range(-hw, hw)
			var z := centro.z + _rng.randf_range(-hd, hd)
			var tipo: String = chao_em(x, z).tipo
			if tipo == "agua" and chao_em(x + 2.5, z).tipo == "agua" and chao_em(x - 2.5, z).tipo == "agua" and chao_em(x, z - 2.5).tipo == "agua":
				continue   # no meio da lagoa não
			if tipo in ["grama", "lavoura", "agua"] and (jogo.celula(x, z) != 1 or t == 3):
				p = Vector3(x, jogo.altura_chao(x, z) + _rng.randf_range(.5, 1.3), z)
				_lugar_vaga[_mira_vaga] = p
				var i := _vaga0 + _mira_vaga
				ar.multimesh.set_instance_transform(i, Transform3D(Vector3.ONE * .5, Vector3(_rng.randf_range(.42, .62), _rng.randf(), _rng.randf_range(.8, 1.2)), Vector3.ZERO, p))
				break
var _lugar_vaga: Array = []
var _vaga_onde := ""
