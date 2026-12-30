extends SceneTree
## Teste sem tela da erva-mate: modelos de todas as fases, regras de crescimento e rebrota iguais, efeito da
## colheita, erveira nativa da mata, ícones e vapor do mate.
## godot --headless --path projeto --script res://ferramentas/teste_erva.gd
var m: Node
var quadros := 0
var passo := 0
var falhas := 0
var espera := 0
var q := Vector2i(34, 22)
var nativa: Dictionary

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _noite(n: int) -> void:
	for i in n:
		m.roca.molhado[q] = true
		m.roca.nova_manha(false)

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5 or quadros < espera:
		return false
	match passo:
		0:
			_modelos()
			_roca()
			espera = quadros + 2
		1:
			_ok(m.erva_mate.find_children("*", "MeshInstance3D", true, false).size() == 2, "a copa colhida balança por cima do pé podado (um nó por colheita)")
			var fx: Node = m.graficos.modulos.get("particulas")
			_ok(fx != null and fx.vivas() > 0, "soltou folhas e farelo verde")
			m.get_tree().create_timer(1.2).timeout.connect(func(): passo = 3)
			passo = 2
			return false
		2:
			return false
		3:
			_ok(m.erva_mate.find_children("*", "MeshInstance3D", true, false).is_empty(), "o efeito some sozinho")
			_mata()
		4:
			if m.acao_t > 0.0:
				return false
			_ok(m.contar("erva") == 2, "a coleta na mata continua dando 2 maços")
			_ok(not (nativa.o as Node3D).visible, "o pé colhido sai da coleta e o anel some")
			_ok(_colhidas() == 1, "no lugar fica a erveira com menos folhas")
			m.atividades.colhidos.clear()
			m.lugares._mostrar_coletas()
			_ok((nativa.o as Node3D).visible and _colhidas() == 0, "na manhã seguinte ela está cheia de novo")
			_itens()
			Salvar.apagar()
			print("FALHAS: %d" % falhas)
			quit(1 if falhas > 0 else 0)
			return false
	passo += 1
	return false

func _modelos() -> void:
	var r: GDScript = m.roca.get_script()
	var d: Dictionary = r._malhas_da("erva_mate")
	var tudo := true
	var leve := true
	for f in 8:
		tudo = tudo and d.has(f) and (d[f] as Array).size() == 3
		for malha in d.get(f, []):
			tudo = tudo and (malha as Mesh).get_surface_count() == 1
			leve = leve and (malha as Mesh).get_faces().size() / 3 < 6500
	_ok(tudo, "8 fases com 3 silhuetas cada, uma superfície por malha")
	_ok(leve, "nenhum pé passa de 6,5 mil triângulos")
	var alt: Array = range(8).map(func(f): return (d[f][0] as Mesh).get_aabb().size.y)
	_ok(alt[0] < alt[1] and alt[1] < alt[2] and alt[2] < alt[3] and alt[3] < alt[4], "cada fase é mais alta que a anterior até a pronta")
	_ok(alt[5] < alt[4] * .8, "a podada é visivelmente menor que a pronta")
	_ok(alt[4] < 1.25, "a adulta fica abaixo do Juca (%.2f m)" % alt[4])

func _roca() -> void:
	m.roca.arar(q)
	m.roca.plantas[q] = {"cultura": "erva_mate", "dias": 0, "estagio": 0, "no": null}
	var vistas: Array = [m.roca._fase_em(q)]
	for i in 9:
		_ok(not m.roca.pronta(q), "dia %d: ainda crescendo" % i) if i in [0, 8] else null
		_noite(1)
		vistas.append(m.roca._fase_em(q))
	_ok(m.roca.pronta(q), "pronta com 9 dias regados")
	_ok(vistas == [0, 1, 1, 2, 2, 2, 3, 3, 3, 4], "fases do desenho pelos dias: %s" % [vistas])
	_ok(m.roca.colher(q) == "erva_cancheada", "colhe erva cancheada")
	vistas = [m.roca._fase_em(q)]
	for i in 5:
		_ok(not m.roca.pronta(q), "rebrota: não fica pronta antes dos 5 dias") if i == 4 else null
		_noite(1)
		vistas.append(m.roca._fase_em(q))
	_ok(m.roca.pronta(q) and vistas == [5, 5, 6, 7, 7, 4], "volta a dar em 5 dias: podada, brotos, copa, pronta %s" % [vistas])
	m.roca.colher(q)

func _colhidas() -> int:
	var n := 0
	for c in (nativa.o as Node).get_parent().get_children():
		if c is MeshInstance3D and c.visible and c.mesh != null and c.mesh.resource_name.contains("colhida"):
			n += 1
	return n

func _mata() -> void:
	m.lugares.viajar("mata", true)
	var l: Array = m.lugares.coletas.filter(func(c): return c.c.tipo == "erva")
	_ok(l.size() == 5 and l.all(func(c): return c.o.get_node_or_null("Erveira") != null), "as 5 erveiras da mata usam o modelo próprio")
	nativa = l[0]
	m.pl.x = m.lugares.origem.x + nativa.c.x + .7
	m.pl.z = m.lugares.origem.y + nativa.c.z
	for i in m.VAGAS - 1:
		m.mochila[i] = null
	var z: Array = m.lugares.zona(m.pl.x, m.pl.z)
	_ok(not z.is_empty() and z[0] == "Pé de erva-mate", "o letreiro da coleta continua")
	m.atividades.colher(nativa)

func _itens() -> void:
	for id in m.hud.ITENS_ERVA:
		var n := Node3D.new()
		m.hud._modelo_icone(n, id)
		_ok(n.get_child_count() == 1 and (n.get_child(0) as MeshInstance3D).mesh != null and m.hud.icone(id) != null, "ícone e modelo: %s" % id)
		n.free()
	m.guardar("cuia", 1) if m.contar("cuia") == 0 else null
	m.energia = 20.0
	m.mates = 0
	m.tomar_mate()
	_ok(m.erva_mate._vapor_t > 0.0, "a cuia fumega enquanto o Juca toma o mate")
	_ok(int(Itens.ITENS.erva.venda) == 16 and int(Itens.ITENS.erva_cancheada.venda) == 45 and int(Itens.ITENS.sem_erva_mate.preco) == 160, "preços iguais")
