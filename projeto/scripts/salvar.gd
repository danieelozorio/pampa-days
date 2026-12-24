class_name Salvar
## Salvar e carregar o jogo.
## Grava em user://pampa_days.json (no navegador, o Godot guarda o user:// no IndexedDB)
## e, na versão web, também no localStorage, que grava na hora mesmo se a página fechar.
## Ao carregar, fica com a cópia mais nova das duas.

const ARQUIVO := "user://pampa_days.json"
const CHAVE_WEB := "pampa_days_save"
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
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(txt)
		f.close()
		ok = true
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("(function(){try{localStorage.setItem('%s', %s);return 1}catch(e){return 0}})()" % [CHAVE_WEB, JSON.stringify(txt)])
		ok = ok or (r != null and int(r) == 1)
	return ok

static func ler() -> Dictionary:
	var melhor := {}
	if FileAccess.file_exists(ARQUIVO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		if d is Dictionary:
			melhor = d
	if OS.has_feature("web"):
		var t = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('%s')||''}catch(e){return ''}})()" % CHAVE_WEB)
		if t != null and str(t) != "":
			var d = JSON.parse_string(str(t))
			if d is Dictionary and float(d.get("salvo_em", 0)) > float(melhor.get("salvo_em", -1)):
				melhor = d
	if int(melhor.get("versao", 0)) != VERSAO:
		return {}
	return melhor

static func apagar() -> void:
	if FileAccess.file_exists(ARQUIVO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{localStorage.removeItem('%s')}catch(e){}})()" % CHAVE_WEB)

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
