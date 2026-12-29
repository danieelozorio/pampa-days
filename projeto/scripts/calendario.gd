class_name Calendario
## O calendário do Pampa Days: dias, semanas, estações e anos.
##
## Um ano tem 4 estações de 28 dias (4 semanas), 112 dias ao todo.
## O jogo começa no 1º dia do verão, uma segunda-feira.
## Tudo sai do número do dia (main.gd guarda só "dia"), então o save não muda.
##
## A estação mexe em:
## - quanto dura o dia (o sol nasce cedo e se põe tarde no verão, o contrário no inverno);
## - a chance de chuva e de geada (no Sul não neva: a geada branqueia o campo nas
##   manhãs frias e limpas do inverno, do fim do outono e do começo da primavera);
## - a cor do campo (verde no verão, dourado no outono, palha queimada de geada no
##   inverno, verde novo na primavera);
## - o que dá para plantar: cada cultura tem suas estações (Itens.CULTURAS.estacoes).
##   Quando a estação vira e a cultura não serve mais, a lavoura murcha.

const ESTACOES := ["Verão", "Outono", "Inverno", "Primavera"]
const DIAS_ESTACAO := 28
const DIAS_ANO := DIAS_ESTACAO * 4
const SEMANA := ["Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado", "Domingo"]
const SEMANA_CURTA := ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]

## Chance de amanhecer chovendo, por estação.
const CHUVA := [0.15, 0.20, 0.20, 0.22]
## Chance de geada numa manhã sem chuva, por estação. No outono só na 2ª metade,
## na primavera só na 1ª metade (geada tardia). Depois de um dia de chuva (frente
## fria que passou, céu limpo e frio) a chance sobe GEADA_FRENTE.
const GEADA := [0.0, 0.18, 0.45, 0.15]
const GEADA_FRENTE := 0.25
## Força a partir da qual a geada é "forte": queima milho e abóbora e põe uma
## lâmina de gelo no açude. Água corrente (o arroio) não congela.
const GEADA_FORTE := 0.75
## Culturas que a geada forte queima (perdem o crescimento daquela noite).
const SENSIVEIS_GEADA := ["milho", "abobora", "tomate", "morango", "uva"]

## Sorteia o tempo do dia: "sol" ou "chuva".
static func sortear_tempo(dia: int, r: float) -> String:
	return "chuva" if r < CHUVA[estacao_idx(dia)] else "sol"

## Chance de geada na manhã do dia (0 se não é tempo de geada).
static func chance_geada(dia: int, choveu_ontem: bool) -> float:
	var e := estacao_idx(dia)
	var d := dia_estacao(dia)
	if (e == 1 and d < 15) or (e == 3 and d > 14) or GEADA[e] <= 0.0:
		return 0.0
	return minf(0.9, GEADA[e] + (GEADA_FRENTE if choveu_ontem else 0.0))

## Sorteia a geada da manhã: 0 sem geada; senão a força, de 0,45 a 1.
static func sortear_geada(dia: int, choveu_hoje: bool, choveu_ontem: bool, r: float, r_forca: float) -> float:
	if choveu_hoje or r >= chance_geada(dia, choveu_ontem):
		return 0.0
	return 0.45 + 0.55 * r_forca

## Orvalho: a grama amanhece molhada em manhã sem geada nem chuva; seca até umas 4 horas depois do sol nascer.
static func orvalho_na_hora(dia: int, geada_forca: float, chovendo: bool, hora: float) -> float:
	if geada_forca > 0.0 or chovendo:
		return 0.0
	var nasce := nascer_por(dia).x
	return smoothstep(nasce - 1.0, nasce, hora) * (1.0 - smoothstep(nasce + 0.8, nasce + 4.0, hora))

## Quanto da geada ainda está no chão nesta hora: inteira até meia hora depois do
## sol nascer, some até umas 3 horas e meia depois.
static func geada_na_hora(dia: int, forca: float, hora: float) -> float:
	if forca <= 0.0:
		return 0.0
	var nasce := nascer_por(dia).x
	return forca * (1.0 - smoothstep(nasce + 0.5, nasce + 3.5, hora))

## Cores do campo por estação: grama quente, grama, grama fechada, mato da lavoura,
## capim alto (multiplica a textura) e chão de fora do sítio.
## O verão é a paleta original do conceito.
const CAMPO := [
	["A3B968", "78954A", "55703A", "6E7A2C", "ffffff", "4d621c"],   # verão: paleta nova (pastagem, campo, mata clara)
	["B5A847", "94913A", "6F7530", "7E7634", "f4e2a8", "5f6420"],   # outono: dourado
	["B7A66C", "9A9160", "76784A", "807456", "e2d6a8", "5d5a34"],   # inverno: campo queimado da geada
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
