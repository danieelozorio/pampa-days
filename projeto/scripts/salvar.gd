class_name Salvar
## Salvar e carregar o jogo.
## Grava em user://pampa_days.json (no navegador, o Godot guarda o user:// no IndexedDB)
## e, na versão web, também no localStorage, que grava na hora mesmo se a página fechar.
## Ao carregar, fica com a cópia mais nova das duas.

## Quem roda um script de teste/captura (godot --script) usa um save separado, para nunca apagar o save de verdade.
const ARQUIVO_BASE := "user://pampa_days"
const CHAVE_BASE := "pampa_days_save"
const VERSAO := 1
## Contador que sobe a cada gravação: decide o save mais novo mesmo com o relógio errado.
static var _seq := 0
## Limites de bom senso: o mapa do sítio tem 56 x 76 m; as salas ficam em x 150 e 300, mas o save guarda o Juca sempre do lado de fora.
const MUNDO_X := 130.0
const MUNDO_Z := 100.0
const TETO_ITEM := 9999       ## quantidade máxima de um item (mochila, materiais, caixa)
const TETO_PILAS := 99999999

static func _sufixo() -> String:
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	return "_teste" if (args.has("--script") or args.has("--save-teste") or OS.get_environment("PAMPA_SAVE_TESTE") != "") else ""
static func _arquivo() -> String: return ARQUIVO_BASE + _sufixo() + ".json"
static func _temp() -> String: return ARQUIVO_BASE + _sufixo() + ".tmp"
static func _copia() -> String: return ARQUIVO_BASE + _sufixo() + ".bak"
static func _chave() -> String: return CHAVE_BASE + _sufixo()
static func _chave_copia() -> String: return CHAVE_BASE + _sufixo() + "_copia"

# ---------------------------------------------------------------- juntar o estado
static func coletar(j: Node) -> Dictionary:
	var roca: Node = j.roca
	var plantas: Array = []
	for q in roca.plantas:
		var p: Dictionary = roca.plantas[q]
		plantas.append([q.x, q.y, p.cultura, int(p.dias), int(p.estagio)])
	var golpes := {}
	var restam := {}
	for ob in j.limpeza.lista:
		restam[int(ob.idx)] = true
		if int(ob.golpes) > 0:
			golpes[str(ob.idx)] = int(ob.golpes)
	var removidos: Array = []
	for i in j.limpeza.total:
		if not restam.has(i):
			removidos.append(i)
	var mochila: Array = []
	for v in j.mochila:
		mochila.append(null if v == null else {"id": v.id, "n": int(v.n)})
	return {
		"versao": VERSAO,
		"salvo_em": Time.get_unix_time_from_system(), "seq": _seq,
		"dia": j.dia, "minuto": j.clock_m, "chuva": j.chuva, "choveu_ontem": j.choveu_ontem, "geada": j.geada,
		"pilas": j.pilas, "energia": j.energia, "mates": j.mates, "balde": j.balde_agua, "sel": j.sel,
		"mochila": mochila, "materiais": j.materiais, "caixa": j.caixa, "niveis": j.niveis,
		# fora do sítio, "lugar" guarda onde ele está e "jogador" fica na porteira leste
		"jogador": [53.0, 14.5, PI] if j.lugares.ativo != "" else j.interiores.posicao_salva(),
		"lugar": j.lugares.coletar(), "atividades": j.atividades.coletar(),
		"arado": _lista_q(roca.arado), "molhado": _lista_q(roca.molhado), "plantas": plantas,
		"removidos": removidos, "golpes": golpes,
		"consertos": j.obras.feitos.keys(),
		"obras": {"niveis": j.obras.niveis, "campo_sul": j.obras.campo_sul, "potreiro": j.bichos.potreiro_ligado, "irrigacao": j.irrigacao.coletar()},
		"bichos": j.bichos.coletar(),
		"silvestres": j.silvestres.coletar(),
		"cavalo": j.cavalgada.coletar(),
		"abelhas": j.abelhas.coletar(),
		"gato_patos": j.gato_patos.coletar(),
		"caes": j.caes.coletar(), "amizade": j.amizade.coletar(), "historia": j.historia.coletar(),
		"decoracao": j.decoracao.coletar(),
		"ervateira": j.ervateira.coletar(),
	}

static func _lista_q(d: Dictionary) -> Array:
	var r: Array = []
	for q in d:
		r.append([q.x, q.y])
	return r

# ---------------------------------------------------------------- gravar e ler
static func gravar(j: Node) -> bool:
	_seq += 1
	var txt := JSON.stringify(coletar(j))
	var ok := false
	# grava num arquivo temporário e só depois troca: se a página fechar no meio, o save bom continua inteiro
	var f := FileAccess.open(_temp(), FileAccess.WRITE)
	if f:
		f.store_string(txt)
		f.close()
		if FileAccess.get_file_as_string(_temp()) == txt:
			# a cópia de segurança só recebe um save que está inteiro
			if FileAccess.file_exists(_arquivo()) and not _valido(FileAccess.get_file_as_string(_arquivo())).is_empty():
				DirAccess.copy_absolute(_arquivo(), _copia())
			ok = DirAccess.copy_absolute(_temp(), _arquivo()) == OK
		DirAccess.remove_absolute(_temp())
	if OS.has_feature("web"):
		var js := "(function(){try{var a=localStorage.getItem('%s');if(a&&a.charAt(0)=='{')localStorage.setItem('%s',a);localStorage.setItem('%s', %s);return 1}catch(e){return 0}})()"
		var r = JavaScriptBridge.eval(js % [_chave(), _chave_copia(), _chave(), JSON.stringify(txt)])
		ok = ok or (r != null and int(r) == 1)
	return ok

static func _bool(v, padrao: bool) -> bool:
	return v if typeof(v) == TYPE_BOOL else padrao

static func _no_mundo(x, z) -> bool:
	return float(x) >= -5.0 and float(x) <= MUNDO_X and float(z) >= -5.0 and float(z) <= MUNDO_Z

static func _quadrado_ok(x, z) -> bool:
	return float(x) >= 0.0 and float(x) < MUNDO_X and float(z) >= 0.0 and float(z) < MUNDO_Z

static func _num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

static func _lista_de(v, tam: int) -> bool:
	if not (v is Array) or v.size() < tam:
		return false
	for i in tam:
		if not _num(v[i]):
			return false
	return true

static func _dic_numeros(v) -> bool:
	if not (v is Dictionary):
		return false
	for k in v:
		if not _num(v[k]):
			return false
	return true

## Confere o conteúdo (chaves E tipos) para o aplicar() nunca quebrar o jogo ao abrir.
static func _conteudo_ok(d: Dictionary) -> bool:
	for k in ["dia", "minuto", "pilas", "balde", "sel"]:
		if not _num(d.get(k)):
			return false
	if not (d.get("mochila") is Array):
		return false
	for v in d.mochila:
		if v != null and not (v is Dictionary and v.get("id") is String and _num(v.get("n"))):
			return false
	for k in ["materiais", "caixa", "niveis"]:
		if not _dic_numeros(d.get(k)):
			return false
	if not _lista_de(d.get("jogador"), 3):
		return false
	for k in ["consertos", "removidos", "arado", "molhado", "plantas"]:
		if not (d.get(k) is Array):
			return false
	for a in d.arado:
		if not _lista_de(a, 2): return false
	for a in d.molhado:
		if not _lista_de(a, 2): return false
	for a in d.removidos:
		if not _num(a): return false
	for a in d.plantas:
		if not (a is Array and a.size() >= 5 and _num(a[0]) and _num(a[1]) and a[2] is String and _num(a[3]) and _num(a[4])):
			return false
	if not (d.get("golpes") is Dictionary):
		return false
	return true

## Lê um texto de save; devolve {} se estiver corrompido, vazio, de versão futura ou com tipos errados.
static func _valido(txt: String) -> Dictionary:
	if txt == "":
		return {}
	var d = JSON.parse_string(txt)
	if not (d is Dictionary):
		return {}
	var v = d.get("versao", 0)
	if not _num(v) or int(v) < 1 or int(v) > VERSAO:
		return {}
	return _sanear(d) if _conteudo_ok(d) else {}

## Deixa o save sempre aplicável: o que falta recebe valor padrão e o que está torto (bicho, cão,
## item que não existe mais, campo de tipo errado) é descartado, em vez de quebrar o jogo pela metade.
static func _sanear(d: Dictionary) -> Dictionary:
	d["chuva"] = _bool(d.get("chuva"), false)
	d["choveu_ontem"] = _bool(d.get("choveu_ontem"), false)
	d["geada"] = float(d.geada) if _num(d.get("geada")) else 0.0
	d["energia"] = float(d.energia) if _num(d.get("energia")) else 100.0
	d["mates"] = int(d.mates) if _num(d.get("mates")) else 0
	# mochila: some o item que não existe mais
	var mochila: Array = []
	for v in d.mochila:
		if v != null and Itens.ITENS.has(str(v.id)) and int(v.n) > 0:
			mochila.append({"id": str(v.id), "n": mini(int(v.n), TETO_ITEM)})
		else:
			mochila.append(null)
	d["mochila"] = mochila
	# posição absurda (fora do mundo): o Juca volta para a porteira leste e o resto do save fica
	if not (_no_mundo(d.jogador[0], d.jogador[1]) and absf(float(d.jogador[2])) < 1000.0):
		d["jogador"] = [53.0, 14.5, PI]
	d["pilas"] = clampi(int(d.pilas), 0, TETO_PILAS)
	for k in ["materiais", "caixa"]:
		var lim := {}
		for id in d[k]:
			lim[str(id)] = clampi(int(d[k][id]), 0, TETO_ITEM)
		d[k] = lim
	# lavoura: só quadrados que existem no mundo
	for k in ["arado", "molhado"]:
		d[k] = d[k].filter(func(a): return _quadrado_ok(a[0], a[1]))
	d["plantas"] = d.plantas.filter(func(a): return _quadrado_ok(a[0], a[1]) and int(a[3]) >= 0 and int(a[4]) >= 0)
	# obras
	var ob: Dictionary = d.get("obras", {}) if d.get("obras") is Dictionary else {}
	var nv: Dictionary = ob.get("niveis", {}) if ob.get("niveis") is Dictionary else {}
	var nv_ok := {}
	for id in nv:
		if _num(nv[id]):
			nv_ok[str(id)] = int(nv[id])
	d["obras"] = {"niveis": nv_ok, "campo_sul": _bool(ob.get("campo_sul"), false), "potreiro": _bool(ob.get("potreiro"), true),
		"irrigacao": clampi(int(ob.get("irrigacao")), 0, 9) if _num(ob.get("irrigacao")) else 0}   # sem isto a irrigação sumia a cada carregar
	# bichos do campo, abelhas, gato e patos: só valem como dicionário (o resto vira "sem nada")
	for k in ["silvestres", "abelhas", "gato_patos", "ervateira"]:
		if not (d.get(k) is Dictionary):
			d[k] = {}
	# bichos
	var bi: Dictionary = d.get("bichos", {}) if d.get("bichos") is Dictionary else {}
	var lista: Array = []
	var lb = bi.get("lista", [])
	for x in (lb if lb is Array else []):
		if x is Dictionary and x.get("tipo") is String and x.get("nome") is String and Itens.BICHOS.has(x.tipo):
			lista.append(x)
	var cochos := {}
	var cc = bi.get("cochos", {})
	for k in (cc if cc is Dictionary else {}):
		if _num(cc[k]):
			cochos[k] = cc[k]
	var caixas := {}
	var cx = bi.get("caixas", {})
	for k in (cx if cx is Dictionary else {}):
		if cx[k] is Array:
			caixas[k] = cx[k]
	d["bichos"] = {"lista": lista, "cochos": cochos, "caixas": caixas}
	# cães
	var caes: Array = []
	var lc = d.get("caes", [])
	for c in (lc if lc is Array else []):
		if c is Dictionary and c.get("id") is String and c.get("nome") is String and c.get("cena") is String:
			caes.append(c)
	d["caes"] = caes
	# cavalo: só vale um dicionário com "meu" verdadeiro ou falso (save sem ele = ainda não comprou)
	var cv = d.get("cavalo", {})
	d["cavalo"] = {"meu": _bool(cv.get("meu"), false), "pelagem": str(cv.get("pelagem", "baio"))} if cv is Dictionary else {"meu": false}
	# lugar (onde o Juca está fora do sítio): nome e três números
	var lg = d.get("lugar", [])
	d["lugar"] = lg if (lg is Array and lg.size() >= 4 and lg[0] is String and _lista_de(lg.slice(1, 4), 3)) else []
	# atividades: cada campo com o tipo que o restaurar() espera
	var at: Dictionary = d.get("atividades", {}) if d.get("atividades") is Dictionary else {}
	for k in ["visitados", "colhidos", "encomendas"]:
		if not (at.get(k, []) is Array):
			at.erase(k)
	for k in ["hoje", "caso", "reliquias"]:
		if not (at.get(k, {}) is Dictionary):
			at.erase(k)
	for k in ["dia_encomendas", "casos", "vacina_ate"]:
		if at.has(k) and not _num(at[k]):
			at.erase(k)
	d["atividades"] = at
	return d

## Ordem de "mais novo": primeiro o contador, depois a hora (ignorando hora do futuro, de relógio errado).
static func _posto(d: Dictionary) -> Array:
	var agora := Time.get_unix_time_from_system()
	# salvo_em/seq de tipo errado (save mexido à mão) valem 0, em vez de quebrar o ler()
	var t := float(d.get("salvo_em", 0)) if _num(d.get("salvo_em")) else 0.0
	if t > agora + 86400.0:
		t = 0.0
	return [int(d.get("seq", 0)) if _num(d.get("seq")) else 0, t]

static func _melhor_que(a: Dictionary, b: Dictionary) -> bool:
	if b.is_empty():
		return true
	var pa := _posto(a)
	var pb := _posto(b)
	return pa[0] > pb[0] or (pa[0] == pb[0] and pa[1] > pb[1])

static func _textos() -> Array:
	var textos: Array = []
	for caminho in [_arquivo(), _copia()]:
		if FileAccess.file_exists(caminho):
			textos.append(FileAccess.get_file_as_string(caminho))
	if OS.has_feature("web"):
		for chave in [_chave(), _chave_copia()]:
			var t = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('%s')||''}catch(e){return ''}})()" % chave)
			if t != null:
				textos.append(str(t))
	return textos

static func ler() -> Dictionary:
	var melhor := {}
	# vale o save inteiro mais novo entre arquivo, cópia e localStorage
	for t in _textos():
		var d := _valido(str(t))
		if not d.is_empty() and _melhor_que(d, melhor):
			melhor = d
	_seq = maxi(_seq, int(melhor.get("seq", 0)))
	return melhor

static func apagar() -> void:
	for caminho in [_arquivo(), _copia(), _temp()]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	_seq = 0
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{localStorage.removeItem('%s');localStorage.removeItem('%s')}catch(e){}})()" % [_chave(), _chave_copia()])

# ---------------------------------------------------------------- devolver o estado ao jogo
## Chamado no _ready do main, depois de montar roça, limpeza e obras.
static func aplicar(j: Node, d: Dictionary) -> void:
	j.dia = int(d.dia)
	j.clock_m = float(d.minuto)
	j.chuva = bool(d.chuva)
	j.choveu_ontem = bool(d.get("choveu_ontem", false))
	j.geada = float(d.get("geada", 0.0))
	j.pilas = int(d.pilas)
	j.energia = float(d.get("energia", j.ENERGIA_MAX))
	j.mates = int(d.get("mates", 0))
	j.balde_agua = int(d.balde)
	j.sel = int(d.sel)
	for i in j.VAGAS:
		var v = d.mochila[i] if i < d.mochila.size() else null
		j.mochila[i] = null if v == null else {"id": str(v.id), "n": int(v.n)}
	j.materiais = _inteiros(d.materiais)
	j.caixa = _inteiros(d.caixa)
	j.niveis = _inteiros(d.niveis)
	var p: Array = d.jogador
	j.pl.x = float(p[0]); j.pl.z = float(p[1]); j.pl.f = float(p[2])
	j.alvo = Vector3(j.pl.x, 0, j.pl.z)
	# consertos primeiro: a ponte libera a lavoura de lá (e o mato de lá)
	for cid in d.consertos:
		if Itens.CONSERTOS.has(cid):
			j.obras.consertar(str(cid))
	# reformas e ampliações (antes dos bichos: o cercado maior e as vagas a mais)
	var ob: Dictionary = d.get("obras", {})
	var nv: Dictionary = ob.get("niveis", {})
	for id in nv:
		if Itens.AMPLIACOES.has(id):
			while j.obras.nivel(id) < int(nv[id]) and not j.obras.proxima(id).is_empty():
				j.obras.ampliar(str(id))
	if bool(ob.get("campo_sul", false)):
		j.obras.abrir_campo_sul()
	j.bichos.potreiro_ligado = bool(ob.get("potreiro", true))
	j.irrigacao.restaurar(ob.get("irrigacao", 0))
	j.limpeza.restaurar(d.removidos, d.golpes)
	if d.has("bichos"):
		j.bichos.restaurar(d.bichos)
	j.historia.restaurar(d.get("historia", {}) if d.get("historia") is Dictionary else {})   # antes dos cães: o Pingo pode ter partido
	j.silvestres.restaurar(d.get("silvestres", {}))
	if d.has("cavalo"):
		j.cavalgada.restaurar(d.cavalo)
	j.abelhas.restaurar(d.get("abelhas", {}))
	j.gato_patos.restaurar(d.get("gato_patos", {}))
	if d.has("caes"):
		j.caes.restaurar(d.caes)
	j.amizade.restaurar(d.get("amizade", {}) if d.get("amizade") is Dictionary else {})
	j.atividades.restaurar(d.get("atividades", {}))
	j.decoracao.restaurar(d.get("decoracao", {}))
	j.ervateira.restaurar(d.get("ervateira", {}))
	var roca: Node = j.roca
	for a in d.arado:
		var q := Vector2i(int(a[0]), int(a[1]))
		if not roca.arado.has(q):
			roca.arar(q)
	for a in d.molhado:
		roca.molhado[Vector2i(int(a[0]), int(a[1]))] = true
	for q in roca.tiles:
		roca._pintar_tile(q)
	for a in d.plantas:
		var q := Vector2i(int(a[0]), int(a[1]))
		if not Itens.CULTURAS.has(str(a[2])):
			continue
		roca.plantas[q] = {"cultura": str(a[2]), "dias": int(a[3]), "estagio": int(a[4]), "no": null}
		roca._montar_planta(q)

static func _inteiros(d: Dictionary) -> Dictionary:
	var r := {}
	for k in d:
		r[str(k)] = int(d[k])
	return r
