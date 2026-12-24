extends Node
## A história do Pampa Days (roteiro em projeto/HISTORIA.md, textos em historia_dados.gd).
## Guarda as escolhas do jogador (fatos) e as cenas que já passaram (vistas) no save, e conta as cenas em balão
## de conversa: ao chegar num lugar, ao falar com alguém, depois do resumo da manhã e na mãe, no sítio.
## Save antigo abre com tudo vazio: as cenas que ainda cabem passam sozinhas nos dias seguintes.

const D := preload("res://scripts/historia_dados.gd")

var jogo: Node
var fatos := {}     # escolhas e marcos: id -> true ou texto (ex.: "divida" -> "perdoou")
var vistas := {}    # id da cena -> dia em que passou
var _ocupado := false
## Retrato da Dona Cida nas falas dela. Vira "mae" quando o paineis.retrato aceitar esse id
## (branch claude/personagens-dona-cida-igual); até lá a fala dela sai sem retrato.
const RETRATO_MAE := ""

func iniciar(j: Node) -> void:
	jogo = j

# ---------------------------------------------------------------- save
func coletar() -> Dictionary:
	return {"fatos": fatos.duplicate(), "vistas": vistas.duplicate()}

func restaurar(d: Dictionary) -> void:
	fatos = {}
	vistas = {}
	var f: Variant = d.get("fatos", {})
	if f is Dictionary:
		for k in f:
			if f[k] is bool or f[k] is String:
				fatos[str(k)] = f[k]
	var v: Variant = d.get("vistas", {})
	if v is Dictionary:
		for k in v:
			vistas[str(k)] = int(v[k])

func ano() -> int:
	return (jogo.dia - 1) / Calendario.DIAS_ANO + 1

# ---------------------------------------------------------------- escolher a cena
func _pode(c: Dictionary) -> bool:
	var dia: int = jogo.dia
	if vistas.has(c.id):
		return false
	if dia < int(c.get("dia_min", 0)):
		return false
	var mx := int(c.get("dia_max", 0))
	if mx > 0 and dia > mx:
		return false
	var req: Dictionary = c.get("requer", {})
	for k in req:
		if not fatos.has(k) or (not req[k] is bool and fatos[k] != req[k]):
			return false
	for k in c.get("nao", []):
		if fatos.has(k):
			return false
	var dep: Dictionary = c.get("depois", {})
	for k in dep:
		if not vistas.has(k) or dia < int(vistas[k]) + int(dep[k]):
			return false
	if c.has("hora"):
		var h := fmod(float(jogo.clock_m) / 60.0, 24.0)
		if h < float(c.hora[0]) or h >= float(c.hora[1]):
			return false
	# espera uma escolha acontecer (até um prazo em dias, contado da última cena de "depois")
	var enq: Dictionary = c.get("enquanto", {})
	for k in enq:
		if fatos.get(k, "") == enq[k]:
			var base := 0
			for kd in dep:
				base = maxi(base, int(vistas.get(kd, 0)))
			if dia < base + int(c.get("prazo", 14)):
				return false
	return true

func _achar(quando: String, onde: String) -> Dictionary:
	for c in D.CENAS:
		if c.quando == quando and (onde == "" or c.get("onde", "") == onde) and _pode(c):
			return c
	return {}

func _livre() -> bool:
	return not _ocupado and not jogo.dormindo and not jogo.hud.painel_aberto

func _passar(c: Dictionary) -> void:
	vistas[c.id] = jogo.dia
	_ocupado = true
	_mostrar(str(c.no))

## Tenta uma cena do tipo (chegar, manha, falar, loja, mae). Devolve true se começou uma.
func tentar(quando: String, onde := "") -> bool:
	if not _livre():
		return false
	var c := _achar(quando, onde)
	if c.is_empty():
		return false
	_passar(c)
	return true

# ---------------------------------------------------------------- ganchos do jogo
## 1ª chegada num lugar: a cena entra um instante depois do fim do escurecer.
func ao_chegar(lugar: String) -> void:
	await get_tree().create_timer(1.4).timeout
	for i in 4:
		if lugar != jogo.lugares.ativo:
			return
		if tentar("chegar", lugar):
			return
		if _ocupado or not jogo.hud.painel_aberto:
			return
		await get_tree().create_timer(1.0).timeout

## Fim do resumo da manhã: se a história pede, a cena do dia vem agora.
func depois_do_resumo() -> void:
	tentar("manha")

## F numa pessoa da estrada. Devolve true se a história falou no lugar da fala comum.
func falar(n: Dictionary) -> bool:
	return tentar("falar", str(n.get("nome", "")))

## F no balcão de uma loja (id da loja). Devolve true se uma cena passou antes de abrir o balcão.
func na_loja(id: String) -> bool:
	return tentar("loja", id)

## F na mãe, no sítio: cena nova ou uma fala da estação da vida dela.
func falar_mae() -> void:
	if tentar("mae"):
		return
	if not _livre():
		return
	var ls: Array = D.MAE_FALAS_ANO2 if vistas.has("pingo_adeus") else D.MAE_FALAS_ANO1
	jogo.hud.perguntar("Dona Cida", ls[(jogo.dia + vistas.size()) % ls.size()], [["Até mais", func(): pass]])

# ---------------------------------------------------------------- mostrar uma fala
func _mostrar(id: String) -> void:
	var n: Dictionary = D.NOS.get(id, {})
	if n.is_empty():
		_ocupado = false
		return
	_fazer(n.get("faz", {}))
	var bts: Array = []
	if n.has("opcoes"):
		for o in n.opcoes:
			bts.append([str(o.t), _opcao(o)])
	else:
		var vai: String = n.get("vai", "")
		bts.append(["Continuar" if vai != "" else "Fechar", func(): _ir(vai)])
	var quem := RETRATO_MAE if str(n.nome) == "Dona Cida" else str(n.quem)
	if quem == "":
		jogo.hud.perguntar(str(n.nome), str(n.texto), bts)
	else:
		jogo.paineis.conversa(quem, str(n.nome), str(n.texto), bts)

func _opcao(o: Dictionary) -> Callable:
	return func():
		_fazer(o.get("faz", {}))
		_ir(str(o.get("vai", "")))

func _ir(id: String) -> void:
	if id == "":
		_ocupado = false
	else:
		_mostrar(id)

## Faz o efeito de uma fala: marca fatos, paga, dá item, avisa e roda a ação especial.
func _fazer(f: Dictionary) -> void:
	for k in f.get("fato", {}):
		fatos[k] = f.fato[k]
	if f.has("pilas"):
		jogo.pilas += int(f.pilas)
	if f.has("item"):
		jogo.guardar(str(f.item[0]), int(f.item[1]))
	if f.has("acao"):
		match str(f.acao):
			"pingo_parte":
				jogo.caes.despedir("pingo")
			"passeio_fim":
				jogo.clock_m = maxf(jogo.clock_m, 19.5 * 60.0)
	if f.has("aviso"):
		jogo.hud.aviso(str(f.aviso))
