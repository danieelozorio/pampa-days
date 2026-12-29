extends Node
## Profundidade de campo: o que está em foco fica nítido e o resto amacia como numa lente.
##
## MÉTODO. Um só, na tela (pos_foco.gdshaderinc), igual no navegador e no Windows. O nativo do motor só existe no
## Forward+ e, comparado na mesma conversa, abriu hexágonos pretos nos telhados (pontos inválidos de brilho que ele
## espalha) e borrou a placa e o topo do poste ao lado de quem falava. Com a câmera ortogonal a altura na tela já É a
## distância do chão, então o círculo de confusão sai certo em metros sem o mapa de profundidade.
## LENTE. raio (m) = LENTE / f * distância ao plano em foco (m), com teto em alturas de tela. Cada situação tem o
## seu número f (menor = mais raso) e a folga nítida em volta de quem está em foco:
##   jogando              quase nada: só amacia as beiras de cima e de baixo; dentro de casa e na mina, nada
##   conversa e loja      raso; o Juca e a pessoa nítidos dos pés ao chapéu
##   cena da história     o mais raso, com o foco em quem está perto do ponto da câmera; em paisagem, foco largo
##   trabalhando          lavoura, ferramenta na mão em uso, pesca, decorar e montado: desligado
## Quem está de pé sai do plano do chão: a folga para cima vale a altura da pessoa (ALTURA), senão a cabeça borrava.
## Tudo muda em ~0,5 s. Janela aberta (mochila, menus) não mexe no foco. A interface fica numa camada por cima.
## Com a opção desligada, ou sem nada para desfocar, a tela cheia nem é desenhada.

const LENTE := .095
const ALTURA := 2.1            # metros: pessoa de chapéu, com sobra
const RAPIDEZ := 10.0          # 1/s, em dois tempos (arranca e chega macio): 95% do caminho em meio segundo
const SEGUE := 6.0             # 1/s: o plano em foco indo atrás de quem anda
const PERTO := 4.5             # metros do ponto da câmera em que uma pessoa conta como assunto da cena
const CORTE := 12.0            # metros: mais que isso é corte de câmera ou viagem, o foco pula junto
const DEPOIS_DO_TRABALHO := 2.5   # segundos sem desfoque depois da última ação
## nome: [número f, raio máximo (alturas de tela), folga nítida acima e abaixo (metades de tela), realce das luzes]
const LENTES := {
	"jogando": [5.6, .0028, .55, 1.0],
	"conversa": [2.2, .0100, .03, 4.0],
	"cena": [2.2, .0120, .03, 5.0],
	"paisagem": [4.0, .0060, .40, 3.0],
}

var jogo: Node
var graficos: Node
var nivel := 0
var situacao := ""
var _lente := Vector4(0, 0, .55, 0)   # de agora: LENTE / f, raio máximo, folga, realce das luzes
var _meio := Vector4(0, 0, .55, 0)    # primeiro tempo da transição
var _pes := Vector3.ZERO       # chão de quem está em foco mais perto da câmera
var _fundo := Vector3.ZERO     # chão de quem está em foco mais longe (a faixa sobe ALTURA a partir daqui)
var _descanso := 0.0
var _novo := true
var _usa := false

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	nivel = int(cfg.get("foco", 0))
	if nivel == 0:
		_lente = Vector4(0, 0, .55, 0)
		_meio = _lente
		_novo = true
		situacao = ""
		_ligar(false)

func atualizar(dt: float) -> void:
	if nivel == 0:
		return
	dt = minf(dt, .1)
	_descanso = maxf(0.0, _descanso - dt)
	var s := _situacao()
	if s != "":
		situacao = s
	var alvos := _em_foco()
	var l: Array = LENTES.get(situacao, [16.0, 0.0, .55, 0.0])
	var suave := nivel == 1
	if _novo or alvos[0].distance_to(_pes) > CORTE:
		_pes = alvos[0]
		_fundo = alvos[1]
		_novo = false
	var q := 1.0 - exp(-dt * SEGUE)
	_pes = _pes.lerp(alvos[0], q)
	_fundo = _fundo.lerp(alvos[1], q)
	var alvo := Vector4(LENTE / (float(l[0]) * (1.6 if suave else 1.0)), float(l[1]) * (.6 if suave else 1.0),
		l[2], float(l[3]) * (1.0 + 3.0 * jogo.sol.noite))
	q = 1.0 - exp(-dt * RAPIDEZ)
	_meio = _meio.lerp(alvo, q)
	_lente = _lente.lerp(_meio, q)
	# menos de meio ponto de tela não se vê: não desenha a tela cheia
	var ligado: bool = _lente.y * get_viewport().get_visible_rect().size.y > .45
	_ligar(ligado)
	if ligado:
		_mandar()

func _ligar(usa: bool) -> void:
	if usa != _usa:
		_usa = usa
		graficos.usar_tela("foco", usa)

## Em que situação o jogo está; "" = janela aberta, fica como estava.
func _situacao() -> String:
	if jogo.cena.ativa:
		return "cena" if not _gente_da_cena().is_empty() else "paisagem"
	if jogo.hud.mapa_aberto:
		return "trabalhando"
	if jogo.hud.painel_aberto:
		return "conversa" if jogo.hud.painel_com_pessoa else ""
	if jogo.acao_t > 0.0 or jogo.cursor.visible:
		_descanso = DEPOIS_DO_TRABALHO
	if _descanso > 0.0 or jogo.decoracao.ativo or jogo.cavalgada.montado \
			or jogo.interiores.dentro != "" or jogo.sol.subterraneo:
		return "trabalhando"
	return "jogando"

## O chão do assunto mais perto e do mais longe da câmera.
func _em_foco() -> Array:
	var l: Array = []
	if jogo.cena.ativa:
		l = _gente_da_cena()
		if l.is_empty():
			l = [_chao(jogo.cena.foco.x, jogo.cena.foco.y)]
	else:
		l = [jogo.jogador.position]
		if situacao == "conversa":
			var p: Vector2 = jogo._pessoa_perto()
			if p != Vector2.INF:
				l.append(_chao(p.x, p.y))
	var cima: Vector3 = jogo.cam.global_basis.y
	var pes: Vector3 = l[0]
	var fundo: Vector3 = l[0]
	for p: Vector3 in l:
		if p.dot(cima) < pes.dot(cima):
			pes = p
		if p.dot(cima) > fundo.dot(cima):
			fundo = p
	return [pes, fundo]

func _chao(x: float, z: float) -> Vector3:
	return Vector3(x, jogo.jogador.position.y, z)

## Quem aparece perto do ponto da câmera da cena: o Juca, a Dona Cida, moradores e as visitas.
func _gente_da_cena() -> Array:
	var r: Array = []
	var c: Vector2 = jogo.cena.foco
	var nos: Array = [jogo.jogador]
	nos.append_array(jogo.cena._visita_nos)
	for n in jogo.npcs:
		if n.kind == "mae":
			nos.append(n.o)
	for o in nos:
		if is_instance_valid(o) and (o as Node3D).visible:
			var p: Vector3 = (o as Node3D).position
			if Vector2(p.x, p.z).distance_to(c) < PERTO:
				r.append(p)
	return r

## Do mundo para a tela: tudo em alturas de tela, 0 em cima.
func _mandar() -> void:
	var cam: Camera3D = jogo.cam
	var cima := cam.global_basis.y
	var meia: float = jogo._meia_altura()
	var baixo := .5 - cima.dot(_pes - cam.position) / (2.0 * meia)
	var alto := .5 - (cima.dot(_fundo - cam.position) + ALTURA * cima.y) / (2.0 * meia)
	var m: ShaderMaterial = graficos.tela()
	m.set_shader_parameter("foco_faixa", Vector2(alto - _lente.z * .5, baixo + _lente.z * .5 + .02))
	m.set_shader_parameter("foco_subida", _lente.x / tan(jogo.pitch))
	m.set_shader_parameter("foco_raio", _lente.y)
	m.set_shader_parameter("foco_luzes", _lente.w)
