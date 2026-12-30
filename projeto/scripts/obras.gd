extends Node3D
## Consertar o sítio aos poucos: a ponte e as construções, e a bancada do avô
## (serrar lenha em tábuas). melhorar() fica pronto para o ferreiro da cidade.
## Construção consertada troca o modelo largado pelo *_ok.glb (blender/scripts/sitio.py).

const BANCADA_GLB := "res://assets/modelos/conserto/bancada.glb"
## Bancada encostada na parede oeste da casa, de frente para o sul.
const BANCADA := Vector3(20.9, 0, 8.45)
const ZONA_BANCADA := {"nome": "Bancada do avô", "ret": [19.7, 7.9, 3.0, 1.2],
	"descricao": "A bancada de trabalho do avô, encostada na casa. Ainda tem a serra, o martelo e o rebolo de afiar.",
	"no_jogo": "Serrar lenha em tábuas"}

var jogo: Node
var feitos := {}   # id do conserto -> true
var niveis := {}   # construção -> nível depois de reformar e ampliar (1 = como era)
var campo_sul := false   # comprou o campo do vizinho (área nova ao sul)
var previa := 0   # 0: modelos de verdade; 1 a 3: modelo e colisão daquele nível (menu Jogo, não vai no save)
var _colisao_base := PackedByteArray()   # colisão do sítio com tudo no nível 1 (fim do iniciar)
var _colisao_real := PackedByteArray()   # colisão de verdade guardada enquanto mostra outro nível

## O que muda no mapa em cada ampliação (metros do mundo; ver sitio/proposta_ampliacao.png).
## livre: células que deixam de ser sólidas (cerca ou muro velho que saiu);
## solido: retângulos [x0, z0, x1, z1]; linhas: cercas/muros novos [x1, z1, x2, z2];
## esconder: retângulos onde somem capim, flores e cercas velhas (InstanciasFixas);
## zonas: nova área [x, z, w, d] das zonas; cercados: nova área dos bichos.
## As casas dos três níveis (Hunyuan3D, blender/scripts/casas_tripo/casa_hunyuan*.py) têm os fundos no z 6,0:
## a faixa de trás da colisão antiga (z 4,0 a 5,5) fica livre em todos os níveis.
## O puxado dos níveis 2 e 3 fica no leste, como no modelo (parede no x 30,15), antes da casinha do cachorro.
const CASA_FUNDOS_LIVRE := [23.2, 4.0, 29.8, 5.5]
const PUXADO_N2 := [29.4, 6.0, 30.2, 8.9]
const PUXADO_N3 := [29.4, 6.0, 30.2, 8.3]

const GEOMETRIA := {
	"casa_2": {"solido": [PUXADO_N2], "esconder": [[29.4, 5.8, 30.6, 9.1]],
		"zonas": {"Casa": [23, 4, 7.6, 6.2]}},
	"casa_3": {"solido": [PUXADO_N3], "esconder": [[29.4, 5.8, 30.6, 9.1]],
		"zonas": {"Casa": [23, 4, 7.6, 6.2]}},
	"galinheiro_2": {"livre": [[13.5, 9.0, 18.0, 9.5]], "solido": [[13.75, 3.8, 17.75, 6.8]],
		"linhas": [[13.65, 6.8, 13.65, 10.85], [17.85, 6.8, 17.85, 10.85], [13.65, 10.85, 15.05, 10.85], [16.45, 10.85, 17.85, 10.85]],
		"esconder": [[13.4, 3.4, 18.1, 4.7], [13.4, 9.3, 18.1, 11.1]],
		"zonas": {"Galinheiro": [13.5, 3.8, 4.5, 7.1]}, "cercados": {"galinheiro": [14.0, 7.1, 17.5, 10.4]}},
	"chiqueiro_2": {"livre": [[4.5, 7.5, 5.5, 9.5]], "solido": [[2.6, 5.1, 5.0, 7.1]],
		"linhas": [[2.4, 5.1, 2.4, 9.9], [2.4, 9.9, 5.0, 9.9]], "esconder": [[2.1, 4.8, 5.2, 10.2]],
		"zonas": {"Chiqueiro": [2.3, 5, 8.7, 5]}, "cercados": {"chiqueiro": [3.0, 7.5, 10.5, 9.5]}},
	"celeiro_2": {"livre": [[42.5, 9.5, 43.5, 13.25]], "solido": [[34.1, 5.1, 45.2, 9.5]],
		"linhas": [[42.0, 13.5, 45.2, 13.5], [45.2, 9.4, 45.2, 13.5], [44.8, 9.4, 45.2, 9.4]],
		"esconder": [[34.0, 5.0, 45.4, 9.8], [42.7, 9.3, 43.3, 13.4], [42.9, 13.2, 45.5, 13.8], [44.9, 9.2, 45.5, 13.8]],
		"zonas": {"Celeiro": [34, 3.5, 11.2, 6.2], "Mangueira": [35, 10, 10.2, 3.5]}, "cercados": {"mangueira": [35.6, 10.0, 44.6, 13.0]}},
	"estabulo_2": {"livre": [[51.5, 8.5, 52.5, 12.75]], "solido": [[50.8, 4.3, 53.4, 8.3]],
		"linhas": [[51.0, 13.0, 54.8, 13.0], [54.8, 8.3, 54.8, 13.0], [53.4, 8.3, 54.8, 8.3]],
		"esconder": [[50.6, 3.9, 53.7, 8.4], [51.7, 8.2, 52.3, 12.8], [51.8, 12.7, 55.1, 13.3], [54.5, 8.0, 55.1, 13.3]],
		"zonas": {"Estábulo": [46, 4.5, 7.5, 4.5], "Piquete": [46, 9.5, 8.8, 3.5]}, "cavalo": [46, 9.5, 54.5, 13]},
	# a ervateira muda de planta em cada nível: solta o pátio inteiro e marca de novo (medidas em ervateira/ervateira.gd)
	"ervateira_1": Ervateira.PLANTA[1], "ervateira_2": Ervateira.PLANTA[2], "ervateira_3": Ervateira.PLANTA[3],
}
## Nó em Mundo/Construcoes de cada construção.
## Construções feitas no kit da Vila (materiais do lugares.gd; blender/scripts/lugares/celeiro_vila.py, fazenda_vila.py e casa_vila.py).
const ESTILO_VILA := ["Casa", "Celeiro", "Galinheiro", "Chiqueiro", "Estabulo", "Ervateira"]
const NOS := {"casa": "Casa", "galinheiro": "Galinheiro", "chiqueiro": "Chiqueiro", "celeiro": "Celeiro", "estabulo": "Estabulo", "ervateira": "Ervateira"}
## Áreas (nome da zona) onde o F oferece a reforma.
const ZONAS_OBRA := {"Casa": "casa", "Galinheiro": "galinheiro", "Chiqueiro": "chiqueiro", "Celeiro": "celeiro",
	"Mangueira": "celeiro", "Estábulo": "estabulo", "Piquete": "estabulo", "Velho barbaquá": "ervateira", "Ervateira": "ervateira"}

func iniciar(j: Node) -> void:
	jogo = j
	_montar_bancada()
	for nome in ESTILO_VILA:
		var cel: Node = jogo.mundo.find_child(nome, true, false)
		if cel and cel.get_node_or_null("Modelo"):
			cel.get_node("Modelo").set_meta("estilo_vila", true)
	jogo.marcar_livre(CASA_FUNDOS_LIVRE[0], CASA_FUNDOS_LIVRE[1], CASA_FUNDOS_LIVRE[2], CASA_FUNDOS_LIVRE[3])
	_colisao_base = jogo.colisao.duplicate()   # tudo no nível 1 (base para ver os outros níveis)
	# o "no jogo" das áreas passa a mostrar o custo de verdade
	for id in Itens.CONSERTOS:
		var c: Dictionary = Itens.CONSERTOS[id]
		for z in jogo.mapa.zones:
			if z.nome == c.zonas[0]:
				z.no_jogo = "Consertar: " + Itens.lista(c.custo)

func _montar_bancada() -> void:
	var b := (load(BANCADA_GLB) as PackedScene).instantiate() as Node3D
	b.name = "Bancada"
	b.position = BANCADA
	jogo.mundo.add_child(b)
	jogo.mapa.zones.append(ZONA_BANCADA.duplicate(true))
	# colisão: tampo, rebolo e tábuas encostadas (células de 0,5 m)
	jogo.marcar_solido(BANCADA.x - 1.0, BANCADA.z - .35, BANCADA.x + 1.25, BANCADA.z + .3)

## Conserto ligado a esta área (vazio se nenhum ou já feito).
func conserto_da_zona(nome_zona: String) -> String:
	for id in Itens.CONSERTOS:
		if feitos.has(id):
			continue
		if (Itens.CONSERTOS[id].zonas as Array).has(nome_zona):
			return id
	return ""

## O que falta para pagar um custo (vazio se dá).
func falta(custo: Dictionary, pilas: int = 0) -> String:
	var p: Array = []
	if pilas > jogo.pilas:
		p.append("%d pilas" % (pilas - jogo.pilas))
	for id in custo:
		var f: int = int(custo[id]) - jogo.contar(id)
		if f > 0:
			p.append(Itens.plural(id, f))
	if p.is_empty():
		return ""
	return ("Falta " if p.size() == 1 and p[0].begins_with("1 ") else "Faltam ") + Itens.juntar(p)

func pagar(custo: Dictionary, pilas: int = 0) -> void:
	jogo.pilas -= pilas
	for id in custo:
		jogo.gastar(id, int(custo[id]))

# ---------------------------------------------------------------- consertos
func consertar(id: String) -> void:
	if previa != 0:
		mostrar_nivel(0)
	var c: Dictionary = Itens.CONSERTOS[id]
	feitos[id] = true
	if id == "ponte":
		_abrir_ponte()
	else:
		_trocar_modelo(c.modelo, "res://assets/modelos/sitio/%s_ok.glb" % id)
	for z in jogo.mapa.zones:
		if Itens.ZONAS_CONSERTADAS.has(z.nome) and ((c.zonas as Array).has(z.nome) or (id == "ponte" and z.nome in ["Lavoura de lá", "Saída sul"])):
			var n: Array = Itens.ZONAS_CONSERTADAS[z.nome]
			z.nome = n[0]; z.descricao = n[1]; z.no_jogo = n[2]

func _abrir_ponte() -> void:
	for b in jogo.mapa.bridges:
		b.quebrada = false
	var conserto: Node = jogo.mundo.find_child("Conserto", true, false)
	if conserto:
		conserto.visible = true
	for l in jogo.mapa.lavouras:
		l.bloqueada = false
	jogo.roca.reindexar_mato()

## Troca o modelo largado pelo consertado, mantendo a transparência do prédio.
func _trocar_modelo(no: String, glb: String) -> void:
	var pai: Node = jogo.mundo.find_child("Construcoes", true, false)
	var casa: Node = pai.get_node_or_null(no) if pai else null
	var velho: Node3D = casa.get_node_or_null("Modelo") if casa else null
	if velho == null:
		return
	var novo := (load(glb) as PackedScene).instantiate() as Node3D
	novo.transform = velho.transform
	casa.remove_child(velho)
	velho.queue_free()
	novo.name = "Modelo"
	casa.add_child(novo)
	if no in ESTILO_VILA:
		novo.set_meta("estilo_vila", true)
	if velho.has_meta("predio"):
		novo.set_meta("predio", velho.get_meta("predio"))
		jogo.registrar_predio(novo)

# ---------------------------------------------------------------- ver os níveis (menu Jogo)
## Modelo de uma construção no nível n (1 = consertada; a casa já começa inteira).
func modelo_glb(id: String, n: int) -> String:
	if n > 1:
		return "res://assets/modelos/sitio/%s_n%d.glb" % [id, n]
	return "res://assets/modelos/sitio/%s%s.glb" % [id, "" if id == "casa" else "_ok"]

## Modelo que a construção tem de verdade agora (largada, consertada ou reformada).
func modelo_real(id: String) -> String:
	if nivel(id) > 1 or id == "casa" or feitos.has(id):
		return modelo_glb(id, nivel(id))
	return "res://assets/modelos/sitio/%s.glb" % id

## Mostra todas as construções no nível p (o maior que cada uma tem, se for menos), com a
## colisão daquele nível, para andar em volta. Bichos e o jogo salvo ficam como estão.
## p = 0 volta aos modelos e à colisão de verdade.
func mostrar_nivel(p: int) -> String:
	if p != 0 and previa == 0:
		_colisao_real = jogo.colisao.duplicate()
	var alvo := {}
	for id in NOS:
		var maximo: int = 1 + (Itens.AMPLIACOES.get(id, []) as Array).size()
		alvo[id] = mini(p, maximo)
		_trocar_modelo(NOS[id], modelo_real(id) if p == 0 else modelo_glb(id, alvo[id]))
	if p == 0:
		if previa != 0 and not _colisao_real.is_empty():
			jogo.colisao = _colisao_real
		_colisao_real = PackedByteArray()
	else:
		jogo.colisao = colisao_nos_niveis(alvo)
	previa = p
	_desencalhar()
	if p == 0:
		return "As construções voltaram a ser como estão no seu jogo."
	return "Vendo as construções no nível %d (a casa e a ervateira vão até o 3, as outras até o 2), com a colisão desse nível. Nada muda no jogo salvo." % p

## Colisão do sítio com cada construção no nível pedido (id -> n): parte do nível 1 e
## refaz as ampliações em ordem, o depósito de trato e o campo do sul.
func colisao_nos_niveis(alvo: Dictionary) -> PackedByteArray:
	var guardada: PackedByteArray = jogo.colisao
	jogo.colisao = _colisao_base.duplicate()
	for id in alvo:
		for n in range(1, int(alvo[id]) + 1):
			_aplicar_colisao(GEOMETRIA.get("%s_%d" % [id, n], {}))
	jogo.bichos.marcar_deposito()
	jogo.bichos.abrir_porteiras()
	if campo_sul:
		for r in jogo.mapa.get("sul", {}).get("livre", []):
			jogo.marcar_livre(r[0], r[1], r[2], r[3])
	var feita: PackedByteArray = jogo.colisao
	jogo.colisao = guardada
	return feita

func _aplicar_colisao(g: Dictionary) -> void:
	for r in g.get("livre", []):
		jogo.marcar_livre(r[0], r[1], r[2], r[3])
	for r in g.get("solido", []):
		jogo.marcar_solido(r[0], r[1], r[2], r[3])
	for l in g.get("linhas", []):
		_linha_solida(l[0], l[1], l[2], l[3])
	if jogo.bichos != null and jogo.bichos.jogo != null:
		jogo.bichos.abrir_porteiras()

## Se a colisão nova caiu em cima do Juca, põe ele no lugar livre mais perto.
func _desencalhar() -> void:
	var pl: Dictionary = jogo.pl
	if jogo._livre(pl.x, pl.z):
		return
	for raio in range(1, 13):
		for k in 16:
			var a := TAU * k / 16.0
			var x: float = pl.x + cos(a) * raio * .5
			var z: float = pl.z + sin(a) * raio * .5
			if jogo._livre(x, z):
				pl.x = x; pl.z = z
				jogo.mov.parar()
				return

# ---------------------------------------------------------------- reformar e ampliar
## Nível que aparece no mapa agora (o de verdade, ou o do menu Jogo → Nível N).
func nivel_mostrado(id: String) -> int:
	if previa == 0:
		return nivel(id)
	return mini(previa, 1 + (Itens.AMPLIACOES.get(id, []) as Array).size())

func nivel(id: String) -> int:
	return int(niveis.get(id, 1))

## Próximo passo de reforma da construção (vazio se já fez tudo).
func proxima(id: String) -> Dictionary:
	if id == "ervateira" and not feitos.has(id):
		return ItensErva.OBRA_1
	var passos: Array = Itens.AMPLIACOES.get(id, [])
	var n := nivel(id)
	return passos[n - 1] if n - 1 < passos.size() else {}

## Por que ainda não dá para reformar (vazio se dá, sem contar o material).
func bloqueio(id: String) -> String:
	if proxima(id).is_empty():
		return "Já está do tamanho máximo."
	if id == "ervateira" and not feitos.has(id):
		return "" if jogo.ervateira.liberada() else "Fale antes com a Dona Iara, na Mata da Cascata."
	if id != "casa" and not feitos.has(id):
		return "Conserte primeiro."
	return ""

## Construção que o F na área oferece para reformar (vazio se nenhuma).
func obra_da_zona(nome_zona: String) -> String:
	var id: String = ZONAS_OBRA.get(nome_zona, "")
	if id == "" or proxima(id).is_empty() or bloqueio(id) != "":
		return ""
	return id

## Aplica o nível novo: troca o modelo, a colisão, as zonas e o espaço dos bichos.
func ampliar(id: String) -> void:
	if previa != 0:
		mostrar_nivel(0)
	if id == "ervateira" and not feitos.has(id):
		jogo.ervateira.levantar()
		return
	var n := nivel(id) + 1
	niveis[id] = n
	_trocar_modelo(NOS[id], "res://assets/modelos/sitio/%s_n%d.glb" % [id, n])
	var g: Dictionary = GEOMETRIA.get("%s_%d" % [id, n], {})
	_aplicar_colisao(g)
	esconder_instancias(g.get("esconder", []))
	var zs: Dictionary = g.get("zonas", {})
	for z in jogo.mapa.zones:
		if zs.has(z.nome):
			z.ret = zs[z.nome]
	for c in g.get("cercados", {}):
		jogo.bichos.ampliar_cercado(c, g.cercados[c])
	if g.has("cavalo"):
		for a in jogo.animais:
			if a.get("type", "") == "cavalo":
				a.b = g.cavalo
	var p: Dictionary = Itens.AMPLIACOES[id][n - 2]
	if p.has("energia"):
		jogo.ENERGIA_MAX = float(p.energia)
	# o prédio ficou maior: a transparência (quando o Juca passa atrás) cobre a parte nova
	var sol: Array = g.get("solido", [])
	if id == "ervateira":
		jogo.ervateira.mudou_de_nivel()
	elif not sol.is_empty():
		jogo.aumentar_predio(NOS[id], sol[0])

func _linha_solida(x1: float, z1: float, x2: float, z2: float) -> void:
	var n := int(Vector2(x2 - x1, z2 - z1).length() * 4) + 1
	for k in n + 1:
		var t := float(k) / n
		var x := x1 + (x2 - x1) * t
		var z := z1 + (z2 - z1) * t
		jogo.marcar_solido(x - .15, z - .15, x + .15, z + .15)

## Some com capim, flores e cercas velhas (InstanciasFixas) dentro dos retângulos.
func esconder_instancias(rets: Array) -> void:
	if rets.is_empty():
		return
	var rs: Array = []
	for r in rets:
		rs.append(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]))
	for n in jogo.mundo.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_method("esconder_em"):
			n.esconder_em(rs)

# ---------------------------------------------------------------- campo do sul
## Por que ainda não dá para comprar o campo (vazio se dá, sem contar as pilas).
func bloqueio_campo() -> String:
	if campo_sul:
		return "Já é seu."
	var falta: Array = []
	for cid in Itens.CONSERTOS:
		if not feitos.has(cid):
			falta.append(Itens.CONSERTOS[cid].nome.to_lower())
	if not falta.is_empty():
		return "O vizinho só vende quando o sítio estiver todo consertado. Falta: %s." % Itens.juntar(falta)
	return ""

func abrir_campo_sul() -> void:
	campo_sul = true
	var s: Dictionary = jogo.mapa.get("sul", {})
	for r in s.get("livre", []):
		jogo.marcar_livre(r[0], r[1], r[2], r[3])
	esconder_instancias(s.get("esconder", []))
	var porteira: Node = jogo.mundo.find_child("PorteiraSulAberta", true, false)
	if porteira:
		porteira.visible = true
	for l in jogo.mapa.lavouras:
		if l.nome == "Lavoura do sul":
			l.bloqueada = false
	var novos: Dictionary = s.get("zonas", {})
	for z in jogo.mapa.zones:
		if novos.has(z.nome):
			var n: Array = novos[z.nome]
			z.nome = n[0]; z.descricao = n[1]; z.no_jogo = n[2]
	jogo.roca.reindexar_mato()

# ---------------------------------------------------------------- bancada
func serrar(n: int) -> String:
	if jogo.contar("lenha") < n:
		return "Falta lenha: tire tocos da lavoura com o machado."
	if not jogo.cabe("tabua"):
		return "A mochila está cheia."
	jogo.gastar("lenha", n)
	jogo.guardar("tabua", n * Itens.TABUAS_POR_LENHA)
	return ""

func melhorar(ferr: String) -> String:
	var nv: int = jogo.nivel_ferr(ferr)
	if nv >= 3 or (nv == 2 and not Itens.MELHORIA_3.has(ferr)):
		return "Já está no máximo."
	var m: Dictionary = Itens.MELHORIA_3[ferr] if nv == 2 else Itens.MELHORIA[ferr]
	var f := falta(m.itens, int(m.pilas))
	if f != "":
		return f + "."
	pagar(m.itens, int(m.pilas))
	jogo.niveis[ferr] = nv + 1
	jogo.hud.atualizar_barra()
	return ""
