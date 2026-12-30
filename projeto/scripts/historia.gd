extends Node
## A história do Pampa Days (roteiro em projeto/HISTORIA.md, textos em historia_dados.gd).
## Guarda as escolhas do jogador (fatos) e as cenas que já passaram (vistas) no save, e conta as cenas em balão
## de conversa: ao chegar num lugar, ao falar com alguém, depois do resumo da manhã e na avó, no sítio.
## Save antigo abre com tudo vazio: as cenas que ainda cabem passam sozinhas nos dias seguintes.

const D := preload("res://scripts/historia_dados.gd")

var jogo: Node
var fatos := {}     # escolhas e marcos: id -> true ou texto (ex.: "divida" -> "perdoou")
var vistas := {}    # id da cena -> dia em que passou
var _ocupado := false
## Retrato da Dona Cida nas falas dela. Vira "mae" quando o paineis.retrato aceitar esse id
## (branch claude/personagens-dona-cida-igual); até lá a fala dela sai sem retrato.
const RETRATO_MAE := "mae"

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
	montar_memoriais.call_deferred()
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
	if c.has("obra") and not jogo.obras.feitos.has(str(c.obra)):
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
	return not _ocupado and not jogo.dormindo and not jogo.hud.painel_aberto and not jogo.cena.ativa

## Passa a cena: encenada (D.ENC, com câmera, gente e música) ou uma conversa em balão (D.NOS).
func _passar(c: Dictionary) -> void:
	vistas[c.id] = jogo.dia
	_ocupado = true
	jogo.cena.pulavel = c.id == "abertura_jogo"
	var passos: Array = (D.ENC[c.enc] if D.ENC.has(c.enc) else HistoriaCavalo.ENC[c.enc]) if c.has("enc") else _abertura() + _passos_no(str(c.no))
	jogo.cena.rodar(passos, func(): _ocupado = false)

## Conversa comum: a câmera chega perto de quem fala.
func _abertura() -> Array:
	var f: Variant = jogo._pessoa_perto()
	var meio := Vector2(jogo.pl.x, jogo.pl.z)
	if f is Vector2 and f != Vector2.INF:
		meio = meio.lerp(f, .5)
	return [{"t": "camera", "foco": meio, "zoom": 1.55, "s": .7}]

## Para olhar uma cena (captura, ?cena=id no endereço da versão web): passa a cena por id, sem as condições.
func ver_cena(id: String) -> bool:
	for c in D.CENAS:
		if c.id == id and _livre():
			_passar(c)
			return true
	return false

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
		if lugar != jogo.lugares.ativo or jogo.interiores.dentro != "":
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

## Fala de luto dos moradores numa festa (uma por festa, por até um ano depois da despedida da avó); "" se não vale.
func luto_festa(id: String) -> String:
	if not fatos.has("mae_foi") or not vistas.has("mae_adeus"):
		return ""
	if jogo.dia > int(vistas["mae_adeus"]) + 112:
		return ""
	return String(D.LUTO_FESTA[absi(id.hash()) % D.LUTO_FESTA.size()])

## F na avó, no sítio: cena nova ou uma fala da estação da vida dela.
func falar_mae() -> void:
	if jogo.ervateira.missoes.falar_mae():   # "Um mate para a avó" (missoes_erva.gd)
		return
	if tentar("mae"):
		return
	if not _livre():
		return
	var ls: Array = D.MAE_FALAS_ANO2 if vistas.has("pingo_adeus") else D.MAE_FALAS_ANO1
	jogo.hud.perguntar("Dona Cida", ls[(jogo.dia + vistas.size()) % ls.size()], [["Até mais", func(): pass]])

# ---------------------------------------------------------------- de nó de conversa para passos de cena
func _passos_no(id: String) -> Array:
	var n: Dictionary = D.NOS.get(id, {})
	if n.is_empty():
		return []
	var r: Array = []
	if n.has("faz"):
		r.append({"t": "faz", "f": n.faz})
	var quem := RETRATO_MAE if str(n.nome) == "Dona Cida" else str(n.quem)
	if n.has("opcoes"):
		var ops: Array = []
		for o in n.opcoes:
			var ps: Array = []
			if o.has("faz"):
				ps.append({"t": "faz", "f": o.faz})
			ps.append_array(_passos_no(str(o.get("vai", ""))))
			ops.append({"t": str(o.t), "passos": ps})
		r.append({"t": "escolha", "nome": n.nome, "texto": n.texto, "quem": quem, "opcoes": ops})
	else:
		r.append({"t": "fala", "nome": n.nome, "texto": n.texto, "quem": quem})
		r.append_array(_passos_no(str(n.get("vai", ""))))
	return r

## Faz o efeito de uma fala: marca fatos, paga, dá item, avisa e roda a ação especial.
func _fazer(f: Dictionary) -> void:
	for k in f.get("fato", {}):
		fatos[k] = f.fato[k]
	if f.has("familia"):
		jogo.familia.acao(str(f.familia))
	if f.has("pilas"):
		jogo.pilas += int(f.pilas)
	if f.has("item"):
		jogo.guardar(str(f.item[0]), int(f.item[1]))
	if f.has("acao"):
		match str(f.acao):
			"pingo_parte":
				jogo.caes.despedir("pingo")
				montar_memoriais()
			"cavalo_baio", "cavalo_alazao", "cavalo_tordilho", "cavalo_preto":
				jogo.cavalgada.dar(str(f.acao).trim_prefix("cavalo_"))
			"memorial":
				montar_memoriais()
			"passeio_fim":
				jogo.clock_m = maxf(jogo.clock_m, 19.5 * 60.0)
	if f.has("aviso"):
		jogo.hud.aviso(str(f.aviso))

# ---------------------------------------------------------------- lembranças que ficam no sítio
## Cruzinha de madeira com flores do campo onde o Pingo e a avó descansam (some e volta com o save).
const UMBU := Vector2(52.5, 40.0)
func montar_memoriais() -> void:
	if jogo == null or not is_inside_tree():
		return
	var velho := jogo.get_node_or_null("Memoriais")
	if velho != null:
		velho.free()
	var raiz := Node3D.new()
	raiz.name = "Memoriais"
	jogo.add_child(raiz)
	if fatos.has("pingo"):
		var onde := Vector2(32.7, 8.1) if fatos.pingo == "casinha" else UMBU + Vector2(-1.7, 1.5)
		_cruz(raiz, onde, false)
	if fatos.has("mae_foi"):
		_cruz(raiz, UMBU + Vector2(-.5, 2.3), true)

func _cruz(raiz: Node3D, p: Vector2, grande: bool) -> void:
	var no := Node3D.new()
	raiz.add_child(no)
	no.position = Vector3(p.x, jogo.altura_chao(p.x, p.y), p.y)
	var k := 1.35 if grande else 1.0
	var madeira := StandardMaterial3D.new()
	madeira.albedo_color = Color("#5a3b22")
	madeira.roughness = .95
	var terra := StandardMaterial3D.new()
	terra.albedo_color = Color("#4a3a2a")
	terra.roughness = 1.0
	_peca(no, CylinderMesh.new(), terra, Vector3.ZERO, Vector3(.7 * k, .12, .5 * k))
	_peca(no, BoxMesh.new(), madeira, Vector3(0, .42 * k, -.12), Vector3(.07, .72 * k, .07))
	_peca(no, BoxMesh.new(), madeira, Vector3(0, .58 * k, -.12), Vector3(.4 * k, .07, .07))
	var cores := [Color("#f4d84a"), Color("#fbf3e4"), Color("#e8685a"), Color("#b58be0"), Color("#f4d84a"), Color("#fbf3e4"), Color("#e8685a")]
	for i in cores.size():
		var a := TAU * float(i) / float(cores.size()) + .4
		var m := StandardMaterial3D.new()
		m.albedo_color = cores[i]
		m.roughness = .8
		_peca(no, SphereMesh.new(), m, Vector3(cos(a) * .34 * k, .1, sin(a) * .22 * k + .05), Vector3(.11, .11, .11))
	if grande:
		var cuia := StandardMaterial3D.new()
		cuia.albedo_color = Color("#8a5a2b")
		_peca(no, SphereMesh.new(), cuia, Vector3(.2, .15, .15), Vector3(.16, .16, .16))

func _peca(pai: Node3D, malha: Mesh, mat: Material, pos: Vector3, tam: Vector3) -> void:
	var m := MeshInstance3D.new()
	if malha is BoxMesh:
		(malha as BoxMesh).size = tam
	elif malha is CylinderMesh:
		(malha as CylinderMesh).top_radius = tam.x * .5
		(malha as CylinderMesh).bottom_radius = tam.x * .55
		(malha as CylinderMesh).height = tam.y
	elif malha is SphereMesh:
		(malha as SphereMesh).radius = tam.x * .5
		(malha as SphereMesh).height = tam.x
	m.mesh = malha
	m.material_override = mat
	m.position = pos
	pai.add_child(m)
