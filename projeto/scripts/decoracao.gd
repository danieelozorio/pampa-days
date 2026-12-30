extends Node3D
## Decoração: o jogador compra peças na caixa de remessa (aba Decoração), escolhe, coloca,
## gira e guarda de volta. Vale para a sala da casa e para o pátio do sítio.
## Modo decorar: tecla V ou botão Decorar no menu Jogo. Dentro dele: Q/Tab troca a peça,
## R gira, F coloca, T move, X guarda a peça mais perto, V ou Esc sai. A peça aparece meio transparente
## (verde: pode; vermelho: não pode) 1 m na frente do Juca.
## Os modelos são os móveis que o jogo já tem (KayKit e Kenney, ver interiores.gd) e algumas peças feitas no script.

const CATALOGO := {
	"tapete_grande": {"nome": "Tapete grande", "preco": 150, "onde": "casa", "kenney": "rugRectangle", "esc": Vector3(1.5, 1.0, 1.6), "tapete": true},
	"capacho": {"nome": "Capacho", "preco": 40, "onde": "ambos", "kenney": "rugDoormat", "esc": Vector3.ONE * 2.1, "tapete": true},
	"cadeira": {"nome": "Cadeira de madeira", "preco": 90, "onde": "casa", "kaykit": "chair_A_wood", "esc": Vector3.ONE * .6},
	"banquinho": {"nome": "Banquinho", "preco": 50, "onde": "casa", "kaykit": "chair_stool_wood", "esc": Vector3.ONE * .6},
	"poltrona": {"nome": "Poltrona", "preco": 280, "onde": "casa", "kaykit": "armchair_pillows", "esc": Vector3.ONE * .5},
	"mesinha": {"nome": "Mesinha", "preco": 200, "onde": "casa", "kaykit": "table_medium", "esc": Vector3(.75, .75, .55)},
	"estante": {"nome": "Estante pequena", "preco": 220, "onde": "casa", "kaykit": "shelf_A_small", "esc": Vector3.ONE * .6},
	"armario": {"nome": "Cômoda enfeitada", "preco": 320, "onde": "casa", "kaykit": "cabinet_medium_decorated", "esc": Vector3(.6, .5, .55)},
	"abajur": {"nome": "Abajur de pé", "preco": 130, "onde": "casa", "kaykit": "lamp_standing", "esc": Vector3.ONE * .6, "luz": true},
	"quadro": {"nome": "Quadro grande", "preco": 110, "onde": "casa", "kaykit": "pictureframe_medium", "esc": Vector3.ONE * .6, "y": 1.45, "parede": true},
	"retrato": {"nome": "Retrato", "preco": 60, "onde": "casa", "kaykit": "pictureframe_small_A", "esc": Vector3.ONE * .5, "y": 1.55, "parede": true},
	"vaso": {"nome": "Vaso de planta", "preco": 80, "onde": "ambos", "kenney": "pottedPlant", "esc": Vector3.ONE * 2.25},
	"planta": {"nome": "Planta pequena", "preco": 35, "onde": "ambos", "kenney": "plantSmall2", "esc": Vector3.ONE * 1.6},
	"banco": {"nome": "Banco de madeira", "preco": 120, "onde": "ambos", "kenney": "bench", "esc": Vector3.ONE * 2.25},
	"caixote": {"nome": "Caixote", "preco": 45, "onde": "ambos", "kenney": "cardboardBoxOpen", "esc": Vector3.ONE * 2.0},
	"barril": {"nome": "Barril", "preco": 70, "onde": "fora", "codigo": "barril"},
	"roda_carroca": {"nome": "Roda de carroça", "preco": 150, "onde": "fora", "codigo": "roda"},
	"lampiao": {"nome": "Poste com lampião", "preco": 180, "onde": "fora", "codigo": "lampiao"},
	"canteiro": {"nome": "Canteiro de flores", "preco": 100, "onde": "fora", "codigo": "canteiro"},
	# do Festival do Chimarrão e da ervateira (não se compram na caixa de remessa)
	"trofeu_bronze": {"nome": "Troféu de bronze do mate", "preco": 0, "onde": "ambos", "erv": "erv_trofeu_1", "esc": Vector3.ONE, "premio": true},
	"trofeu_prata": {"nome": "Troféu de prata do mate", "preco": 0, "onde": "ambos", "erv": "erv_trofeu_2", "esc": Vector3.ONE, "premio": true},
	"trofeu_ouro": {"nome": "Troféu de ouro do mate", "preco": 0, "onde": "ambos", "erv": "erv_trofeu_3", "esc": Vector3.ONE, "premio": true},
	"cuia_prata": {"nome": "Cuia de prata no pedestal", "preco": 0, "onde": "ambos", "codigo": "cuia_prata", "premio": true},
	"cuia_gigante": {"nome": "Cuia gigante de jardim", "preco": 900, "onde": "fora", "erv": "erv_cuia_festa", "esc": Vector3.ONE * .5, "premio": true},
	"barrica_erva": {"nome": "Saco de erva aberto", "preco": 160, "onde": "ambos", "erv": "erv_saco_aberto", "esc": Vector3.ONE, "premio": true},
	"pilao_antigo": {"nome": "Pilão antigo", "preco": 240, "onde": "ambos", "erv": "erv_pilao", "esc": Vector3.ONE * .85, "premio": true},
	"bandeira_mate": {"nome": "Banca do festival", "preco": 650, "onde": "fora", "erv": "erv_barraca_a", "esc": Vector3.ONE * .8, "premio": true},
}
const ORDEM := ["tapete_grande", "capacho", "cadeira", "banquinho", "poltrona", "mesinha", "estante", "armario", "abajur", "quadro", "retrato",
	"vaso", "planta", "banco", "caixote", "barril", "roda_carroca", "lampiao", "canteiro",
	"trofeu_bronze", "trofeu_prata", "trofeu_ouro", "cuia_prata", "cuia_gigante", "barrica_erva", "pilao_antigo", "bandeira_mate"]
const PASSO := .25          # a peça gruda numa grade de 25 cm
const DIST := 1.0           # distância da peça à frente do Juca
const MAX_POSTOS := 120     # teto de peças colocadas (cena leve no navegador)

var jogo: Node
var tem := {}               # id -> quantas guardadas na mochila de decoração
var postos: Array = []      # {id, lugar, x, z, giro, no}; x, z locais (na casa: dentro da sala; fora: mundo)
var ativo := false
var _sel := 0
var _giro := 0.0
var _fantasma: Node3D
var _fantasma_id := ""
var _fantasma_lugar := ""
var _no_fora: Node3D
var _painel: CanvasLayer
var _rotulo: Label
var _t := 0.0
var _mats := {}

func iniciar(j: Node) -> void:
	jogo = j
	_no_fora = Node3D.new()
	_no_fora.name = "Decoracao"
	jogo.mundo.add_child(_no_fora)

# ---------------------------------------------------------------- regras
func quantas(id: String) -> int:
	return int(tem.get(id, 0))

func comprar(id: String) -> String:
	if not CATALOGO.has(id):
		return ""
	var preco: int = CATALOGO[id].preco
	if jogo.pilas < preco:
		return "Faltam %d pilas." % (preco - jogo.pilas)
	jogo.pilas -= preco
	tem[id] = quantas(id) + 1
	jogo.hud.atualizar_barra()
	jogo.salvar()
	return "Comprou %s. Aperte V para decorar." % CATALOGO[id].nome.to_lower()

## Onde o Juca está para fins de decoração: "casa", "fora" ou "" (não dá para decorar aqui).
func lugar_atual() -> String:
	if jogo.interiores.dentro == "casa":
		return "casa"
	if jogo.interiores.dentro == "" and jogo.lugares.ativo == "":
		return "fora"
	return ""

func _serve(id: String, lugar: String) -> bool:
	var onde: String = CATALOGO[id].onde
	return onde == "ambos" or onde == lugar

## Peças que o jogador tem guardadas e servem aqui.
func _disponiveis(lugar: String) -> Array:
	var r: Array = []
	for id in ORDEM:
		if quantas(id) > 0 and _serve(id, lugar):
			r.append(id)
	return r

func dar_amostra() -> void:
	for id in CATALOGO:
		tem[id] = maxi(quantas(id), 2)

# ---------------------------------------------------------------- modo decorar
func alternar() -> void:
	if ativo:
		_sair()
		return
	var lugar := lugar_atual()
	if lugar == "":
		jogo.hud.aviso("Aqui não dá para decorar: só na casa e no pátio do sítio.")
		return
	ativo = true
	jogo.hud.fechar_ficha()   # a ficha da área ficaria por baixo da barra
	_sel = 0
	_giro = 0.0
	_montar_painel()
	_atualizar()
	jogo.hud.aviso("Decorar: Q troca a peça, R gira, F coloca, T move, X guarda, V sai.")

func _sair() -> void:
	ativo = false
	_apagar_fantasma()
	if _painel != null:
		_painel.queue_free()
		_painel = null
	jogo.salvar()

func _montar_painel() -> void:
	_painel = CanvasLayer.new()
	_painel.layer = 12
	add_child(_painel)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	centro.offset_top = -190
	centro.offset_bottom = -92
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.add_child(centro)
	var cx := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(.2, .12, .07, .92)
	st.border_color = Color("#e2b23c")
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 8; st.content_margin_bottom = 8
	cx.add_theme_stylebox_override("panel", st)
	centro.add_child(cx)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	cx.add_child(v)
	_rotulo = jogo.hud._lbl("", 16, true)
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_rotulo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	jogo.hud._botao(h, "◀", "Peça anterior", func(): _trocar(-1))
	jogo.hud._botao(h, "▶", "Próxima peça (Q)", func(): _trocar(1))
	jogo.hud._botao(h, "Girar", "Gira a peça (R)", func(): girar())
	jogo.hud._botao(h, "Colocar", "Põe a peça aqui (F)", func(): colocar())
	jogo.hud._botao(h, "Mover", "Pega a peça mais perto para pôr em outro lugar (T)", func(): mover())
	jogo.hud._botao(h, "Guardar", "Guarda a peça mais perto (X)", func(): guardar())
	jogo.hud._botao(h, "Pronto", "Sai do modo decorar (V)", func(): _sair())

func _trocar(d: int) -> void:
	var lista := _disponiveis(lugar_atual())
	if not lista.is_empty():
		_sel = posmod(_sel + d, lista.size())
	_atualizar()

func girar() -> void:
	_giro = fposmod(_giro + 45.0, 360.0)

func _atual() -> String:
	var lista := _disponiveis(lugar_atual())
	if lista.is_empty():
		return ""
	_sel = clampi(_sel, 0, lista.size() - 1)
	return lista[_sel]

func _atualizar() -> void:
	if _rotulo == null:
		return
	var id := _atual()
	if id == "":
		_rotulo.text = "Nenhuma peça guardada para %s. Compre na caixa de remessa (aba Decoração) ou guarde alguma com X." % ("a casa" if lugar_atual() == "casa" else "o pátio")
	else:
		_rotulo.text = "%s  (você tem %d)" % [CATALOGO[id].nome, quantas(id)]

func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	if ev.physical_keycode == KEY_V and (ativo or not (jogo.hud.painel_aberto or jogo.dormindo)):
		alternar()
		get_viewport().set_input_as_handled()
		return
	if not ativo:
		return
	var k: int = ev.physical_keycode
	if k == KEY_ESCAPE:
		_sair()
	elif k == KEY_Q or k == KEY_TAB:
		_trocar(1)
	elif k == KEY_R:
		girar()
	elif k == KEY_F:
		colocar()
	elif k == KEY_T:
		mover()
	elif k == KEY_X or k == KEY_BACKSPACE:
		guardar()
	else:
		return
	get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- posição da peça
## Ponto 1 m na frente do Juca, na grade (coordenadas do mundo).
func _ponto_mundo() -> Vector2:
	var m: Vector2i = jogo.mov.mira
	var p := Vector2(jogo.pl.x, jogo.pl.z) + Vector2(m) * DIST
	return Vector2(snappedf(p.x, PASSO), snappedf(p.y, PASSO))

## {x, z, giro, ok, erro} da peça id no lugar: já com o ajuste na parede (quadros).
func _alvo(id: String, lugar: String) -> Dictionary:
	var info: Dictionary = CATALOGO[id]
	var w := _ponto_mundo()
	var giro := _giro
	if lugar == "casa":
		var s: Dictionary = jogo.interiores.sala("casa")
		var o: Vector2 = jogo.interiores.origem("casa")
		var l := w - o
		if info.get("parede", false):
			# gruda na parede mais perto: fundo (z 0), esquerda (x 0) ou direita (x w)
			var c := [[l.y, Vector2(l.x, 0.0), 0.0], [l.x, Vector2(0.0, l.y), 90.0], [float(s.w) - l.x, Vector2(float(s.w), l.y), -90.0]]
			c.sort_custom(func(a, b): return a[0] < b[0])
			var melhor: Array = c[0]
			if melhor[0] > 1.3:
				return {"x": l.x, "z": l.y, "giro": giro, "ok": false, "erro": "Quadro só vai na parede."}
			l = melhor[1]
			giro = melhor[2]
			if _ocupado(id, lugar, l, true):
				return {"x": l.x, "z": l.y, "giro": giro, "ok": false, "erro": "Já tem um quadro aí."}
			return {"x": l.x, "z": l.y, "giro": giro, "ok": true, "erro": ""}
		var erro := ""
		if l.x < .25 or l.x > float(s.w) - .25 or l.y < .25 or l.y > float(s.d) - .55:
			erro = "Fora da sala."
		elif jogo.interiores.hit(w.x, w.y):
			erro = "Tem um móvel aí."
		elif _ocupado(id, lugar, l, false):
			erro = "Já tem uma peça aí."
		return {"x": l.x, "z": l.y, "giro": giro, "ok": erro == "", "erro": erro}
	var e2 := ""
	if not jogo.lavoura_em(w.x, w.y).is_empty():
		e2 = "Na lavoura não."
	elif not jogo._livre(w.x, w.y):
		e2 = "Não cabe aí."
	elif _ocupado(id, lugar, w, false):
		e2 = "Já tem uma peça aí."
	return {"x": w.x, "z": w.y, "giro": giro, "ok": e2 == "", "erro": e2}

func _ocupado(id: String, lugar: String, p: Vector2, parede: bool) -> bool:
	var tapete: bool = CATALOGO[id].get("tapete", false)
	for q in postos:
		if q.lugar != lugar:
			continue
		var outro: Dictionary = CATALOGO[q.id]
		# tapete fica debaixo de móvel; só não pode haver dois tapetes no mesmo lugar
		if tapete != outro.get("tapete", false):
			continue
		if parede != outro.get("parede", false):
			continue
		if Vector2(q.x, q.z).distance_to(p) < (.5 if parede else .3):
			return true
	return false

# ---------------------------------------------------------------- colocar e guardar
func colocar() -> void:
	var lugar := lugar_atual()
	var id := _atual()
	if id == "":
		jogo.hud.aviso("Você não tem peça guardada para colocar aqui.")
		return
	if postos.size() >= MAX_POSTOS:
		jogo.hud.aviso("Já tem peça demais no sítio. Guarde alguma.")
		return
	var a := _alvo(id, lugar)
	if not a.ok:
		jogo.hud.aviso(a.erro)
		return
	tem[id] = quantas(id) - 1
	var posto := {"id": id, "lugar": lugar, "x": float(a.x), "z": float(a.z), "giro": float(a.giro), "no": null}
	postos.append(posto)
	_criar_no(posto)
	_atualizar()
	jogo.hud.aviso("Colocou %s." % CATALOGO[id].nome.to_lower())

## Guarda a peça mais perto e devolve o id dela ("" se não havia nenhuma).
func guardar() -> String:
	var lugar := lugar_atual()
	var alvo: Vector2 = _alvo_busca(lugar)
	var melhor := -1
	var dmin := 1.1
	for i in postos.size():
		var q: Dictionary = postos[i]
		if q.lugar != lugar:
			continue
		var d := Vector2(q.x, q.z).distance_to(alvo)
		if d < dmin:
			dmin = d
			melhor = i
	if melhor < 0:
		jogo.hud.aviso("Nenhuma peça perto. Chegue mais perto e aperte X.")
		return ""
	var q: Dictionary = postos[melhor]
	if q.no != null:
		q.no.queue_free()
	postos.remove_at(melhor)
	tem[q.id] = quantas(q.id) + 1
	_atualizar()
	jogo.hud.aviso("Guardou %s." % CATALOGO[q.id].nome.to_lower())
	_ultimo_giro = float(q.giro)
	return q.id

var _ultimo_giro := 0.0

## Mover: pega a peça mais perto e já a deixa escolhida (com o mesmo giro) para pôr em outro lugar.
func mover() -> void:
	var id := guardar()
	if id == "":
		return
	_sel = maxi(_disponiveis(lugar_atual()).find(id), 0)
	_giro = _ultimo_giro
	_atualizar()
	jogo.hud.aviso("Leve até o novo lugar e aperte F (ou Colocar).")

func _alvo_busca(lugar: String) -> Vector2:
	var w := _ponto_mundo()
	return w - jogo.interiores.origem("casa") if lugar == "casa" else w

# ---------------------------------------------------------------- modelos
func _pai(lugar: String) -> Node3D:
	if lugar == "casa":
		return jogo.interiores._salas["casa"]
	return _no_fora

func _criar_no(q: Dictionary) -> void:
	var no := _modelo(q.id, _pai(q.lugar), q.x, q.z, q.giro, q.lugar)
	q["no"] = no

## Monta a peça id em pai, em (x, z) locais e giro em graus. Devolve o nó raiz da peça.
func _modelo(id: String, pai: Node3D, x: float, z: float, giro: float, lugar: String) -> Node3D:
	var info: Dictionary = CATALOGO[id]
	var it: Node = jogo.interiores
	var no: Node3D
	if info.has("kaykit"):
		no = it._movel(pai, info.kaykit, x, z, giro, info.esc, info.get("y", 0.0), it.MOVEIS_KAYKIT % info.kaykit, info.get("parede", false))
	elif info.has("kenney"):
		no = it._movel(pai, info.kenney, x, z, giro, info.esc, info.get("y", 0.0))
	else:
		no = Node3D.new()
		no.position = Vector3(x, 0, z)
		no.rotation.y = deg_to_rad(giro)
		pai.add_child(no)
		if info.has("erv"):   # peças da ervateira e do festival (blender/scripts/lugares/ervateira.py)
			var mi := MeshInstance3D.new()
			mi.mesh = jogo.lugares._malha_glb(info.erv)
			mi.scale = info.esc
			no.add_child(mi)
		else:
			_peca_codigo(no, info.codigo)
	if info.get("luz", false) and lugar == "casa":
		it._luz(no, Vector3(0, 1.2, 0), "#ffcf7a", 4.5, .9, 4.0)
	return no

func _m(cor: String, emissivo := false) -> StandardMaterial3D:
	var k := cor + str(emissivo)
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(cor)
		m.roughness = .85
		if emissivo:
			m.emission_enabled = true
			m.emission = Color(cor)
			m.emission_energy_multiplier = 1.6
		_mats[k] = m
	return _mats[k]

func _prim(pai: Node3D, malha: Mesh, cor: String, pos: Vector3, rot := Vector3.ZERO, emissivo := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _m(cor, emissivo)
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi

func _cil(r_topo: float, r_base: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_topo; c.bottom_radius = r_base; c.height = h; c.radial_segments = 14
	return c

func _cx(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _peca_codigo(no: Node3D, tipo: String) -> void:
	match tipo:
		"barril":
			_prim(no, _cil(.3, .27, .8), "#7a5433", Vector3(0, .4, 0))
			for h in [.15, .65]:
				_prim(no, _cil(.315, .315, .05), "#3b3b3b", Vector3(0, h, 0))
			_prim(no, _cil(.27, .27, .02), "#5e3d24", Vector3(0, .8, 0))
		"roda":
			# roda de carroça encostada de pé: aro, raios e cubo
			var roda := Node3D.new()
			roda.position = Vector3(0, .62, 0)
			roda.rotation.x = deg_to_rad(8)
			no.add_child(roda)
			var aro := TorusMesh.new()
			aro.inner_radius = .5; aro.outer_radius = .6; aro.rings = 20; aro.ring_segments = 8
			_prim(roda, aro, "#6b4a2e", Vector3.ZERO, Vector3(PI / 2, 0, 0))
			for k in 4:
				_prim(roda, _cx(1.0, .07, .07), "#7a5433", Vector3.ZERO, Vector3(0, 0, PI * k / 4.0))
			_prim(roda, _cil(.1, .1, .14), "#3b3b3b", Vector3.ZERO, Vector3(PI / 2, 0, 0))
		"lampiao":
			_prim(no, _cil(.05, .06, 2.0), "#4a2f1b", Vector3(0, 1.0, 0))
			_prim(no, _cx(.4, .05, .05), "#4a2f1b", Vector3(.15, 1.85, 0))
			_prim(no, _cx(.2, .28, .2), "#ffcf6b", Vector3(.3, 1.68, 0), Vector3.ZERO, true)
			_prim(no, _cx(.26, .05, .26), "#2b2b2e", Vector3(.3, 1.85, 0))
		"cuia_prata":
			_prim(no, _cx(.42, .5, .42), "#7a5433", Vector3(0, .25, 0))
			_prim(no, _cx(.5, .06, .5), "#5e3d24", Vector3(0, .53, 0))
			var bojo := SphereMesh.new(); bojo.radius = .17; bojo.height = .3
			_prim(no, bojo, "#cfd6dd", Vector3(0, .71, 0))
			_prim(no, _cil(.15, .1, .1), "#dfe5ea", Vector3(0, .86, 0))
			_prim(no, _cil(.12, .12, .02), "#6f9a35", Vector3(0, .91, 0))
			_prim(no, _cil(.012, .012, .34), "#e2b23c", Vector3(.06, 1.02, 0), Vector3(0, 0, -.35))
		"canteiro":
			_prim(no, _cx(1.2, .22, .5), "#7a5433", Vector3(0, .11, 0))
			_prim(no, _cx(1.1, .06, .4), "#4a3622", Vector3(0, .22, 0))
			var cores := ["#e8d44a", "#e2554a", "#f0f0f0", "#c46ac9", "#e8d44a", "#e2554a", "#f0f0f0", "#c46ac9"]
			for k in cores.size():
				var fx := -.5 + k * .143
				var fz := -.1 if k % 2 == 0 else .1
				_prim(no, _cil(.012, .012, .3), "#4f8a3a", Vector3(fx, .37, fz))
				var flor := SphereMesh.new(); flor.radius = .07; flor.height = .14
				_prim(no, flor, cores[k], Vector3(fx, .54, fz))

# ---------------------------------------------------------------- fantasma
func _apagar_fantasma() -> void:
	if _fantasma != null:
		_fantasma.queue_free()
		_fantasma = null
	_fantasma_id = ""

func _process(dt: float) -> void:
	_t += dt
	if _t < .5 and not ativo:
		return
	if _t >= .5:
		_t = 0.0
		_refazer_casa()
	if not ativo:
		return
	var lugar := lugar_atual()
	if lugar == "":
		_sair()
		return
	var id := _atual()
	if id == "":
		_apagar_fantasma()
		_atualizar()
		return
	if _fantasma == null or _fantasma_id != id or _fantasma_lugar != lugar or not is_instance_valid(_fantasma):
		_apagar_fantasma()
		_fantasma = _modelo(id, _pai(lugar), 0.0, 0.0, 0.0, "fora")
		_fantasma_id = id
		_fantasma_lugar = lugar
		for mi in _fantasma.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mi as GeometryInstance3D).transparency = .45
	var a := _alvo(id, lugar)
	_fantasma.position = Vector3(a.x, 0, a.z)
	_fantasma.rotation.y = deg_to_rad(a.giro)
	for mi in _fantasma.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).material_overlay = null if a.ok else _vermelho()

var _mat_vermelho: StandardMaterial3D
func _vermelho() -> StandardMaterial3D:
	if _mat_vermelho == null:
		_mat_vermelho = StandardMaterial3D.new()
		_mat_vermelho.albedo_color = Color(1, .2, .15, .45)
		_mat_vermelho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_vermelho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mat_vermelho

## A sala da casa é remontada quando a casa é ampliada: as peças da casa voltam junto.
func _refazer_casa() -> void:
	var sala: Node3D = jogo.interiores._salas.get("casa")
	if sala == null:
		return
	for q in postos:
		if q.lugar == "casa" and (q.no == null or not is_instance_valid(q.no) or not sala.is_ancestor_of(q.no)):
			_criar_no(q)

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	var ps: Array = []
	for q in postos:
		ps.append([q.id, q.lugar, snappedf(q.x, .01), snappedf(q.z, .01), q.giro])
	var t := {}
	for id in tem:
		if int(tem[id]) > 0:
			t[id] = int(tem[id])
	return {"tem": t, "postos": ps}

func restaurar(d) -> void:
	for q in postos:
		if q.no != null and is_instance_valid(q.no):
			q.no.queue_free()
	postos.clear()
	tem.clear()
	if not (d is Dictionary):
		return
	var t = d.get("tem", {})
	if t is Dictionary:
		for id in t:
			if CATALOGO.has(str(id)) and (t[id] is float or t[id] is int):
				tem[str(id)] = clampi(int(t[id]), 0, 99)
	var ps = d.get("postos", [])
	if ps is Array:
		for a in ps:
			if not (a is Array and a.size() >= 5 and a[0] is String and CATALOGO.has(a[0]) and a[1] is String and a[1] in ["casa", "fora"]):
				continue
			if postos.size() >= MAX_POSTOS or not _serve(a[0], a[1]):
				continue
			var q := {"id": a[0], "lugar": a[1], "x": float(a[2]), "z": float(a[3]), "giro": float(a[4]), "no": null}
			postos.append(q)
			_criar_no(q)
