extends SceneTree
## Teste sem tela da rugosidade: classes dos materiais, mapas, molhar/secar, salas secas e volta ao original.
## godot --headless --path projeto --script res://ferramentas/teste_rugosidade.gd
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _foto(r: Node) -> Dictionary:
	var f := {}
	for id in r._itens:
		var b = r._itens[id].ref.get_ref()
		if b != null:
			f[b] = [b.roughness, b.metallic, b.metallic_specular, b.albedo_color, b.roughness_texture]
	return f

func _process(_dt: float) -> bool:
	n += 1
	if n < 6:
		return false
	m.set_process(false)
	var g = m.graficos
	var r: Node = g.modulos.get("rugosidade")
	_ok(r != null, "módulo carregado")
	if n == 6:
		g.aplicar("alto")
		m.lugares.viajar("vila", true)
		return false
	if n < 10:
		return false
	m.chuva = false
	m.lugares.voltar_para_casa()
	r._minuto = -1.0
	r.atualizar(.016)
	while not r._fila.is_empty():
		r.atualizar(.016)
	_ok(r._itens.size() > 60, "%d materiais classificados, %d shaders do mapa" % [r._itens.size(), r._shaders.size()])
	var por := {}
	for id in r._itens:
		var it: Dictionary = r._itens[id]
		por[it.classe] = int(por.get(it.classe, 0)) + 1
	print(por)
	for c in ["madeira", "telha", "pedra", "metal", "vidro", "palha", "pintado", "reboco", "assoalho", "pele"]:
		_ok(por.has(c), "tem material da classe " + c)
	var seco := _foto(r)
	_ok(seco.keys().all(func(b): return b.metallic <= (.601 if r._reflete else .251)), "metal na medida do céu refletido (até 0,60 com céu, 0,25 sem)")
	r._no(m.interiores._salas.casa.find_children("*", "MeshInstance3D", true, false)[0])
	_ok(_foto(r).hash() == seco.hash(), "passar de novo pelo mesmo nó não ajusta duas vezes")
	# chuva aos poucos
	m.chuva = true
	var antes: int = r.escritas
	var quadros := 0
	while r.agua < 1.0 or not r._fila.is_empty():
		var e: int = r.escritas
		r.atualizar(.05)
		quadros += 1
		if r.escritas - e > r.POR_QUADRO + 1:
			_ok(false, "escritas demais num quadro: %d" % (r.escritas - e))
			break
	_ok(quadros * .05 > r.MOLHA * .95, "molha aos poucos: %.0f s, %.2f escritas por quadro" % [quadros * .05, float(r.escritas - antes) / quadros])
	antes = r.escritas
	for i in 200:
		r.atualizar(.05)
	_ok(r.escritas == antes, "encharcado: nenhuma escrita")
	var molhado := _foto(r)
	var escuros := 0
	var dentro_ok := true
	for id in r._itens:
		var it: Dictionary = r._itens[id]
		var b = it.ref.get_ref()
		if b == null or not seco.has(b):
			continue
		if it.molha and b.roughness < seco[b][0] - .05:
			escuros += 1
		if not it.molha and molhado[b].hash() != seco[b].hash():
			dentro_ok = false
	_ok(escuros > 20, "%d materiais de fora molhados" % escuros)
	_ok(dentro_ok, "o que é das salas, gente e bicho não molha")
	# cópia de um material molhado (prédio transparente)
	for id in r._itens.keys():
		var it: Dictionary = r._itens[id]
		if it.classe == "telha" and it.molha:
			var mi := MeshInstance3D.new()
			mi.mesh = BoxMesh.new()
			var c: BaseMaterial3D = it.ref.get_ref().duplicate()
			mi.material_override = c
			m.mundo.add_child(mi)
			r._no(mi)
			var novo: Dictionary = r._itens[c.get_instance_id()]
			_ok(r._mesma_cor(novo.base.cor, it.base.cor) and r._mesma_cor(c.albedo_color, it.ref.get_ref().albedo_color), "a cópia guarda a cor seca e não escurece duas vezes")
			mi.free()
			break
	m.interiores.entrar("casa", true)
	r.atualizar(.016)
	_ok(r._mostra == 0.0 and _foto(r).keys().filter(func(b): return seco.has(b) and absf(b.roughness - seco[b][0]) > .001).is_empty(), "dentro da casa tudo está seco")
	m.interiores.sair(true)
	r.atualizar(.016)
	_ok(r._mostra == 1.0, "ao sair, fora continua molhado")
	m.chuva = false
	for i in 100:
		r.atualizar(.05)
	_ok(r.agua > .9 and r.agua < 1.0, "seca devagar")
	m.clock_m += 60.0
	r.atualizar(.016)
	_ok(r.agua == 0.0, "depois de um salto no relógio já está seco")
	m.chuva = true
	m.clock_m += 60.0
	r.atualizar(.016)
	g.aplicar("baixo")
	_ok(r._itens.is_empty() and r._shaders.is_empty(), "texturas baixas: nada registrado")
	var resto := 0
	for b in seco:
		if b.has_meta("rugosidade") or b.roughness_texture != null:
			resto += 1
	var limpo := (load("res://assets/modelos/mat_metal.tres") as StandardMaterial3D)
	_ok(resto == 0 and is_equal_approx(limpo.roughness, .55) and is_equal_approx(limpo.metallic_specular, .6) and limpo.albedo_color == Color.WHITE, "todos os materiais voltaram ao original")
	g.aplicar("alto")
	_ok(r._itens.size() > 60, "liga de novo")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
