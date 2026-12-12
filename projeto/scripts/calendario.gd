class_name Calendario
## O calendário do Pampa Days: dias, semanas, estações e anos.
##
## Um ano tem 4 estações de 28 dias (4 semanas), 112 dias ao todo.
## O jogo começa no 1º dia do verão, uma segunda-feira.
## Tudo sai do número do dia (main.gd guarda só "dia"), então o save não muda.
##
## A estação mexe em:
## - quanto dura o dia (o sol nasce cedo e se põe tarde no verão, o contrário no inverno);
## - a chance de chuva e de neve (só no inverno: neve cobre o campo e o arroio congela);
## - a cor do campo (verde no verão, dourado no outono, palha queimada de geada no
##   inverno, verde novo na primavera);
## - o que dá para plantar: cada cultura tem suas estações (Itens.CULTURAS.estacoes).
##   Quando a estação vira e a cultura não serve mais, a lavoura murcha.

const ESTACOES := ["Verão", "Outono", "Inverno", "Primavera"]
const DIAS_ESTACAO := 28
const DIAS_ANO := DIAS_ESTACAO * 4
const SEMANA := ["Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado", "Domingo"]
const SEMANA_CURTA := ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]

## Chance de amanhecer chovendo e nevando, por estação (neve só no inverno).
const CHUVA := [0.15, 0.20, 0.20, 0.22]
const NEVE := [0.0, 0.0, 0.22, 0.0]
## Quanto a neve no chão derrete por dia sem nevar (1 = tudo branco). Chuva derrete tudo.
const DERRETE := 0.34
## No inverno, o arroio fica congelado nestes dias (e em qualquer dia com neve no chão).
const GELO_DE := 8
const GELO_ATE := 21

## Sorteia o tempo do dia: "sol", "chuva" ou "neve".
static func sortear_tempo(dia: int, r: float) -> String:
	var e := estacao_idx(dia)
	if r < NEVE[e]:
		return "neve"
	if r < NEVE[e] + CHUVA[e]:
		return "chuva"
	return "sol"

## O arroio congela no meio do inverno e quando há neve no chão.
static func congelado(dia: int, neve_chao: float) -> bool:
	if estacao_idx(dia) != 2:
		return false
	var d := dia_estacao(dia)
	return neve_chao > 0.0 or (d >= GELO_DE and d <= GELO_ATE)

## Cores do campo por estação: grama quente, grama, grama fechada, mato da lavoura,
## capim alto (multiplica a textura) e chão de fora do sítio.
## O verão é a paleta original do conceito.
const CAMPO := [
	["96AF3E", "7F9831", "637B2C", "6E7A2C", "ffffff", "4d621c"],   # verão
	["B5A847", "94913A", "6F7530", "7E7634", "f4e2a8", "5f6420"],   # outono: dourado
	["B7A66C", "9A9160", "76784A", "807456", "e2d6a8", "5d5a34"],   # inverno: campo queimado de geada
	["8FC24A", "77AA36", "5A8A2E", "6A8A30", "e4ffd0", "4f6e1e"],   # primavera: verde novo
]

static func estacao_idx(dia: int) -> int:
	return int((dia - 1) / DIAS_ESTACAO) % 4

static func estacao(dia: int) -> String:
	return ESTACOES[estacao_idx(dia)]

## Dia dentro da estação, de 1 a 28.
static func dia_estacao(dia: int) -> int:
	return (dia - 1) % DIAS_ESTACAO + 1

static func ano(dia: int) -> int:
	return int((dia - 1) / DIAS_ANO) + 1

static func semana(dia: int) -> String:
	return SEMANA[(dia - 1) % 7]

static func semana_curta(dia: int) -> String:
	return SEMANA_CURTA[(dia - 1) % 7]

## Quantos dias faltam (contando hoje) até a estação virar.
static func dias_restantes(dia: int) -> int:
	return DIAS_ESTACAO - dia_estacao(dia) + 1

## Nome da próxima estação.
static func proxima(dia: int) -> String:
	return ESTACOES[(estacao_idx(dia) + 1) % 4]

## "Verão, dia 3 do ano 1" para o resumo da manhã e o calendário.
## Estação com artigo: com("no", "Primavera") = "na primavera"; com("do", "Verão") = "do verão".
## Aceita "o", "no", "do" e "para o".
static func com(prep: String, nome: String) -> String:
	var n := nome.to_lower()
	if n != "primavera":
		return prep + " " + n
	return {"o": "a", "no": "na", "do": "da", "para o": "para a"}.get(prep, prep) + " " + n

static func titulo(dia: int) -> String:
	return "%s, dia %d" % [estacao(dia), dia_estacao(dia)]

## Hora do nascer e do pôr do sol, mudando aos poucos ao longo do ano.
## O dia mais longo é o 1º do verão (5h30 às 20h), o mais curto o 1º do inverno (7h05 às 17h40).
static func nascer_por(dia: int) -> Vector2:
	var t := float((dia - 1) % DIAS_ANO) / float(DIAS_ANO)
	var c := cos(t * TAU)
	return Vector2(6.3 - 0.8 * c, 18.8 + 1.15 * c)

# ---------------------------------------------------------------- culturas
static func cultura_serve(cultura: String, est: int) -> bool:
	return est in Itens.CULTURAS[cultura].estacoes

## "primavera e verão"
static func estacoes_da(cultura: String) -> String:
	var est: Array = Itens.CULTURAS[cultura].estacoes
	if est.size() == 4:
		return "o ano todo"
	var nomes: Array = []
	for e in est:
		nomes.append(ESTACOES[e].to_lower())
	return Itens.juntar(nomes)

## Motivo para não plantar esta cultura hoje (vazio se pode).
static func erro_plantar(cultura: String, dia: int) -> String:
	if cultura_serve(cultura, estacao_idx(dia)):
		return ""
	var c: Dictionary = Itens.CULTURAS[cultura]
	return "%s não pega %s. Plante em: %s." % [c.nome, com("no", estacao(dia)), estacoes_da(cultura)]

## Aviso ao plantar: a cultura não vai ficar pronta antes da estação virar e matar a lavoura.
static func aviso_tarde(cultura: String, dia: int) -> String:
	var c: Dictionary = Itens.CULTURAS[cultura]
	var prox := (estacao_idx(dia) + 1) % 4
	if cultura_serve(cultura, prox):
		return ""
	var restam := dias_restantes(dia) - 1   # dias de crescer até a virada (cresce de noite)
	if int(c.dias) <= restam:
		return ""
	var n := restam + 1
	return "Cuidado: %s %s e %s leva %d dias. Vai murchar antes de ficar pronta." % [
		"falta 1 dia" if n == 1 else "faltam %d dias" % n, com("para o", proxima(dia)), c.nome.to_lower(), int(c.dias)]
