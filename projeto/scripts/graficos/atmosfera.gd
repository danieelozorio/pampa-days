extends Node
## Atmosfera: a luz que se espalha no ar entre a câmera e o que ela vê.
##
## 1. MODELO (ar_em): Rayleigh (moléculas, o azul espalha seis vezes mais que o vermelho) e Mie (gotas e poeira,
##    todas as cores por igual e quase tudo para a frente). A altura do sol diz quanto ar a luz atravessa
##    (Kasten-Young): baixo, o azul fica pelo caminho e sobra o laranja. A "turbidez" diz quantas gotas há no ar:
##    pouca ao meio-dia, muita na neblina, na bruma do fim da tarde e na chuva.
## 2. DISTÂNCIA (env.fog, em profundidade; serve nos dois renderizadores): o que está longe esmaece para a cor do ar.
##    A câmera ortogonal fica a 40 m e vê uma faixa de poucos metros de profundidade, então a conta é feita nessa
##    faixa: começa depois do alvo (e depois do Juca) e chega ao valor cheio no alto da tela, como se ali houvesse
##    LONGE metros de ar. Acompanha zoom, cenas e cavalo.
## 3. VÉU (veu_ar.gdshader): neblina baixa da manhã, em fiapos, mais grossa perto da água, depois de chuva e em dia
##    de geada; e a bruma dourada do lado do sol quando ele está baixo. Abre em volta do Juca.
##
## fog_sun_scatter fica em zero de propósito: o motor só acende esse halo quando a câmera olha para o sol, e a nossa
## olha sempre para baixo (com o sol daqui ele estouraria). O halo do sol é o do véu. fog_aerial_perspective também:
## ele lê o reflexo do céu, que só existe em alguns presets.
##
## Opção "volumetrica": 0 desligada (sem névoa nem véu), 1 distância e uma folha de véu, 2 duas folhas, 3 três.
## Salas e mina não têm névoa.

const RAYLEIGH := Vector3(5.8e-6, 13.5e-6, 33.1e-6)   # espalhamento por metro ao nível do mar (R, G, B)
const MIE := 2.1e-5
const ALTO_RAYLEIGH := 8000.0   # espessura da camada, em metros
const ALTO_MIE := 1200.0
const LONGE := 3000.0           # metros de ar que o alto da tela representa no zoom normal
const PROF_NORMAL := 6.8        # metros de profundidade do centro ao alto da tela nesse zoom
const ALTURAS := [.35, .85, 1.5]
const ALCANCE_AGUA := 9.0
const NEBLINA_EST := [.45, .8, 1.0, .65]   # verão, outono, inverno, primavera
const SEM_NEVOA := 1.0e5

var jogo: Node
var graficos: Node
var nivel := 0
var completo := false
var ar := {}                  # último resultado de ar_em (quem precisar pode ler)
var veu: MeshInstance3D
var _mat: ShaderMaterial
var _folhas := 0
var _onde := ""               # lugar do mapa de água atual
var _chave := []

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g

func aplicar(cfg: Dictionary, fp: bool) -> void:
	nivel = int(cfg.get("volumetrica", 0))
	completo = fp
	var env: Environment = jogo.amb.environment
	# ligar e desligar troca a variante de todos os shaders: só aqui. Nas salas a densidade é que zera.
	env.fog_enabled = nivel > 0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.0
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_aerial_perspective = 0.0
	env.fog_height_density = 0.0
	env.fog_sky_affect = 0.0
	env.fog_density = 0.0
	if nivel == 0:
		if veu != null:
			veu.queue_free()
			veu = null
			_mat = null
		_folhas = 0
		_onde = ""
		return
	_montar_veu()
	atualizar(0.0)

# ---------------------------------------------------------------- modelo
static func _exp3(v: Vector3) -> Vector3:
	return Vector3(exp(v.x), exp(v.y), exp(v.z))

static func _lum(v: Vector3) -> float:
	return v.dot(Vector3(.2126, .7152, .0722))

static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)

static func _cor(v: Vector3) -> Color:
	var m := maxf(1.0, maxf(v.x, maxf(v.y, v.z)))
	return Color(v.x / m, v.y / m, v.z / m).linear_to_srgb()

## Altura do sol em graus na hora da tabela do sol.gd (6h nasce, 19h se põe). A luz do jogo nunca desce de 20°
## por causa das sombras; a cor do ar usa o sol de verdade, que encosta no horizonte.
static func altura_sol(h: float) -> float:
	return 68.0 * sin((h - 6.0) / 13.0 * PI) if h > 5.0 and h < 20.0 else -14.0

## Quantas "atmosferas" a luz atravessa: 1 com o sol a pino, perto de 38 no horizonte.
static func massa_de_ar(elev: float) -> float:
	var e := maxf(elev, 0.0)
	return 1.0 / (sin(deg_to_rad(e)) + .50572 * pow(e + 6.07995, -1.6364))

## O que sobra da luz do sol (R, G, B) depois do ar. O azul some primeiro.
static func luz_que_chega(elev: float, turbidez: float) -> Vector3:
	var m := massa_de_ar(elev)
	var tau := RAYLEIGH * ALTO_RAYLEIGH + Vector3.ONE * MIE * ALTO_MIE * minf(turbidez, 3.0)
	return _exp3(-tau * m)

## Curva de 0 a 1 que sobe de a até b e desce de c até d.
static func _janela(h: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, h) * (1.0 - smoothstep(c, d, h))

## O ar numa hora da tabela. `umidade` (0 a 1) é a força da neblina do dia; `ceu` é o horizonte do sol.gd, que dá
## o brilho: a física dá o tom e o céu pintado dá a claridade, para o ar combinar com o resto da cena.
static func ar_em(h: float, noite: float, chuva: bool, umidade: float, ceu: Color) -> Dictionary:
	var elev := altura_sol(h)
	var neblina := _janela(h, 4.9, 5.9, 6.8, 8.7) * umidade
	var dourado := _janela(h, 15.8, 17.8, 18.7, 19.4)
	if chuva:
		neblina *= .5
		dourado = 0.0
	var turbidez := 1.0 + 5.0 * neblina + 2.6 * dourado + 1.6 * noite + (4.5 if chuva else 0.0)
	var mie := Vector3.ONE * MIE * turbidez
	var total := RAYLEIGH + mie
	# espalhamento simples do sol mais o céu inteiro (que é azul pelo próprio Rayleigh)
	var t := luz_que_chega(elev, turbidez) if elev > 0.0 else Vector3.ZERO
	var ceu_azul := Vector3(.42, .62, 1.0) * lerpf(.35, .12, dourado)
	var fonte := (RAYLEIGH * .75 + mie) * t + total * ceu_azul
	var tom := Vector3(fonte.x / total.x, fonte.y / total.y, fonte.z / total.z)
	var h_lin := _linear(ceu)
	tom *= _lum(h_lin) / maxf(_lum(tom), 1.0e-5)
	var cor := h_lin.lerp(tom, lerpf(.55, .9, dourado) * (1.0 - noite))
	cor = cor.lerp(Vector3(.045, .075, .17), noite * .6)
	if chuva:
		cor = cor.lerp(Vector3.ONE * _lum(cor) * .72, .7)
	# halo: a cor do sol depois do ar, sem escurecer
	var halo := t.lerp(Vector3.ONE * _lum(t), .25)
	halo /= maxf(maxf(halo.x, maxf(halo.y, halo.z)), 1.0e-4)
	return {
		"cor": _cor(cor), "halo": _cor(halo), "extincao": _lum(total),
		"neblina": neblina, "dourado": maxf(dourado, .55 * _janela(h, 6.0, 6.6, 7.4, 9.0) * (0.0 if chuva else 1.0)),
	}

## Força da neblina de hoje: estação, chuva de ontem, geada e um pouco de sorte do dia (a mesma até anoitecer).
static func umidade_do_dia(dia: int, choveu_ontem: bool, geada: float, chuva: bool) -> float:
	var u: float = NEBLINA_EST[Calendario.estacao_idx(dia)]
	u *= .8 + .4 * fposmod(sin(dia * 12.9898) * 43758.5453, 1.0)
	u = maxf(u, .75 + .25 * geada) if geada > 0.0 else u
	return clampf(u + (.3 if choveu_ontem or chuva else 0.0), 0.0, 1.0)

# ---------------------------------------------------------------- todo quadro
func atualizar(_dt: float) -> void:
	if nivel == 0 or jogo.sol == null or jogo.sol.env == null:
		return
	var env: Environment = jogo.amb.environment
	var x: Dictionary = graficos.contexto()
	if x.dentro or x.mina:
		env.fog_density = 0.0
		env.fog_depth_begin = SEM_NEVOA
		env.fog_depth_end = SEM_NEVOA + 1.0
		veu.visible = false
		return
	var chave := [snappedf(jogo.clock_m, .25), jogo.dia, x.chuva, x.lugar, jogo.geada, jogo.choveu_ontem]
	if chave != _chave or ar.is_empty():
		_chave = chave
		ar = ar_em(jogo.sol.hora_padrao(x.hora), x.noite, x.chuva,
			umidade_do_dia(jogo.dia, jogo.choveu_ontem, jogo.geada, x.chuva), jogo.sol.ceu.sky_horizon_color)
	env.fog_light_color = ar.cor
	# distância: do alvo da câmera ao alto da tela
	var prof: float = jogo._meia_altura() / tan(jogo.pitch)
	var dist: float = jogo.DIST * jogo.dist_montado
	var olhar := Vector3(-jogo.SY * cos(jogo.pitch), -sin(jogo.pitch), -jogo.CY * cos(jogo.pitch))
	var juca: Vector3 = jogo.jogador.global_position
	var alem := maxf(0.0, (juca - jogo.alvo).dot(olhar))   # câmera presa na beirada: o Juca sobe na tela
	var comeco := dist + maxf(prof * .3, alem + 1.0)
	env.fog_depth_begin = comeco
	env.fog_depth_end = maxf(dist + prof * 1.5, comeco + prof * .6)
	env.fog_density = 1.0 - exp(-ar.extincao * LONGE * clampf(prof / PROF_NORMAL, .3, 1.5))
	_veu(x, juca, env.fog_enabled)

func _veu(x: Dictionary, juca: Vector3, ligado: bool) -> void:
	# no linear do Forward+ a mesma cobertura clareia mais
	var k := (.46 if completo else 1.0) / _folhas
	if _folhas == 1:
		k *= .72   # numa folha só os fiapos não se misturam e os cheios pesam demais
	var neb: float = ar.neblina * .66 * k
	var halo: float = ar.dourado * .34 * k
	veu.visible = ligado and neb + halo > .004   # o desenho do mapa desliga a névoa: o véu vai junto
	if not veu.visible:
		return
	if _onde != _lugar_atual(x.lugar):
		_mapa_agua(x.lugar)
	var hw: float = jogo._meia_largura()
	var hd: float = jogo._meia_altura() / sin(jogo.pitch)
	var r := sqrt(hw * hw + hd * hd) + 3.0   # a câmera é girada: o quadrado cobre a tela em qualquer ângulo
	veu.scale = Vector3(r, 1.0, r)
	veu.global_position = Vector3(jogo.alvo.x, juca.y, jogo.alvo.z)
	var s: Vector3 = jogo.sol.direcao
	_mat.set_shader_parameter("rumo_sol", Vector2(s.x, s.z).normalized())
	_mat.set_shader_parameter("centro", Vector2(jogo.alvo.x, jogo.alvo.z))
	_mat.set_shader_parameter("raio", hw)
	_mat.set_shader_parameter("juca", juca)
	_mat.set_shader_parameter("tempo", fmod(jogo.tm, 20000.0))
	_mat.set_shader_parameter("neblina", neb)
	_mat.set_shader_parameter("halo", halo)
	_mat.set_shader_parameter("cor_neblina", (ar.cor as Color).lerp(Color.WHITE, .35 * (1.0 - x.noite)).lerp(ar.halo, .22 * ar.dourado))
	_mat.set_shader_parameter("cor_halo", ar.halo)

# ---------------------------------------------------------------- véu
func _montar_veu() -> void:
	if veu == null:
		veu = MeshInstance3D.new()
		veu.name = "VeuDeAr"
		veu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veu.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		veu.visible = false
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://assets/shaders/veu_ar.gdshader")
		_mat.render_priority = 4   # por cima da água e das sombras de contato
		_mat.set_shader_parameter("ruido", load("res://assets/texturas/terreno_ruido.png"))
		add_child(veu)
	if _folhas == nivel:
		return
	_folhas = nivel
	var v := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in _folhas:   # de baixo para cima, para a mistura sair na ordem certa
		var y: float = .7 if _folhas == 1 else ALTURAS[i]
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(Vector3(c.x, y, c.y))
			uv2.append(Vector2(i, 0))
		for k in [0, 1, 2, 0, 2, 3]:
			idx.append(i * 4 + k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	am.surface_set_material(0, _mat)
	veu.mesh = am

func _lugar_atual(lugar: String) -> String:
	return "%s:%d" % [lugar, jogo.MH if lugar == "" else 0]   # o sítio cresce com o Campo do Sul

## Mapa de "perto da água": um ponto por metro, 1 na água e 0 a ALCANCE_AGUA metros. Feito uma vez por lugar.
func _mapa_agua(lugar: String) -> void:
	_onde = _lugar_atual(lugar)
	var o := Vector2.ZERO
	var w: int = jogo.MW
	var h: int = jogo.MH
	if lugar != "":
		o = jogo.lugares.origem
		w = jogo.lugares.W
		h = jogo.lugares.H
	var d := PackedFloat32Array()
	d.resize(w * h)
	d.fill(99.0)
	if lugar == "":
		for j in h:
			for i in w:
				if jogo.celula(i + .5, j + .5) == 2:
					d[j * w + i] = 0.0
	else:
		for r in jogo.lugares._aguas_mundo.get(lugar, []):
			for j in range(maxi(0, floori(r[1] - o.y)), mini(h, ceili(r[3] - o.y))):
				for i in range(maxi(0, floori(r[0] - o.x)), mini(w, ceili(r[2] - o.x))):
					d[j * w + i] = 0.0
	# distância em duas passadas (chanfro)
	for j in h:
		for i in w:
			var k := j * w + i
			if i > 0: d[k] = minf(d[k], d[k - 1] + 1.0)
			if j > 0:
				d[k] = minf(d[k], d[k - w] + 1.0)
				if i > 0: d[k] = minf(d[k], d[k - w - 1] + 1.41)
				if i < w - 1: d[k] = minf(d[k], d[k - w + 1] + 1.41)
	var b := PackedByteArray()
	b.resize(w * h)
	for j in range(h - 1, -1, -1):
		for i in range(w - 1, -1, -1):
			var k := j * w + i
			if i < w - 1: d[k] = minf(d[k], d[k + 1] + 1.0)
			if j < h - 1:
				d[k] = minf(d[k], d[k + w] + 1.0)
				if i < w - 1: d[k] = minf(d[k], d[k + w + 1] + 1.41)
				if i > 0: d[k] = minf(d[k], d[k + w - 1] + 1.41)
			b[k] = int(255.0 * (1.0 - smoothstep(0.0, ALCANCE_AGUA, d[k])))
	_mat.set_shader_parameter("umido", ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_R8, b)))
	_mat.set_shader_parameter("umido_area", Vector4(o.x, o.y, w, h))
