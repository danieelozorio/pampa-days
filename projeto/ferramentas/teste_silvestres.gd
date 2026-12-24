extends SceneTree
## Teste sem tela dos bichos do campo (quero-quero, capivara, tatu e ema):
## godot --headless --path projeto --script res://ferramentas/teste_silvestres.gd
## Hora, lugar, só perto da câmera, reação ao Juca de cada um, álbum e salvar.
var m: Node
var s: Node
var passo := 0
var falhas := 0
var tm := 0.0
var gritos := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _hora(h: float) -> void:
	m.clock_m = h * 60.0

func _juca(x: float, z: float) -> void:
	m.pl.x = x; m.pl.z = z

## Roda o ciclo por tantos segundos (sem desenhar).
func _sim(seg: float) -> void:
	var t := 0.0
	while t < seg:
		tm += .1
		s.atualizar(.1, tm)
		t += .1

func _um(tipo: String) -> Dictionary:
	for a in s.lista:
		if a.tipo == tipo:
			return a
	return {}

func _dist(a: Dictionary) -> float:
	return Vector2(a.x - m.pl.x, a.z - m.pl.z).length()

func _process(_dt: float) -> bool:
	passo += 1
	if passo != 3:
		return false
	s = m.silvestres
	s.chamou.connect(func(_t, _p): gritos += 1)
	m.liberar_tudo()
	m.clima_limpar() if m.has_method("clima_limpar") else null
	m.chuva = false

	# --- horas
	_hora(12.0)
	ok(s.na_hora("quero_quero") and s.na_hora("ema") and not s.na_hora("tatu") and not s.na_hora("capivara"), "ao meio-dia: quero-quero e ema sim; tatu e capivara não")
	_hora(7.0)
	ok(s.na_hora("capivara") and not s.na_hora("tatu"), "de manhã cedo: capivara sim, tatu não")
	_hora(22.0)
	ok(s.na_hora("tatu") and not s.na_hora("ema"), "de noite: tatu sim, ema não")

	# --- só perto da câmera: no sítio, longe do campo do sul, não há ema nem capivara, e nunca mais de 5
	_hora(12.0)
	_juca(30.0, 10.0)
	var maximo := 0
	var viu_longe := false
	for k in 40:
		_sim(3.0)
		maximo = maxi(maximo, s.lista.size())
		for a in s.lista:
			if _dist(a) > s.SOME + 1.0:
				viu_longe = true
			ok(a.tipo != "ema" and a.tipo != "capivara", "no sítio não nasce ema nem capivara") if (a.tipo == "ema" or a.tipo == "capivara") else null
	ok(maximo <= s.MAX_TOTAL, "no máximo %d ao mesmo tempo (viu %d)" % [s.MAX_TOTAL, maximo])
	ok(not viu_longe, "ninguém fica a mais de %d m do Juca" % int(s.SOME))
	s.limpar()
	ok(s.get_child_count() == 0, "sem bichos, sem nós na cena")

	# --- nascem no campo do sul, na hora certa
	_juca(12.5, 40.0)
	_hora(7.0)
	var capi := {}
	for k in 120:
		_sim(2.0)
		capi = _um("capivara")
		if not capi.is_empty():
			break
	ok(not capi.is_empty(), "capivara aparece de manhã perto do açude")
	if not capi.is_empty():
		ok(Vector2(capi.x, capi.z).distance_to(s.ACUDE) < 14.0, "capivara nasce na beira do açude")
		ok(capi.filhotes.size() >= 1, "capivara vem em bando")
		# reação: o Juca chega perto, ela vai para a água e some dentro dela
		ok(Vector2(capi.x, capi.z).distance_to(Vector2(m.pl.x, m.pl.z)) >= s.NASCE_MIN - 1.0, "e nasce fora da tela (a %d m do Juca)" % int(Vector2(capi.x, capi.z).distance_to(Vector2(m.pl.x, m.pl.z))))
		_juca(capi.x, capi.z - 3.0)
		_sim(30.0)
		ok(capi.estado in ["agua", "nadando"], "capivara vai para a água com gente perto (%s)" % capi.estado)
		ok(capi.alt < -.2 or capi.estado == "agua", "capivara se afunda na água (alt %.2f)" % capi.alt)
	s.limpar()

	# --- quero-quero: alarme, voo e rasante
	_hora(12.0)
	_juca(30.0, 40.0)
	var qq: Dictionary = s.nascer("quero_quero", Vector2(30.0, 50.0))
	gritos = 0
	_sim(2.0)
	ok(qq.estado == "anda", "quero-quero longe fica no chão")
	_juca(30.0, 46.0)
	_sim(4.0)
	ok(qq.estado == "alarme" and qq.alt > 1.0 and gritos > 0, "quero-quero perto do Juca voa e grita (alt %.1f)" % qq.alt)
	var rasante := false
	for k in 200:
		_sim(.5)
		if qq.get("rasante", 0.0) > 0.0 and qq.alt < 1.6:
			rasante = true
			break
	ok(rasante, "quero-quero dá rasante")
	s.limpar()

	# --- tatu: vira bola e dá o pulo
	_hora(22.0)
	_juca(30.0, 60.0)
	var ta: Dictionary = s.nascer("tatu", Vector2(30.0, 70.0))
	_sim(2.0)
	_juca(ta.x, ta.z - 3.0)
	_sim(2.0)
	ok(ta.estado == "bola", "tatu vira bola com gente a 3 m")
	_juca(ta.x, ta.z - .8)
	_sim(.3)
	ok(ta.get("pulou", false), "tatu pisado dá o pulo")
	_juca(ta.x, ta.z - 8.0)
	_hora(12.0)   # amanheceu: não é mais a hora dele
	_sim(120.0)
	ok(s.lista.is_empty() or ta.estado == "indo" or ta.fim, "tatu de dia vai embora")
	s.limpar()

	# --- ema: alerta e foge em zigue-zague
	_hora(12.0)
	_juca(30.0, 62.0)
	var em: Dictionary = s.nascer("ema", Vector2(30.0, 73.0))
	_sim(1.0)
	ok(em.estado == "anda", "ema a 11 m fica sossegada")
	_juca(em.x, em.z - 8.0)
	var d0 := _dist(em)
	_sim(2.5)
	ok(em.estado in ["alerta", "foge"], "ema com gente a menos de 10 m fica alerta ou foge (%s)" % em.estado)
	_sim(6.0)
	ok(_dist(em) > d0 and em.filhotes.size() == 3, "ema foge para longe, com os 3 filhotes")
	s.limpar()

	# --- dentro de construção / dormindo: nada
	s.nascer("quero_quero", Vector2(30.0, 50.0))
	m.dormindo = true
	s.atualizar(.1, tm)
	ok(s.lista.is_empty(), "dormindo ou dentro de casa não há bicho do campo")
	m.dormindo = false

	# --- álbum e salvar
	ok(s.avistados.size() >= 3, "o álbum ganhou os bichos vistos (%d de 4)" % s.avistados.size())
	var d: Dictionary = s.coletar()
	s.avistados = {}
	s.restaurar(d)
	ok(s.avistados.size() >= 3, "salvar e carregar mantém o álbum")
	s.restaurar({})
	ok(s.avistados.is_empty(), "save antigo (sem bichos do campo) abre")
	print("FIM falhas=%d" % falhas)
	quit(1 if falhas > 0 else 0)
	return false
