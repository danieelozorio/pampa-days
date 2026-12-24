extends SceneTree
## Teste sem tela das metas do dia, do caderno do pai e do álbum (scripts/metas.gd):
## godot --headless --path projeto --script res://ferramentas/teste_metas.gd
var m: Node
var quadros := 0
var falhas := 0
var passo := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	quadros += 1
	if quadros < 5:
		return false
	var me: Node = m.metas
	if passo == 0:
		_ok(me.hoje.size() == 3, "3 metas hoje (%s)" % ", ".join(me.hoje.map(func(x): return x.texto)))
		var antes: int = m.pilas
		var meta: Dictionary = me.hoje[0]
		# cumpre a primeira meta que dá para cumprir só guardando itens
		var alvo: Dictionary = {}
		for x in me.hoje:
			if x.tipo in ["colher", "material"]:
				alvo = x
		if not alvo.is_empty():
			m.guardar(alvo.item, int(alvo.alvo))
			_ok(alvo.pago and m.pilas >= antes + int(alvo.pilas), "meta cumprida paga as pilas")
			_ok(me.album.has(alvo.item), "álbum guarda o item")
		# mesmo dia sorteia igual
		var textos: Array = me.hoje.map(func(x): return x.texto)
		var dia_antes: int = m.dia
		me.sortear()
		_ok(me.hoje.map(func(x): return x.texto) == textos, "mesmo dia, mesmas metas")
		m.dia += 1
		me.sortear()
		m.dia = dia_antes
		me.sortear()
		# marcos e cartas
		m.obras.consertar("ponte")
		me._conferir()
		_ok(me.marcos.has("ponte"), "consertar a ponte abre a carta do pai")
		var p: int = m.pilas
		me._conferir()
		_ok(m.pilas == p, "carta não paga duas vezes")
		# salvar e carregar
		var d: Dictionary = me.coletar()
		var txt := JSON.stringify(d)
		var volta: Dictionary = JSON.parse_string(txt)
		me.marcos.clear(); me.album.clear(); me.hoje.clear()
		me.restaurar(volta)
		_ok(me.marcos.has("ponte") and me.album.size() > 0 and me.hoje.size() == 3, "salvar e carregar mantém tudo")
		_ok(m.salvar(), "jogo salva com as metas dentro")
		# save antigo (sem metas) abre sem pagar
		me.marcos.clear(); me.lidas.clear()
		me.restaurar({})
		var p2: int = m.pilas
		me._legado = false
		me._abrir_o_que_ja_foi()
		me._conferir()
		_ok(me.marcos.has("ponte") and m.pilas == p2, "save antigo abre as cartas sem pagar de novo")
		var linhas: Array = me.nova_manha()
		_ok(linhas.size() >= 1 and str(linhas[0]).begins_with("Metas de hoje") or linhas.size() > 1, "resumo da manhã lista as metas")
		# mochila cheia não conta
		for i in m.VAGAS:
			m.mochila[i] = {"id": "pa", "n": 1}
		var antes_album: int = me.album.size()
		_ok(not m.guardar("ovo", 1) and me.album.size() == antes_album, "mochila cheia não conta no álbum")
		for i in m.VAGAS:
			m.mochila[i] = null
		# variedade: em 30 dias, nenhuma meta igual à da véspera e 3 tipos por dia
		var rep := 0
		var ant: Array = []
		var dist := {}
		var d0: int = m.dia
		for k in 30:
			m.dia = d0 + k
			me.ontem = ant
			me.sortear()
			var chaves: Array = me.hoje.map(func(x): return x.tipo + x.item)
			for c in chaves:
				dist[c] = true
				if c in ant and not c.begins_with("barraca"):
					rep += 1
			ant = chaves
			_ok(me.hoje.size() == 3, "dia %d tem 3 metas" % m.dia) if me.hoje.size() != 3 else null
		m.dia = d0
		me.sortear()
		_ok(rep == 0, "nenhuma meta repete a da véspera (%d repetidas, %d tipos no mês)" % [rep, dist.size()])
		# festa do dia (calendário de festas.gd): a primeira meta é participar
		m.dia = 7
		me.sortear()
		_ok(me.hoje[0].tipo == "festa_dia" and me.hoje[0].item == "saco", "no dia da corrida de saco a primeira meta é a festa")
		m.atividades.festas._tentativas("saco")
		m.atividades.festas._tent["saco"] = 1
		me._conferir()
		_ok(me.hoje[0].pago, "jogar a festa cumpre a meta")
		m.dia = d0
		me.sortear()
		_ok(me.MARCOS.size() >= 28, "pelo menos 28 cartas do pai (%d)" % me.MARCOS.size())
		me.abrir_album()
		_ok(m.hud.painel_aberto, "álbum abre")
		m.hud.fechar_painel()
		me.abrir()
		_ok(m.hud.painel_aberto, "caderno abre")
		m.hud.fechar_painel()
		me.ler(0)
		_ok(m.hud.painel_aberto, "carta abre")
		m.hud.fechar_painel()
		passo = 1
		return false
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
