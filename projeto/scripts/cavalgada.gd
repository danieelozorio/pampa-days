extends Node
## O cavalo do Juca. Compra-se com o estábulo consertado (caixa de remessa, aba Bichos,
## ou pecuária da Vila). F perto do cavalo monta; F montado desce. Montado, o Juca anda
## VEL vezes mais rápido, pelos mesmos caminhos livres (cerca, água e portas valem igual),
## e o cavalo vai junto na estrada e na Vila. Nas portas o Juca desce sozinho. O cavalo
## deixado para trás volta ao piquete na manhã seguinte. O modelo é o cavalo do estábulo.

const PRECO := 2500
const VEL := 1.8
const ALTURA := .9      # quanto o Juca sobe na sela (m)

var jogo: Node
var meu := false
var montado := false

func iniciar(j: Node) -> void:
	jogo = j

func cavalo() -> Dictionary:
	for a in jogo.animais:
		if a.get("type", "") == "cavalo":
			return a
	return {}

func pode_comprar() -> String:
	if meu:
		return "Você já tem o cavalo."
	if not jogo.obras.feitos.has("estabulo"):
		return "Conserte o estábulo primeiro."
	if jogo.pilas < PRECO:
		return "Faltam %d pilas." % (PRECO - jogo.pilas)
	return ""

func comprar() -> String:
	var erro := pode_comprar()
	if erro != "":
		return erro
	jogo.pilas -= PRECO
	meu = true
	jogo.salvar()
	return "O cavalo é seu! Aperte F perto dele para montar e F de novo para descer."

## F: montado, desce (e entra na porta, se estiver perto de uma); a pé, monta se o cavalo é seu.
## Devolve true se o F foi usado aqui.
func usar() -> bool:
	if montado:
		apear()
		var porta: String = jogo.interiores.porta_perto(jogo.pl.x, jogo.pl.z)
		if porta != "":
			jogo.interiores.entrar(porta)
		return true
	var a := cavalo()
	if a.is_empty() or not a.o.visible:
		return false
	var fx := cos(float(jogo.pl.f)) * .45
	var fz := -sin(float(jogo.pl.f)) * .45
	if Vector2(a.x - jogo.pl.x - fx, a.z - jogo.pl.z - fz).length() > 1.6:
		return false
	if not meu:
		jogo.hud.aviso("Esse cavalo ainda não é seu. Compre na caixa de remessa (%d pilas, com o estábulo consertado)." % PRECO)
		return true
	montar(a)
	return true

func montar(a: Dictionary) -> void:
	if a.has("fora"):
		return   # dormindo dentro do estábulo
	montado = true
	a["montado"] = true
	a["w"] = 1e9
	jogo.hud.aviso("Montado! Mais rápido pelo caminho. F para descer.")

func apear() -> void:
	if not montado:
		return
	montado = false
	var a := cavalo()
	if a.is_empty():
		return
	a.erase("montado")
	a.x = jogo.pl.x - cos(float(jogo.pl.f)) * .9
	a.z = jogo.pl.z + sin(float(jogo.pl.f)) * .9
	if jogo.hit(a.x, a.z):
		a.x = jogo.pl.x
		a.z = jogo.pl.z
	a.tx = a.x; a.tz = a.z
	a.w = 1e9   # espera aqui até a manhã seguinte
	jogo.jogador.position.y = jogo.deck_y(jogo.pl.x, jogo.pl.z)

## Todo quadro, depois de o Juca ser posto: leva o cavalo e sobe o Juca na sela.
func atualizar(_dt: float) -> void:
	if not montado:
		return
	var a := cavalo()
	if a.is_empty():
		montado = false
		return
	var y: float = jogo.deck_y(jogo.pl.x, jogo.pl.z)
	a.x = jogo.pl.x; a.z = jogo.pl.z
	a.tx = a.x; a.tz = a.z
	a.o.position = Vector3(a.x, y, a.z)
	a.o.rotation.y = jogo.jogador.rotation.y
	a.face = a.o.rotation.y
	jogo.jogador.position.y = y + ALTURA
	if a.anim != null:
		var nome := "andar" if jogo.mov.movendo() else "parado"
		if a.anim.current_animation != nome:
			a.anim.play(nome, .25)

## De manhã, o cavalo que ficou na rua volta ao piquete.
func nova_manha() -> void:
	apear()
	var a := cavalo()
	if a.is_empty() or a.has("fora"):
		return
	var b: Array = a.b
	if jogo.lugares.contem(a.x) or Vector2(a.x - (b[0] + b[2]) / 2, a.z - (b[1] + b[3]) / 2).length() > 14.0:
		a.x = (b[0] + b[2]) / 2
		a.z = (b[1] + b[3]) / 2
		a.tx = a.x; a.tz = a.z
	a.w = 1.0

func coletar() -> Dictionary:
	return {"meu": meu}

func restaurar(d: Dictionary) -> void:
	meu = bool(d.get("meu", false))
