extends Node
## Direção dos gráficos: presets, opções uma a uma, preferências salvas e os módulos de cada efeito.
##
## Cada efeito mora no seu próprio arquivo em scripts/graficos/ (MODULOS) e segue o mesmo contrato:
##   iniciar(jogo, graficos)   uma vez, com a cena pronta
##   aplicar(cfg, completo)    quando muda um preset ou uma opção (cfg é o dicionário `cfg`)
##   atualizar(dt)             todo quadro, depois do sol.gd ter posto a luz da hora
## `completo` é verdadeiro no Forward+ (Windows/Linux) e falso no Compatibility (navegador).
## Quem precisa saber onde o Juca está usa contexto(): hora, noite, chuva, dentro, lugar.
##
## A escolha fica em user://graficos.cfg (no navegador, IndexedDB). Sem escolha salva, o jogo mede os
## primeiros segundos: abaixo de 40 quadros por segundo desce um preset, avisa e mede de novo. Depois
## continua medindo em janelas de 6 s: se cair abaixo de 25 (casa nova, muitos bichos), desce também.

const ARQ := "user://graficos.cfg"
const FPS_MIN := 40.0
const FPS_RUIM := 25.0   # durante o jogo, depois da primeira medição
const JANELA := 6.0

const ORDEM := ["muito_baixo", "baixo", "medio", "alto", "ultra", "cinema"]
const NOMES := {"muito_baixo": "Muito baixo", "baixo": "Baixo", "medio": "Médio", "alto": "Alto",
	"ultra": "Ultra", "cinema": "Cinematográfico", "personalizado": "Personalizado"}
## Valor de cada opção nos seis presets, na ordem de ORDEM.
const TABELA := {
	"escala":      [0.6, 0.75, 1.0, 1.0, 1.0, 1.0],
	"upscaling":   [1, 1, 0, 0, 0, 0],
	"aa":          [0, 1, 3, 4, 4, 4],
	"texturas":    [0, 1, 2, 2, 2, 2],
	"sombras":     [1, 1, 2, 3, 4, 4],
	"agua":        [0, 1, 2, 2, 3, 3],
	"reflexos":    [0, 0, 1, 2, 3, 3],
	"vegetacao":   [0, 0, 1, 2, 3, 3],
	"distancia":   [0, 0, 1, 2, 3, 3],
	"volumetrica": [0, 0, 1, 2, 3, 3],
	"oclusao":     [0, 0, 1, 2, 3, 3],
	"foco":        [0, 0, 0, 0, 1, 2],
	"movimento":   [0, 0, 0, 0, 1, 2],
	"bloom":       [0, 0, 1, 2, 2, 2],
	"particulas":  [0, 1, 1, 2, 3, 3],
}
const NIVEIS := ["Desligado", "Baixo", "Médio", "Alto"]
## O menu (graficos_menu.gd) sai desta lista: [chave, nome, valores, rótulos, só no Forward+].
const OPCOES := [
	["resolucao", "Resolução", ["", "1280x720", "1600x900", "1920x1080", "2560x1440", "cheia"], ["Janela atual", "1280 × 720", "1600 × 900", "1920 × 1080", "2560 × 1440", "Tela cheia"], false],
	["escala", "Escala de renderização", [0.5, 0.6, 0.75, 0.85, 1.0], ["50%", "60%", "75%", "85%", "100%"], false],
	["upscaling", "Upscaling", [0, 1, 2], ["Bilinear", "FSR 1", "FSR 2"], true],
	["aa", "Anti-aliasing", [0, 1, 2, 3, 4, 5], ["Desligado", "FXAA", "SMAA", "MSAA 2x", "MSAA 4x", "TAA"], false],
	["texturas", "Texturas", [0, 1, 2], ["Baixa", "Média", "Alta"], false],
	["sombras", "Sombras", [0, 1, 2, 3, 4], ["Desligadas", "Baixa", "Média", "Alta", "Ultra"], false],
	["agua", "Água", [0, 1, 2, 3], ["Simples", "Baixa", "Média", "Alta"], false],
	["reflexos", "Reflexos", [0, 1, 2, 3], NIVEIS, false],
	["vegetacao", "Vegetação", [0, 1, 2, 3], ["Rala", "Normal", "Densa", "Muito densa"], false],
	["distancia", "Distância de renderização", [0, 1, 2, 3], ["Curta", "Média", "Longa", "Máxima"], false],
	["volumetrica", "Iluminação volumétrica", [0, 1, 2, 3], NIVEIS, false],
	["oclusao", "Oclusão de ambiente", [0, 1, 2, 3], NIVEIS, false],
	["foco", "Profundidade de campo", [0, 1, 2], ["Desligada", "Suave", "Cinema"], false],
	["movimento", "Desfoque de movimento", [0, 1, 2], ["Desligado", "Suave", "Forte"], false],
	["bloom", "Bloom", [0, 1, 2], ["Desligado", "Suave", "Completo"], false],
	["particulas", "Partículas", [0, 1, 2, 3], ["Mínimas", "Poucas", "Normais", "Muitas"], false],
	["vsync", "V-Sync", [0, 1], ["Desligado", "Ligado"], false],
	["fps", "Limite de FPS", [0, 30, 60, 120, 144], ["Sem limite", "30", "60", "120", "144"], false],
]
## Não fazem parte dos presets: trocar de preset não mexe nelas nem vira "Personalizado".
const DA_TELA := {"resolucao": "", "vsync": 1, "fps": 0}

## Um arquivo por efeito; a ordem é a de aplicação. Arquivo que não existe é ignorado.
const MODULOS := ["ruido", "relevo", "micro", "rugosidade", "modelos", "vegetacao", "ceu", "luzes", "sombras", "oclusao",
	"atmosfera", "reflexos", "agua", "particulas", "volumetrica", "foco", "movimento", "cor"]

var modo := "alto"
var cfg := {}
var modulos := {}
var escolhido := false
var _t := 0.0
var _quadros := 0
var _medindo := true
var _primeira := true
var jogo: Node

func iniciar(j: Node) -> void:
	jogo = j
	if j.mundo != null:
		sombras_sitio(j.mundo)
	for nome in MODULOS:
		var arq := "res://scripts/graficos/%s.gd" % nome
		if ResourceLoader.exists(arq):
			var n: Node = load(arq).new()
			n.name = String(nome).capitalize()
			add_child(n)
			modulos[nome] = n
			n.iniciar(j, self)
	cfg = DA_TELA.duplicate()
	var c := ConfigFile.new()
	if c.load(ARQ) == OK:
		modo = _nome_novo(String(c.get_value("graficos", "modo", "alto")))
		cfg.merge(_do_preset(modo if ORDEM.has(modo) else "alto"), true)
		for o in OPCOES:
			if (modo == "personalizado" or DA_TELA.has(o[0])) and c.has_section_key("opcoes", o[0]):
				var v = c.get_value("opcoes", o[0])
				if (o[2] as Array).has(v):
					cfg[o[0]] = v
		escolhido = c.has_section_key("graficos", "modo")
		_medindo = not escolhido
	else:
		modo = "alto" if completo() else "medio"
		cfg.merge(_do_preset(modo), true)
	_aplicar_tudo()

## Forward+ (Windows/Linux) tem todos os efeitos; o Compatibility (navegador) usa as versões leves.
func completo() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

## Nomes de antes dos presets: "leve" continua valendo.
static func _nome_novo(m: String) -> String:
	if m == "leve":
		return "baixo"
	return m if NOMES.has(m) else "alto"

func _do_preset(m: String) -> Dictionary:
	var r := {}
	for k in TABELA:
		r[k] = TABELA[k][ORDEM.find(m)]
	return r

## Aplica um preset sem gravar a escolha (medição automática, capturas).
func aplicar(m: String) -> void:
	modo = _nome_novo(m)
	if ORDEM.has(modo):
		cfg.merge(_do_preset(modo), true)
	_aplicar_tudo()

## Escolha do jogador (menus): fica salva e desliga a medição automática.
func escolher(m: String) -> void:
	escolhido = true
	_medindo = false
	aplicar(m)
	_gravar()

## Uma opção só. As da tela não mudam o preset; as outras viram "Personalizado".
func escolher_opcao(chave: String, valor: Variant) -> void:
	cfg[chave] = valor
	if not DA_TELA.has(chave):
		modo = "personalizado"
		escolhido = true
		_medindo = false
	_aplicar_tudo()
	_gravar()

func _gravar() -> void:
	if DisplayServer.get_name() == "headless" and not has_meta("gravar"):
		return   # os testes não mexem nas preferências de quem joga
	var c := ConfigFile.new()
	if escolhido:
		c.set_value("graficos", "modo", modo)
	for k in cfg:
		c.set_value("opcoes", k, cfg[k])
	c.save(ARQ)

## FXAA, SMAA e TAA só existem no Forward+.
func existe(chave: String, valor: Variant) -> bool:
	return completo() or chave != "aa" or not (int(valor) in [1, 2, 5])

## Metade do capim (também nos lugares de fora): só na vegetação rala.
func capim_ralo() -> bool:
	return int(cfg.get("vegetacao", 1)) == 0

## Onde o Juca está agora, para os efeitos se ajustarem.
func contexto() -> Dictionary:
	return {
		"hora": fmod(jogo.clock_m / 60.0, 24.0),
		"noite": jogo.sol.noite if jogo.sol != null else 0.0,
		"chuva": jogo.chuva,
		"dentro": jogo.interiores != null and jogo.interiores.dentro != "",
		"mina": jogo.sol != null and jogo.sol.subterraneo,
		"lugar": jogo.lugares.ativo if jogo.lugares != null else "",
	}

func _aplicar_tudo() -> void:
	_tela()
	_imagem()
	_capim(capim_ralo())
	for nome in modulos:
		modulos[nome].aplicar(cfg, completo())

## Chamado por main._luz_do_dia, depois do sol.gd.
func atualizar(dt: float) -> void:
	for nome in modulos:
		modulos[nome].atualizar(dt)

var _pos: ColorRect
var _usos := {}

## Material do acabamento de tela cheia (pos.gdshader), dividido por foco, movimento, volumetrica e cor.
func tela() -> ShaderMaterial:
	if _pos == null:
		var cl := CanvasLayer.new()
		cl.name = "Acabamento"
		cl.layer = 0   # 3D < esta camada < HUD (camada 1)
		_pos = ColorRect.new()
		_pos.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pos.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/pos.gdshader")
		_pos.material = m
		_pos.visible = false
		cl.add_child(_pos)
		add_child(cl)
	return _pos.material as ShaderMaterial

## Cada módulo diz se está usando o acabamento; sem ninguém, a tela cheia não é desenhada (custo zero).
func usar_tela(quem: String, usa: bool) -> void:
	_usos[quem] = usa
	tela()
	_pos.visible = _usos.values().has(true)

func _tela() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = int(cfg.fps)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if int(cfg.vsync) == 1 else DisplayServer.VSYNC_DISABLED)
	if OS.has_feature("web"):
		return   # no navegador o tamanho é o da página
	var r := String(cfg.resolucao)
	var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if r == "cheia":
		if not cheia:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif r != "":
		if cheia:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var p := r.split("x")
		var alvo := Vector2i(int(p[0]), int(p[1]))
		if DisplayServer.window_get_size() != alvo:
			DisplayServer.window_set_size(alvo)

func _imagem() -> void:
	var vp := get_viewport()
	var c := completo()
	var esc := float(cfg.escala)
	var aa := int(cfg.aa)
	vp.scaling_3d_scale = esc
	var up := int(cfg.upscaling) if c else 0
	vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2][up]
	vp.msaa_3d = Viewport.MSAA_4X if aa == 4 else (Viewport.MSAA_2X if aa == 3 else Viewport.MSAA_DISABLED)
	if c:
		vp.use_taa = aa == 5 and up != 2   # o FSR 2 já traz o seu próprio
		vp.screen_space_aa = {1: Viewport.SCREEN_SPACE_AA_FXAA, 2: Viewport.SCREEN_SPACE_AA_SMAA}.get(aa, Viewport.SCREEN_SPACE_AA_DISABLED)
	var tex := int(cfg.texturas)
	var nit := get_node_or_null("/root/Nitidez")
	if nit:
		nit.ligar(tex >= 2)
	vp.texture_mipmap_bias = [1.0, 0.0, 0.0][tex]
	vp.mesh_lod_threshold = [6.0, 4.0, 3.0, 1.5][int(cfg.distancia)]

## Metade do capim e das flores quando a vegetação é rala.
func _capim(ralo: bool) -> void:
	if jogo == null or jogo.mundo == null:
		return
	var veg: Node = jogo.mundo.find_child("Vegetacao", true, false)
	if veg == null:
		return
	for n in veg.get_children():
		if n is InstanciasFixas:
			(n as InstanciasFixas).rarear(ralo)
	if jogo.lugares != null:
		jogo.lugares.rarear(ralo)

var _capim_mat: ShaderMaterial

func _process(dt: float) -> void:
	_pisar_capim()
	if not _medindo or escolhido or modo == ORDEM[0]:
		return
	if dt > 0.5:
		# aba escondida, carregando uma sala ou o jogo parado: recomeça a janela
		_t = 0.0 if _primeira else 3.0
		_quadros = 0
		return
	_t += dt
	if _t < 3.0:          # carregando e esquentando: não conta
		return
	_quadros += 1
	if _t >= 3.0 + (5.0 if _primeira else JANELA):
		var fps := _quadros / (_t - 3.0)
		var limite := FPS_MIN if _primeira else FPS_RUIM
		_primeira = false
		_t = 3.0
		_quadros = 0
		if fps < limite and ORDEM.find(modo) > 0:
			aplicar(ORDEM[ORDEM.find(modo) - 1])
			_primeira = true   # mede de novo com o preset menor
			_t = 0.0
			if jogo.hud != null:
				jogo.hud.aviso("Gráficos em %s para o jogo não travar. Dá para mudar no menu Jogo." % NOMES[modo])

## O capim se deita de leve em volta de quem passa: o Juca e os bichos mais perto dele (uma linha de uniform por
## quadro, sem custo por tufo). A cada 10 quadros refaz a lista dos cinco bichos.
const PES := 6
var _pes_de: Array = []
func _pisar_capim() -> void:
	if jogo == null or not ("pl" in jogo):
		return
	if _capim_mat == null:
		_capim_mat = load("res://assets/materiais/mat_capim_vento.tres") as ShaderMaterial
		if _capim_mat == null:
			return
	var pes: Array = []
	pes.resize(PES)
	pes.fill(Vector3.ZERO)
	if not capim_ralo():
		pes[0] = Vector3(jogo.pl.x, jogo.pl.z, 1.4)
		if Engine.get_process_frames() % 10 == 0:
			_pes_de = _bichos_perto(Vector2(jogo.pl.x, jogo.pl.z))
		for i in _pes_de.size():
			var n = _pes_de[i]
			if is_instance_valid(n) and (n as Node3D).is_inside_tree():
				var p: Vector3 = (n as Node3D).global_position
				pes[i + 1] = Vector3(p.x, p.z, 1.0)
	_capim_mat.set_shader_parameter("pes", pes)

## Bichos, cães e gente (listas de dicionários com o modelo em "o") a menos de 12 m, os mais perto primeiro.
func _bichos_perto(aqui: Vector2) -> Array:
	var todos: Array = jogo.animais.duplicate()
	if jogo.caes != null:
		todos.append_array(jogo.caes.caes)
	todos.append_array(jogo.lugares.gente if jogo.lugares != null and jogo.lugares.ativo != "" else jogo.npcs)
	var l: Array = []
	for a in todos:
		var o = a.get("o")
		if is_instance_valid(o) and (o as Node3D).is_visible_in_tree():
			var d := aqui.distance_squared_to(Vector2(o.global_position.x, o.global_position.z))
			if d < 144.0:
				l.append([d, o])
	l.sort_custom(func(x, y): return x[0] < y[0])
	return l.slice(0, PES - 1).map(func(x): return x[1])

## Sombra de contato: mancha escura e macia no chão sob quem anda, para não flutuar (um quadrilátero, sem custo de luz).
## A força, o tamanho e o lado são os mesmos para todas e mudam com o sol e com a opção Sombras (graficos/sombras.gd).
static var _mat_sombra: ShaderMaterial
static var _mat_predio: ShaderMaterial

static func sombra_contato(no: Node3D, raio: float, _forca := 0.5) -> void:
	var q := MeshInstance3D.new()
	q.name = "SombraContato"
	var pm := PlaneMesh.new()
	pm.size = Vector2(raio * 2.0, raio * 2.0)
	pm.material = _material_sombra()
	q.mesh = pm
	q.position = Vector3(0, 0.03, 0)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a mancha estica para o lado oposto ao sol: a caixa folgada não deixa sumir na beira da tela
	q.extra_cull_margin = raio
	no.add_child(q)

## Sombra de contato das árvores do sítio (um MultiMesh só, uma chamada de desenho). As das construções ficam em graficos/sombras.gd.
static func sombras_sitio(mundo: Node3D) -> void:
	var arv := mundo.get_node_or_null("Arvores")
	if arv != null:
		var vistos := {}
		var trans: Array = []
		for n in arv.get_children():
			if not ("dados" in n):
				continue
			var d: PackedFloat32Array = n.dados
			for i in range(0, d.size() - 11, 12):
				var chave := Vector2i(roundi(d[i + 3] * 4.0), roundi(d[i + 11] * 4.0))
				if vistos.has(chave):
					continue
				vistos[chave] = true
				var e := Vector3(d[i], d[i + 4], d[i + 8]).length()
				var r := 1.6 * maxf(e, 0.5)
				trans.append(Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Vector3(d[i + 3], 0.035, d[i + 11])))
		if not trans.is_empty():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var pm := PlaneMesh.new()
			pm.size = Vector2(2.0, 2.0)
			pm.material = _material_sombra()
			mm.mesh = pm
			mm.instance_count = trans.size()
			for k in trans.size():
				mm.set_instance_transform(k, trans[k])
			var mi := MultiMeshInstance3D.new()
			mi.name = "SombrasArvores"
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 20, 600))
			mundo.add_child(mi)

static func _material_sombra() -> ShaderMaterial:
	if _mat_sombra == null:
		_mat_sombra = ShaderMaterial.new()
		_mat_sombra.shader = load("res://assets/shaders/sombra_contato.gdshader")
	return _mat_sombra

## Halo dos prédios: o mesmo shader, retangular (peça de 2 x 2 m, com a escala dizendo o tamanho).
static func _material_predio() -> ShaderMaterial:
	if _mat_predio == null:
		_mat_predio = _material_sombra().duplicate()
		_mat_predio.set_shader_parameter("predio", true)
	return _mat_predio

func materiais_sombra() -> Array:
	return [_material_sombra(), _material_predio()]
