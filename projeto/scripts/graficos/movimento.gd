extends Node
## Desfoque de movimento da câmera: sensação de velocidade a cavalo e na corrida, sem sujar quem joga devagar.
##
## A câmera é ortogonal e só acompanha o Juca, então tudo o que está parado no mundo anda na tela com o MESMO
## vetor (mais um termo que cresce do centro para a borda no zoom e na inclinação). O vetor sai exato daqui,
## por conta, sem buffer de velocidade: vale igual no navegador e no Windows. Quem desenha é
## pos_movimento.gdshaderinc, no acabamento de tela cheia.
##
## - Obturador: o rastro é o quanto o chão anda na tela em OBTURADOR segundos (180° de um quadro de 1/60).
##   Vem da velocidade, não do quadro: a 30 ou a 144 quadros por segundo o rastro é o mesmo.
## - Andar (2,8 m/s) não borra; correr (6) borra de leve; a galope (8,4) borra inteiro.
## - O Juca (ou o cavalo com ele) e o chão em volta ficam nítidos: elipse que segue os dois na tela.
## - Corte de câmera (viajar, sala, dormir, atalho de zoom): vetor zerado até a câmera assentar.
## - Câmera parada: depois de ESPERA segundos o efeito larga a tela cheia.
##
## Opção "movimento": 0 desligado, 1 suave, 2 forte (obturador de 360°).

const OBTURADOR := 1.0 / 120.0
const FORCA := [0.0, 1.0, 2.0]
const V_NITIDA := 3.2       # m/s: até aqui (andando, com folga) nada borra
const V_CHEIA := 7.5        # m/s: daqui para cima, o rastro inteiro
const V_CORTE := 24.0       # m/s: mais do que isso não é passeio, é pulo de câmera
const V_ASSENTOU := 9.0     # m/s: depois do pulo, só volta quando a câmera já assentou
const ZOOM_CORTE := 1.6     # 1/s: o zoom das teclas e da roda é um degrau, não um movimento
const LIMITE := .012        # rastro máximo, em larguras de tela (15 px em 1280)
const MACIO := .07          # s: suaviza a entrada, a saída e a virada
const LIGA := .6            # px: rastro no canto da tela que vale a pena desenhar
const DESLIGA := .3
const ESPERA := .35         # s abaixo de DESLIGA até largar a tela cheia
const DT_JOGO := .05        # main._process não anda mais do que isto por quadro

var jogo: Node
var graficos: Node
var nivel := 0
var vetor := Vector2.ZERO    # rastro no centro da tela (uv)
var cresce := Vector2.ZERO   # rastro a mais por unidade de uv a partir do centro (zoom e inclinação)
var usando := false
var _alvo := Vector3.ZERO
var _tam := 0.0
var _seno := 0.0
var _onde := ""
var _tem := false            # já há um quadro anterior para comparar
var _corte := false
var _quieto := 0.0

func iniciar(j: Node, g: Node) -> void:
	jogo = j
	graficos = g
	process_priority = 100   # depois da main: o vetor é o deste quadro, não o do anterior

func aplicar(cfg: Dictionary, _completo: bool) -> void:
	nivel = int(cfg.get("movimento", 0))
	set_process(nivel > 0)
	_tem = false
	vetor = Vector2.ZERO
	cresce = Vector2.ZERO
	_quieto = 0.0
	# ligado, desenha por um instante mesmo parado: o shader compila no menu, não no primeiro galope
	_usar(nivel > 0)
	_mandar(0.0)

## O contrato chama antes de a câmera andar; a conta fica no _process deste nó, que roda depois da main.
func atualizar(_dt: float) -> void:
	pass

func _process(delta: float) -> void:
	if jogo == null or delta <= 0.0:
		return
	var dt := minf(DT_JOGO, delta)
	_medir(dt)
	# rastro em pixels no canto da tela, o pior ponto
	var tela := get_viewport().get_visible_rect().size
	var px := ((vetor.abs() + cresce.abs() * .5) * tela).length()
	if px >= LIGA:
		_quieto = 0.0
		_usar(true)
	elif px < DESLIGA:
		_quieto += delta
		if _quieto > ESPERA:
			_usar(false)
	if usando:
		_mandar(1.0 if px >= DESLIGA else 0.0)

## Velocidade da câmera neste quadro, já no tamanho do rastro.
func _medir(dt: float) -> void:
	var cam: Camera3D = jogo.cam
	var alvo: Vector3 = jogo.alvo
	var tam := cam.size
	var seno := sin(float(jogo.pitch))
	var onde := "%s|%s|%s|%s" % [jogo.interiores.dentro, jogo.lugares.ativo, jogo.dormindo, cam.is_current()]
	var antes := _alvo
	var tam_antes := _tam
	var seno_antes := _seno
	var pulou := not _tem or onde != _onde
	_alvo = alvo
	_tam = tam
	_seno = seno
	_onde = onde
	_tem = true
	var v := (alvo - antes) / dt
	var rapidez := v.length()
	if pulou or rapidez > V_CORTE:
		_corte = true
	elif rapidez < V_ASSENTOU:
		_corte = false
	if _corte or not cam.is_current():
		vetor = Vector2.ZERO
		cresce = Vector2.ZERO
		return
	var abre: float = OBTURADOR * FORCA[nivel]
	var meia := Vector2(jogo._meia_largura(), jogo._meia_altura())
	var b := cam.global_basis
	# a câmera vai para a direita, a imagem vai para a esquerda; na tela o y cresce para baixo
	var quer := Vector2(-v.dot(b.x) / (meia.x * 2.0), v.dot(b.y) / (meia.y * 2.0))
	quer *= abre * smoothstep(V_NITIDA, V_CHEIA, rapidez)
	var razao := tela_razao()
	var comp := Vector2(quer.x, quer.y * razao).length()   # em larguras de tela
	if comp > LIMITE:
		quer *= LIMITE / comp
	var zoom := -log(tam / tam_antes) / dt
	var incl := log(seno / seno_antes) / dt
	if absf(zoom) > ZOOM_CORTE:
		zoom = 0.0
	if absf(incl) > ZOOM_CORTE:
		incl = 0.0
	var quer_c := Vector2(zoom, zoom + incl) * abre
	quer_c = quer_c.clamp(Vector2.ONE * -LIMITE * 2.0, Vector2.ONE * LIMITE * 2.0)
	var k := 1.0 - exp(-dt / MACIO)
	vetor = vetor.lerp(quer, k)
	cresce = cresce.lerp(quer_c, k)

func tela_razao() -> float:
	var s := get_viewport().get_visible_rect().size
	return s.y / maxf(s.x, 1.0)

func _usar(sim: bool) -> void:
	if sim == usando:
		return
	usando = sim
	graficos.usar_tela("movimento", sim)
	if not sim:
		_mandar(0.0)   # outro efeito pode continuar com a tela: o shader só confere um if

func _mandar(forca: float) -> void:
	if nivel == 0 and graficos._pos == null:
		return
	var mat: ShaderMaterial = graficos.tela()
	mat.set_shader_parameter("mov_forca", forca)
	if forca <= 0.0:
		return
	mat.set_shader_parameter("mov_vetor", vetor)
	mat.set_shader_parameter("mov_cresce", cresce)
	# elipse nítida: o Juca de pé, ou o cavalo inteiro com ele em cima
	var montado: bool = jogo.cavalgada.montado
	var tela := get_viewport().get_visible_rect().size
	var meio: Vector3 = jogo.jogador.global_position
	meio.y = jogo.deck_y(jogo.pl.x, jogo.pl.z) + (1.05 if montado else .8)
	var raio := Vector2(1.55, 1.75) if montado else Vector2(.85, 1.15)
	mat.set_shader_parameter("mov_juca", jogo.cam.unproject_position(meio) / tela)
	mat.set_shader_parameter("mov_raio", Vector2(jogo._meia_largura(), jogo._meia_altura()) * 2.0 / raio)
