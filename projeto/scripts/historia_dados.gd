class_name HistoriaDados
## Textos e cenas da história (roteiro em projeto/HISTORIA.md). Só dados: o motor é scripts/historia.gd.
##
## CENAS: uma lista de {id, quando, onde, no, ...}.
##   quando: "chegar" (1ª chegada num lugar: onde = id do lugar), "manha" (depois do resumo da manhã),
##           "falar" (F numa pessoa: onde = nome dela), "mae" (F na avó, no sítio), "loja" (F no balcão: onde = id da loja).
##   dia_min / dia_max: janela de dias (0 = sem limite).
##   requer: {fato: valor} que precisa estar valendo (true = qualquer valor); nao: fatos que não podem existir.
##   depois: {cena: dias}: só depois de a cena passar e dos dias contados.
##   Cada cena passa uma vez e fica em "vistas" (no save).
## NOS: uma fala {quem (retrato, "" = narração), nome, texto, opcoes: [{t, vai, faz}], vai, faz}.
##   faz: {fato: {...}, pilas: n, item: [id, n], aviso: "texto", acao: "pingo_parte" | "mae_parte" | ...}.

const CENAS := [
	# ------------------------------------------------ abertura do jogo novo (main._abertura_do_jogo)
	{"id": "abertura_jogo", "quando": "inicio", "enc": "abertura_jogo"},
	# ------------------------------------------------ a avó, no sítio
	{"id": "mae_horta", "quando": "mae", "no": "horta1"},
	{"id": "mae_pingo", "quando": "mae", "no": "pingo1", "depois": {"mae_horta": 2}},
	{"id": "mae_pai", "quando": "mae", "no": "pai1", "depois": {"mae_pingo": 8}},
	# ------------------------------------------------ chegar nos lugares
	{"id": "passeio_lagoa", "quando": "chegar", "onde": "lagoa", "enc": "passeio_cena", "requer": {"passeio": "levar"}, "hora": [16, 20]},
	{"id": "vila_chegada", "quando": "chegar", "onde": "vila", "no": "vila1"},
	{"id": "ctg_chegada", "quando": "chegar", "onde": "ctg", "no": "ctg1"},
	{"id": "mata_chegada", "quando": "chegar", "onde": "mata", "no": "mata1"},
	{"id": "lagoa_chegada", "quando": "chegar", "onde": "lagoa", "no": "lagoa1"},
	{"id": "missoes_chegada", "quando": "chegar", "onde": "missoes", "no": "missoes1"},
	# ------------------------------------------------ conversas que mudam com o tempo e as escolhas
	{"id": "valdomiro_visita", "quando": "manha", "enc": "valdomiro_visita", "dia_min": 8, "obra": "estabulo"},
	{"id": "valdomiro_cavalo", "quando": "falar", "onde": "Patrão Valdomiro", "no": "cavalo1", "requer": {"cavalo_oferta": "recusou"}},
	{"id": "valdomiro_cerca", "quando": "falar", "onde": "Patrão Valdomiro", "no": "cerca1", "dia_min": 30},
	{"id": "anita_xote", "quando": "falar", "onde": "Anita", "no": "anita1", "depois": {"ctg_chegada": 0}},
	{"id": "jandira_pinguela", "quando": "falar", "onde": "Jandira", "no": "jandira1", "depois": {"mata_chegada": 0}},
	{"id": "ligia_caco", "quando": "falar", "onde": "Arqueóloga Lígia", "no": "ligia1", "depois": {"missoes_chegada": 0}},
	{"id": "marlene_festa", "quando": "falar", "onde": "Professora Marlene", "no": "junina1", "dia_min": 60},
	{"id": "lauro_rosa", "quando": "falar", "onde": "Seu Lauro Filho", "no": "rosa1", "dia_min": 113, "depois": {"lagoa_chegada": 0}},
	{"id": "zeca_truco", "quando": "falar", "onde": "Vô Zeca", "no": "truco1", "dia_min": 20},
	{"id": "onofre_truco", "quando": "falar", "onde": "Vô Onofre", "no": "truco2", "depois": {"zeca_truco": 0}},
	{"id": "ataliba_perdoou", "quando": "loja", "onde": "armazem", "no": "ataliba_p", "requer": {"divida": "perdoou"}, "depois": {"vila_chegada": 6}},
	{"id": "ataliba_cobrou", "quando": "loja", "onde": "armazem", "no": "ataliba_c", "requer": {"divida": "cobrou"}, "depois": {"vila_chegada": 6}},
	{"id": "valdomiro_festa", "quando": "falar", "onde": "Patrão Valdomiro", "no": "valdo_festa", "requer": {"cerca": true}, "depois": {"valdomiro_cerca": 10}},
	{"id": "helena_pai", "quando": "falar", "onde": "Dra. Helena", "no": "helena1", "depois": {"vila_chegada": 3}},
	{"id": "lucia_cha", "quando": "loja", "onde": "farmacia", "no": "lucia1", "depois": {"vila_chegada": 2}},
	{"id": "isadora_chega", "quando": "falar", "onde": "Delegado Peixoto", "no": "isadora1", "dia_min": 113},
	# ------------------------------------------------ o fim do ano 1 e o ano 2
	{"id": "pingo_cansado", "quando": "manha", "no": "pingo_cansado", "dia_min": 100, "dia_max": 112},
	{"id": "pingo_adeus", "quando": "manha", "enc": "pingo_adeus", "dia_min": 113},
	{"id": "pingo_vila", "quando": "manha", "no": "pingo_vila", "depois": {"pingo_adeus": 10}},
	{"id": "mae_cansada", "quando": "manha", "no": "mae_cansada", "depois": {"pingo_adeus": 28}},
	{"id": "mae_adeus", "quando": "manha", "enc": "mae_adeus", "depois": {"mae_cansada": 8}, "enquanto": {"passeio": "levar"}, "prazo": 20},
	{"id": "funeral", "quando": "manha", "no": "funeral", "depois": {"mae_adeus": 1}},
	{"id": "luto_vila", "quando": "manha", "no": "luto_vila", "depois": {"funeral": 5}},
]

const MAE_FALAS_ANO1 := [
	"A couve pegou bonito. Teu avô dizia que ela gosta de conversa, então eu converso.",
	"Toma um mate comigo, meu neto. A roça espera cinco minutinhos.",
	"Hoje acordei pensando no teu avô. É que o sol saiu igualzinho àquele dia da ponte.",
	"Tu tá com a cara cansada. Come alguma coisa antes de voltar pra lida.",
	"Esse sítio tinha silêncio demais. Agora tem barulho de enxada, e eu gosto.",
]
const MAE_FALAS_ANO2 := [
	"O Pingo foi embora, mas o pastor já aprendeu o jeito dele de deitar na porteira. Cachorro passa o cargo, sabia?",
	"Tá bonito o sítio. Tu nem sabe o quanto me faz bem olhar pela janela.",
	"Não te preocupa comigo. Eu só tô cansada de um jeito bom.",
]

const NOS := {
	# ---------------------------------------------------------------- a avó
	"horta1": {"quem": "", "nome": "Dona Cida", "texto": "Meu neto, a casa tá de pé, mas olha a minha horta... O teu avô plantava couve ali até o último inverno. Eu cuido do que dá, só que as costas já não me obedecem como antes.\n\nTu me ajudas a cuidar dela?",
		"opcoes": [
			{"t": "Eu ajudo, vó", "vai": "horta_sim", "faz": {"fato": {"horta": "ajudou"}}},
			{"t": "A horta é tua. Eu cuido da roça.", "vai": "horta_nao", "faz": {"fato": {"horta": "sozinha"}}}]},
	"horta_sim": {"quem": "", "nome": "Dona Cida", "texto": "Então começa por essa fileira, que a terra tá macia. (sorri) Teu avô dizia que couve não é pra quem tem pressa, é pra quem volta no outro dia. Tu puxou a ele.", "faz": {"aviso": "A avó ficou contente: a horta agora é das duas mãos."}},
	"horta_nao": {"quem": "", "nome": "Dona Cida", "texto": "Pois que seja assim: cada um com o seu pedaço de chão. Mas se mudar de ideia, a enxada pequena tá encostada ali na parede.", "faz": {"aviso": "A avó segue sozinha na horta."}},
	"pingo1": {"quem": "", "nome": "Dona Cida", "texto": "Tu reparou que o Pingo olha pra porteira de tarde? Ele esperou teu avô ali uma semana inteira depois que ele se foi, e só entrou quando eu fui buscar.\n\nEle é velho, Juca. Cuida dele enquanto dá. E aproveita o filhote, que cachorro novo é cachorro que fica."},
	"pai1": {"quem": "", "nome": "Dona Cida", "texto": "O Olavo me pediu em casamento no meio da ponte que ele mesmo tinha levantado, de botas sujas de barro. Eu disse que sim só pra ele descer de lá antes que a tábua cedesse.\n\n(ri baixinho) Cedeu mesmo, no mês seguinte. Foi quando ele aprendeu a ouvir a minha opinião."},
	# ---------------------------------------------------------------- chegadas
	"vila1": {"quem": "bolicheiro", "nome": "Seu Ataliba", "texto": "Buenas! Tu só pode ser o Juca. A cara do Olavo, só que com menos barba. Teu avô passava aqui toda sexta, comprava erva e fiado de conversa.", "vai": "vila2"},
	"vila2": {"quem": "bolicheiro", "nome": "Seu Ataliba", "texto": "Eu te devo uma coisa, guri. Há uns anos o teu avô me emprestou 400 pilas pro telhado do bolicho e nunca deu tempo de acertar. Anotei no caderno e ele nunca quis olhar.\n\nSe tu quiser, eu pago hoje. Se não, o caderno fica aqui.",
		"opcoes": [
			{"t": "Fica com o dinheiro, seu Ataliba", "vai": "vila_perdoou", "faz": {"fato": {"divida": "perdoou"}}},
			{"t": "Pode acertar, o sítio precisa", "vai": "vila_cobrou", "faz": {"fato": {"divida": "cobrou"}, "pilas": 400}}]},
	"vila_perdoou": {"quem": "bolicheiro", "nome": "Seu Ataliba", "texto": "(tira o chapéu) O Olavo ia gostar de ver isso. Pode contar comigo pro que precisar, tá me ouvindo? Pro que precisar.", "faz": {"aviso": "O Ataliba virou amigo do Juca."}},
	"vila_cobrou": {"quem": "bolicheiro", "nome": "Seu Ataliba", "texto": "Justo, justo. Conta aqui: quatrocentos. Teu avô tinha razão: tu és prático. (conta as notas devagar) Foi um prazer.", "faz": {"aviso": "+400 pilas. O Ataliba foi educado, mas ficou mais formal."}},
	"ctg1": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "Buenas! A porteira do CTG está sempre aberta pro neto do Olavo. Aqui ele laçou o primeiro boi e dançou o primeiro xote com a tua avó.\n\nSábado tem baile. Vem pilchado, que a prenda Anita tá desafiando todo mundo.", "faz": {"aviso": "Baile no CTG todo sábado, das 19h às 2h."}},
	"mata1": {"quem": "erveira", "nome": "Dona Iara", "texto": "Essa cuia que tu carregas era da tua avó, eu conheço o desenho. Ela vinha aqui buscar erva quando eu ainda era moça e ficava prosa até o escurecer.\n\nQuem é neto dela é filho da mata também. Pega o que precisar, mas com respeito."},
	"lagoa1": {"quem": "pescador", "nome": "Seu Lauro Filho", "texto": "O pai disse que tu ias aparecer. Ele e o teu avô pescavam no arroio do teu sítio e inventavam peixe maior do que o que pegavam.\n\nTua vara tá boa? Aqui na lagoa, de tardinha, a tainha entra na ponta do trapiche.", "vai": "lagoa2"},
	"lagoa2": {"quem": "vovo", "nome": "Vô Onofre", "texto": "Tua avó gostava do pôr do sol daquele banco. Vinha de carreta com o Olavo e não falava nada, só olhava o céu ficar cor de fogo. Quando tu puderes, traz ela de novo. Faz bem pra quem tem saudade."},
	"missoes1": {"quem": "guarda", "nome": "Seu Aparício", "texto": "Quarenta anos cuidando destas pedras e só um casal já dormiu aqui dentro com a minha licença: o Olavo e a Cida, depois do casamento. Disseram que era a lua de mel mais barata do Rio Grande.\n\n(sorri) Eu fingi que não vi. Eles fingiram que não sabiam."},
	# ---------------------------------------------------------------- conversas
	"cavalo1": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "Ouvi dizer que tu consertaste o estábulo do teu avô. Baia vazia é tristeza, Juca. Tenho uns cavalos mansos aqui no CTG que precisam de quem cuide. Leva um, sem pagar nada: é só tratar bem. Qual tu queres?",
		"opcoes": [
			{"t": "O baio, claro e manso", "vai": "cavalo_baio"},
			{"t": "O alazão, de pelo ruivo", "vai": "cavalo_alazao"},
			{"t": "O tordilho, cinzento", "vai": "cavalo_tordilho"},
			{"t": "O preto, de crina escura", "vai": "cavalo_preto"}]},
	"cavalo_baio": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "O baio! Manso que nem criança. Já mandei levar pro teu piquete. Aperta F perto dele pra montar.", "faz": {"acao": "cavalo_baio", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O baio foi para o piquete. F perto dele para montar."}},
	"cavalo_alazao": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "O alazão! Esse tem fogo no sangue. Já mandei levar pro teu piquete. Aperta F perto dele pra montar.", "faz": {"acao": "cavalo_alazao", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O alazão foi para o piquete. F perto dele para montar."}},
	"cavalo_tordilho": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "O tordilho! Cavalo de gaúcho velho, firme na lida. Já mandei levar pro teu piquete. Aperta F perto dele pra montar.", "faz": {"acao": "cavalo_tordilho", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O tordilho foi para o piquete. F perto dele para montar."}},
	"cavalo_preto": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "O preto! Um capricho de cavalo. Já mandei levar pro teu piquete. Aperta F perto dele pra montar.", "faz": {"acao": "cavalo_preto", "fato": {"cavalo_oferta": "aceitou"}, "aviso": "O preto foi para o piquete. F perto dele para montar."}},
	"cerca1": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "Estou numa questão, Juca. O pecuarista da Vila levantou uma cerca dois metros pra dentro da divisa do CTG. Dois metros! Tu que és de fora da briga, o que achas?",
		"opcoes": [
			{"t": "A cerca tem que voltar pro lugar", "vai": "cerca_v", "faz": {"fato": {"cerca": "valdomiro"}}},
			{"t": "Vai falar com ele antes de brigar", "vai": "cerca_c", "faz": {"fato": {"cerca": "conversar"}}},
			{"t": "Divide a diferença: um metro pra cada", "vai": "cerca_d", "faz": {"fato": {"cerca": "dividir"}}}]},
	"cerca_v": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "É o que eu penso! Vou mandar o Laurindo medir. Tu tens senso de tradição, guri.", "faz": {"aviso": "O Valdomiro agradece o apoio."}},
	"cerca_c": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "Hum. Conversar... É mais difícil que laçar, mas o teu avô dizia a mesma coisa. Vou tentar.", "faz": {"aviso": "O Valdomiro vai tentar conversar."}},
	"cerca_d": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "Metade de cada lado. (ri) Salomão ia gostar. Tá feito: levo a proposta e brindo com o pecuarista no sábado.", "faz": {"aviso": "A disputa da cerca vai acabar em paz."}},
	"valdo_festa": {"quem": "patrao", "nome": "Patrão Valdomiro", "texto": "Tu me ajudaste com aquela cerca e eu não esqueci. Aqui, uma lembrança do CTG pro dono do sítio.", "faz": {"pilas": 150, "aviso": "O Valdomiro retribuiu: +150 pilas."}},
	"anita1": {"quem": "prenda_azul", "nome": "Anita", "texto": "Então tu é o Juca! Dizem que tens pé de arado: duas pisadas e já derruba a dama. Aposto que não aguenta um xote inteiro.\n\nSábado, no baile, eu te ensino. E o Laurindo que não se meta, tá com os olhos na Marisa e nem dança.", "faz": {"aviso": "A Anita te desafiou para o baile de sábado."}},
	"jandira1": {"quem": "guia", "nome": "Jandira", "texto": "Do outro lado da pinguela tem pinhão que ninguém junta. A tia Iara quer que eu fique com a erva pra sempre, mas eu queria ver o mar um dia. Tu já viste o mar, Juca?"},
	"ligia1": {"quem": "professora", "nome": "Arqueóloga Lígia", "texto": "Cuidado onde pisa! Achei este caco de cerâmica hoje cedo, pintado à mão. A Tainá acha que devia ficar enterrado; eu acho que devia ir pro museu. Tu que és de fora, desempata?"},
	"junina1": {"quem": "professora", "nome": "Professora Marlene", "texto": "Estamos organizando a festa junina da escola e o Padre Anselmo também quer fazer a dele. Dois arraiais no mesmo domingo! Tu podes ajudar um dos dois, Juca?",
		"opcoes": [
			{"t": "Ajudo a escola", "vai": "junina_e", "faz": {"fato": {"junina": "escola"}}},
			{"t": "Ajudo a igreja", "vai": "junina_i", "faz": {"fato": {"junina": "igreja"}}}]},
	"junina_e": {"quem": "professora", "nome": "Professora Marlene", "texto": "Obrigada! As crianças vão fazer bandeirinha até de noite. O Padre vai entender, ele sempre entende.", "faz": {"aviso": "A festa da escola vai ter o dobro de barraquinhas."}},
	"junina_i": {"quem": "professora", "nome": "Professora Marlene", "texto": "Tudo bem, Juca. As crianças vão cantar na igreja, então. O importante é que a festa aconteça.", "faz": {"aviso": "A festa da igreja vai ter o coro das crianças."}},
	"rosa1": {"quem": "pescador", "nome": "Seu Lauro Filho", "texto": "Tem uma luz no alto do farol que eu vejo todas as noites e nunca disse a ninguém que acendo o barco só pra passar por baixo. Tu achas que a Rosa percebe?",
		"opcoes": [
			{"t": "Percebe, e faz tempo. Fala com ela.", "vai": "rosa_s", "faz": {"fato": {"rosa": "ajudou"}}},
			{"t": "Isso é entre vocês dois", "vai": "rosa_n", "faz": {"fato": {"rosa": "calados"}}}]},
	"rosa_s": {"quem": "pescador", "nome": "Seu Lauro Filho", "texto": "Tu tens razão, bah. Vou levar uma tainha pra ela. Se der errado, a culpa é tua! (ri, nervoso)", "faz": {"aviso": "O Lauro Filho vai falar com a Rosa."}},
	"rosa_n": {"quem": "pescador", "nome": "Seu Lauro Filho", "texto": "É... talvez seja melhor assim. A lagoa sabe esperar.", "faz": {"aviso": "O Lauro Filho segue calado."}},
	"truco1": {"quem": "vovo", "nome": "Vô Zeca", "texto": "Leva este bilhete pro Onofre, na lagoa? Jogo truco por correspondência com aquele velho há trinta anos e ainda tem dois pontos de diferença. Ele roubou, eu sei.", "faz": {"aviso": "Vô Zeca te deu um bilhete para o Vô Onofre."}},
	"truco2": {"quem": "vovo", "nome": "Vô Onofre", "texto": "(lê o bilhete e ri) O Zeca perdeu de novo e quer anular! Diz pra ele que a lagoa não anula nada. Toma, leva a resposta e uma tainha pra ele ficar mais manso.", "faz": {"item": ["tainha", 1], "aviso": "Vô Onofre mandou uma tainha e a resposta ao Vô Zeca."}},
	"ataliba_p": {"quem": "bolicheiro", "nome": "Seu Ataliba", "texto": "Juca, guarda isto: duas cucas da padaria, por conta da casa. O telhado do bolicho nunca mais vazou desde que tu perdoaste aquela dívida.", "faz": {"item": ["cuca", 2], "aviso": "O Ataliba mandou duas cucas."}},
	"ataliba_c": {"quem": "bolicheiro", "nome": "Seu Ataliba", "texto": "Bom dia, Juca. O que vai ser hoje? (vê o caderno, pigarreia) Tudo em dia, tudo em ordem. Como o teu avô gostava.", "faz": {"aviso": "O Ataliba segue educado e distante."}},
	# ---------------------------------------------------------------- Pingo
	"helena1": {"quem": "medica", "nome": "Dra. Helena", "texto": "Tu és o Juca. Eu cuidei do teu avô nos últimos meses, junto com a Cléo. Ele falava de ti toda tarde, sabia? Dizia: \"o guri volta\". Eu não acreditava muito, desculpa a franqueza.\n\nQue bom que eu estava errada. Se algum dia o corpo pesar, vem aqui antes de desmaiar na roça."},
	"lucia1": {"quem": "farmaceutica", "nome": "Dona Lúcia", "texto": "(arruma uns frascos, tímida) O teu avô vinha toda semana buscar chá de marcela pra tua avó. Comprava sempre dois, \"um pra ela, um pro susto\". Eu guardei o jeito dele de pedir. Se tu quiseres, eu te ensino a distinguir as ervas. É só... se não for incômodo."},
	"isadora1": {"quem": "prenda_azul", "nome": "Cabo Isadora", "texto": "Cabo Isadora, de plantão. O Moacir se aposentou e eu fiquei com a ronda. Vim de fora, mas já ouvi falar do neto do Olavo que faz a vila sorrir. (cruza os braços, séria) Cuidado, que eu prendo por excesso de simpatia.\n\n(quase sorri) Brincadeira. Passa na delegacia quando quiser. Aqui ninguém foge de um bom mate."},
	"pingo_vila": {"quem": "", "nome": "Dias depois", "texto": "A Dona Neusa mandou um pão com um bilhete: \"pro Pingo, que era meu freguês de farelo\". O Ataliba mandou erva e o Padre Anselmo passou na porteira só pra dizer que cachorro bom vai pro mesmo céu do dono.\n\nA avó leu os bilhetes em voz alta, um por um, e riu, e chorou, e riu de novo.", "faz": {"item": ["pao", 2], "aviso": "A vila lembrou do Pingo."}},
	"pingo_cansado": {"quem": "", "nome": "De manhã", "texto": "O Pingo não correu atrás do Juca hoje. Ficou na varanda, de cabeça entre as patas, e só levantou o olhar quando ele passou.\n\nA avó sentou do lado dele e fez carinho devagar. \"Já foi muito longe, o velho\", disse baixinho.", "faz": {"fato": {"pingo_velho": true}, "aviso": "O Pingo está cansado. Dê carinho a ele enquanto dá."}},
	# ---------------------------------------------------------------- mãe
	"mae_cansada": {"quem": "", "nome": "Dona Cida", "texto": "A avó ficou na cadeira da janela e não foi à horta. \"Hoje as pernas pesam, meu neto. Não é nada, é o outono entrando na gente.\"\n\nO Juca viu na mesa dois chás da Dona Lúcia que ela nem tocou. A Dra. Helena veio de manhã e saiu devagar, com o olhar baixo.\n\n\"Tem uma coisa que eu queria antes de ficar de cama\", disse ela. \"Ver o sol se pôr na lagoa, como com o teu avô.\"",
		"opcoes": [
			{"t": "Vou te levar à lagoa, vó", "vai": "passeio_sim", "faz": {"fato": {"passeio": "levar"}}},
			{"t": "Fica em casa descansando, eu ajeito o chá", "vai": "passeio_nao", "faz": {"fato": {"passeio": "ficar"}}}]},
	"passeio_sim": {"quem": "", "nome": "Dona Cida", "texto": "Então vai a qualquer tarde, de carreta ou a pé: tu me pegas na horta, eu me aprumo e a gente vai. (sorri) Leva a cuia, que ainda tem erva.", "faz": {"aviso": "Vá à Lagoa dos Barros no fim da tarde para levar a avó ver o pôr do sol."}},
	"passeio_nao": {"quem": "", "nome": "Dona Cida", "texto": "É... talvez seja melhor assim. Eu fico olhando o céu daqui mesmo. Tu me ajeitas o cobertor do avô?", "faz": {"aviso": "A avó ficou em casa, olhando o céu pela janela."}},
	"funeral": {"quem": "", "nome": "Sob o umbu", "texto": "Veio gente de toda a vila. O Ataliba trouxe o chapéu na mão. O Padre Anselmo disse poucas palavras, as mesmas que tinha dito pro Olavo. A Dra. Helena e a Cléo de mãos dadas. O pastor sentou do lado do Juca e não saiu.\n\nDepois, cada um deixou uma coisa: uma flor do campo, um bilhete, uma lembrança do Olavo.", "faz": {"pilas": 0, "aviso": "A vila se despediu da Dona Cida."}},
	"luto_vila": {"quem": "", "nome": "Dias depois", "texto": "A vila não deixou o Juca sozinho. A Dona Neusa mandou pão todo dia. A Dona Iara deixou erva-mate na porteira, sem bilhete. O Valdomiro apareceu com um poncho. E o Vô Zeca largou o truco só pra sentar com ele na varanda, calado.\n\nO sítio ficou mais quieto, mas não ficou vazio.", "faz": {"item": ["pao", 3], "aviso": "O luto passa devagar. O sítio e a vila seguram o Juca."}},
}

# ---------------------------------------------------------------- cenas encenadas (base: scripts/cena.gd)
const ABERTURA := [{"t": "preto", "a": 1.0, "s": 0.0}, {"t": "sitio"}, {"t": "vinheta", "a": 1.0, "s": 0.0}, {"t": "musica", "faixa": "musica_casa"}]
const PINGO_FIM := [
	{"t": "preto", "a": 1.0, "s": 1.6},
	{"t": "faz", "f": {"acao": "pingo_parte"}},
	{"t": "espera", "s": 1.2},
	{"t": "preto", "a": 0.0, "s": 1.6},
	{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "O teu avô dizia que bicho bom volta a ser capim. E o capim dá leite pra vaca, que dá queijo pra gente."},
	{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Cuida do pastor, meu neto. Cachorro passa o cargo, sabia? Ele já aprendeu o jeito do Pingo de deitar na porteira."},
	{"t": "fala", "nome": "", "texto": "Na terra mexida, alguém deixou uma cruzinha de madeira e flores do campo. O Pingo ia gostar do lugar: pega sol de manhã."},
	{"t": "faz", "f": {"aviso": "O Pingo descansa. O pastor agora vigia a porteira."}},
]
## Depois que a Dona Cida se vai, as festas seguem iguais; só os moradores falam diferente (historia.luto_festa)
const LUTO_FESTA := [
	"A padeira te abraça forte e não diz nada. Depois: \"A tua avó adorava essa festa, Juca.\"",
	"O gaiteiro toca devagar a primeira música: \"Essa era a que a Dona Cida pedia.\"",
	"Seu Ataliba tira o chapéu: \"Sentimos a falta dela. Se precisar de qualquer coisa, é só chamar.\"",
	"A professora aperta tua mão: \"Ela guardava sempre um lugar pra ti na mesa. Hoje a gente guardou também.\"",
	"O povo abre um espaço na roda pra ti. Alguém cochicha: \"Ela ia gostar de te ver aqui.\"",
	"O bolicheiro põe um mate na tua mão: \"Esse é por conta da casa. Pela Dona Cida.\"",
]
## Quem conta a história ao Juca. Para virar avó: PARENTE := "avó" e PARENTE_TEXTO := "meu neto".
const PARENTE := "avó"
const PARENTE_TEXTO := "meu neto"
const ENC := {
	"abertura_jogo": [
		{"t": "preto", "a": 1.0, "s": 0.0}, {"t": "sitio"}, {"t": "vinheta", "a": .3, "s": 0.0}, {"t": "musica", "faixa": "musica_casa"},
		{"t": "tom", "r": 1.0, "g": .62, "b": .28, "a": .10, "s": 0.0},
		{"t": "mala", "on": true},
		{"t": "caes", "on": false},
		{"t": "hora", "h": 16.5},
		{"t": "por", "quem": "mae", "x": 26.6, "z": 10.9, "f": -1.57},
		{"t": "por", "quem": "juca", "x": 40.0, "z": 14.6, "f": 3.14},
		{"t": "camera", "foco": Vector2(37.0, 14.0), "zoom": 1.5, "s": 0.0},
		{"t": "fala", "nome": "", "texto": "Campos do Rio Grande do Sul. O sítio do vô Olavo."},
		{"t": "preto", "a": 0.0, "s": 2.5},
		{"t": "anda", "quem": "juca", "x": 29.3, "z": 12.3, "s": 11.0, "cam": Vector2(28.4, 12.4), "espera": false},
		{"t": "fala", "nome": "", "texto": "Fim de tarde. O Juca desceu do ônibus com uma mala na mão e andou o resto do caminho a pé."},
		{"t": "fala", "nome": "", "texto": "Fazia anos que não via o sítio do avô. A cerca caída, o mato alto, o telhado remendado. Tudo menor e mais cansado do que na memória."},
		{"t": "espera_anda"},
		{"t": "anda", "quem": "mae", "x": 27.5, "z": 11.9, "s": 2.0},
		{"t": "por", "quem": "mae", "x": 27.5, "z": 11.9, "f": -1.1},
		{"t": "por", "quem": "juca", "x": 29.3, "z": 12.3, "f": -1.75},
		{"t": "mala", "on": false},
		{"t": "luz", "x": 28.4, "z": 12.9, "y": 2.2, "e": 2.6, "alcance": 6.0},
		{"t": "camera", "foco": Vector2(28.4, 12.2), "zoom": 3.3, "s": 2.5, "espera": false},
		{"t": "gesto", "quem": "mae", "anim": "acenar"},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Chegaste, " + PARENTE_TEXTO + ". Deixa eu te olhar. Tu tens o jeito do teu avô de andar."},
		{"t": "gesto", "quem": "mae", "anim": "interagir"},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Ele deixou o sítio pra ti. Disse que só tu saberias o que fazer com ele."},
		{"t": "gesto", "quem": "mae", "anim": "interagir"},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Mas olha como está. O teu avô cuidou disso aqui a vida inteira, até ficar velho demais pra lidar com tudo sozinho."},
		{"t": "camera", "foco": Vector2(22.0, 21.0), "zoom": 1.3, "s": 2.5, "espera": false},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "A roça virou capoeira. O mato tomou os canteiros, não sobrou uma fileira de pé."},
		{"t": "camera", "foco": Vector2(39.0, 9.0), "zoom": 1.5, "s": 2.5, "espera": false},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "O celeiro está caindo, os bichos se foram, e eu sozinha não dou conta."},
		{"t": "camera", "foco": Vector2(28.4, 12.2), "zoom": 3.3, "s": 2.5, "espera": false},
		{"t": "gesto", "quem": "mae", "anim": "interagir"},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "As ferramentas do teu avô estão no baú, dentro de casa, ao pé da cama. Ainda servem."},
		{"t": "escolha", "nome": "Dona Cida", "quem": "mae", "texto": "Então, Juca: tu queres ficar e me ajudar a levantar o sítio de novo?", "opcoes": [
			{"t": "Quero, " + PARENTE + ". Vamos levantar o sítio.", "passos": [
				{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Bah, " + PARENTE_TEXTO + "! Então começa pelo baú. Amanhã a gente vê o que a terra ainda tem pra dar."}]},
			{"t": "Vou tentar. Um dia de cada vez.", "passos": [
				{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Um dia de cada vez é o jeito do campo. Vai ao baú, e o resto a gente resolve juntos."}]}]},
		{"t": "faz", "f": {"fato": {"abertura": "vista"}}},
		{"t": "preto", "a": 0.0, "s": 0.0},
	],
	"pingo_adeus": ABERTURA + [
		{"t": "por", "quem": "pingo", "x": 28.4, "z": 12.9, "f": 3.14, "pose": "deitado"},
		{"t": "por", "quem": "mae", "x": 27.5, "z": 11.9, "f": -1.1},
		{"t": "por", "quem": "juca", "x": 29.3, "z": 11.9, "f": -2.0},
		{"t": "camera", "foco": Vector2(28.4, 12.4), "zoom": 1.4, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 2.2},
		{"t": "camera", "foco": Vector2(28.4, 12.4), "zoom": 3.2, "s": 9.0, "espera": false},
		{"t": "fala", "nome": "", "texto": "A casa estava quieta demais quando o Juca acordou."},
		{"t": "fala", "nome": "", "texto": "Na varanda, o Pingo dormia de lado, no lugar de sempre, onde o sol bate primeiro."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Foi de madrugada, meu neto. Sem dor nenhuma."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Ele esperou o ano fechar. Cachorro bom escolhe a hora de ir."},
		{"t": "fala", "nome": "", "texto": "O pastor, ainda filhote, encostou a cabeça na perna do Juca e não saiu mais de perto."},
		{"t": "escolha", "nome": "Despedida do Pingo", "texto": "Onde o Pingo vai descansar?", "opcoes": [
			{"t": "Sob o umbu, na sombra grande", "passos": [{"t": "faz", "f": {"fato": {"pingo": "umbu"}}}] + PINGO_FIM},
			{"t": "Perto da casinha dele", "passos": [{"t": "faz", "f": {"fato": {"pingo": "casinha"}}}] + PINGO_FIM}]},
	],
	"passeio_cena": [
		{"t": "preto", "a": 1.0, "s": 1.0}, {"t": "vinheta", "a": 0.8, "s": 0.0}, {"t": "musica", "faixa": "musica_tarde"},
		{"t": "hora", "h": 18.6},
		{"t": "banco", "x": 864.0, "z": 36.3},
		{"t": "por", "quem": "lagoa_mae", "x": 864.0, "z": 36.3, "f": -2.3, "pose": "sentada"},
		{"t": "por", "quem": "juca", "x": 862.9, "z": 36.2, "f": -2.0},
		{"t": "camera", "foco": Vector2(863.6, 39.2), "zoom": 1.55, "s": 0.0},
		{"t": "tom", "r": 1.0, "g": .55, "b": .25, "a": .14, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 2.0},
		{"t": "fala", "nome": "", "texto": "A avó veio devagar, de braço dado com o Juca, até a areia, perto do trapiche. Sentaram de frente para a água."},
		{"t": "hora", "h": 19.1},
		{"t": "tom", "r": 1.0, "g": .42, "b": .3, "a": .24, "s": 6.0},
		{"t": "fala", "nome": "", "texto": "A lagoa ficou cor de cobre, depois de fogo, depois de lilás. Elas não disseram nada."},
		{"t": "camera", "foco": Vector2(863.6, 38.4), "zoom": 2.0, "s": 6.0, "espera": false},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "O teu avô também dava a mão assim, sem falar."},
		{"t": "fala", "nome": "Dona Cida", "quem": "mae", "texto": "Obrigada, meu neto. Agora eu posso ir sossegada."},
		{"t": "faz", "f": {"fato": {"passeio": "levou"}, "acao": "passeio_fim"}},
		{"t": "preto", "a": 1.0, "s": 1.6},
	],
	"mae_adeus": ABERTURA + [
		{"t": "banco", "x": 21.4, "z": 12.3},
		{"t": "por", "quem": "mae", "x": 21.4, "z": 12.3, "f": -1.57, "pose": "sentada"},
		{"t": "por", "quem": "juca", "x": 22.6, "z": 11.4, "f": -2.4},
		{"t": "camera", "foco": Vector2(21.8, 12.4), "zoom": 1.2, "s": 0.0},
		{"t": "preto", "a": 0.0, "s": 2.4},
		{"t": "camera", "foco": Vector2(21.6, 12.3), "zoom": 2.7, "s": 10.0, "espera": false},
		{"t": "fala", "nome": "", "texto": "O Juca acordou com cheiro de erva-mate e achou que a avó tinha ido para a horta antes do sol, como sempre."},
		{"t": "fala", "nome": "", "texto": "Ela estava sentada entre as couves, com o rosto virado para o campo, a cuia ainda morna na mão."},
		{"t": "fala", "nome": "", "texto": "Em paz. Tinha um jeito de sorriso, como quem vê o pôr do sol."},
		{"t": "preto", "a": 1.0, "s": 2.0},
		{"t": "faz", "f": {"fato": {"mae_foi": true}, "acao": "memorial"}},
		{"t": "espera", "s": 1.5},
		{"t": "preto", "a": 0.0, "s": 2.0},
		{"t": "camera", "foco": "juca", "zoom": 2.2, "s": 1.0},
		{"t": "fala", "nome": "Carta da avó", "texto": "\"Meu neto: tu voltaste, e isso já era o que eu queria. Cuida do sítio como quem cuida de gente. Planta couve, que ela perdoa.\""},
		{"t": "fala", "nome": "Carta da avó", "texto": "\"Casa com quem te fizer rir sem motivo e deixa a porta aberta pra quem chegar. Vai ver o pôr do sol de vez em quando. Eu vou estar nele. — Vó.\""},
		{"t": "fala", "nome": "", "texto": "A última carta do avô ficou guardada com ela. O Juca só vai abrir no dia em que tiver uma família sua."},
		{"t": "faz", "f": {"aviso": "A avó se foi. A última carta do avô fica guardada até o casamento."}},
	],
}
