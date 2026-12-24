class_name Salvar
## Salvar e carregar o jogo.
## Grava em user://pampa_days.json (no navegador, o Godot guarda o user:// no IndexedDB)
## e, na versão web, também no localStorage, que grava na hora mesmo se a página fechar.
## Ao carregar, fica com a cópia mais nova das duas.

const ARQUIVO := "user://pampa_days.json"
const CHAVE_WEB := "pampa_days_save"
const CHAVE_WEB_COPIA := "pampa_days_save_copia"
const ARQUIVO_TEMP := "user://pampa_days.tmp"
const ARQUIVO_COPIA := "user://pampa_days.bak"
const VERSAO := 1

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
		"salvo_em": Time.get_unix_time_from_system(),
		"dia": j.dia, "minuto": j.clock_m, "chuva": j.chuva, "choveu_ontem": j.choveu_ontem, "geada": j.geada,
		"pilas": j.pilas, "energia": j.energia, "mates": j.mates, "balde": j.balde_agua, "sel": j.sel,
		"mochila": mochila, "materiais": j.materiais, "caixa": j.caixa, "niveis": j.niveis,
		# fora do sítio, "lugar" guarda onde ele está e "jogador" fica na porteira leste
		"jogador": [53.0, 14.5, PI] if j.lugares.ativo != "" else j.interiores.posicao_salva(),
		"lugar": j.lugares.coletar(), "atividades": j.atividades.coletar(),
		"arado": _lista_q(roca.arado), "molhado": _lista_q(roca.molhado), "plantas": plantas,
		"removidos": removidos, "golpes": golpes,
		"consertos": j.obras.feitos.keys(),
		"obras": {"niveis": j.obras.niveis, "campo_sul": j.obras.campo_sul, "potreiro": j.bichos.potreiro_ligado},
		"bichos": j.bichos.coletar(),
		"caes": j.caes.coletar(),
	}

static func _lista_q(d: Dictionary) -> Array:
	var r: Array = []
	for q in d:
		r.append([q.x, q.y])
	return r

# ---------------------------------------------------------------- gravar e ler
static func gravar(j: Node) -> bool:
	var txt := JSON.stringify(coletar(j))
	var ok := false
	# grava num arquivo temporário e só depois troca: se a página fechar no meio, o save bom continua inteiro
	var f := FileAccess.open(ARQUIVO_TEMP, FileAccess.WRITE)
	if f:
		f.store_string(txt)
		f.close()
		if FileAccess.get_file_as_string(ARQUIVO_TEMP) == txt:
			if FileAccess.file_exists(ARQUIVO):
				DirAccess.copy_absolute(ARQUIVO, ARQUIVO_COPIA)
			ok = DirAccess.copy_absolute(ARQUIVO_TEMP, ARQUIVO) == OK
		DirAccess.remove_absolute(ARQUIVO_TEMP)
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("(function(){try{var a=localStorage.getItem('%s');if(a)localStorage.setItem('%s',a);localStorage.setItem('%s', %s);return 1}catch(e){return 0}})()" % [CHAVE_WEB, CHAVE_WEB_COPIA, CHAVE_WEB, JSON.stringify(txt)])
		ok = ok or (r != null and int(r) == 1)
	return ok

## Lê um texto de save; devolve {} se estiver corrompido, vazio ou de uma versão mais nova que o jogo.
static func _valido(txt: String) -> Dictionary:
	if txt == "":
		return {}
	var d = JSON.parse_string(txt)
	if not (d is Dictionary):
		return {}
	var v := int(d.get("versao", 0))
	if v < 1 or v > VERSAO:
		return {}
	for k in ["dia", "minuto", "pilas", "balde", "sel", "mochila", "materiais", "caixa", "niveis", "jogador", "consertos", "arado", "molhado", "plantas", "removidos", "golpes"]:
		if not d.has(k):
			return {}
	return d

static func ler() -> Dictionary:
	var melhor := {}
	var textos: Array = []
	for caminho in [ARQUIVO, ARQUIVO_COPIA]:
		if FileAccess.file_exists(caminho):
			textos.append(FileAccess.get_file_as_string(caminho))
	if OS.has_feature("web"):
		for chave in [CHAVE_WEB, CHAVE_WEB_COPIA]:
			var t = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('%s')||''}catch(e){return ''}})()" % chave)
			if t != null:
				textos.append(str(t))
	# vale o save inteiro mais novo entre arquivo, cópia e localStorage
	for t in textos:
		var d := _valido(str(t))
		if not d.is_empty() and float(d.get("salvo_em", 0)) > float(melhor.get("salvo_em", -1)):
			melhor = d
	return melhor

static func apagar() -> void:
	if FileAccess.file_exists(ARQUIVO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))
	for caminho in [ARQUIVO_COPIA, ARQUIVO_TEMP]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{localStorage.removeItem('%s');localStorage.removeItem('%s')}catch(e){}})()" % [CHAVE_WEB, CHAVE_WEB_COPIA])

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
	j.limpeza.restaurar(d.removidos, d.golpes)
	if d.has("bichos"):
		j.bichos.restaurar(d.bichos)
	if d.has("caes"):
		j.caes.restaurar(d.caes)
	j.atividades.restaurar(d.get("atividades", {}))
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
