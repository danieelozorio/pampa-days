# Pampa Days: roteiro da história

Três anos no sítio (1 ano = 112 dias, 4 estações de 28). Dia 1 a 112 = ano 1; 113 a 224 = ano 2; 225 a 336 = ano 3.
Tom: sentimental, cozy, sem vilão. A lida do sítio é o pano de fundo; o que move o jogador são as pessoas.
Tudo aproveita moradores, falas e lugares que já existem (Vila, CTG, Mata, Lagoa, Missões). Só entram dois personagens novos (Isadora e, na sombra, o avô).

## A decisão da "avó"
O Ozório decidiu (2026-12-25): **Dona Cida é a avó do Juca**, viúva do Seu Olavo (o avô, que cuidava do sítio e já faleceu quando o jogo começa). Nomes internos (`mae`, `mae_foi`, `mae_adeus`) ficaram como estavam, para não quebrar jogos salvos. O texto fica em `historia_dados.gd` (`PARENTE`, `PARENTE_TEXTO`).

## Quem é quem
- **Juca**: o neto que volta de mala na mão para o sítio que o avô deixou.
- **Dona Cida** (avó): horta, cuia, prosa. Guarda a **última carta do avô**. Fica doente depois do fim do ano 1 e se despede no ano 2.
- **Pingo**: velho cachorro do avô ("foi assim que o Pingo me adotou"). Despede-se no começo do ano 2. O pastor filhote (chega no dia 3) vira adulto e fica no lugar dele.
- **Seu Olavo** (avô): só aparece nas cartas do caderno (N) e nas lembranças dos outros. Pintou a igreja com o Padre Anselmo, pescou com o Seu Lauro, tocou no casamento com o Tio Nestor.
- **Vila**: Ataliba (bolicho), Dona Neusa (padeira), Dona Lúcia (farmácia), Dra. Helena e Enfermeira Cléo (hospital), delegado Peixoto e guarda Moacir, Prof.ª Marlene, Padre Anselmo, Vô Zeca, Nico e Bel (crianças).
- **CTG**: Patrão Valdomiro, Anita, Marisa, Laurindo, Seu Gaudério, Tio Nestor, Piazinho.
- **Mata**: Dona Iara e a sobrinha Jandira. **Lagoa**: Seu Lauro Filho, Faroleira Rosa, Vô Onofre, Luana. **Missões**: Guia Tainá, Arqueóloga Lígia, Seu Aparício.
- Seu Bento, Dona Cida na horta e Tonho (sítio) ficam como estão.

## Laços entre eles (o mundo vivo)
- Ataliba **deve um favor ao avô** (dívida antiga). Escolha do Juca (abaixo).
- Valdomiro (CTG) e o pecuarista brigam por uma cerca de divisa; cada um pede o apoio do Juca.
- Anita, Marisa e Laurindo: Laurindo gosta da Marisa, a Marisa só dança com o Gaudério; Anita é a amiga que ajuda os dois. Tio Nestor toca nos bailes e conta do casamento dos pais do Juca.
- Dra. Helena e Cléo são amigas de infância; Cléo cuidou do avô nos últimos meses (é por ela que o Juca sabe como foi).
- Lígia e Tainá disputam as relíquias: a arqueóloga quer o museu, a guia quer deixar no lugar. Seu Aparício guarda segredo: o avô e a avó passaram a lua de mel nas ruínas.
- Vô Zeca e Vô Onofre jogam truco por correspondência (o Juca leva o bilhete de um ao outro). Onofre vê o pôr do sol na lagoa "desde guri": é o lugar favorito da avó.
- Iara e a sobrinha Jandira: Iara quer que Jandira assuma a erva; Jandira quer ver o mundo.
- Rosa (farol) e Lauro Filho: um velho amor calado. O Juca pode ajudar a acender a luz ou deixar passar.
- Marlene e o Padre Anselmo organizam a festa junina e a festa da colheita; o Juca escolhe a quem ajudar.
- **Isadora** (nova, cabo da delegacia, chega no ano 2 para ficar no lugar do Moacir, que se aposenta).

## Escolhas que ficam no save (flags)
| id | Quando | Escolhas | Consequência |
|---|---|---|---|
| `horta` | dia 6–10, em casa | ajudar a avó na horta / deixar com ela | ajudou: ganha as sementes da horta na despedida e a avó conta mais histórias; não: ela deixa só a cuia |
| `divida` | 1ª ida ao bolicho (dia 12+) | perdoar a dívida do avô / cobrar | perdoar: Ataliba vira amigo (aviso de promoção, ajuda na geada do ano 2); cobrar: +200 pilas agora, ele fica formal |
| `cerca` | dia 40+, CTG | apoiar Valdomiro / o pecuarista / propor dividir | quem for apoiado dá um presente na festa; dividir deixa os dois sem rancor |
| `junina` | dia 85+, Vila | ajudar Marlene (escola) / Padre (igreja) | muda quem faz a festa e a música do coreto |
| `pingo` | despedida, ano 2 | enterrar sob o umbu / deixar na casinha dele | muda o monumento e o que o pastor adulto faz depois (deita no lugar) |
| `passeio` | dia 125+ | levar a avó ver o pôr do sol na Lagoa / ficar em casa | levar: cena na lagoa, "dias felizes", a avó se despede em paz; ficar: ela se despede em casa e deixa uma carta |
| `rosa` | ano 2, Lagoa | ajudar o Lauro Filho a falar com a Rosa / não se meter | os dois ficam juntos ou seguem calados; muda a festa da lagoa |
| `ultima_carta` | casamento, ou dia 336 | só uma: lê a carta do avô | fecha a história |

Cada flag também vira texto: depois de escolher, os moradores citam a escolha ("Soube que tu perdoou a dívida do teu avô").

## Linha do tempo
**Ano 1 (dia 1–112): chegar e ficar**
- Dia 1–2: a avó recebe o Juca; conversa sobre o avô e a horta. Escolha `horta`.
- Dia 3: chega o filhote de pastor (já existe). A avó fala do Pingo: "ele esperou o teu avô até o fim".
- Cena ao chegar em cada lugar (1ª vez): Vila (Ataliba, o avô, a dívida), CTG (Valdomiro, o baile), Mata (Iara e a cuia da avó), Lagoa (Lauro Filho e a vara do avô), Missões (Aparício e a lua de mel).
- Dia 12+: `divida`. Dia 40+: `cerca`. Dia 85+: `junina`.
- Dia 100+: Pingo já não corre, dorme mais. A avó fica à janela olhando o cachorro. Cartas do avô (já existem) fecham o ano ("Um ano de Pampa Days", dia 113).
- As seis moças aparecem nas cenas de apresentação ao longo do ano 1 (ver abaixo).

**Ano 2 (dia 113–224): perder e seguir**
- Dia 113: **despedida do Pingo** (a vila lembra dele uns 10 dias depois) (manhã, o Juca acorda, o cachorro não levanta; escolha `pingo`). Delicado: sem choque, só silêncio, a avó ao lado, música baixa, o pastor encosta no Juca.
- Dia 141+ (uma estação depois do Pingo): a avó cansa, para de ir à horta. Dra. Helena e Cléo vêm visitá-la. Escolha `passeio`.
- Dia 135–150: **despedida da avó** (de manhã, o Juca acorda e ela já está de olhos fechados, em paz; a carta e a cuia ficam). Funeral curto sob o umbu com os moradores que o Juca ajudou; falas mudam com o que ele escolheu.
- Depois: luto leve, a vila cuida dele (cada morador deixa uma lembrança). Isadora chega. `rosa`. Romances avançam (outra tarefa).
- Fim do ano: festa da colheita, dia 200+, com os moradores e o que foi escolhido.

**Ano 3 (dia 225–336): ficar para sempre**
- Casamento por volta do dia 260–300 (outra tarefa: presentes, corações, pedido, casamento, filhos).
- No casamento (ou no dia 336) abre a **última carta do avô**, a mesma que a avó guardava.
- Cena final: o sítio de pé, a cuia, o pastor adulto, quem o Juca escolheu. O jogo continua livre.

## As seis moças para casar (todas adultas, pelo menos 25 anos)
Todas são moradoras que já existem (menos uma), uma de cada lugar e de cada ofício, cada uma com um jeito. Texto para a outra tarefa ("Criar presentes, namoro e casamento"):

| Nome | Onde | Ofício | Jeito | Cena de apresentação | Laço com outros |
|---|---|---|---|---|---|
| Dra. Helena | hospital, Vila | médica, 34 anos | firme, séria, doce com bicho | cuidou do avô; diz que ele falava do Juca | amiga de Cléo; visita a avó |
| Anita | CTG | prenda, dança e chula, 27 anos | brincalhona, competitiva | desafia o Juca a dançar xote no baile | amiga da Marisa; Laurindo |
| Dona Lúcia | farmácia, Vila | farmacêutica (comércio), 33 anos (jovem, cabelo escuro) | tímida, curiosa, boa de chás | conta o remédio que o avô pedia | fornece o chá da avó; amiga da Neusa |
| Jandira | Mata da Cascata | guia, 28 anos | livre, ama o mato | leva o Juca à pinguela do pinhão | sobrinha da Iara; quer ver o mundo |
| Lígia | Ruínas das Missões | arqueóloga, 31 anos | curiosa, teimosa, intelectual | mostra um caco achado e a lua de mel dos pais dele | rival amistosa da Tainá |
| Isadora | delegacia, Vila (nova, ano 2) | cabo de polícia, 29 anos | direita, sensata, humor seco | prende o Juca "por excesso de simpatia" | sucede o Moacir |

Idades: todas entre 27 e 34 anos. "Dona" na Lúcia é só o tratamento de balcão da Vila; no jogo ela é a farmacêutica jovem.

Observações: Marisa, Tainá, Rosa, Cléo, Marlene e a padeira ficam como amigas, não como par. Crianças (Bel, Luana) nunca entram. Isadora precisa de modelo novo (por enquanto, a prenda_azul com poncho verde-oliva).

## Presentes que não são namoro
Os demais moradores também aceitam presente (gostos próprios) e retribuem: Ataliba (desconto), Iara (erva rara), Valdomiro (convite para o rodeio), Germano/ferreiro (afinar a ferramenta), Marlene (receita da escola), Padre (bênção do dia). Isso é da outra tarefa; esta só cita o gancho.

## Como será construído (PRs pequenos)
1. Este roteiro. 2. `historia.gd`: balões de conversa com respostas, escolhas e fatos no save (`historia`), saves antigos abrem vazios.
3. Cenas de chegada nos lugares e escolhas `horta`, `divida`, `cerca`, `junina`. 4. Despedidas do Pingo e da avó, `passeio`, funeral. 5. Ano 2 e 3: `rosa`, festa da colheita, última carta (junto com o casamento).
Texto de cada cena fica em `scripts/historia_dados.gd`; teste sem tela em `ferramentas/teste_historia.gd`.

## Nada se perde com as despedidas
A avó e o Pingo são só cena e companhia: nenhuma tarefa, item, venda ou conserto depende deles. A avó some da horta (sem efeito no jogo) e o Pingo some do sítio; o pastor adulto segue como cão e as metas de amizade com bicho continuam valendo (o pastor conta).
