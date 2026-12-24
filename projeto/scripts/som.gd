extends Node
## Som do jogo (autoload "Som"): música ambiente que troca com a hora, a estação e o lugar,
## ambientes (vento, chuva, grilos, pássaros), efeitos das ferramentas, portas, baús, passos
## e bichos, com volume separado para música e efeitos, salvo em user://som.cfg.
## Os arquivos estão em assets/som: efeitos e música da manhã gravados (CC0) e o resto
## sintetizado por som/gerar.py; a lista e as fontes estão em som/LEIAME.md e CREDITOS.md.
## No navegador o áudio só destrava no primeiro clique/tecla; o Godot cuida disso sozinho.

const PASTA := "res://assets/som/"
const ARQUIVO := "user://som.cfg"
const FADE := 3.0   # segundos para uma música dar lugar à outra
## Efeito de cada ação do Juca (nome da animação em main._acao) e quanto da ação já passou no impacto.
const ACOES := {
	"cavando": "enxada", "golpe": "machado", "cortando": "machado", "martelar": "martelo",
	"serrar": "serrar", "regar": "regar", "colher": "colher", "jogar": "jogar",
	"pescar_esperar": "jogar", "comemorar": "comemorar", "interagir": "clique_fundo",
}
## Qual dos quatro temas toca em cada festa (id da festa -> tema), por clima:
## animada (rodeio), dançante (churrasco), fogo de chão e solene (pinhão), campeira e de gala (farroupilha).
const TEMAS_FESTA := {
	"saco": "festa_rodeio", "tomate": "festa_rodeio", "rodeio": "festa_rodeio",
	"natacao": "festa_churrasco", "churrasco": "festa_churrasco", "fandango": "festa_churrasco",
	"pinhao": "festa_pinhao", "pesca": "festa_pinhao", "natal": "festa_pinhao",
	"cavalo": "festa_farroupilha", "chula": "festa_farroupilha", "virada": "festa_farroupilha",
}
const BICHOS := ["vaca", "ovelha", "porco", "galinha"]

var vol_musica := 0.7   # 0 a 1
var vol_efeitos := 0.8
var _cache := {}         # nome -> AudioStream
var _vozes: Array = []   # pool de players de efeito
var _passo_t := 0.0
var _passo_i := 0
var _bicho_t := 12.0
var tema_cena := ""      # numa cena (cena.gd) toca só este tema calmo; "" = o normal do dia
var cena_db := 0.0       # e a música baixa um pouco
var _musica_atual := ""
var _mus: Array = []     # dois players, para o fade cruzado
var _mus_ativo := 0
var _amb := {}           # nome -> AudioStreamPlayer (laços)
var _amb_alvo := {}
var _ultimo := {}        # nome -> variante usada por último (não repete)
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	_criar_barramentos()
	for i in 10:
		var p := AudioStreamPlayer.new(); p.bus = "Efeitos"; add_child(p); _vozes.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new(); p.bus = "Musica"; p.volume_db = -80; add_child(p); _mus.append(p)
	for n in ["vento", "chuva", "grilos", "passaros", "agua", "festa", "fogo"]:
		var p := AudioStreamPlayer.new(); p.bus = "Ambiente"; p.volume_db = -80; add_child(p)
		p.stream = _laco("amb_" + n)
		_amb[n] = p
		_amb_alvo[n] = 0.0
	_ler()
	_aplicar_volumes()

func _criar_barramentos() -> void:
	for n in ["Musica", "Efeitos", "Ambiente"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)

## Só os valores 0 a 1; abaixo de 0,001 vira mudo.
static func db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(clampf(v, 0.0, 1.0))

func _aplicar_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), db(vol_musica) - 6.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efeitos"), db(vol_efeitos))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambiente"), db(vol_efeitos) - 8.0)

func definir_volumes(musica: float, efeitos: float, gravar := true) -> void:
	vol_musica = clampf(musica, 0.0, 1.0)
	vol_efeitos = clampf(efeitos, 0.0, 1.0)
	_aplicar_volumes()
	if gravar:
		var c := ConfigFile.new()
		c.set_value("som", "musica", vol_musica)
		c.set_value("som", "efeitos", vol_efeitos)
		c.save(ARQUIVO)

func _ler() -> void:
	var c := ConfigFile.new()
	if c.load(ARQUIVO) == OK:
		var m = c.get_value("som", "musica", vol_musica)
		var e = c.get_value("som", "efeitos", vol_efeitos)
		if (m is float or m is int) and (e is float or e is int):
			vol_musica = clampf(float(m), 0.0, 1.0)
			vol_efeitos = clampf(float(e), 0.0, 1.0)

func _carregar(nome: String) -> AudioStream:
	if not _cache.has(nome):
		var cam := PASTA + nome + ".ogg"
		_cache[nome] = load(cam) if ResourceLoader.exists(cam) else null
	return _cache[nome]

func _laco(nome: String) -> AudioStream:
	var s = _carregar(nome)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = true
	return s

## Toca um efeito. Se existirem nome_1, nome_2... sorteia um que não seja o último.
func tocar(nome: String, db_extra := 0.0, variacao := 0.06) -> void:
	var n := 0
	while ResourceLoader.exists("%s%s_%d.ogg" % [PASTA, nome, n + 1]):
		n += 1
	var arq := nome
	if n > 0:
		var i := rng.randi_range(1, n)
		if n > 1 and i == int(_ultimo.get(nome, 0)):
			i = i % n + 1
		_ultimo[nome] = i
		arq = "%s_%d" % [nome, i]
	var s := _carregar(arq)
	if s == null:
		return
	for p in _vozes:
		if not p.playing:
			p.stream = s
			p.volume_db = db_extra + rng.randf_range(-2.0, 1.0)   # nunca soa igual duas vezes
			p.pitch_scale = 1.0 + rng.randf_range(-variacao, variacao)
			p.play()
			return

## Som de uma ação do Juca, no momento do impacto (depois de `atraso` segundos).
func acao(anim: String, atraso: float) -> void:
	var nome: String = ACOES.get(anim, "")
	if nome == "":
		return
	if atraso <= 0.02:
		tocar(nome)
	else:
		get_tree().create_timer(atraso).timeout.connect(func(): tocar(nome))

## Tema de música de uma festa ("festa_<id>" ou "<id>"), ou "" se não houver.
static func tema_festa(festa: String) -> String:
	var id := festa.trim_prefix("festa_")
	if TEMAS_FESTA.has(id):
		return TEMAS_FESTA[id]
	return festa if festa in ["festa_churrasco", "festa_rodeio", "festa_pinhao", "festa_farroupilha"] else ""

## Chamado todo quadro pelo jogo (main._process).
func atualizar(dt: float, hora: float, estacao: int, chuva: bool, dentro: bool, andando: bool, correndo: bool, tipos_bichos: Array, agua := 0.0, festa := "") -> void:
	festa = tema_festa(festa)
	# passos
	if andando and dt > 0.0:
		_passo_t -= dt
		if _passo_t <= 0.0:
			_passo_t = 0.27 if correndo else 0.42
			var tp := "madeira" if dentro else ("terra" if chuva else "grama")
			tocar("passo_" + tp, -9.0 if not correndo else -6.0, 0.1)
	else:
		_passo_t = minf(_passo_t, 0.1)
	# música
	var faixa := tema_cena if tema_cena != "" else "musica_" + festa if festa != "" else "musica_casa" if dentro else (
		"musica_chuva" if chuva else (
		"musica_noite" if (hora >= 19.5 or hora < 5.5) else (
		"musica_manha" if hora < 12.5 else "musica_tarde")))
	_trocar_musica(faixa, dt)
	# ambientes
	var noite := hora >= 19.0 or hora < 5.5
	var f := 0.35 if dentro else 1.0   # dentro de casa tudo fica abafado
	_amb_alvo["vento"] = (0.30 + (0.15 if estacao == 3 else 0.0)) * f
	_amb_alvo["chuva"] = (0.8 if chuva else 0.0) * f
	_amb_alvo["grilos"] = (0.35 if (noite and not chuva and estacao != 3) else 0.0) * f
	_amb_alvo["passaros"] = (0.4 if (not noite and not chuva and estacao != 3) else 0.0) * f
	_amb_alvo["festa"] = 0.55 if festa != "" else 0.0
	_amb_alvo["fogo"] = 0.35 if festa in ["festa_churrasco", "festa_pinhao"] else 0.0
	_amb_alvo["agua"] = 0.8 * agua * f   # arroio, cascata e lagoa: cresce ao chegar perto
	for n in _amb:
		var p: AudioStreamPlayer = _amb[n]
		var alvo: float = _amb_alvo[n]
		var d := db(alvo) if alvo > 0.001 else -80.0
		p.volume_db = move_toward(p.volume_db, d, 40.0 * dt)
		if p.volume_db > -79.0 and not p.playing and p.stream != null:
			p.play()
		elif p.volume_db <= -79.0 and p.playing:
			p.stop()
	# um bicho da roça de vez em quando (só de dia, fora de casa, fora de festa)
	if festa == "" and not dentro and not noite and tipos_bichos.size() > 0:
		_bicho_t -= dt
		if _bicho_t <= 0.0:
			_bicho_t = rng.randf_range(14.0, 34.0)
			tocar(tipos_bichos[rng.randi() % tipos_bichos.size()], -10.0, 0.12)

func _trocar_musica(faixa: String, dt: float) -> void:
	if faixa != _musica_atual:
		var s := _laco(faixa)
		if s != null:
			_musica_atual = faixa
			_mus_ativo = 1 - _mus_ativo
			var p: AudioStreamPlayer = _mus[_mus_ativo]
			p.stream = s
			p.volume_db = -80.0
			p.play(rng.randf() * maxf(0.0, s.get_length() - 2.0))   # entra num ponto qualquer, para não ser sempre igual
	for i in 2:
		var p: AudioStreamPlayer = _mus[i]
		var alvo := cena_db if i == _mus_ativo else -80.0
		p.volume_db = move_toward(p.volume_db, alvo, (80.0 / FADE) * dt)
		if i != _mus_ativo and p.volume_db <= -79.0 and p.playing:
			p.stop()
