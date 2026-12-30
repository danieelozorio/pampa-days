extends Node
## Vegetação e cópias: capim mais denso, a cor do capim igual à do chão e menos chamadas de desenho.
##
## 1. Plantio (opção "vegetacao"): por cima do que vem no mapa nascem, por código, as famílias de rasteira.glb,
##    cada uma no seu ambiente: baixinho e limpo em volta da casa e da trilha, alto na cerca, planta de banhado
##    na beira da água, samambaia na sombra das árvores, manchas de capim, palha e flor no campo aberto. Só onde a
##    máscara do chão diz que é grama, longe de lavoura, construção, porta e do que se usa. São só visuais (sem
##    colisão, fora do nó Vegetacao: a roça e as borboletas não sabem delas) e saem sempre no mesmo lugar (semente
##    fixa). Cada nível tem as plantas do anterior e mais; a Rala não planta nada.
## 2. Cor: passa para o capim_vento.gdshader as cores do chão da estação e do lugar onde o Juca está.
## 3. Chamadas: ao chegar num lugar, junta as espécies que usam a mesma malha e, aos poucos,
##    troca a sombra de várias superfícies por uma malha só (a sombra não tem cor: dá no mesmo).
##
## Medir: ferramentas/medir_chamadas.gd.

const PASSO := 0.4            # distância entre os candidatos a planta, em metros
## Chance de um candidato vingar no meio da moita e fora dela, em cada nível.
const CHEIO := {1: 0.12, 2: 0.5, 3: 0.92}
const VAZIO := {1: 0.012, 2: 0.07, 3: 0.24}
## Família -> [variações, tamanho em que a malha foi feita (rasteira.py: FAMILIAS)].
const FAMILIAS := {"capim_curto": [3, .44], "capim_medio": [2, .65], "capim_alto": [1, 1.0], "touceira_fina": [1, 1.0], "capim_seco": [1, 1.0],
	"trevo": [2, .29], "folha_larga": [1, .19], "gravata": [2, .19], "flor_baixa": [4, .19], "flor_alta": [3, .195],
	"samambaia": [2, .5], "cogumelo": [1, .27], "banhado": [3, 1.0]}
## Verão, outono, inverno e primavera: quanto do campo está florido e quanto capim já virou palha.
const FLORIDO := [0.7, 0.35, 0.1, 1.0]
const PALHA := [0.34, 0.6, 0.72, 0.16]
const CORES := ["grama_quente", "grama", "grama_fechada"]

var jogo: Node
var graficos: Node
var nivel := 1
var _lugar := "?"             # último lugar tratado ("" é o sítio)
var _capim: ShaderMaterial
var _feitos := {}             # "lugar/nivel" -> Node3D com as plantas
var _otimizados := {}
var _fila: Array = []         # nós à espera da sombra unida
var _cor_vista := []
var _cortina := 5             # quadros que ainda podem demorar mais
var _predios := {}            # construção do sítio -> id do modelo já tratado

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	_capim = load("res://assets/materiais/mat_capim_vento.tres") as ShaderMaterial
	var dep: Node = jogo.mundo.get_node_or_null("DepositoTrato")
	if dep != null:
		fundir_caixas(dep)

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	nivel = int(cfg.get("vegetacao", 1))
	_mostrar()

func atualizar(_dt: float) -> void:
	var id: String = jogo.lugares.ativo if jogo.lugares != null else ""
	if id != _lugar:
		_lugar = id
		_chegou(id)
	_cores()
	if Engine.get_process_frames() % 40 == 0:
		_olhar_predios()
	var t0 := Time.get_ticks_usec()
	_cortina = maxi(_cortina - 1, 0)
	for i in _fila.size():   # um pouco por quadro, para não engasgar; mais na chegada, com a cortina fechada
		if Time.get_ticks_usec() - t0 > (40000 if _cortina > 0 else 3000):
			break
		var n = _fila.pop_front()
		if is_instance_valid(n) and (n as Node).is_inside_tree():
			unir_sombra(n)

# ---------------------------------------------------------------- cor do chão no capim
func _cores() -> void:
	var t := load("res://assets/materiais/mat_terreno_sitio.tres") as ShaderMaterial
	var agora := CORES.map(func(c): return t.get_shader_parameter(c))
	if agora == _cor_vista:
		return
	_cor_vista = agora
	for i in CORES.size():
		if agora[i] != null:
			_capim.set_shader_parameter(CORES[i], agora[i])
	var e := Calendario.estacao_idx(jogo.dia)
	_capim.set_shader_parameter("flores", FLORIDO[e])
	_capim.set_shader_parameter("palha_quanto", PALHA[e])

func _chegou(id: String) -> void:
	var dentro := id != ""
	var o: Vector2 = jogo.lugares.origem if dentro else Vector2.ZERO
	_capim.set_shader_parameter("origem", o)
	_capim.set_shader_parameter("fora", 1.0 if dentro else 0.0)
	_capim.set_shader_parameter("mata", float(jogo.lugares.d.get("tom_mata", 0.0)) if dentro else 0.0)
	if dentro and not _otimizados.has(id):
		_otimizados[id] = true
		_cortina = 5
		_otimizar(jogo.lugares.get_node("Lugar_" + id))
	_mostrar()

# ---------------------------------------------------------------- plantio por ambiente
func _mostrar() -> void:
	if _lugar == "?":
		return
	for n in [1, 2, 3]:
		var k := "%s/%d" % [_lugar, n]
		if nivel == n and not _feitos.has(k):
			_feitos[k] = _plantar(n)
		if _feitos.has(k):
			(_feitos[k] as Node3D).visible = nivel == n

## Planta o nível `n` inteiro no lugar onde o Juca está (o 3 tem as mesmas plantas do 2 e mais algumas). Um nível por
## vez na tela: juntos, as mesmas malhas seriam desenhadas em mais chamadas.
func _plantar(n: int) -> Node3D:
	var fora := _lugar != ""
	var pai: Node3D = jogo.lugares.get_node("Lugar_" + _lugar) if fora else jogo.mundo
	var no := Node3D.new()
	no.name = "Rasteira%d" % n
	pai.add_child(no)
	var o: Vector2 = jogo.lugares.origem if fora else Vector2.ZERO
	var tam := Vector2(jogo.lugares.W, jogo.lugares.H) if fora else Vector2(jogo.MW, jogo.MH)
	var arq := "res://assets/texturas/lugares/mascara_%s.png" % _lugar if fora else "res://assets/texturas/terreno_mascara.png"
	var img := (load(arq) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var px := img.get_data()
	var w := img.get_width()
	var escala := Vector2(w / tam.x, img.get_height() / tam.y)
	var livre := func(x: float, z: float) -> bool:
		if x < 0.3 or z < 0.3 or x > tam.x - 0.3 or z > tam.y - 0.3:
			return false
		var i := (int(z * escala.y) * w + int(x * escala.x)) * 4
		return px[i] < 60 and px[i + 1] < 20 and px[i + 2] < 60 and px[i + 3] < 30
	var proibido := _proibidos(fora)
	var perto := _distancias(fora, tam, func(x: float, z: float) -> Color:
		var i := (mini(int(z * escala.y), img.get_height() - 1) * w + mini(int(x * escala.x), w - 1)) * 4
		return Color8(px[i], px[i + 1], px[i + 2], px[i + 3]))
	var tom_mata: float = float(jogo.lugares.d.get("tom_mata", 0.0)) if fora else 0.0
	var moita := _ruido(0.16, 15)
	var campo := _ruido(0.035, 16)
	var flores := _ruido(0.09, 17)
	var especie := _ruido(0.055, 18)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1515 + _lugar.length() * 97
	var mudas := {}      # malha -> cópias
	for j in int(tam.y / PASSO):
		for i in int(tam.x / PASSO):
			# sorteia sempre o mesmo tanto por ponto: o nível 3 tem as mesmas plantas do 2 e mais algumas
			var x := (i + rng.randf()) * PASSO
			var z := (j + rng.randf()) * PASSO
			var sorte := rng.randf()
			var giro := rng.randf() * TAU
			var cresce := rng.randf()
			var qual := rng.randf()
			var ca := campo.get_noise_2d(x, z)
			var mo := smoothstep(-0.1, 0.4, moita.get_noise_2d(x, z) + ca * 0.55)
			var treme := moita.get_noise_2d(z * 3.0, x * 3.0) * 0.8     # as divisas entre ambientes não são réguas
			var k := (mini(int(z), int(tam.y) - 1) * int(tam.x) + mini(int(x), int(tam.x) - 1))
			var agua: float = perto.agua[k] + treme
			var cerca: float = perto.cerca[k] + treme * .5
			var casa: float = perto.casa[k] + treme
			var trilha: float = perto.trilha[k] + treme * .5
			var sombra := maxf(tom_mata * .75, 1.0 - smoothstep(1.2, 3.4, perto.arvore[k] + treme))
			# quanto nasce aqui
			var dens := 1.0
			if casa < 3.5:
				dens = .45
				mo *= .7
			elif agua < 2.4 or cerca < 1.1:
				mo = maxf(mo, .75)
			elif trilha < 1.3:
				dens = .4
			elif sombra > .5:      # debaixo do mato o chão é tomado
				dens = 1.4
				mo = maxf(mo, .3)
			var chance := dens * lerpf(VAZIO[n], CHEIO[n], mo)
			if sorte >= chance:
				continue
			if not (livre.call(x, z) and livre.call(x + .3, z) and livre.call(x - .3, z) and livre.call(x, z + .3) and livre.call(x, z - .3)):
				continue
			var gx := o.x + x
			var gz := o.y + z
			if jogo.celula(gx, gz) != 0 or jogo.celula(gx + .3, gz) != 0 or jogo.celula(gx - .3, gz) != 0 or jogo.celula(gx, gz + .3) != 0 or jogo.celula(gx, gz - .3) != 0:
				continue
			var p := Vector2(x, z)
			if proibido.any(func(r): return (r as Rect2).has_point(p)):
				continue
			# que planta é: cada ambiente tem as suas, e a flor vem em manchas de uma espécie só
			var fl := flores.get_noise_2d(x, z)
			var es := clampf(especie.get_noise_2d(x, z) * .9 + .5, 0.0, .999)
			var destaque := sorte < dens * lerpf(VAZIO[1], CHEIO[1], mo)      # na camada leve quase só entra o que dá cara ao lugar
			var fam := "capim_curto"
			var tamanho := lerpf(.8, 1.2, cresce)
			if casa < 3.5 or trilha < 1.3:
				fam = "trevo" if qual < .3 else ("flor_baixa" if qual < .45 and fl > -.1 else "capim_curto")
				tamanho *= .78
			elif agua < 2.4:
				fam = "banhado" if qual < (.55 if destaque else .22) else ("samambaia" if qual > .93 else ("capim_medio" if qual < .7 else "capim_curto"))
			elif cerca < 1.1:
				fam = "capim_alto" if qual < (.6 if destaque else .3) else ("capim_medio" if qual < .8 else ("flor_alta" if fl > 0.0 else "capim_curto"))
			elif sombra > .5:
				fam = "samambaia" if qual < (.45 if destaque else .16) else ("folha_larga" if qual < .3 else ("trevo" if qual < .5 else ("cogumelo" if qual > .97 else ("capim_medio" if qual > .72 else "capim_curto"))))
				tamanho *= .95
			elif fl > .12 and qual < (.6 if destaque else .2):
				fam = "flor_alta" if es > .62 else "flor_baixa"
			elif ca > .1:      # campo pobre: touceirinha dura, palha e gravatá
				fam = "touceira_fina" if qual < .4 else ("capim_seco" if qual < .55 else ("gravata" if qual > .975 else "capim_curto"))
			elif qual < .3 + .5 * mo * (.4 if ca < -.12 else 1.0):
				fam = "capim_medio" if qual < .34 or destaque else "capim_curto"
			elif qual > .93:
				fam = "trevo"
			var quantas: int = FAMILIAS[fam][0]
			var qv := int(fposmod(es * 4.0 + (.35 if qual > .8 else 0.0), 1.0) * quantas) if fam.begins_with("flor") else int(fposmod(cresce * 13.0, 1.0) * quantas)
			var malha := "%s_%d" % [fam, qv + 1]
			var y: float = jogo.altura_chao(gx, gz) - 0.01
			var e: float = FAMILIAS[fam][1] * tamanho * lerpf(.85, 1.1, mo)
			var alto := e * lerpf(0.88, 1.18, fposmod(cresce * 7.0, 1.0))
			var c := cos(giro)
			var s := sin(giro)
			if not mudas.has(malha):
				mudas[malha] = []
			(mudas[malha] as Array).append_array([c * e, 0.0, s * e, x, 0.0, alto, 0.0, y, -s * e, 0.0, c * e, z])
	for malha in mudas:
		var f := InstanciasFixas.new()
		f.name = malha
		f.material_override = _capim
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.dados = PackedFloat32Array(mudas[malha])
		f.malha = graficos.modulos.modelos.malha(malha)
		no.add_child(f)
		f.dividir(jogo.PEDACO)
	return no

## Distância, em metros, de cada quadrado de 1 m à água, à cerca, à construção, à trilha e à árvore mais perto.
func _distancias(fora: bool, tam: Vector2, chao: Callable) -> Dictionary:
	var lx := int(tam.x)
	var lz := int(tam.y)
	var r := {}
	for nome in ["agua", "cerca", "casa", "trilha", "arvore"]:
		var a := PackedFloat32Array()
		a.resize(lx * lz)
		a.fill(99.0)
		r[nome] = a
	var marca := func(a: Array, x: float, z: float) -> void:
		if x >= 0.0 and z >= 0.0 and x < lx and z < lz:
			a.append(int(z) * lx + int(x))
	var agua: Array = []
	var trilha: Array = []
	var cerca: Array = []
	var casa: Array = []
	var arvore: Array = []
	for z in lz:
		for x in lx:
			var c: Color = chao.call(x + .5, z + .5)
			if c.a > .5:
				agua.append(z * lx + x)
			elif c.r > .4 or c.b > .5 or (fora and c.g > .4):
				trilha.append(z * lx + x)
	var o: Vector2 = jogo.lugares.origem if fora else Vector2.ZERO
	for q in jogo.predios:
		for z in range(maxi(0, int(q.z - o.y)), mini(lz, ceili(q.z - o.y + q.d))):
			for x in range(maxi(0, int(q.x - o.x)), mini(lx, ceili(q.x - o.x + q.w))):
				casa.append(z * lx + x)
	if fora:
		var d: Dictionary = jogo.lugares.d
		for q in d.get("pecas", []):
			if String(q.n).begins_with("cerca") or String(q.n).begins_with("muro"):
				marca.call(cerca, q.x, q.z)
				var g := deg_to_rad(float(q.get("g", q.get("r", 0.0))))
				for t in [-1.0, 1.0]:
					marca.call(cerca, q.x + cos(g) * t, q.z - sin(g) * t)
		for k in d.get("plantas", {}):
			if k.begins_with("ar") and not k.begins_with("arb") or k.begins_with("pin") or k == "umbu" or k == "xaxim":
				var l: Array = d.plantas[k]
				for i in range(0, l.size(), 4):
					marca.call(arvore, l[i], l[i + 1])
	else:
		for par in [["Cercas", cerca], ["Arvores", arvore]]:
			var g: Node = jogo.mundo.find_child(par[0], false, false)
			for f in (g.get_children() if g != null else []):
				if f is InstanciasFixas:
					var passo: int = 16 if f.usa_cor else 12
					for i in range(0, f.dados.size() - passo + 1, passo):
						marca.call(par[1], f.dados[i + 3], f.dados[i + 11])
	for par in [["agua", agua], ["trilha", trilha], ["cerca", cerca], ["casa", casa], ["arvore", arvore]]:
		var a: PackedFloat32Array = r[par[0]]
		for i in par[1]:
			a[i] = 0.0
		# duas passadas: do alto para baixo e de volta, somando 1 no lado e 1,41 na diagonal
		for z in lz:
			for x in lx:
				var i := z * lx + x
				if x > 0: a[i] = minf(a[i], a[i - 1] + 1.0)
				if z > 0:
					a[i] = minf(a[i], a[i - lx] + 1.0)
					if x > 0: a[i] = minf(a[i], a[i - lx - 1] + 1.41)
					if x < lx - 1: a[i] = minf(a[i], a[i - lx + 1] + 1.41)
		for z in range(lz - 1, -1, -1):
			for x in range(lx - 1, -1, -1):
				var i := z * lx + x
				if x < lx - 1: a[i] = minf(a[i], a[i + 1] + 1.0)
				if z < lz - 1:
					a[i] = minf(a[i], a[i + lx] + 1.0)
					if x < lx - 1: a[i] = minf(a[i], a[i + lx + 1] + 1.41)
					if x > 0: a[i] = minf(a[i], a[i + lx - 1] + 1.41)
		r[par[0]] = a
	return r

func _ruido(freq: float, semente: int) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.fractal_type = FastNoiseLite.FRACTAL_NONE
	r.frequency = freq
	r.seed = semente
	return r

## Retângulos (nas coordenadas do lugar) onde não nasce nada: portas, o que se usa, lavouras, todas as
## obras possíveis (mesmo as que ainda não foram feitas) e o que o jogo já escondeu (valas da irrigação).
func _proibidos(fora: bool) -> Array:
	var r: Array = []
	var o: Vector2 = jogo.lugares.origem if fora else Vector2.ZERO
	for q in jogo.predios:
		r.append(Rect2(q.x - o.x, q.z - o.y, q.w, q.d).grow(.4))
	if fora:
		var d: Dictionary = jogo.lugares.d
		for q in d.get("portas", []):
			r.append(Rect2(q.x - 1.4, q.z - 1.0, 2.8, 2.8))
		for q in d.get("coisas", []):
			r.append(Rect2(q.x - .9, q.z - .9, 1.8, 1.8))
		for q in d.get("coleta", []):
			r.append(Rect2(q.x - .7, q.z - .7, 1.4, 1.4))
		return r
	for l in jogo.mapa.get("lavouras", []):
		r.append(Rect2(l.r[0], l.r[1], l.r[2], l.r[3]).grow(.6))
	for g in jogo.OBRAS.GEOMETRIA.values():
		for q in g.get("esconder", []):
			r.append(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
	for q in jogo.mapa.get("sul", {}).get("esconder", []):
		r.append(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
	for lista in jogo.mundo.get_meta("escondidos", []):
		r.append_array(lista)
	return r

# ---------------------------------------------------------------- menos chamadas de desenho
func _otimizar(no: Node3D) -> void:
	# espécies diferentes com a mesma malha (as araucárias entram com quatro nomes): um conjunto só
	var iguais := {}
	var manchas: Array = []
	for n in no.find_children("*", "MultiMeshInstance3D", true, false):
		if n is InstanciasFixas:
			var g := n.get_parent()
			var k := [n.malha, n.material_override, n.cast_shadow, n.usa_cor, g.is_in_group("capim_lugar")]
			if not iguais.has(k):
				iguais[k] = []
			(iguais[k] as Array).append(n)
		elif n.get_parent() == no and n.multimesh != null and n.multimesh.mesh is PlaneMesh:
			manchas.append(n)
	for k in iguais:
		var l: Array = iguais[k]
		var g: Node = l[0].get_parent()
		if l.all(func(n): return n.get_parent() == g):
			continue
		var d := PackedFloat32Array()
		for n in l:
			d.append_array(n.dados)
			n.get_parent().remove_child(n)
			n.queue_free()
		var junto := InstanciasFixas.new()
		junto.usa_cor = k[3]
		junto.material_override = k[1]
		junto.cast_shadow = k[2]
		junto.dados = d
		junto.malha = k[0]
		g.add_child(junto)
		for n in junto.dividir(jogo.PEDACO):
			if k[4] and graficos.capim_ralo():
				(n as InstanciasFixas).rarear(true)
	_juntar_manchas(manchas)
	for n in no.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		if n is InstanciasFixas or (n is MeshInstance3D and n.get_parent() == no):
			# chão plano não faz sombra em ninguém; o barranco da cascata faz
			if n is MeshInstance3D and n.mesh is ArrayMesh and n.mesh.get_surface_count() == 1 and _eh_chao(n.mesh):
				if n.mesh.get_aabb().size.y < 0.8:
					gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			_fila.append(n)

func _eh_chao(m: Mesh) -> bool:
	var mt := m.surface_get_material(0) as ShaderMaterial
	return mt != null and mt.shader != null and mt.shader.resource_path.ends_with("/lugar.gdshader")

## Manchas de sombra de contato das árvores: um MultiMesh por espécie vira um só.
func _juntar_manchas(l: Array) -> void:
	if l.size() < 2:
		return
	var b := PackedFloat32Array()
	for n in l:
		var mm: MultiMesh = n.multimesh
		if mm.mesh.surface_get_material(0) != l[0].multimesh.mesh.surface_get_material(0) or mm.buffer.size() != mm.instance_count * 12:
			return   # sem tela o buffer vem vazio
		b.append_array(mm.buffer)
	var novo := MultiMesh.new()
	novo.transform_format = MultiMesh.TRANSFORM_3D
	novo.mesh = l[0].multimesh.mesh
	novo.instance_count = b.size() / 12
	novo.buffer = b
	l[0].multimesh = novo
	for i in range(1, l.size()):
		l[i].queue_free()

## As construções do sítio trocam de modelo nas obras: confere de vez em quando se há modelo novo.
func _olhar_predios() -> void:
	var c: Node = jogo.mundo.get_node_or_null("Construcoes")
	if c == null:
		return
	for p in c.get_children():
		for m in p.get_children():
			if _predios.has(m.get_instance_id()):
				continue
			_predios[m.get_instance_id()] = true
			var l: Array = m.find_children("*", "MeshInstance3D", true, false)
			if m is MeshInstance3D:
				l.append(m)
			for n in l:
				if (n as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
					_fila.append(n)

static var _sombras := {}     # malha -> malha de uma superfície só (ou null se não dá)
static var _opacos := {}      # material da sombra, de um e de dois lados

## Troca a sombra de uma peça de várias superfícies (reboco, telha, madeira...) por uma cópia invisível
## com tudo numa superfície só: uma chamada de sombra em vez de uma por material.
func unir_sombra(n: GeometryInstance3D) -> void:
	var malha: Mesh = n.malha if n is InstanciasFixas else (n as MeshInstance3D).mesh
	if malha == null or malha.get_surface_count() < 2 or n.material_override != null or (n is MeshInstance3D and n.skin != null):
		return
	var mats: Array = []
	for i in malha.get_surface_count():   # os prédios têm materiais próprios por cima dos da malha
		var mt: Material = n.get_active_material(i) if n is MeshInstance3D else malha.surface_get_material(i)
		if mt is BaseMaterial3D and mt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mt.albedo_color.a < 1.0:
			_fila.append(n)   # o Juca está atrás do prédio: tenta de novo quando ele voltar a ser opaco
			return
		mats.append(mt)
	if not _sombras.has(malha):
		_sombras[malha] = _malha_de_sombra(malha, mats)
	var ms: Mesh = _sombras[malha]
	if ms == null:
		return
	var s: GeometryInstance3D
	if n is InstanciasFixas:
		var f := InstanciasFixas.new()
		f.usa_cor = n.usa_cor
		f.dados = n.dados
		f.malha = ms
		f.custom_aabb = n.custom_aabb
		s = f
	else:
		s = MeshInstance3D.new()
		s.mesh = ms
	s.name = "SombraUnida"
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.add_child(s)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Só junta superfícies opacas. Copa de árvore (folhagem.gdshader) empresta o material, para a sombra
## balançar junto; shader com recorte (discard, ALPHA) fica como está.
static func _malha_de_sombra(m: Mesh, mats: Array) -> Mesh:
	var folha: Material = null
	var dois_lados := false
	for i in m.get_surface_count():
		var mt: Material = mats[i]
		if m is ArrayMesh and m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		if mt is BaseMaterial3D:
			if mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mt.cull_mode == BaseMaterial3D.CULL_FRONT or mt.billboard_mode != 0:
				return null
			dois_lados = dois_lados or mt.cull_mode == BaseMaterial3D.CULL_DISABLED
		elif mt is ShaderMaterial and mt.shader != null:
			if mt.shader.resource_path.ends_with("/telha.gdshader"):
				continue   # só recorta quando o prédio fica transparente
			var cod: String = mt.shader.code
			if cod.contains("discard") or cod.contains("ALPHA") or (folha != null and folha != mt):
				return null
			folha = mt
		else:
			return null
	if folha == null:
		return _sombra_de_predio(m, dois_lados)
	var st := SurfaceTool.new()
	for i in m.get_surface_count():
		st.append_from(m, i, Transform3D.IDENTITY)
	var arr := st.commit_to_arrays()
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_TEX_UV2] = null
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, folha, "sombra")
	if arr[Mesh.ARRAY_INDEX].size() < 45000:   # na igreja das Missões levaria 45 ms, no meio do jogo
		im.generate_lods(25.0, 60.0, [])
	var r := im.get_mesh()
	r.resource_name = "sombra_unida"
	return r

## Prédio: só posições e normais, e as superfícies grandes (telhas) no primeiro nível de detalhe que
## veio na importação do .glb, que é o que o motor já usava na sombra. Gerar os níveis de novo é lento.
static func _sombra_de_predio(m: Mesh, dois_lados: bool) -> Mesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var b := v.size()
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		if a[Mesh.ARRAY_NORMAL] == null:
			return null
		v.append_array(a[Mesh.ARRAY_VERTEX])
		nr.append_array(a[Mesh.ARRAY_NORMAL])
		if ind.size() > 3000:
			var dados: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), i)
			var lods: Array = dados.get("lods", [])
			if not lods.is_empty():
				var by: PackedByteArray = lods[0].index_data
				if int(dados.vertex_count) > 65536:
					ind = by.to_int32_array()
				else:
					ind = PackedInt32Array()
					ind.resize(by.size() / 2)
					for k in ind.size():
						ind[k] = by.decode_u16(k * 2)
		var o := ix.size()
		ix.resize(o + ind.size())
		for k in ind.size():
			ix[o + k] = ind[k] + b
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if not _opacos.has(dois_lados):
		_opacos[dois_lados] = StandardMaterial3D.new()
		_opacos[dois_lados].cull_mode = BaseMaterial3D.CULL_DISABLED if dois_lados else BaseMaterial3D.CULL_BACK
	r.surface_set_material(0, _opacos[dois_lados])
	r.resource_name = "sombra_unida"
	return r

## Caixinhas soltas de uma cor (a tulha do trato: onze) viram uma malha só, com a cor no vértice.
static func fundir_caixas(no: Node) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var velhas: Array = []
	for n in no.get_children():
		if not (n is MeshInstance3D and n.mesh is BoxMesh and n.material_override is StandardMaterial3D and n.get_child_count() == 0):
			return
		velhas.append(n)
	if velhas.is_empty():
		return
	for n in velhas:
		var a: Array = (n.mesh as BoxMesh).get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX]:
			st.set_color(n.material_override.albedo_color)
			st.set_normal(n.transform.basis * a[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(n.transform * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
		n.queue_free()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = velhas[0].material_override.roughness
	var mi := MeshInstance3D.new()
	mi.name = "Pecas"
	mi.mesh = st.commit()
	mi.material_override = m
	no.add_child(mi)
