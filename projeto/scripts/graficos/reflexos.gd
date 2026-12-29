extends Node
## Reflexo da cena na água (opção "reflexos"): 0 e 1 não usam nada daqui (o céu refletido é do ceu.gd);
## 2 e 3 ligam o espelho plano: uma segunda câmera, espelhada no nível da água, desenha só o que se reflete.
##
## COMO. A câmera do jogo é ortogonal, então o espelho também é: mesma largura, posição e eixos refletidos no plano
## y = nível da água, com o eixo de cima invertido (a imagem sai de cabeça para baixo, e o shader lê virado). Um ponto
## da água cai no mesmo lugar das duas imagens, e deslocar a câmera desloca o reflexo inteiro por igual. Por isso dá
## para refazer a imagem só a cada 2 ou 3 quadros: nos outros, `reflexo_mapa` anda junto com a câmera e nada escorrega.
## O QUE ENTRA. Só o que tem o bit CAMADA: árvores, prédios, pontes, gente e bichos que, vistos a 50°, caem em cima
## de alguma água (_toca). Capim, chão reto, manchas e partículas ficam fora. O barranco alto da mata entra: por baixo
## o chão não se vê (cull_back), então não precisa de recorte no plano da água.
## LUZ. O espelho tem ambiente próprio (sem névoa, oclusão, brilho nem acerto de cor) e um sol só dele, sem sombra: o
## sol do jogo está fora da camada, senão o motor refaria o mapa de sombra para a segunda câmera.
## QUANDO. Só com água na tela; sem água, na mina e nas salas, o espelho para (custo zero).
##
## SSR (Forward+) não serve: o motor só o aplica em material opaco (a água é transparente) e, olhando a 50° de cima, o
## que a água reflete é o lado de baixo das coisas, que não está na tela.

const CAMADA := 1 << 17                      # bit de render só do espelho
const DIVIDE := {2: 3.0, 3: 2.0}             # um terço ou metade da resolução do 3D
const CADA := {2: 3, 3: 2}                   # quadros entre uma imagem e outra
const LOD := {2: 10.0, 3: 6.0}
const MARGEM := 1.08                         # folga da imagem, para a câmera andar entre uma e outra
const CELA := 2.0                            # metros da grade de água
const FORA_DO_MAPA := 24.0                   # metros de água além do mapa que ainda contam (lagoa, Guaíba)
const ALTO_CHAO := 1.0                       # barranco mais alto que isto reflete
const ALTURA_MIUDA := .9                     # metros: planta mais baixa que isto não reflete
const CLARO := 2.6                           # o que se vê é o lado de baixo, na sombra: sem este rebote sai preto
const NIVEL_ARROIO := -.45
const TANTO := .84                           # tangente de 40°: a câmera desce um pouco nas cenas

## Uma água plana: nível, material e grade de onde há água de verdade (o arroio e a margem são tortos).
class Agua:
	var y := 0.0
	var mat: ShaderMaterial
	var r := Rect2()
	var nx := 0
	var nz := 0
	var tem := PackedByteArray()

	func toca(q: Rect2) -> bool:
		if not r.intersects(q):
			return false
		var a := ((q.position - r.position) / CELA).floor()
		var b := ((q.end - r.position) / CELA).floor()
		for j in range(maxi(int(a.y), 0), mini(int(b.y), nz - 1) + 1):
			for i in range(maxi(int(a.x), 0), mini(int(b.x), nx - 1) + 1):
				if tem[j * nx + i] == 1:
					return true
		return false

var jogo: Node
var graficos: Node
var nivel := 0
var ligado := false          # há água na tela e o espelho está desenhando
var feitas := 0              # imagens refeitas (medição e testes)
var vp: SubViewport
var _cam: Camera3D
var _env: Environment
var _sol: DirectionalLight3D
var _completo := false
var _aguas := {}             # lugar ("" = sítio) -> [Agua]
var _dinamicos: Array = []   # gente, bichos e o que o Juca carrega: conferidos aos poucos
var _vistos := {}            # id de quem já está em _dinamicos
var _novos: Array = []       # nós que nasceram depois
var _lugar := "?"
var _espera := 0
var _vez := 0
var _agua: Agua
var _foto := Transform3D()   # câmera do jogo quando a imagem foi feita
var _foto_tam := Vector2.ONE

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	_completo = g.completo()
	process_priority = 100     # depois de main.gd ter posto a câmera do quadro

func aplicar(cfg: Dictionary, _c: bool) -> void:
	var n := clampi(int(cfg.get("reflexos", 0)), 0, 3)
	nivel = n if n >= 2 else 0
	if nivel == 0:
		_desmontar()
		return
	if vp == null:
		_montar()
	vp.mesh_lod_threshold = LOD[nivel]
	_espera = 0

func atualizar(_dt: float) -> void:
	pass   # o trabalho é no _process: a câmera do quadro só fica pronta depois da luz

# ---------------------------------------------------------------- montar e desmontar
func _montar() -> void:
	vp = SubViewport.new()
	vp.name = "Espelho"
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.gui_disable_input = true
	vp.handle_input_locally = false
	_env = Environment.new()
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.cull_mask = CAMADA
	_cam.environment = _env
	vp.add_child(_cam)
	add_child(vp)
	_cam.current = true
	_sol = DirectionalLight3D.new()
	_sol.name = "SolDoEspelho"
	_sol.layers = CAMADA
	_sol.shadow_enabled = false
	_sol.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_sol)
	jogo.cam.cull_mask &= ~CAMADA      # tudo continua na camada 1; assim o jogo não vê o sol do espelho
	get_tree().node_added.connect(_entrou)
	_lugar = "?"

func _desmontar() -> void:
	if vp == null:
		return
	get_tree().node_added.disconnect(_entrou)
	_desligar_tudo()
	vp.queue_free()
	_sol.queue_free()
	vp = null
	_sol = null
	jogo.cam.cull_mask |= CAMADA
	_dinamicos.clear()
	_vistos.clear()
	_novos.clear()
	_aguas.clear()
	_agua = null

func _desligar_tudo() -> void:
	ligado = false
	_agua = null
	_sol.visible = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for l in _aguas.values():
		for a in l:
			a.mat.set_shader_parameter("reflexo_liga", Vector2.ZERO)

# ---------------------------------------------------------------- todo quadro
func _process(_dt: float) -> void:
	if nivel == 0 or jogo == null or jogo.mundo == null:
		return
	var id: String = jogo.lugares.ativo if jogo.lugares != null else ""
	if id != _lugar:
		_lugar = id
		_desligar_tudo()
		if not _aguas.has(id):
			_chegou(id)
	_conferir_novos()
	var aguas: Array = _aguas[id]
	if aguas.is_empty() or jogo.sol.abafado:
		if ligado:
			_desligar_tudo()
		return
	_espera -= 1
	var c: Camera3D = jogo.cam
	var refaz := _espera <= 0 or _saiu_da_folga(c)
	if refaz:
		_espera = CADA[nivel]
		var a := _na_tela(aguas, c)
		if a != _agua or (a != null) != ligado:
			_desligar_tudo()
			_agua = a
			ligado = a != null
			_sol.visible = ligado
			if ligado:
				a.mat.set_shader_parameter("reflexo_tex", vp.get_texture())
				a.mat.set_shader_parameter("reflexo_liga", Vector2(1.0, 1.0 if _completo else 0.0))
		if ligado:
			_mexidos()
			_fotografar(c)
	if ligado:
		_agua.mat.set_shader_parameter("reflexo_mapa", _mapa(c))

## Largura e altura do que a câmera vê, em metros.
func _tam(c: Camera3D) -> Vector2:
	var s: Vector2 = jogo.get_viewport().get_visible_rect().size
	if c.keep_aspect == Camera3D.KEEP_WIDTH:
		return Vector2(c.size, c.size * s.y / s.x)
	return Vector2(c.size * s.x / s.y, c.size)

func _saiu_da_folga(c: Camera3D) -> bool:
	if not ligado:
		return false
	var t := c.global_transform
	if not t.basis.is_equal_approx(_foto.basis):
		return true
	var d := t.origin - _foto.origin
	var f := (_foto_tam - _tam(c)) * .5
	return absf(d.dot(t.basis.x)) > f.x or absf(d.dot(t.basis.y)) > f.y

func _fotografar(c: Camera3D) -> void:
	var s: Vector2 = jogo.get_viewport().get_visible_rect().size
	var px := Vector2i((s * jogo.get_viewport().scaling_3d_scale * MARGEM / DIVIDE[nivel]).ceil().max(Vector2(16, 16)))
	if vp.size != px:
		vp.size = px
	_foto = c.global_transform
	_foto_tam = _tam(c) * MARGEM
	var b := _foto.basis.orthonormalized()
	var x := b.x * Vector3(1, -1, 1)
	var y := -(b.y * Vector3(1, -1, 1))
	var z := b.z * Vector3(1, -1, 1)
	var o := _foto.origin
	o.y = 2.0 * _agua.y - o.y
	_cam.global_transform = Transform3D(Basis(x, y, z), o)
	_cam.keep_aspect = c.keep_aspect
	_cam.size = c.size * MARGEM
	# começa pouco antes da água mais próxima e vai além da copa mais alta
	_cam.near = c.near
	_cam.far = c.far + 20.0
	_luz()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	feitas += 1

## A mesma luz da hora. Sem sombra, a soma é linear nos dois renderizadores: vale a energia de antes do _forca_gl.
func _luz() -> void:
	var s: Node = jogo.sol
	_env.ambient_light_color = s.env.ambient_light_color
	_env.ambient_light_energy = s.env.ambient_light_energy * CLARO
	_sol.global_transform = jogo.sol_luz.global_transform
	_sol.light_color = s.cor_sol
	_sol.light_energy = s.energia * s.k_luz * lerpf(s.FORA_SOL, s.FORA_LUA, s.noite) * (.35 if jogo.chuva else 1.0)

## SCREEN_UV da câmera de agora -> uv da imagem. Vale para qualquer ponto da água, em qualquer nível.
func _mapa(c: Camera3D) -> Vector4:
	var t := _tam(c)
	var d := c.global_position - _foto.origin
	var dx := d.dot(_foto.basis.x)
	var dy := d.dot(_foto.basis.y)
	return Vector4(t.x / _foto_tam.x, -t.y / _foto_tam.y,
		.5 + (dx - t.x * .5) / _foto_tam.x, .5 + (dy + t.y * .5) / _foto_tam.y)

## A água que mais aparece na tela (na mata há duas alturas: em cima e embaixo da cascata). null = nenhuma.
func _na_tela(aguas: Array, c: Camera3D) -> Agua:
	var melhor: Agua = null
	var mais := 0
	var b := c.global_transform.basis
	var o := c.global_position
	var meia := _tam(c) * .5
	for a in aguas:
		var n := 0
		for j in 9:
			for i in 15:
				var p := o + b.x * meia.x * (i / 7.0 - 1.0) + b.y * meia.y * (j / 4.0 - 1.0)
				p -= b.z * ((a.y - p.y) / -b.z.y)
				var u := Vector2(p.x, p.z)
				if a.toca(Rect2(u - Vector2(.5, .5), Vector2.ONE)):
					n += 1
		if n > mais:
			mais = n
			melhor = a
	return melhor

# ---------------------------------------------------------------- onde há água
func _chegou(id: String) -> void:
	var l: Array = []
	_aguas[id] = l
	if id == "":
		var pai: Node = jogo.mundo.get_node_or_null("Agua")
		for n in (pai.get_children() if pai != null else []):
			var m := n.material_override as ShaderMaterial if n is MeshInstance3D else null
			if m != null:
				var dy = m.get_shader_parameter("nivel")
				l.append(_nova(n, m, n.global_position.y + (float(dy) if dy != null else NIVEL_ARROIO), Rect2(0, 0, jogo.MW, jogo.MH)))
	else:
		var no: Node3D = jogo.lugares.get_node_or_null("Lugar_" + id)
		var ys := {}
		for a in jogo.lugares.d.get("aguas", []):
			ys[Vector3(no.position.x + (a.ret[0] + a.ret[2]) / 2.0, a.y, no.position.z + (a.ret[1] + a.ret[3]) / 2.0)] = true
		for n in (no.get_children() if not ys.is_empty() else []):
			if n is MeshInstance3D and n.mesh is PlaneMesh and ys.keys().any(func(p): return p.is_equal_approx(n.global_position)):
				var m := (n.mesh as PlaneMesh).material as ShaderMaterial
				if n.material_override is ShaderMaterial:
					m = n.material_override
				if m != null:
					l.append(_nova(n, m, n.global_position.y, Rect2(jogo.lugares.origem, Vector2(jogo.lugares.W, jogo.lugares.H))))
	if l.is_empty():
		return
	if id == "":
		for n in jogo.get_children():
			if n != graficos and n != jogo.lugares and n != jogo.interiores:
				_marcar(n)
	else:
		_marcar(jogo.lugares.get_node("Lugar_" + id))
		_marcar(jogo.jogador)

func _nova(n: MeshInstance3D, m: ShaderMaterial, y: float, mapa: Rect2) -> Agua:
	var a := Agua.new()
	a.y = y
	a.mat = m
	var c: AABB = n.global_transform * n.get_aabb()
	a.r = Rect2(c.position.x, c.position.z, c.size.x, c.size.z).intersection(mapa.grow(FORA_DO_MAPA))
	a.nx = ceili(a.r.size.x / CELA)
	a.nz = ceili(a.r.size.y / CELA)
	a.tem.resize(a.nx * a.nz)
	for j in a.nz:
		for i in a.nx:
			for k in 9:   # o arroio tem 2,4 m: um ponto só por cela podia não achar
				var p := a.r.position + Vector2(i + (k % 3) / 2.0, j + (k / 3) / 2.0) * CELA
				if not mapa.has_point(p) or jogo.altura_chao(p.x, p.y) < y:
					a.tem[j * a.nx + i] = 1
					break
	return a

# ---------------------------------------------------------------- o que se reflete
func _entrou(n: Node) -> void:
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		_novos.append(n)

func _conferir_novos() -> void:
	if _novos.is_empty():
		return
	var l := _novos
	_novos = []
	for n in l:
		if is_instance_valid(n) and n.is_inside_tree() and not graficos.is_ancestor_of(n) and not (jogo.interiores != null and jogo.interiores.is_ancestor_of(n)):
			_um(n)

func _marcar(n: Node) -> void:
	_um(n)
	for f in n.get_children():
		_marcar(f)

## Anda sozinho (gente, bicho) ou está preso a quem anda.
func _anda(n: Node) -> bool:
	if n is MeshInstance3D and n.skin != null:
		return true
	return not (jogo.mundo.is_ancestor_of(n) or (jogo.lugares != null and jogo.lugares.is_ancestor_of(n)))

func _um(n: Node) -> void:
	if not (n is MeshInstance3D or n is MultiMeshInstance3D):
		return
	var g := n as GeometryInstance3D
	if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return
	var malha: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g.multimesh != null else null)
	if malha == null or malha is PlaneMesh or malha is QuadMesh:
		return
	if _anda(n):
		if not _vistos.has(g.get_instance_id()):
			_vistos[g.get_instance_id()] = true
			_dinamicos.append(g)
		return
	var alta := ALTO_CHAO if _eh_chao(malha) else .12
	_por(g, _reflete(g, malha, alta))

func _por(g: GeometryInstance3D, sim: bool) -> void:
	if ((g.layers & CAMADA) != 0) != sim:
		g.layers = (g.layers | CAMADA) if sim else (g.layers & ~CAMADA)

func _eh_chao(m: Mesh) -> bool:
	var mt := (m.surface_get_material(0) if m.get_surface_count() > 0 else null) as ShaderMaterial
	return mt != null and mt.shader != null and mt.shader.resource_path.get_file() in ["lugar.gdshader", "terreno.gdshader"]

func _reflete(g: GeometryInstance3D, malha: Mesh, alta: float) -> bool:
	if g is InstanciasFixas and g.is_inside_tree():
		if g.material_override is ShaderMaterial and g.material_override.shader.resource_path.ends_with("/capim_vento.gdshader"):
			return false
		var c := malha.get_aabb()
		var raio := Vector2(maxf(absf(c.position.x), absf(c.end.x)), maxf(absf(c.position.z), absf(c.end.z))).length()
		var passo: int = 16 if g.usa_cor else 12
		var d: PackedFloat32Array = g.dados
		var o: Vector3 = g.global_position
		for i in range(0, d.size() - 11, passo):
			var e := Vector3(d[i], d[i + 4], d[i + 8]).length()
			var ey := Vector3(d[i + 1], d[i + 5], d[i + 9]).length()
			var h := c.size.y * ey
			if h < ALTURA_MIUDA:
				continue   # seixo, trevo, folhagem rasteira
			var p := o + Vector3(d[i + 3], d[i + 7], d[i + 11])
			var lado := raio * e
			if _cai_na_agua(AABB(p + Vector3(-lado, c.position.y * ey, -lado), Vector3(lado * 2.0, h, lado * 2.0)), alta):
				return true
		return false
	var a: AABB = g.global_transform * g.get_aabb()
	return a.get_longest_axis_size() > .3 and _cai_na_agua(a, alta)

## O reflexo de um ponto a `h` metros da água aparece h / tan(50°) para o lado da câmera: a sombra dessa caixa toca água?
func _cai_na_agua(a: AABB, alta := .12) -> bool:
	for l in _aguas.values():
		for w in l:
			var h: float = a.end.y - w.y
			if h < alta:
				continue
			var r := Rect2(a.position.x, a.position.z, a.size.x, a.size.z)
			var leva := Vector2(jogo.SY, jogo.CY) * h / TANTO
			if w.toca(r.merge(Rect2(r.position + leva, r.size))):
				return true
	return false

## Quem anda: um quarto da lista a cada imagem.
func _mexidos() -> void:
	_vez = (_vez + 1) % 4
	var i := _dinamicos.size() - 1
	while i >= 0:
		if i % 4 == _vez:
			var g = _dinamicos[i]
			if not is_instance_valid(g):
				_dinamicos.remove_at(i)
			elif g.is_inside_tree():
				var p: Vector3 = g.global_position
				_por(g, _cai_na_agua(AABB(p - Vector3(.8, .3, .8), Vector3(1.6, 2.6, 1.6))))
		i -= 1
