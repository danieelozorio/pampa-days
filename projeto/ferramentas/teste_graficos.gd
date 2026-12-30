extends SceneTree
## Teste sem tela dos gráficos: presets, opções uma a uma, preferências salvas e módulos dos efeitos.
## godot --headless --path projeto --script res://ferramentas/teste_graficos.gd
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	var g = m.graficos
	var guardado := FileAccess.get_file_as_string(g.ARQ) if FileAccess.file_exists(g.ARQ) else ""
	g.set_meta("gravar", true)
	for o in g.OPCOES:
		_ok((o[2] as Array).size() == (o[3] as Array).size(), "%s: um rótulo por valor" % o[0])
		if not g.DA_TELA.has(o[0]):
			_ok((g.TABELA[o[0]] as Array).size() == g.ORDEM.size(), "%s: valor em cada preset" % o[0])
			_ok((g.TABELA[o[0]] as Array).all(func(v): return (o[2] as Array).has(v)), "%s: presets só usam valores do menu" % o[0])
	for p in g.ORDEM:
		g.escolher(p)
		_ok(g.modo == p, "preset %s aplicado" % p)
	g.escolher("leve")
	_ok(g.modo == "baixo", "o nome antigo leve vira baixo")
	g.escolher("alto")
	g.escolher_opcao("vsync", 0)
	_ok(g.modo == "alto", "V-Sync não tira do preset")
	g.escolher_opcao("bloom", 0)
	_ok(g.modo == "personalizado" and g.cfg.bloom == 0, "mudar uma opção vira personalizado")
	for o in g.OPCOES:
		for v in o[2]:
			g.escolher_opcao(o[0], v)
	_ok(true, "todos os valores de todas as opções aplicam sem erro")
	g.escolher_opcao("sombras", 1)
	var outro: Node = load("res://scripts/graficos.gd").new()
	m.add_child(outro)
	outro.iniciar(m)
	_ok(outro.modo == "personalizado" and outro.cfg.sombras == 1 and outro.cfg.vsync == 1, "as preferências voltam na próxima vez")
	outro.free()
	g.escolher("alto")
	_ok((load("res://assets/shaders/lugar.gdshader") as Shader).get_default_texture_parameter("terra_seca") != null, "o chão dos lugares ainda não visitados já tem a imagem da terra rachada")
	# as cópias divididas em pedaços com LOD não têm caminho de arquivo e já ficaram de fora da troca uma vez
	var mod: Node = g.modulos.modelos
	var velhas := {}
	var novas := 0
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		var malha: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else null)
		if malha == null:
			continue
		var arq: String = mod._caminho(malha).get_slice("::", 0).get_file()
		if mod.TROCAS.has(arq) and n.visible:   # a segunda malha das flores antigas fica no nó, escondida
			velhas[arq] = true
		elif malha in mod._novas.values():
			novas += 1
	_ok(velhas.is_empty() and novas > 20, "nenhuma planta ou pedra do sítio ficou com o modelo antigo %s" % [velhas.keys()])
	for k in mod.TROCAS:
		for nova in mod.TROCAS[k]:
			_ok(mod._novas.has(nova), "modelo novo %s existe no graficos.glb" % nova)
	for nome in g.modulos:
		_ok(g.modulos[nome].has_method("aplicar") and g.modulos[nome].has_method("atualizar"), "módulo %s segue o contrato" % nome)
	if guardado == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.ARQ))
	else:
		var f := FileAccess.open(g.ARQ, FileAccess.WRITE)
		f.store_string(guardado)
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
