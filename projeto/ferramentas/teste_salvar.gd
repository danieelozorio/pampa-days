extends SceneTree
## Teste sem tela de salvar/carregar e da energia:
## godot --headless --path projeto --script res://ferramentas/teste_salvar.gd
## Joga um pouco, salva, monta o jogo de novo do zero e confere se tudo voltou.
var m: Node
var passo := 0
var antes := {}

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _fim_acao() -> void:
	if m.acao_t > 0 and m.acao_efeito.is_valid() and m.acao_meio >= 0:
		m.acao_meio = -1.0
		m.acao_efeito.call()
	m.acao_t = 0.0

func _olhar(x: float, z: float) -> void:
	m.pl.x = x; m.pl.z = z - 1.0; m.pl.f = -PI / 2
	m._atualizar_cursor()

func _resumo(j: Node) -> Dictionary:
	var d := Salvar.coletar(j)
	d.erase("salvo_em"); d.erase("seq")
	# os cachorros andam entre salvar e conferir: compara sem a posição
	for c in d.get("caes", []):
		c.erase("x"); c.erase("z"); c.erase("f")
	return d

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		print("energia inicial: ", m.energia)
		# afofa, rega e planta no canteiro inicial
		var L = m.limpeza
		var toco: Dictionary = {}
		for ob in L.lista:
			if ob.z < 31 and ob.tipo == "toco" and toco.is_empty(): toco = ob
		_olhar(toco.x, toco.z)
		m.escolher(m._vaga_de("machado"))
		m.usar(); _fim_acao()
		print("1 golpe no toco idx ", toco.idx, ": golpes=", toco.golpes, " energia=", m.energia)
		var pedra: Dictionary = {}
		for ob in L.lista:
			if ob.z < 31 and ob.tipo == "pedra" and pedra.is_empty(): pedra = ob
		_olhar(pedra.x, pedra.z)
		m.escolher(m._vaga_de("picareta"))
		for i in 3:
			m.usar(); _fim_acao()
		print("pedra some? ", not L.tem(pedra.q), " pedra=", m.contar("pedra"), " energia=", m.energia)
		# antigo canteiro inicial x19 z17 (6x6, agora mato, afofa antes): rega e planta no meio
		m.pl.x = 20.5; m.pl.z = 16.2; m.pl.f = -PI / 2
		m._atualizar_cursor()
		print("quadrado ", m.quadrado_sel)
		m.escolher(m._vaga_de("pa")); m.usar(); _fim_acao()   # o canteiro não vem mais arado: afofa o quadrado primeiro
		m.escolher(m._vaga_de("sem_cenoura")); m.usar(); _fim_acao()
		m.escolher(m._vaga_de("balde")); m.usar(); _fim_acao()
		print(m.hud.lbl_aviso.text, " | plantas=", m.roca.plantas.size(), " molhado=", m.roca.molhado.size(), " energia=", m.energia)
		m.guardar("tabua", 12); m.guardar("prego", 20); m.guardar("corda", 2)
		m.fazer_conserto("ponte"); _fim_acao()
		print("ponte feita: ", m.obras.feitos, " energia=", m.energia)
		m.pilas = 345
		m.caixa = {"cenoura": 3}
		m.dia = 3; m.clock_m = 15.0 * 60
		m.historia.fatos["bau_pego"] = true   # no jogo de verdade o baú já foi aberto (ou o save é antigo)
		print("salvou: ", m.salvar(), " ", m.ultimo_salvo)
		antes = _resumo(m)
		m.queue_free()
	elif passo == 5:
		m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
		root.add_child(m)
	elif passo == 8:
		var depois := _resumo(m)
		var ok := true
		for k in antes:
			if k == "minuto":
				if absf(float(antes[k]) - float(depois[k])) > 1.0: ok = false
				continue
			if JSON.stringify(antes[k]) != JSON.stringify(depois[k]):
				ok = false
				print("DIFERENTE ", k, ": ", antes[k], " -> ", depois[k])
		print("carregou igual: ", ok, " | plantas=", m.roca.plantas.size(), " lista obst=", m.limpeza.lista.size(), " lavoura bloqueada? ", m.mapa.lavouras.map(func(l): return l.get("bloqueada", false)))
		# energia: dormir depois da meia-noite e desmaio
		m.energia = 3.0
		m.pl.x = 20.5; m.pl.z = 16.2
		m._atualizar_cursor()
		m.escolher(m._vaga_de("pa"))
		var q := Vector2i(30, 20)
		m.roca.arar(q)
		m.cansar("golpe")
		print("energia=", m.energia, " aviso: ", m.hud.lbl_aviso.text)
		m.clock_m = 25.0 * 60
		m._virar_dia(false)
		print("dormiu à 1h: energia=", m.energia, " hora=", m.clock_m / 60)
		m.dormindo = false
		m._virar_dia(true, true)
		print("desmaio: energia=", m.energia, " hora=", m.clock_m / 60, " dia=", m.dia)
		print(m.hud.p_corpo.get_child(0).text)
		var s2 := Salvar.ler()
		print("salvo após dormir: dia=", s2.dia, " energia=", s2.energia)
		# save com "cavalo" inválido: carrega sem erro e vale "ainda não comprou"
		for lixo in ["lixo", 7, [1, 2], {"meu": "sim"}]:
			var sujo: Dictionary = Salvar.coletar(m)
			sujo["cavalo"] = lixo
			var fa := FileAccess.open(Salvar._arquivo(), FileAccess.WRITE)
			fa.store_string(JSON.stringify(sujo))
			fa.close()
			m.cavalgada.meu = true
			var lido := Salvar.ler()
			if lido.is_empty():
				ok = false
				print("FALHOU: save com cavalo=", lixo, " foi recusado")
				continue
			Salvar.aplicar(m, lido)
			var bom: bool = not m.cavalgada.meu
			print("cavalo inválido (", lixo, ") vira não comprado: ", bom)
			ok = ok and bom
		# a irrigação precisa sobreviver ao Salvar.ler (o _sanear já a perdeu uma vez)
		var com_irrig: Dictionary = Salvar.coletar(m)
		com_irrig["obras"]["irrigacao"] = 2
		var fi := FileAccess.open(Salvar._arquivo(), FileAccess.WRITE)
		fi.store_string(JSON.stringify(com_irrig))
		fi.close()
		var li := Salvar.ler()
		var irrig_ok: bool = not li.is_empty() and int(li.obras.get("irrigacao", -1)) == 2
		print("irrigação sobrevive ao ler: ", irrig_ok)
		ok = ok and irrig_ok
		# dados novos (história, amizade, decoração, atividades/mina) tortos: aplicar sem quebrar
		for chave in ["historia", "amizade", "decoracao", "atividades", "obras", "bichos", "lugar", "salvo_em", "seq", "silvestres", "abelhas", "gato_patos"]:
			for lixo in ["lixo", 7, [1, 2], {"fatos": "x", "vistas": 5, "pontos": "p", "falou": 3, "deu": "d", "descobertos": [1], "tem": 4, "postos": "q", "mina": "x"}]:
				var torto: Dictionary = Salvar.coletar(m)
				torto[chave] = lixo
				var fb := FileAccess.open(Salvar._arquivo(), FileAccess.WRITE)
				fb.store_string(JSON.stringify(torto))
				fb.close()
				var lt := Salvar.ler()
				if not lt.is_empty():
					Salvar.aplicar(m, lt)
		Salvar.apagar()
		print("RESULTADO: ", "PASSOU" if ok else "FALHOU")
		quit(0 if ok else 1)
	return false
