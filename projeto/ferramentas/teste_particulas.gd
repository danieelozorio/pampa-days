extends SceneTree
## Teste sem tela das partículas (graficos/particulas.gd): piscina que não cresce, limpeza ao viajar, entrar e dormir,
## chão sob os pés, fogo com material único, chuva e níveis.
## godot --headless --path projeto --script res://ferramentas/teste_particulas.gd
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

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	var g = m.graficos
	var p = g.modulos.particulas
	g.aplicar("alto")
	m.hud.fechar_painel()
	p.atualizar(.016)
	var lugar := Vector3(m.pl.x, 0, m.pl.z)
	# piscina
	var filhos: int = p.get_child_count()
	var vagas: int = p.piscina.multimesh.instance_count
	for k in 400:
		p.efeito("poeirao", lugar)
	_ok(p.nascidas > vagas and p.get_child_count() == filhos and p.piscina.multimesh.instance_count == vagas, "400 sopros (%d partículas) cabem nas mesmas %d vagas, sem nó novo" % [p.nascidas, vagas])
	_ok(p.vivas() > 0, "tem partícula viva")
	for k in 40:
		p.atualizar(.1)
	_ok(p.vivas() == 0 and not p.piscina.visible, "sozinhas elas acabam e a piscina se esconde")
	for t in p.TIPOS:
		p.efeito(t, lugar)
	p.atualizar(.01)
	_ok(p.piscina.visible, "todas as receitas soltam")
	# limpeza
	m.interiores.entrar("casa", true)
	p.atualizar(.01)
	_ok(p.vivas() == 0, "entrar em casa limpa")
	_ok(not m.chuva_fx.visible, "na sala não chove")
	m.interiores.sair(true)
	p.atualizar(.01)
	p.efeito("poeirao", lugar)
	m.dormindo = true
	p.atualizar(.01)
	_ok(p.vivas() == 0, "dormir limpa")
	m.dormindo = false
	p.atualizar(.01)
	p.efeito("poeirao", lugar)
	m.lugares.viajar("acampamento", true)
	p.atualizar(.01)
	_ok(p.vivas() == 0, "viajar limpa")
	# fogo
	var fogos: Array = m.lugares.find_children("*", "MultiMeshInstance3D", true, false).filter(func(f): return f.material_override == p.material("fogo"))
	_ok(fogos.size() >= 3 and fogos.all(func(f): return f.multimesh == fogos[0].multimesh), "%d fogos com o mesmo desenho e material" % fogos.size())
	# chão nos lugares e no sítio
	for id in ["vila", "ctg", "mata", "lagoa", "missoes"]:
		m.lugares.viajar(id, true)
		var c := {}
		for x in range(2, m.lugares.W - 2, 3):
			for z in range(2, m.lugares.H - 2, 3):
				var t: String = p.chao_em(m.lugares.origem.x + x, m.lugares.origem.y + z).tipo
				c[t] = int(c.get(t, 0)) + 1
		_ok(c.has("grama") and c.size() >= 2, "chão de %s: %s" % [id, c])
	m.lugares.viajar("sitio", true)
	_ok(p.chao_em(30.0, 14.5).tipo == "terra", "a estrada do sítio é terra")
	_ok(p.chao_em(14.0, 20.0).tipo in ["lavoura", "grama"], "a lavoura não é terra solta")
	# passos: correndo na estrada sobe poeira, com o painel aberto não
	m.chuva = false
	m.pl.x = 28.0; m.pl.z = 14.5
	p.atualizar(.01)
	var antes: int = p.nascidas
	m.mov.v = Vector2(6, 0); m.pl.mv = true
	for k in 20:
		m.pl.x += .2
		p.atualizar(.033)
	_ok(p.nascidas > antes, "correr na estrada levanta poeira (%d)" % (p.nascidas - antes))
	antes = p.nascidas
	m.hud.painel_aberto = true
	for k in 20:
		m.pl.x += .2
		p.atualizar(.033)
	m.hud.painel_aberto = false
	_ok(p.nascidas == antes, "com o jogo pausado nada nasce")
	m.mov.parar(); m.pl.mv = false
	# gestos
	for a in ["cavando", "cortando", "colher", "martelar", "jogar"]:
		antes = p.nascidas
		p.acao(a)
		_ok(p.nascidas > antes, "gesto %s solta partículas" % a)
	# chuva: respingo no chão, no telhado e na água
	m.pl.x = 28.0; m.pl.z = 13.0
	m.alvo = Vector3(28, 0, 13)
	m.chuva = true
	m.chuva_fx.emitting = true
	for k in 60:
		p.atualizar(.016)
	var alto := 0
	for t in m.chuva_fx._telhados:
		if t.tm != null:
			alto += 1
	_ok(alto >= 3 and m.chuva_fx.riscos.visible, "a chuva achou %d telhados" % alto)
	var cy := -1.0
	m.chuva_fx._por(p, 0, Vector2(26.0, 8.0))
	if DisplayServer.get_name() != "headless":
		cy = m.chuva_fx.respingos.multimesh.get_instance_transform(0).origin.y
		_ok(cy > 2.0, "o respingo da casa cai no telhado (%.2f m)" % cy)
	m.chuva_fx.emitting = false
	_ok(not m.chuva_fx.riscos.visible, "parou de chover: nada desenhado")
	# níveis
	for v in [0, 1, 2, 3]:
		g.escolher_opcao("particulas", v)
		p.atualizar(.01)
		_ok(p.piscina.multimesh.instance_count == p.PISCINA[v] and (p.ar == null) == (v == 0), "nível %d: %d vagas" % [v, p.PISCINA[v]])
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
