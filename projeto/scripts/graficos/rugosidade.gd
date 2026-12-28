extends Node
## Rugosidade: cada superfície brilha como o que ela é, e molha quando chove.
##
## 1. CLASSES diz a rugosidade, o reflexo (specular) e o metal de cada tipo de superfície; NOMES, TEXTURAS e
##    CORES_SALA dizem de que classe é cada material que entra em cena (pelo nome, pela textura ou, nas salas,
##    pela cor). Material com valores próprios (água, vidro de enfeite, joias da mina) fica como está.
## 2. MAPAS: madeira, pedra, metal, telha e assoalho ganham um mapa de rugosidade (ferramentas/rugosidade.py),
##    com partes gastas e lisas e partes ásperas. Sem variante nova de shader (canal vermelho, o padrão).
## 3. MOLHADO: na chuva o que está fora de casa molha em MOLHA segundos (mais liso e mais escuro) e seca em SECA.
##    O valor anda em PASSOS degraus e cada degrau é escrito em poucos materiais por quadro. Dentro das salas e
##    da mina tudo está seco. Gente e bicho não molham.
##
## Só liga com a opção Texturas em Alta; abaixo disso todo material volta ao valor original.
## Não mexe em normal_* (é do relevo.gd). Os valores originais ficam no meta "rugosidade" do material, então a
## cópia que o main.gd faz para o prédio ficar transparente não é ajustada duas vezes.

const MEDIA_MAPA := 0.8      # igual a MEDIA de ferramentas/rugosidade.py
const MOLHA := 40.0
const SECA := 140.0
const PASSOS := 24.0
const POR_QUADRO := 6
const SALTO := 20.0          # minutos de jogo num quadro só: dormiu ou viajou, o tempo passou lá fora
const PASTA := "res://assets/texturas/rugosidade/%s.png"

## classe: [rugosidade, specular, metallic sem reflexo, metallic com reflexo, rugosidade molhada (fator), cor molhada (fator)]
## Metal alto só vale com o céu refletido (Environment.reflected_light_source): sem reflexo ele fica preto.
const CLASSES := {
	"madeira": [.90, .28, 0.0, 0.0, .42, .70],
	"assoalho": [.74, .38, 0.0, 0.0, 1.0, 1.0],
	"movel": [.72, .32, 0.0, 0.0, 1.0, 1.0],
	"casca": [.97, .15, 0.0, 0.0, .60, .74],
	"telha": [.88, .28, 0.0, 0.0, .40, .74],
	"pedra": [.90, .28, 0.0, 0.0, .40, .70],
	"reboco": [.96, .16, 0.0, 0.0, .62, .84],
	"pintado": [.84, .24, 0.0, 0.0, .48, .84],
	"metal": [.52, .60, .25, .60, .65, .94],
	"ferro": [.58, .50, .15, .45, .65, .94],
	"vidro": [.14, .60, 0.0, 0.0, .60, 1.0],
	"palha": [1.0, .12, 0.0, 0.0, .72, .78],
	"tecido": [.97, .14, 0.0, 0.0, .72, .76],
	"couro": [.66, .32, 0.0, 0.0, 1.0, 1.0],
	"pele": [.92, .16, 0.0, 0.0, 1.0, 1.0],
	"bicho": [.95, .12, 0.0, 0.0, 1.0, 1.0],
	"folha": [.92, .16, 0.0, 0.0, .55, 1.0],
	"chao": [1.0, .20, 0.0, 0.0, .60, .72],
}
const MAPAS := {"madeira": "madeira", "pedra": "pedra", "metal": "metal", "telha": "telha", "assoalho": "assoalho"}
## Nome do material -> classe. Os nomes do kit da Vila são exatos; os "mat_..." valem pelo começo.
const NOMES := {
	"madeira": "madeira", "telha": "telha", "pedra": "pedra", "reboco": "reboco", "pintado": "pintado",
	"metal": "metal", "janela": "vidro", "palha": "palha",
	"wood": "movel", "woodDark": "movel", "furniture_texture": "movel", "carpet": "tecido", "carpetDarker": "tecido",
	"plant": "folha",
}
const COMECOS := {
	"mat_arvores_pine_2": "casca", "mat_natureza_": "casca", "mat_margens_": "pedra", "mat_vegetacao_": "folha",
	"mat_lavouras_": "folha", "mat_bancafeira_": "folha", "mat_terreno_chaofora": "chao",
}
const TEXTURAS := {"madeira.png": "assoalho", "palha.png": "palha"}
## Salas (interiores.gd): cores lisas que são ferro, lata, pedra, parede ou vidro.
const CORES_SALA := {
	"26262a": "ferro", "2b2b2e": "ferro", "3b3b3b": "ferro", "1a1a1c": "ferro", "9aa0a6": "metal", "b8bcc2": "metal",
	"8a8f96": "metal", "c9c9c9": "metal", "c9a24a": "metal", "bfe0f5": "vidro", "ece0c6": "reboco", "e8dcc4": "reboco",
	"5c5a55": "pedra", "6e6b64": "pedra", "7c7972": "pedra", "8f8c84": "pedra", "96938a": "pedra", "9a978f": "pedra",
	"a29f97": "pedra",
}
## Shaders do mapa que recebem o uniform `molhado` (0 seco, 1 encharcado). Quem não tiver o uniform o ignora.
const SHADERS := ["terreno.gdshader", "lugar.gdshader", "telha.gdshader", "folhagem.gdshader",
	"folhagem_cartao.gdshader", "capim_vento.gdshader"]

var jogo: Node
var graficos: Node
var ligado := false
var agua := 0.0              # quanto o mundo de fora está molhado agora (0..1)
var _mostra := 0.0           # o que os materiais mostram: agua em degraus, 0 nas salas e na mina
var _reflete := false        # o ambiente reflete o céu? (os agentes de luz e reflexos ligam e desligam)
var _itens := {}             # id do material -> {ref, classe, fora, base, cor, rug}
var _shaders := {}           # id -> WeakRef
var _fila: Array = []        # ids que ainda não receberam o degrau atual
var _mapas := {}
var _chao := 0               # id do material do chão de fora do mapa
var _minuto := -1.0
var escritas := 0            # total de materiais escritos (medição e testes)

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	get_tree().node_added.connect(_entrou)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	var on := int(cfg.get("texturas", 2)) >= 2
	if on == ligado:
		return
	ligado = on
	if on:
		for c in MAPAS:
			if not _mapas.has(c):
				_mapas[c] = load(PASTA % MAPAS[c])
		_reflete = _ha_reflexo()
		_minuto = -1.0
		_tempo(0.0)
		_varrer(get_tree().root)
	else:
		for id in _itens:
			_desfazer(_itens[id])
		_itens.clear()
		_fila.clear()
		_molhar_shaders(0.0)
		for id in _shaders:
			var t := _shaders[id].get_ref() as ShaderMaterial
			if t != null and t.shader.resource_path.ends_with("telha.gdshader"):
				_telha(t, false)
		_shaders.clear()

func atualizar(dt: float) -> void:
	if not ligado:
		return
	var r := _ha_reflexo()
	if r != _reflete:
		_reflete = r
		_fila = _itens.keys()
	_tempo(dt)
	# a geada e a estação repintam o chão de fora (main._aplicar_geada): molha de novo por cima
	if _chao != 0 and _itens.has(_chao) and _mostra > 0.0:
		var ch := _itens[_chao].ref.get_ref() as BaseMaterial3D
		if ch != null and not _mesma_cor(ch.albedo_color, _itens[_chao].pinta):
			_escrever(_itens[_chao])
	for k in mini(POR_QUADRO, _fila.size()):
		var id: int = _fila.pop_back()
		if _itens.has(id):
			if _itens[id].ref.get_ref() == null:
				_itens.erase(id)     # o material já saiu da memória
			else:
				_escrever(_itens[id])

## Molha e seca com o tempo; depois de um salto no relógio (dormir, viajar) já aparece no estado certo.
func _tempo(dt: float) -> void:
	var c: Dictionary = graficos.contexto()
	var chove := bool(c.chuva)
	var minuto: float = float(jogo.clock_m) + (float(jogo.dia) * 1440.0 if "dia" in jogo else 0.0)
	if _minuto < 0.0 or absf(minuto - _minuto) > SALTO:
		agua = 1.0 if chove else 0.0
	else:
		agua = move_toward(agua, 1.0 if chove else 0.0, dt / (MOLHA if chove else SECA))
	_minuto = minuto
	var coberto := bool(c.dentro) or bool(c.mina)
	var novo := 0.0 if coberto else roundf(agua * PASSOS) / PASSOS
	if novo == _mostra:
		return
	var salto := absf(novo - _mostra) > 1.5 / PASSOS   # entrou, saiu, acordou: a tela troca, escreve tudo já
	_mostra = novo
	_molhar_shaders(novo)
	_fila.clear()
	for id in _itens:
		if _itens[id].molha:
			_fila.append(id)
	if salto:
		for id in _fila:
			_escrever(_itens[id])
		_fila.clear()

func _molhar_shaders(v: float) -> void:
	for id in _shaders.keys():
		var m := _shaders[id].get_ref() as ShaderMaterial
		if m == null:
			_shaders.erase(id)
		else:
			m.set_shader_parameter("molhado", v)

## A telha da Vila tem shader próprio: recebe o mapa e os valores da classe por uniform (null = valor de fábrica).
func _telha(m: ShaderMaterial, on: bool) -> void:
	m.set_shader_parameter("rugosidade_tex", _mapas.telha if on else null)
	m.set_shader_parameter("rugosidade", CLASSES.telha[0] / MEDIA_MAPA if on else null)
	m.set_shader_parameter("especular", CLASSES.telha[1] if on else null)

func _ha_reflexo() -> bool:
	var e: Environment = jogo.sol.env if jogo.sol != null else null
	return e != null and e.reflected_light_source == Environment.REFLECTION_SOURCE_SKY

# ---------------------------------------------------------------- quem entra em cena
func _varrer(n: Node) -> void:
	if n is GeometryInstance3D:
		_no(n)
	for f in n.get_children():
		_varrer(f)

func _entrou(n: Node) -> void:
	if ligado and n is GeometryInstance3D:
		_no.call_deferred(n)      # adiado: a malha e o material chegam logo depois do add_child

# sem tipo no argumento: se o nó já foi liberado, o Godot recusaria a chamada com erro
func _no(n) -> void:
	if not ligado or not is_instance_valid(n) or not (n as Node).is_inside_tree():
		return
	var g := n as GeometryInstance3D
	var onde := _lugar(g)
	if onde == "":
		return
	if g.material_override:
		_material(g.material_override, onde)
		return
	var malha: Mesh = null
	if g is MeshInstance3D:
		malha = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		malha = (g as MultiMeshInstance3D).multimesh.mesh
	if malha == null:
		return
	for i in malha.get_surface_count():
		var m: Material = null
		if g is MeshInstance3D:
			m = (g as MeshInstance3D).get_surface_override_material(i)
		_material(m if m != null else malha.surface_get_material(i), onde)

## "corpo" (preso a um esqueleto), "sala", "roca" (a terra regada já tem a sua cor), "fora" ou "" (não é do mundo 3D do jogo).
func _lugar(n: Node) -> String:
	var r := "fora"
	var p := n
	while p != null and p != jogo:
		if p is Skeleton3D:
			return "corpo"
		if p is SubViewport or p is CanvasLayer:
			return ""
		if p == jogo.interiores or p.name.begins_with("Sala_"):
			r = "sala"
		elif p == jogo.roca:
			r = "roca"
		p = p.get_parent()
	return r if p == jogo else ""

func _material(m: Material, onde: String) -> void:
	if m is ShaderMaterial:
		var s := (m as ShaderMaterial).shader
		if s != null and onde == "fora" and not _shaders.has(m.get_instance_id()) and s.resource_path.get_file() in SHADERS:
			_shaders[m.get_instance_id()] = weakref(m)
			(m as ShaderMaterial).set_shader_parameter("molhado", _mostra)
			if s.resource_path.ends_with("telha.gdshader"):
				_telha(m as ShaderMaterial, true)
		return
	var b := m as BaseMaterial3D
	if b == null or b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	var id := b.get_instance_id()
	if _itens.has(id) and _itens[id].ref.get_ref() == b:
		var it: Dictionary = _itens[id]
		if onde == "fora" and not it.molha:
			it.molha = CLASSES[it.classe][5] < 1.0 or CLASSES[it.classe][4] < 1.0
			_escrever(it)
		elif not is_equal_approx(b.roughness, it.rug):
			_escrever(it)      # alguém regravou o valor de fábrica (lugares.pessoa)
		return
	var base: Dictionary = b.get_meta("rugosidade", {})
	if base.is_empty():
		base = {"r": b.roughness, "s": b.metallic_specular, "m": b.metallic, "cor": b.albedo_color, "t": b.roughness_texture}
	else:
		base = base.duplicate()
		if not _mesma_cor(base.pinta, b.albedo_color):
			base.cor = b.albedo_color     # cópia repintada (roupa, pelagem)
	var classe := _classe(b, onde, base)
	if classe == "":
		return
	var novo := {"ref": weakref(b), "classe": classe, "base": base, "rug": b.roughness, "pinta": base.cor if not base.has("pinta") else b.albedo_color,
		"molha": onde == "fora" and (CLASSES[classe][5] < 1.0 or CLASSES[classe][4] < 1.0)}
	_itens[id] = novo
	if classe == "chao":
		_chao = id
	_escrever(novo)

func _classe(m: BaseMaterial3D, onde: String, base: Dictionary) -> String:
	var nome := m.resource_name
	if onde == "corpo":
		if float(base.m) > .3:
			return "metal"
		if m.albedo_texture == null and float(base.r) < .7:
			return "couro"      # bainha, botas, cuia
		return "pele"
	if NOMES.has(nome):
		return NOMES[nome]
	for c in COMECOS:
		if nome.begins_with(c):
			return COMECOS[c] if c != "mat_terreno_chaofora" or _terreno_molha() else ""
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return ""
	var tex := m.albedo_texture.resource_path if m.albedo_texture else ""
	if tex.contains("/animais/"):
		return "bicho"
	if tex.contains("/texturas/interior/"):
		return TEXTURAS.get(tex.get_file(), "")
	if onde == "sala" and tex == "" and CORES_SALA.has((base.cor as Color).to_html(false)):
		return CORES_SALA[(base.cor as Color).to_html(false)]
	# cor lisa e fosca sem nome (postes, caixas, panos): pintura fosca, a não ser que brilhe de propósito
	if float(base.r) >= .8 and float(base.m) == 0.0 and not _aceso(m) and onde != "roca":
		return "tecido" if float(base.r) >= .99 else "pintado"
	return ""

func _aceso(m: BaseMaterial3D) -> bool:
	return m.emission_enabled and m.emission_energy_multiplier > 0.0 and (m.emission.v > .02 or m.emission_texture != null)

## O chão de fora do mapa só escurece se o terreno também escurecer (senão aparece a emenda).
func _terreno_molha() -> bool:
	var m := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	return m != null and m.shader.get_shader_uniform_list().any(func(u): return u.name == "molhado")

# ---------------------------------------------------------------- escrever e desfazer
func _escrever(it: Dictionary) -> void:
	var m := it.ref.get_ref() as BaseMaterial3D
	if m == null:
		return
	var q: Array = CLASSES[it.classe]
	var v: float = _mostra if it.molha else 0.0
	# a cor mudou por fora (estação, geada, prédio repintado): essa é a nova cor seca
	var atual := m.albedo_color
	if not _mesma_cor(atual, it.pinta):
		it.base.cor = atual
	var r: float = q[0]
	var mapa: Texture2D = _mapas.get(it.classe)
	if mapa != null and it.base.t == null:
		m.roughness_texture = mapa
		r = minf(1.0, r / MEDIA_MAPA)
	it.rug = r * lerpf(1.0, q[4], v)
	m.roughness = it.rug
	m.metallic = q[3] if _reflete else q[2]
	m.metallic_specular = lerpf(q[1], maxf(q[1], .5), v)      # a película de água reflete mais que madeira e barro
	# sem o céu refletido a película de água não brilha: escurece menos, para a parede molhada não virar breu
	var k := lerpf(1.0, q[5], v * (1.0 if _reflete else .6))
	var c: Color = it.base.cor
	it.pinta = Color(c.r * k, c.g * k, c.b * k, atual.a)       # o alfa é do prédio transparente (main.gd)
	if not _mesma_cor(atual, it.pinta):
		m.albedo_color = it.pinta
	it.base.pinta = it.pinta
	m.set_meta("rugosidade", it.base)
	escritas += 1

func _mesma_cor(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < .0005

func _desfazer(it: Dictionary) -> void:
	var m := it.ref.get_ref() as BaseMaterial3D
	if m == null:
		return
	var b: Dictionary = it.base
	m.roughness = b.r
	m.metallic = b.m
	m.metallic_specular = b.s
	m.roughness_texture = b.t
	if _mesma_cor(m.albedo_color, it.pinta):
		m.albedo_color = Color(b.cor.r, b.cor.g, b.cor.b, m.albedo_color.a)
	m.remove_meta("rugosidade")
