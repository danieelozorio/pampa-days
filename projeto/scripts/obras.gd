extends Node3D
## Consertar o sítio aos poucos: a ponte e as construções, e a bancada do pai
## (serrar lenha em tábuas). melhorar() fica pronto para o ferreiro da cidade.
## Construção consertada troca o modelo largado pelo *_ok.glb (blender/scripts/sitio.py).

const BANCADA_GLB := "res://assets/modelos/conserto/bancada.glb"
## Bancada encostada na parede oeste da casa, de frente para o sul.
const BANCADA := Vector3(20.9, 0, 8.45)
const ZONA_BANCADA := {"nome": "Bancada do pai", "ret": [19.7, 7.9, 3.0, 1.2],
	"descricao": "A bancada de trabalho do pai, encostada na casa. Ainda tem a serra, o martelo e o rebolo de afiar.",
	"no_jogo": "Serrar lenha em tábuas"}

var jogo: Node
var feitos := {}   # id do conserto -> true

func iniciar(j: Node) -> void:
	jogo = j
	_montar_bancada()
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
	if velho.has_meta("predio"):
		novo.set_meta("predio", velho.get_meta("predio"))
		jogo.registrar_predio(novo)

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
	if jogo.nivel_ferr(ferr) >= 2:
		return "Já é de aço."
	var m: Dictionary = Itens.MELHORIA[ferr]
	var f := falta(m.itens, int(m.pilas))
	if f != "":
		return f + "."
	pagar(m.itens, int(m.pilas))
	jogo.niveis[ferr] = 2
	jogo.hud.atualizar_barra()
	return ""
