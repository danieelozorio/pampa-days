extends Node
## A família do Juca no sítio: a esposa (rotina, tarefa do dia, fala por estação) e os filhos
## (bebê no berço, criança pequena engatinhando, criança no pátio), mais as cenas do pedido de
## casamento, da festa e da chegada do filho (base: cena.gd). Regras e dados: amizade.gd e dados/amizade.json.
## As cenas usam o id do retrato da pessoa (campo "retrato"), então o visual novo das moças entra sozinho.

var jogo: Node
var esposa: Dictionary = {}      ## entrada de jogo.npcs (kind "esposa")
var filhos: Array = []           ## {o, n (número), fase, x, z, f, t, i}
var _berco: Node3D
var _festa: Array = []           ## nós da festa de casamento (somem no fim)
var _convidados: Array = []
var _t := 0.0

const PORTAL := Vector2(25.4, 11.5)                                 ## varanda: o berço fica aqui
const PARADAS_MANHA := [Vector2(30.5, 13.8), Vector2(33.5, 15.2), Vector2(28.0, 16.4)]
const PARADAS_TARDE := [Vector2(24.5, 13.0), Vector2(27.5, 14.8), Vector2(31.0, 12.6)]
const ROTA_CRIANCA := [Vector2(33.0, 14.5), Vector2(35.0, 16.5), Vector2(31.5, 17.0), Vector2(29.5, 14.0)]
const FESTA := Vector2(31.8, 14.4)

func iniciar(j: Node) -> void:
	jogo = j

## Mesmo contorno fino e marrom do Juca (o dos moradores, em zoom de cena, fica grosso e falhado).
func _suave(o: Node3D) -> void:
	Contorno.aplicar(o, 1.2, Color(.22, .15, .11), true)

func _A() -> Amizade:
	return jogo.amizade

func _casada() -> bool:
	return _A().fase == "casado" and _A().par != ""

# ---------------------------------------------------------------- manter a família no mundo
func _process(dt: float) -> void:
	_t += dt
	if jogo == null or jogo.amizade == null:
		return
	if int(_t * 2) != int((_t - dt) * 2):
		_sincronizar()
		_fato_pendente()
	if jogo.cena.ativa or jogo.dormindo:
		return
	var hora := fmod(jogo.clock_m / 60.0, 24.0)
	var no_sitio: bool = jogo.lugares.ativo == "" and jogo.interiores.dentro == ""
	for f in filhos:
		_mover_filho(f, dt, hora, no_sitio)

func _sincronizar() -> void:
	var A := _A()
	if not _casada():
		_remover_tudo()
		return
	var p := A.por_id(A.par)
	if not esposa.is_empty() and esposa.n != p.nome:
		(esposa.o as Node3D).queue_free()
		jogo.npcs.erase(esposa)
		esposa = {}
	if esposa.is_empty():
		var o: Node3D = jogo.lugares.pessoa(str(p.retrato), str(p.nome))
		jogo.add_child(o)
		_suave(o)
		esposa = {"n": p.nome, "kind": "esposa", "o": o, "x": PORTAL.x + 1.0, "z": PORTAL.y + 1.5, "f": -PI / 2, "t": 0.0, "i": 0}
		jogo.npcs.append(esposa)
	var vivos := {}
	for i in A.filhos.size():
		var fh: Dictionary = A.filhos[i]
		var fase := A.fase_filho(fh, jogo.dia)
		vivos[i + 1] = true
		var atual := _achar_filho(i + 1)
		if atual.is_empty() or atual.fase != fase or atual.nome != fh.nome:
			if not atual.is_empty():
				(atual.o as Node3D).queue_free()
				filhos.erase(atual)
			_criar_filho(i + 1, fh, fase)
	for f in filhos.duplicate():
		if not vivos.has(f.n):
			(f.o as Node3D).queue_free()
			filhos.erase(f)
	if A.filhos.size() > 0 and _berco == null:
		_montar_berco()

func _remover_tudo() -> void:
	if not esposa.is_empty():
		(esposa.o as Node3D).queue_free()
		jogo.npcs.erase(esposa)
		esposa = {}
	for f in filhos:
		(f.o as Node3D).queue_free()
	filhos.clear()
	if _berco != null:
		_berco.queue_free()
		_berco = null

func _achar_filho(n: int) -> Dictionary:
	for f in filhos:
		if f.n == n:
			return f
	return {}

# ---------------------------------------------------------------- esposa
## Rotina do dia (chamada pela main a cada quadro). Devolve [andando, parada].
func rotina(n: Dictionary, dt: float, hora: float) -> Array:
	if n.t > 0:
		n.t -= dt
		return [false, true]
	var lista: Array = PARADAS_MANHA if hora < 12.5 else (PARADAS_TARDE if hora < 17.0 else [PORTAL + Vector2(.9, 1.3), PORTAL + Vector2(1.6, 1.0)])
	var s: Vector2 = lista[int(n.i) % lista.size()]
	if jogo._passo(n, s.x, s.y, dt, .9):
		n.t = jogo.rng.randf_range(6, 11)
		n.i = (int(n.i) + 1) % lista.size()
		n.f = -PI / 2 + jogo.rng.randf_range(-.6, .6)
		return [false, true]
	return [true, false]

## F na esposa: a fala muda com a estação, o tempo, o dia e os filhos.
func conversar() -> void:
	var A := _A()
	var p := A.por_id(A.par)
	var r: Dictionary = A.romance().esposa
	var linhas: Array = [r.falas_estacao[Calendario.estacao_idx(jogo.dia)]]
	if jogo.chuva:
		linhas.append(r.fala_chuva)
	if Calendario.semana(jogo.dia).to_lower().begins_with("domingo"):
		linhas.append(r.fala_domingo)
	if not A.filhos.is_empty():
		var fh: Dictionary = A.filhos[(jogo.dia + 1) % A.filhos.size()]
		var grande: bool = A.fase_filho(fh, jogo.dia) == "criança"
		linhas.append(str(r.fala_filho_grande if grande else r.fala_filho).replace("{filho}", str(fh.nome)))
	linhas.append(r.jeito[p.id])
	jogo.atividades.conversar({"id": p.retrato, "nome": p.nome, "falas": [linhas[(jogo.dia + A.pts(p.id)) % linhas.size()]] + linhas})

## Manhã: a tarefa do dia da esposa e o crescimento dos filhos. Devolve linhas para o resumo.
func manha() -> Array:
	var A := _A()
	var linhas: Array = []
	if not _casada():
		return linhas
	var t: Dictionary = A.romance().esposa.tarefas.get(A.par, {})
	if not t.is_empty():
		jogo.caixa[t.item] = int(jogo.caixa.get(t.item, 0)) + int(t.n)
		linhas.append(str(t.texto))
	for fh in A.filhos:
		var idade: int = jogo.dia - int(fh.nasceu)
		for fa in A.romance().filhos.fases:
			if idade == int(fa[1]) and idade > 0:
				linhas.append("%s agora é %s." % [fh.nome, fa[0]])
	return linhas

# ---------------------------------------------------------------- filhos
func _criar_filho(n: int, fh: Dictionary, fase: String) -> void:
	var o: Node3D = jogo.lugares.pessoa("guria" if int(fh.get("sexo", 0)) == 0 else "guri", str(fh.nome))
	jogo.add_child(o)
	_suave(o)
	var fator := {"bebê": .3, "criança pequena": .38, "criança": .74}.get(fase, .74) as float
	o.scale *= fator
	var f := {"o": o, "n": n, "fase": fase, "nome": fh.nome, "x": PORTAL.x - 1.0, "z": PORTAL.y + .5, "f": -PI / 2, "t": 0.0, "i": 0, "escala": o.scale, "fator": fator}
	if fase == "bebê":
		f.x = PORTAL.x - 1.15 + (n - 1) * .0
		f.z = PORTAL.y - .15
	filhos.append(f)
	_pose_filho(f, false)

func _pose_filho(f: Dictionary, andando: bool) -> void:
	var o: Node3D = f.o
	var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
	match f.fase:
		"bebê":
			o.basis = (Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, deg_to_rad(86.0))).scaled(f.escala)
			o.position = Vector3(f.x, deck_y(f.x, f.z) + .42, f.z)
			if an != null and an.has_animation("parado"):
				an.play("parado")
		"criança pequena":
			o.basis = (Basis(Vector3.UP, f.f) * Basis(Vector3.RIGHT, deg_to_rad(-62.0))).scaled(f.escala)
			o.position = Vector3(f.x, deck_y(f.x, f.z) + .1, f.z)
			if an != null:
				var nome := "andar" if andando else "sentado_chao"
				if an.has_animation(nome) and an.current_animation != nome:
					an.play(nome)
				an.speed_scale = .35
		_:
			o.basis = Basis(Vector3.UP, f.f).scaled(f.escala)
			o.position = Vector3(f.x, deck_y(f.x, f.z), f.z)
			if an != null:
				var nome := "andar" if andando else "parado"
				if an.has_animation(nome) and an.current_animation != nome:
					an.play(nome, .2)

func deck_y(x: float, z: float) -> float:
	return jogo.deck_y(x, z)

func _mover_filho(f: Dictionary, dt: float, hora: float, no_sitio: bool) -> void:
	var o: Node3D = f.o
	o.visible = hora >= 6.5 and hora < 20.5 and no_sitio
	if not o.visible:
		return
	var andando := false
	if f.fase == "bebê":
		_pose_filho(f, false)
		return
	if f.t > 0:
		f.t -= dt
	else:
		var rota: Array = ROTA_CRIANCA if f.fase == "criança" else [PORTAL + Vector2(1.6, 1.8), PORTAL + Vector2(3.2, 2.4), PORTAL + Vector2(2.0, 3.2)]
		var s: Vector2 = rota[int(f.i) % rota.size()]
		var vel := 1.3 if f.fase == "criança" else .35
		andando = true
		if jogo._passo(f, s.x, s.y, dt, vel):
			f.t = jogo.rng.randf_range(3, 8)
			f.i = (int(f.i) + 1 + jogo.rng.randi() % 2) % rota.size()
			andando = false
	_pose_filho(f, andando)

func _montar_berco() -> void:
	_berco = Node3D.new()
	_berco.position = Vector3(PORTAL.x - 1.15, deck_y(PORTAL.x - 1.15, PORTAL.y - .15), PORTAL.y - .15)
	jogo.add_child(_berco)
	var mad := _mat(Color("#8a5a2b"))
	var pano := _mat(Color("#f4ecd8"))
	var azul := _mat(Color("#7fb2d9"))
	_peca(_berco, BoxMesh.new(), mad, Vector3(0, .3, 0), Vector3(.62, .06, 1.1))
	for lado in [-1, 1]:
		_peca(_berco, BoxMesh.new(), mad, Vector3(lado * .3, .46, 0), Vector3(.05, .28, 1.1))
	for ponta in [-1, 1]:
		_peca(_berco, BoxMesh.new(), mad, Vector3(0, .5, ponta * .53), Vector3(.62, .36, .05))
	for pe in [[-.28, -.5], [.28, -.5], [-.28, .5], [.28, .5]]:
		_peca(_berco, BoxMesh.new(), mad, Vector3(pe[0], .15, pe[1]), Vector3(.06, .3, .06))
	_peca(_berco, BoxMesh.new(), pano, Vector3(0, .36, 0), Vector3(.52, .06, .98))
	_peca(_berco, BoxMesh.new(), azul, Vector3(0, .4, .2), Vector3(.5, .04, .5))
	_berco.rotation.y = PI / 2

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = .9
	return m

func _peca(pai: Node3D, malha: Mesh, mat: Material, pos: Vector3, tam: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	if malha is BoxMesh:
		(malha as BoxMesh).size = tam
	elif malha is SphereMesh:
		(malha as SphereMesh).radius = tam.x
		(malha as SphereMesh).height = tam.x * 2.0
	elif malha is CylinderMesh:
		(malha as CylinderMesh).top_radius = tam.x
		(malha as CylinderMesh).bottom_radius = tam.x
		(malha as CylinderMesh).height = tam.y
	pai.add_child(mi)
	return mi

# ---------------------------------------------------------------- cenas
func _fato_pendente() -> void:
	var A := _A()
	if A.fatos.is_empty() or jogo.cena.ativa or jogo.dormindo or jogo.hud.painel_aberto or jogo.historia._ocupado:
		return
	if jogo.lugares.ativo != "" or jogo.interiores.dentro != "":
		return
	var hora := fmod(jogo.clock_m / 60.0, 24.0)
	if hora < 7.0 or hora > 17.0:
		return
	for fato in A.fatos.duplicate():
		if fato.begins_with("namoro:"):
			A.fatos.erase(fato)
		elif fato.begins_with("casamento:"):
			A.fatos.erase(fato)
			_rodar(cena_casamento(A.por_id(fato.substr(10))))
			return
		elif fato.begins_with("filho:"):
			A.fatos.erase(fato)
			_rodar(cena_filho(int(fato.substr(6))))
			return

func _rodar(passos: Array) -> void:
	jogo.historia._ocupado = true
	jogo.cena.rodar(passos, func(): jogo.historia._ocupado = false)

const ABRE := [{"t": "preto", "a": 1.0, "s": 0.0}, {"t": "sitio"}, {"t": "vinheta", "a": .45, "s": 0.0}, {"t": "musica", "faixa": "musica_casa"}]

## Pedido de casamento: dito onde a pessoa estiver, perto dela.
func cena_pedido(p: Dictionary, dia_casamento: int) -> Array:
	var nome := str(p.nome)
	var q := str(p.retrato)
	return [
		{"t": "vinheta", "a": .5, "s": .6},
		{"t": "musica", "faixa": "musica_casa"},
		{"t": "camera", "foco": "juca", "zoom": 1.6, "s": 1.2},
		{"t": "fala", "nome": "", "texto": "O Juca respirou fundo. A aliança, comprada com o primeiro dinheiro bom do sítio, pesava no bolso como um tijolo."},
		{"t": "fala", "nome": "Juca", "quem": "", "texto": "%s... Faz três anos que eu cheguei aqui de mala na mão. Eu não sabia ficar. Tu me ensinaste." % nome.split(" ")[-1]},
		{"t": "fala", "nome": "", "texto": "Ele abriu a mão. A aliança brilhou na luz da tarde."},
		{"t": "fala", "nome": nome, "quem": q, "texto": "Juca... eu esperei tanto por isso que já tinha desistido de esperar."},
		{"t": "fala", "nome": nome, "quem": q, "texto": "Sim. Eu caso contigo. Marca o dia: no sítio, com a vila toda e o teu avô olhando de algum lugar."},
		{"t": "faz", "f": {"aviso": "O casamento será no dia %d, no sítio. Prepare-se para a festa!" % dia_casamento}},
		{"t": "vinheta", "a": 0.0, "s": 1.0},
		{"t": "musica", "faixa": ""}]

## A festa: arco de flores, mesas, convidados, música, dança e a última carta do avô.
func cena_casamento(p: Dictionary) -> Array:
	var nome := str(p.nome)
	var q := str(p.retrato)
	var mae_foi: bool = jogo.historia.fatos.has("mae_foi")
	var s: Array = ABRE + [
		{"t": "faz", "f": {"familia": "festa_montar:" + str(p.id)}},
		{"t": "hora", "h": 16.6},
		{"t": "por", "quem": "esposa", "x": FESTA.x + .7, "z": FESTA.y + .5, "f": -1.57},
		{"t": "por", "quem": "juca", "x": FESTA.x - .7, "z": FESTA.y + .5, "f": -1.57},
		{"t": "camera", "foco": FESTA + Vector2(0, -.9), "zoom": .8, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 2.0},
		{"t": "camera", "foco": FESTA + Vector2(0, -.4), "zoom": 1.1, "s": 11.0, "espera": false},
		{"t": "fala", "nome": "", "texto": "O sítio nunca esteve tão cheio. A vila inteira subiu a estrada com bolo, cuca, gaita e flor do campo."},
		{"t": "fala", "nome": "Padre Anselmo", "quem": "padre", "texto": "Estamos aqui, debaixo deste céu, para ver o Juca e %s dizerem o que o coração já disse faz tempo." % nome},
		{"t": "fala", "nome": "Padre Anselmo", "quem": "padre", "texto": "O avô dele ajudou a pintar a minha igreja. Hoje eu tenho a honra de abençoar a casa que ele deixou."}]
	if mae_foi:
		s.append({"t": "fala", "nome": "", "texto": "Na mesa mais perto, sobre um paninho branco, alguém deixou a cuia da Dona Cida. O vento mexia as flores do arco, como quem ainda estivesse ali."})
	s += [
		{"t": "fala", "nome": nome, "quem": q, "texto": "Eu prometo cuidar do sítio, dos bichos e de ti, Juca. Nessa ordem... brincadeira. De ti primeiro."},
		{"t": "fala", "nome": "Juca", "quem": "", "texto": "Eu prometo não ir embora. Nunca mais."},
		{"t": "fala", "nome": "Padre Anselmo", "quem": "padre", "texto": "Então que a terra e o tempo sejam testemunhas. Estão casados!"},
		{"t": "musica", "faixa": "musica_tarde"},
		{"t": "faz", "f": {"familia": "festa_danca"}},
		{"t": "camera", "foco": FESTA + Vector2(0, -.3), "zoom": 1.0, "s": 2.0},
		{"t": "tom", "r": 1.0, "g": .55, "b": .2, "a": .22, "s": 5.0},
		{"t": "fala", "nome": "Tio Nestor", "quem": "gaiteiro", "texto": "Vaneira pra noiva e pro noivo! Quem não dançar, não come cuca!"},
		{"t": "espera", "s": 3.0},
		{"t": "fala", "nome": "", "texto": "Dançaram até o sol encostar nas coxilhas. Quem tinha cuidado do sítio sozinho tanto tempo agora tinha, ao redor, uma casa inteira de gente."},
		{"t": "preto", "a": 1.0, "s": 2.0},
		{"t": "faz", "f": {"familia": "festa_fim"}},
		{"t": "faz", "f": {"fato": {"casou": true}, "aviso": "O Juca e %s agora moram juntos no sítio." % nome}},
		{"t": "faz", "f": {"fato": {"ultima_carta": true}}},
		{"t": "tom", "r": 1.0, "g": .5, "b": .2, "a": 0.0, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 1.6},
		{"t": "vinheta", "a": 0.0, "s": 1.0},
		{"t": "musica", "faixa": ""}]
	return s

## Chegada do filho n: manhã na varanda, o jogador escolhe o nome.
func cena_filho(n: int) -> Array:
	var A := _A()
	var p := A.por_id(A.par)
	var nome := str(p.nome)
	var q := str(p.retrato)
	var nomes: Array = A.romance().filhos.nomes[mini(n - 1, A.romance().filhos.nomes.size() - 1)]
	return ABRE + [
		{"t": "por", "quem": "esposa", "x": PORTAL.x + .9, "z": PORTAL.y + 1.3, "f": -2.4},
		{"t": "por", "quem": "juca", "x": PORTAL.x + .1, "z": PORTAL.y + 1.5, "f": -2.0},
		{"t": "camera", "foco": PORTAL + Vector2(-.3, .5), "zoom": 1.2, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 2.0},
		{"t": "camera", "foco": PORTAL + Vector2(-.6, .3), "zoom": 1.8, "s": 9.0, "espera": false},
		{"t": "fala", "nome": "", "texto": "O sítio acordou diferente. Na varanda, o sol de manhã batia num berço de madeira que o Juca mesmo tinha lixado."},
		{"t": "fala", "nome": nome, "quem": q, "texto": "Juca... vem. Ele chegou de madrugada. É miúdo e tem a tua testa teimosa."},
		{"t": "fala", "nome": "", "texto": "Os dedinhos fecharam em volta do dedo do Juca. E o sítio, de repente, ficou pequeno de tanto amor."},
		{"t": "fala", "nome": nome, "quem": q, "texto": "Falta escolher o nome."},
		{"t": "escolha", "nome": "Nome do filho", "texto": "Como vai se chamar a criança?", "quem": q, "opcoes": [
			{"t": nomes[0], "passos": [{"t": "faz", "f": {"familia": "nomear:%d:%s:0" % [n, nomes[0]]}}]},
			{"t": nomes[1], "passos": [{"t": "faz", "f": {"familia": "nomear:%d:%s:1" % [n, nomes[1]]}}]}]},
		{"t": "fala", "nome": nome, "quem": q, "texto": "Combina. Vai crescer correndo atrás das galinhas, já estou vendo."},
		{"t": "faz", "f": {"aviso": "A família do Juca aumentou. A criança fica na varanda e cresce com o tempo."}},
		{"t": "vinheta", "a": 0.0, "s": 1.0},
		{"t": "musica", "faixa": ""}]

## Chamado pela cena (passo "por" com quem "esposa") e pelo historia._fazer (chave "familia").
func por(p: Dictionary) -> void:
	if str(p.quem) != "esposa" or esposa.is_empty():
		return
	var o: Node3D = esposa.o
	esposa.x = float(p.x); esposa.z = float(p.z); esposa.f = float(p.get("f", 0.0))
	o.visible = true
	o.position = Vector3(esposa.x, deck_y(esposa.x, esposa.z), esposa.z)
	o.rotation.y = esposa.f

func acao(txt: String) -> void:
	var v := txt.split(":")
	match v[0]:
		"festa_montar":
			_festa_montar()
		"festa_danca":
			_festa_danca()
		"festa_fim":
			_festa_fim()
		"nomear":
			_A().nomear(int(v[1]), v[2], int(v[3]))
			_sincronizar()

# ---------------------------------------------------------------- festa
func _festa_montar() -> void:
	_festa_fim()
	var raiz := Node3D.new()
	raiz.name = "FestaCasamento"
	jogo.add_child(raiz)
	_festa.append(raiz)
	var cx := FESTA.x
	var cz := FESTA.y
	var gy: float = jogo.altura_chao(cx, cz)
	var mad := _mat(Color("#8a5a2b"))
	# arco de flores atrás do casal
	for lado in [-1, 1]:
		_peca(raiz, CylinderMesh.new(), mad, Vector3(cx + lado * 1.35, gy + 1.2, cz - 1.0), Vector3(.07, 2.4, .07))
	var topo := _peca(raiz, BoxMesh.new(), mad, Vector3(cx, gy + 2.35, cz - 1.0), Vector3(2.8, .08, .08))
	var cores := [Color("#f4d84a"), Color("#fbf3e4"), Color("#e8685a"), Color("#b58be0"), Color("#ff9ab0"), Color("#f4d84a")]
	for i in 15:
		var t := float(i) / 14.0
		_peca(raiz, SphereMesh.new(), _mat(cores[i % cores.size()]), Vector3(cx - 1.4 + 2.8 * t, gy + 2.3 + sin(t * PI) * .15, cz - 1.0), Vector3(.12, .12, .12))
	for lado in [-1, 1]:
		for k in 8:
			_peca(raiz, SphereMesh.new(), _mat(cores[(k + 2) % cores.size()]), Vector3(cx + lado * 1.35, gy + .3 + k * .26, cz - 1.0), Vector3(.1, .1, .1))
	# mesas com comida
	for mx in [-3.4, 3.4]:
		var tx: float = cx + mx
		var tz: float = cz - 1.6
		_peca(raiz, BoxMesh.new(), _mat(Color("#7a5232")), Vector3(tx, gy + .72, tz), Vector3(2.2, .08, .8))
		for pe in [[-1.0, -.3], [1.0, -.3], [-1.0, .3], [1.0, .3]]:
			_peca(raiz, BoxMesh.new(), mad, Vector3(tx + pe[0], gy + .36, tz + pe[1]), Vector3(.07, .72, .07))
		_peca(raiz, BoxMesh.new(), _mat(Color("#fbf3e4")), Vector3(tx, gy + .77, tz), Vector3(2.0, .02, .7))
		var comida := [Color("#d9a55b"), Color("#f2d27a"), Color("#c2562e"), Color("#f4ecd8"), Color("#8fbf5a"), Color("#e8685a")]
		for i in 6:
			var m := _peca(raiz, SphereMesh.new(), _mat(comida[i]), Vector3(tx - .8 + i * .32, gy + .87, tz + (.12 if i % 2 == 0 else -.12)), Vector3(.12, .12, .12))
			m.scale = Vector3(1.0, .7, 1.0)
	# bandeirinhas
	for i in 14:
		var t := float(i) / 13.0
		_peca(raiz, BoxMesh.new(), _mat(cores[i % cores.size()]), Vector3(cx - 5.0 + 10.0 * t, gy + 3.1 - sin(t * PI) * .5, cz - 2.2), Vector3(.22, .26, .02))
	# convidados
	var lista: Array = _A().romance().festa.convidados
	# roda aberta em volta do casal (elipse; o lado sul fica livre para a câmera e o norte para o arco)
	var pos: Array = []
	for g in [150.0, 180.0, 210.0, 240.0, 300.0, 330.0, 0.0, 30.0]:
		pos.append(Vector2(cos(deg_to_rad(g)) * 3.0, sin(deg_to_rad(g)) * 2.0))
	for i in lista.size():
		var c: Array = lista[i]
		var o: Node3D = jogo.lugares.pessoa(str(c[0]), str(c[1]))
		if c[0] == "guri" or c[0] == "guria":
			o.scale *= .78
		jogo.add_child(o)
		_suave(o)
		var pp: Vector2 = FESTA + Vector2(0, .5) + pos[i]
		o.position = Vector3(pp.x, jogo.altura_chao(pp.x, pp.y), pp.y)
		var al: Vector2 = FESTA + Vector2(0, .5) - pp
		o.rotation.y = atan2(-al.y, al.x)
		var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if an != null:
			var nm := "segurando" if c[0] == "gaiteiro" else "parado_pe"
			if an.has_animation(nm):
				an.play(nm)
		_convidados.append(o)
		_festa.append(o)
	# o padre fica atrás do casal, no meio do arco
	var padre: Node3D = jogo.lugares.pessoa("padre", "Padre Anselmo")
	jogo.add_child(padre)
	_suave(padre)
	padre.position = Vector3(cx, jogo.altura_chao(cx, cz - .5), cz - .5)
	padre.rotation.y = -1.57
	_festa.append(padre)
	var an2 := padre.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if an2 != null and an2.has_animation("parado_pe"):
		an2.play("parado_pe")
	# tira o padre e o gaiteiro de dentro da lista de convidados (já estão no arco/no pátio)

func _festa_danca() -> void:
	for o in _convidados:
		var an := (o as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
		if an != null and an.has_animation("comemorar"):
			an.get_animation("comemorar").loop_mode = Animation.LOOP_LINEAR
			an.play("comemorar", .3)
	if not esposa.is_empty():
		var an := (esposa.o as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
		if an != null and an.has_animation("comemorar"):
			an.get_animation("comemorar").loop_mode = Animation.LOOP_LINEAR
			an.play("comemorar", .3)

func _festa_fim() -> void:
	for n in _festa:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_festa.clear()
	_convidados.clear()
