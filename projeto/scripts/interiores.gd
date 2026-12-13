extends Node3D
## Interiores: o Juca entra nas construções. Cada interior é uma sala montada longe do
## mapa (em ORIGEM), na mesma cena: o tempo, os bichos e o salvar continuam iguais lá fora.
## Entrar e sair passam por uma cortina escura; lá dentro a câmera fica parada no meio da
## sala, mais perto, e a parede da frente é baixinha (vista em corte).
## Por enquanto: a casa (cama para dormir, fogão a lenha, mesa do chimarrão).
## Teste: ferramentas/teste_interiores.gd.

var jogo: Node
var dentro := ""          # "" = lá fora; senão o id do interior
var _zoom_fora := 1.0
var _salas := {}          # id -> Node3D
var _luzes: Array = []    # {"l": OmniLight3D, "dia": energia de dia, "noite": de noite}
var _vidros: Array = []

## Sala da casa: 7 × 5 m. Coordenadas locais em metros, (0, 0) no canto do fundo à esquerda;
## a porta fica na parede da frente (z = D), no vão PORTA.
const ORIGEM := Vector2(150.0, 20.0)
const SALAS := {
	"casa": {
		"nome": "Casa", "w": 7.0, "d": 5.0, "porta": [3.0, 4.0],
		# retângulos sólidos [x0, z0, x1, z1]
		"solido": [[0.0, 0.0, 1.35, 2.4], [0.2, 2.4, 1.3, 3.0], [2.25, 0.0, 3.55, 0.55],
			[5.3, 0.0, 7.0, 1.0], [6.2, 1.0, 7.0, 1.6], [3.9, 2.35, 5.3, 3.25],
			[3.35, 2.6, 3.75, 3.0], [5.45, 2.6, 5.85, 3.0]],
		# o que o F e o E reconhecem: [nome, x, z, raio, descrição, no jogo]
		"coisas": [
			["Cama do Juca", 0.8, 1.3, 1.0, "A cama de quando o Juca era guri. A mãe guardou o cobertor xadrez do avô.", "Dormir e salvar o dia"],
			["Fogão a lenha", 6.0, 0.6, 1.1, "O fogão a lenha da família, sempre com a chaleira em cima para o chimarrão.", "Esquentar a água do mate"],
			["Mesa", 4.6, 2.8, 1.0, "A mesa de pinho do pai. A cuia e a térmica ficam sempre ali.", "Tomar um chimarrão"],
			["Porta", 3.5, 4.8, 0.8, "A porta que dá para o pátio.", "Sair"],
		],
		"descricao": "A sala da casinha: a cama do Juca, o fogão a lenha e a mesa do chimarrão.",
	},
}

func iniciar(j: Node) -> void:
	jogo = j
	for id in SALAS:
		var s := Node3D.new()
		s.name = "Sala_" + id
		s.position = Vector3(ORIGEM.x, 0, ORIGEM.y)
		s.visible = false
		add_child(s)
		_salas[id] = s
		call("_montar_" + id, s)

# ---------------------------------------------------------------- entrar e sair
## Junto da porta de casa lá fora.
func porta_fora(id: String) -> Vector3:
	var p: Vector2 = jogo.PORTA_CASA
	return Vector3(p.x, p.y + .9, -PI / 2)

func entrar(id: String, imediato := false) -> void:
	if dentro != "" or not SALAS.has(id):
		return
	_trocar(func():
		var s: Dictionary = SALAS[id]
		dentro = id
		_salas[id].visible = true
		_zoom_fora = jogo.zoom_u
		jogo.set_zoom(maxf(jogo.zoom_u, 1.8))
		jogo.pl.x = ORIGEM.x + (s.porta[0] + s.porta[1]) / 2.0
		jogo.pl.z = ORIGEM.y + s.d - .6
		jogo.pl.f = PI / 2
		_parar_juca(), imediato)

func sair(imediato := false) -> void:
	if dentro == "":
		return
	_trocar(func():
		var p := porta_fora(dentro)
		_salas[dentro].visible = false
		dentro = ""
		jogo.set_zoom(_zoom_fora)
		jogo.pl.x = p.x; jogo.pl.z = p.y; jogo.pl.f = p.z
		_parar_juca(), imediato)

func _parar_juca() -> void:
	jogo.mov.parar()
	jogo.pl.mv = false
	jogo.jogador.rotation.y = jogo.pl.f
	jogo.alvo = Vector3(jogo.pl.x, 0, jogo.pl.z)
	if dentro != "":
		jogo.alvo = alvo_camera(jogo.alvo)
	jogo.chuva_fx.visible = dentro == ""
	jogo.borboletas.visible = dentro == ""
	jogo.hud.fechar_ficha()

## Cortina escura (a mesma do dormir): escurece, troca de lugar e clareia.
var _trocando := false
func _trocar(troca: Callable, imediato: bool) -> void:
	if imediato:
		troca.call()
		return
	if _trocando:
		return
	_trocando = true
	var c: ColorRect = jogo.hud.cortina
	c.modulate.a = 0.0
	c.visible = true
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	jogo.dormindo = true
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", 1.0, .3)
	tw.tween_callback(troca)
	tw.tween_interval(.15)
	tw.tween_property(c, "modulate:a", 0.0, .35)
	tw.tween_callback(func():
		c.visible = false
		jogo.dormindo = false
		_trocando = false)

## Depois de dormir: na cama acorda dentro de casa; desmaiado, a mãe leva para a porta.
func ao_acordar(desmaiou: bool) -> void:
	if dentro == "":
		return
	if desmaiou:
		sair(true)
		return
	jogo.pl.x = ORIGEM.x + 1.75; jogo.pl.z = ORIGEM.y + 1.5; jogo.pl.f = 0.0
	_parar_juca()

## Onde salvar o Juca: lá dentro, salva na porta de fora (o save não guarda interiores).
func posicao_salva() -> Array:
	if dentro == "":
		return [jogo.pl.x, jogo.pl.z, jogo.pl.f]
	var p := porta_fora(dentro)
	return [p.x, p.y, p.z]

# ---------------------------------------------------------------- dentro da sala
func _local(x: float, z: float) -> Vector2:
	return Vector2(x - ORIGEM.x, z - ORIGEM.y)

## Colisão lá dentro (main.hit pergunta aqui enquanto o Juca está dentro).
func hit(x: float, z: float) -> bool:
	var s: Dictionary = SALAS[dentro]
	var p := _local(x, z)
	var na_porta: bool = p.x > s.porta[0] and p.x < s.porta[1] and p.y > s.d - .3 and p.y < s.d + .6
	if (p.x < .05 or p.x > s.w - .05 or p.y < .05 or p.y > s.d - .05) and not na_porta:
		return true
	for r in s.solido:
		if p.x > r[0] and p.x < r[2] and p.y > r[1] and p.y < r[3]:
			return true
	return false

func alvo_camera(_a: Vector3) -> Vector3:
	var s: Dictionary = SALAS[dentro]
	return Vector3(ORIGEM.x + s.w / 2.0, 0, ORIGEM.y + s.d / 2.0 - .2)

func _coisa_perto(x: float, z: float) -> Array:
	var s: Dictionary = SALAS[dentro]
	var p := _local(x, z)
	var melhor: Array = []
	var md := 1e9
	for c in s.coisas:
		var d := p.distance_to(Vector2(c[1], c[2]))
		if d < c[3] and d < md:
			md = d
			melhor = c
	return melhor

## Ficha da área (E) e nome no HUD.
func zona(x: float, z: float) -> Array:
	var c := _coisa_perto(x, z)
	if not c.is_empty():
		return [c[0], c[4], c[5]]
	var s: Dictionary = SALAS[dentro]
	return [s.nome, s.descricao, "Dormir, tomar chimarrão e sair pela porta"]

## F lá dentro. Devolve true se usou alguma coisa da sala.
func usar() -> bool:
	var fx := cos(float(jogo.pl.f)) * .45
	var fz := -sin(float(jogo.pl.f)) * .45
	var c := _coisa_perto(jogo.pl.x + fx, jogo.pl.z + fz)
	if c.is_empty():
		c = _coisa_perto(jogo.pl.x, jogo.pl.z)
	if c.is_empty():
		return false
	match c[0]:
		"Cama do Juca":
			jogo.hud.perguntar("Dormir?", "O dia termina e a roça cresce durante a noite. O que estiver na caixa de remessa é pago de manhã.",
				[["Dormir", func(): jogo.dormir(false)], ["Ainda não", func(): pass]])
		"Porta":
			sair()
		"Fogão a lenha":
			jogo.hud.aviso("O fogão está quente e a chaleira chiando. A água do mate está no ponto.")
		"Mesa":
			jogo.hud.aviso("O Juca tomou uma cuia de chimarrão. Bah, que bom!")
	return true

func atualizar(_dt: float) -> void:
	if dentro == "":
		return
	var s: Dictionary = SALAS[dentro]
	# passou pela porta: sai
	if not _trocando and _local(jogo.pl.x, jogo.pl.z).y > s.d + .1:
		sair()
	var n: float = jogo.sol.noite
	for l in _luzes:
		l.l.light_energy = lerpf(l.dia, l.noite, n) * jogo.K_LUZ
	for v in _vidros:
		v.albedo_color = Color("#bfe0f5").lerp(Color("#1d2a48"), n)

# ---------------------------------------------------------------- montar
func _mat(cor: String, rug := .9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor)
	m.roughness = rug
	return m

func _caixa(pai: Node3D, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, cor: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	bm.material = _mat(cor)
	mi.mesh = bm
	mi.position = Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	pai.add_child(mi)
	return mi

func _cilindro(pai: Node3D, x: float, y: float, z: float, r: float, h: float, cor: String, r_topo := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_topo < 0 else r_topo
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 1
	cm.material = _mat(cor)
	mi.mesh = cm
	mi.position = Vector3(x, y + h / 2, z)
	pai.add_child(mi)
	return mi

func _luz(pai: Node3D, pos: Vector3, cor: String, alcance: float, dia: float, noite: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(cor)
	l.omni_range = alcance
	l.omni_attenuation = 1.4
	l.position = pos
	pai.add_child(l)
	_luzes.append({"l": l, "dia": dia, "noite": noite})

## Paredes em corte: fundo e lados inteiros, frente baixinha com o vão da porta.
func _paredes(s: Node3D, w: float, d: float, porta: Array, cor: String, rodape: String) -> void:
	var h := 2.6
	var e := .18
	# escuro em volta, para não aparecer o céu
	var fundo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 90)
	pm.material = _mat("#0d0a12", 1.0)
	fundo.mesh = pm
	fundo.position = Vector3(w / 2, -.04, d / 2)
	s.add_child(fundo)
	_caixa(s, -e, 0, -e, w + e, h, 0, cor)
	_caixa(s, -e, 0, 0, 0, h, d + e, cor)
	_caixa(s, w, 0, 0, w + e, h, d + e, cor)
	_caixa(s, -e, 0, d, porta[0], .4, d + e, cor)
	_caixa(s, porta[1], 0, d, w + e, .4, d + e, cor)
	# rodapé de madeira
	_caixa(s, 0, 0, 0, w, .14, .03, rodape)
	_caixa(s, 0, 0, 0, .03, .14, d, rodape)
	_caixa(s, w - .03, 0, 0, w, .14, d, rodape)
	# batentes da porta
	_caixa(s, porta[0] - .08, 0, d - .02, porta[0], .55, d + e + .02, rodape)
	_caixa(s, porta[1], 0, d - .02, porta[1] + .08, .55, d + e + .02, rodape)

func _janela(s: Node3D, x: float, y: float, larg: float, alt: float) -> void:
	_caixa(s, x - larg / 2 - .07, y - .07, .0, x + larg / 2 + .07, y + alt + .07, .06, "#6b4a2e")
	var vidro := _caixa(s, x - larg / 2, y, .02, x + larg / 2, y + alt, .07, "#bfe0f5")
	var m: StandardMaterial3D = (vidro.mesh as BoxMesh).material
	m.roughness = .3
	_vidros.append(m)
	_caixa(s, x - .025, y, .07, x + .025, y + alt, .09, "#6b4a2e")
	_caixa(s, x - larg / 2, y + alt / 2 - .025, .07, x + larg / 2, y + alt / 2 + .025, .09, "#6b4a2e")
	_caixa(s, x - larg / 2 - .12, y - .1, .06, x + larg / 2 + .12, y - .05, .2, "#6b4a2e")

func _montar_casa(s: Node3D) -> void:
	var q: Dictionary = SALAS.casa
	var w: float = q.w
	var d: float = q.d
	# assoalho de tábuas
	var tons := ["#a87a4c", "#9c7045", "#b08352", "#a2754a"]
	var n := int(w / .35) + 1
	for i in n:
		var x0 := i * .35
		_caixa(s, x0, -.05, 0, minf(x0 + .34, w), 0.0, d, tons[i % tons.size()])
	_paredes(s, w, d, q.porta, "#ece0c6", "#7a5433")
	_janela(s, 4.6, 1.1, 1.1, .9)
	# cama: estrado, colchão, cobertor xadrez e travesseiro
	_caixa(s, .25, 0, .2, 1.3, .35, 2.35, "#7a5433")
	_caixa(s, .22, 0, .12, 1.33, .95, .26, "#6b4a2e")
	_caixa(s, .3, .35, .28, 1.25, .5, 2.3, "#f2ead8")
	_caixa(s, .28, .5, .85, 1.27, .56, 2.32, "#a8392f")
	for k in 4:
		_caixa(s, .28 + k * .26, .561, .85, .28 + k * .26 + .07, .565, 2.32, "#2f4f3a")
	_caixa(s, .4, .5, .32, 1.15, .62, .72, "#fbf6ea")
	# baú no pé da cama
	_caixa(s, .3, 0, 2.45, 1.2, .5, 2.95, "#5e3d24")
	_caixa(s, .28, .5, 2.43, 1.22, .55, 2.97, "#4a2f1b")
	# retrato do pai em cima da cama
	_caixa(s, .55, 1.45, .0, 1.05, 1.95, .04, "#4a2f1b")
	_caixa(s, .6, 1.5, .03, 1.0, 1.9, .05, "#d9c49a")
	# pelego no chão
	var pelego := _cilindro(s, 2.1, 0, 1.6, .55, .04, "#f3eee2")
	pelego.scale = Vector3(1.0, 1.0, .7)
	# cômoda com o lampião
	_caixa(s, 2.3, 0, .02, 3.5, .85, .52, "#7a5433")
	for k in 3:
		_caixa(s, 2.36, .08 + k * .26, .52, 3.44, .3 + k * .26, .55, "#8d6340")
	_cilindro(s, 2.9, .85, .3, .09, .06, "#3b3b3b")
	_cilindro(s, 2.9, .91, .3, .07, .2, "#ffcf6b", .05)
	_luz(s, Vector3(2.9, 1.3, .55), "#ffcf7a", 6.5, 1.0, 5.0)
	# prateleira com potes
	_caixa(s, 2.2, 1.55, .0, 3.6, 1.6, .28, "#6b4a2e")
	for k in 4:
		_cilindro(s, 2.4 + k * .33, 1.6, .14, .08, .18 + (k % 2) * .06, ["#c96f3c", "#d9c49a", "#7aa35a", "#b5523a"][k])
	# fogão a lenha: base de tijolo, chapa de ferro, chaminé e chaleira
	_caixa(s, 5.4, 0, .05, 6.9, .72, .85, "#9a4a32")
	_caixa(s, 5.35, .72, .0, 6.95, .8, .9, "#2b2b2e")
	_caixa(s, 5.6, .15, .85, 6.0, .45, .88, "#1a1a1c")
	_caixa(s, 5.65, .2, .86, 5.95, .4, .89, "#ff7a2a")
	_cilindro(s, 6.6, .8, .3, .11, 1.8, "#2b2b2e")
	_cilindro(s, 5.85, .8, .45, .14, .18, "#8a8f96", .1)
	_luz(s, Vector3(5.8, .5, 1.2), "#ff8a3d", 3.0, .6, 2.5)
	# lenha ao lado do fogão
	for k in 5:
		var tora := _cilindro(s, 6.6, 0, 1.12 + (k % 3) * .16, .07, .55, "#7a5433")
		tora.rotation.z = PI / 2
		tora.position.y = .08 + floorf(k / 3.0) * .14
	# mesa de pinho, dois banquinhos, cuia e térmica
	_caixa(s, 3.95, .7, 2.4, 5.25, .76, 3.2, "#b08352")
	for p in [[4.05, 2.5], [5.15, 2.5], [4.05, 3.1], [5.15, 3.1]]:
		_caixa(s, p[0] - .04, 0, p[1] - .04, p[0] + .04, .7, p[1] + .04, "#8d6340")
	for bx in [3.55, 5.65]:
		_cilindro(s, bx, 0, 2.8, .2, .45, "#8d6340")
	_cilindro(s, 4.4, .76, 2.75, .06, .1, "#6b8a3a", .075)
	_cilindro(s, 4.4, .86, 2.75, .008, .08, "#c9c9c9")
	_cilindro(s, 4.7, .76, 2.8, .07, .3, "#c23b2e")
	# pala pendurada na parede da esquerda
	_caixa(s, .0, .9, 3.4, .05, 1.8, 4.1, "#6b3a2a")
	for k in 3:
		_caixa(s, .051, .95 + k * .3, 3.4, .06, 1.05 + k * .3, 4.1, "#e0b84a")
	# capacho na porta
	_caixa(s, 3.05, 0, 4.4, 3.95, .02, 4.95, "#8a6a3c")
