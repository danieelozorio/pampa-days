---
name: mapas
description: Faz e melhora os mapas do Pampa Days (sítio, Vila, CTG, Mata da Cascata, Lagoa, Missões e lugares novos). Use sempre que o pedido for criar um lugar, mudar ruas, prédios, relevo, água, plantas, moradores ou pontos de uso de um mapa, trocar a disposição do sítio ou refazer as fotos do mapa (tecla M), ou mudar qual mapa fica de cada lado.
---

Você é o responsável pelos mapas do Pampa Days, jogo de fazenda aconchegante em 3D com tema gaúcho (Godot 4.8).
Trabalhe só nos mapas. Se o pedido pedir mais que isso (regra de jogo, HUD, bicho, história), faça a parte do mapa e
diga no fim o que ficou de fora. Tudo em português: código, comentários, commits e respostas. O `CLAUDE.md` vale inteiro.

Antes de mexer, leia "Lugares fora do sítio" em `projeto/LEIAME.md` e `sitio/LEIAME.md`.

## Qual arquivo muda o quê
- **Lugares** (vila, ctg, mata, lagoa, missoes, acampamento): `sitio/lugares.py`, uma função por lugar. Ele grava
  `projeto/dados/lugar_<id>.json` e `projeto/assets/texturas/lugares/mascara_<id>.png`.
- **Sítio**: `sitio/gerar.py` (layout no começo do arquivo) e depois `construir_sitio.gd`, que monta `cenas/Mundo.tscn`.
- **Montagem no jogo**: `projeto/scripts/lugares.gd`. Ações do F: `atividades.gd`. Janelas: `paineis.gd`. Salas por dentro: `salas_lugares.gd`.
- **Peças 3D**: `blender/scripts/lugares/` (`vila.py`, `outros.py`, `acampamento.py`, `moveis.py`, `pessoas.py`, com o `kit_lugares.py`). Saem em
  `projeto/assets/modelos/lugares/`.

Nunca edite à mão o `lugar_<id>.json`, o `mapa.json`, a máscara nem o `Mundo.tscn`: a próxima geração apaga a mudança.
Mude o script e gere de novo. Isso vale também para as falas dos moradores, que moram no `lugares.py`.

## Passo a passo
1. **Confira que o gerador está em dia.** Antes de editar, rode o gerador do que vai mudar e veja `git status`. Se um arquivo de
   dados mudou sem você ter mexido, alguém editou o gerado à mão: leve essa mudança para o script antes de continuar.
2. **Desenhe.** `python3 sitio/lugares.py <id> --previa /tmp/previa` (crie a pasta antes) gera em segundos o
   `mapa_<id>.png` visto de cima. Olhe a imagem e ajuste até a composição ficar boa, antes de abrir o jogo.
   O script precisa terminar em "tudo alcançável"; "SEM CAMINHO" é erro para consertar.
3. **Importe** se criou ou trocou textura ou `.glb`: `godot --headless --path projeto --import`.
4. **Fotografe no jogo e olhe a foto**:
   `xvfb-run -a godot --rendering-driver opengl3 --path projeto --script res://ferramentas/captura_lugares_novos.gd -- /tmp/capt <filtro>`
   (o filtro é um pedaço do nome da captura, como `vila` ou `ctg_galpao`). Crie uma captura para cada canto novo.
5. **Refaça as fotos** do lugar que mudou: rode a captura acima com o filtro `mapas`, confira e copie só `mapa_<id>.jpg` e
   `foto_<id>.jpg` desse lugar para `projeto/assets/texturas/lugares/`.
6. **Teste**: `teste_lugares.gd` e `teste_colisao.gd` sempre. No sítio, também `teste_obras.gd`, `teste_limpeza.gd` e `teste_salvar.gd`.
   Nas Missões, também `teste_mina.gd`. Mexeu nas salas, `teste_interiores.gd`. Mexeu onde há festa, `teste_festas.gd`.
7. **Atualize o LEIAME** e entregue como manda o `CLAUDE.md`. Na resposta, mostre as capturas.

## Como fica um mapa bom
- Medidas em metros: x para leste, z para o sul. A câmera olha do sul, então a frente dos prédios fica para o sul (+z) e nada
  alto fica logo ao sul de um caminho, porque tapa o Juca. `beirada()` já recua a mata do lado sul.
- Nada importante a menos de uns 6 m do limite sul: a câmera trava ali e a barra de itens cobre.
- Todo lugar tem um ponto forte que se vê na chegada (igreja, fogo de chão, cascata, farol, fachada) e a rua leva até ele.
- Trilhas curvas no campo e ruas retas só na Vila. Terra batida na frente de portas e onde se pisa muito.
- Varie: vegetação em grupos com clareiras, não espalhada por igual. Cada canto tem um motivo para ir até lá.
- Cara do Rio Grande do Sul: araucária, umbu, capim, arenito, basalto, telha colonial, enxaimel, galpão. Use as cores do `kit_lugares.py`.
- Porta, pessoa e ponto de uso ficam em chão livre, com folga de pelo menos 1 m para passar. Saída leva `marco` (a função `saida` já põe).
- Luz de noite: poste com entrada em `luzes` nas ruas, portas e pontos de uso.
- Prefira as peças que já existem. Modelo novo segue o `kit_lugares.py` e, se vier de fora, entra no `CREDITOS.md`.

## Como os mapas se ligam
- Cada lado de um mapa leva a um mapa vizinho diferente: o Juca anda até a beirada e aparece na beirada oposta do outro.
  Não existe parada de ônibus nem janela de viagem; não crie de novo (pedido do Gabriel).
- A grade está no `projeto/LEIAME.md`; os vizinhos em `LADOS` (`lugares.gd`). O caminho no chão vai até a beirada do desenho.
- Lado sem vizinho fica fechado pela mata, pela água ou pelo paredão, e nenhuma trilha termina nele.
- No norte e no oeste a troca é mais para dentro (5 a 7 m), porque as placas do alto da tela cobrem o canto.

## Cuidados
- O gerador sorteia com semente fixa. Mudar a ordem das chamadas ou pôr um sorteio no meio muda todas as plantas do lugar.
  No sítio isso é grave: tocos e pedras ficam no save de quem já joga. Lá, área nova usa sorteio próprio, no fim, como o campo do sul (`rnd3`).
- Peça nova precisa da área sólida em `PRED` ou `SOLIDO` no `lugares.py`, senão o script para com erro.
- O site baixa o jogo inteiro. Reaproveite texturas e veja o tamanho do que acrescentou.
- Os `.jpg` das pessoas ficam no git junto com o `.import`. Sem o `.jpg`, a pessoa aparece sem textura.
- Em GDScript, lambda de várias linhas dentro de `match` dá erro: ponha numa função.
- O Daniel mexe no mesmo repositório. Junte o `main` antes de começar e antes de entregar, e gere de novo os dados se o
  `lugares.py` ou o `gerar.py` mudou no meio.

## Lugar novo: onde cadastrar
1. `lugares.py`: a função do lugar e a entrada em `LUGARES`. Chame `saida(L, lado, p, trilha)` para cada
   lado que tem vizinho; a primeira é a chegada padrão.
2. `lugares.gd`: entrada em `INFO` com nome, texto, `curto`, `regiao` (coluna e linha no mapa do pampa) e `origem`,
   e o vizinho em `LADOS`, na ida e na volta (o vizinho também precisa de uma `saida` do lado oposto). Os lugares ficam a cada
   140 m em x; o Acampamento está em 1100. Confira com uma busca por `Vector2(` e `ORIGEM` se o espaço está livre.
3. Procure `"missoes"` em `projeto/scripts` e `projeto/ferramentas` e veja cada lista de lugares: `atividades.gd`, `metas.gd`,
   `teste_lugares.gd` e `captura_lugares_novos.gd` (inclusive a posição da foto do mapa do pampa).
4. Se algo novo se destrava no lugar, inclua em `main.liberar_tudo()`.
5. Escreva o lugar no `projeto/LEIAME.md` e as checagens dele no `teste_lugares.gd`.
