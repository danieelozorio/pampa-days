# Do Erval ao Chimarrão (ervateira)

Expansão pedida pelo Gabriel em 2026-12-29. Este arquivo é o diário do trabalho: como funciona, o que está pronto e o que falta.
Os modelos e as fases do pé de erva-mate no campo são de outra frente ("Reformular a erva-mate por completo").

## Como se joga
1. **Dona Iara** (cabana na Mata da Cascata) conta do barbaquá do avô. As 10 missões de "O segredo do mate" ensinam tudo aos poucos.
2. **Erval**: muda, 9 dias, rebrota em 5. Com a foice ou a mão sai a erva de sempre; com a **tesoura de poda** (380 pilas) saem
   2 ramos frescos por pé, 3 × 3, e o pé rebrota. O ramo pode ser vendido assim mesmo ou ir para a ervateira.
3. **Velho barbaquá**, a leste da lavoura: a tapera vira ervateira em três níveis.

| Nível | Obra | Lote | Fila | Estoque | O que abre |
|---|---|---|---|---|---|
| 1. Barbaquá do avô | 1.500 pilas, 40 tábuas, 15 pedras, 40 pregos | 12 | 2 | 90 | sapeco, secagem, cancheamento, moagem tradicional |
| 2. Pequena ervateira | 6.000 pilas e materiais | 30 | 3 | 300 | moagem fina e grossa, nativa, marcela, embalagem e a marca |
| 3. Ervateira regional | 18.000 pilas e materiais | 72 | 6 | 900 | premium, produção em linha, contratos |

4. **Lotes** em horas do jogo: sapeco 1 h, secagem 6 h, cancheamento 2 h, moagem 2 h, mistura 1 h, embalagem 30 min. Andam dormindo,
   viajando e com o jogo salvo. Máquina melhor trabalha 15% (nível 2) e 30% (nível 3) mais depressa.
5. **Qualidade** de 1 a 5 estrelas (preço × 1 a 1,6): vem do cuidado com o pé (água e idade), da máquina, da prática e do capricho.
   O painel do lote mostra a nota antes de começar e o que falta para a próxima estrela.
6. **Marca** (nível 2): nome, slogan, cores, símbolo, paisagem, estilo do rótulo e tipo de pacote, com prévia em 3D na hora. Aparece nos pacotes, na
   fachada, na prateleira, na esteira, na feira do festival e no Bolicho do Ataliba, quando se vende pacote lá.
7. **Chimarrão**: cada mate com a própria erva dá 18, 20, 22 ou 25 de energia (a erva da casa segue 15). Dá para convidar os vizinhos.
8. **Encomendas** no quadro, contratos semanais, **reputação** em 5 níveis.
9. **Festival do Chimarrão**: primavera, dia 10, 10h às 20h, na praça da Vila. Concurso, cevar o mate perfeito, roda de mate, feira e troféus.

## Onde está
- `scripts/ervateira/itens_erva.gd` catálogo, receitas, preços e níveis (ajuste de economia é aqui); entra em `Itens.ITENS` sozinho.
- `producao_erva.gd` lotes, fila, estoque e qualidade, sem tela. `ervateira.gd` junta tudo: prédio, pátio, luzes, reputação, save.
- `sala_ervateira.gd` interiores e máquinas; `painel_ervateira.gd` as oito abas; `icones_erva.gd` ícones 3D.
- `marca_erva.gd` e `rotulo_erva.gd` pacotes e rótulo; `encomendas_erva.gd`; `missoes_erva.gd`; `chimarrao.gd`; `festival_chimarrao.gd`.
- Ids com qualidade: `erva_fina` é a comum, `erva_fina_q2` a `erva_fina_q5` as melhores (o mesmo para `pac_` e `erva_cancheada`).
  Para achar o id sem a estrela: `ItensErva.base(id)`.
- Em scripts rodados com `--script` (testes, capturas) não use os tipos Ervateira, ProducaoErva etc.: eles puxam o autoload Som. Use Variant.
- Modelos: `blender/scripts/lugares/ervateira.py`. Símbolos da marca: `sitio/marcas/gerar_marcas.py`.
- Teste: `ferramentas/teste_ervateira.gd`. Fotos: `ferramentas/captura_ervateira.gd -- <pasta> [foto ...]`.
- Save: tudo na chave `ervateira`. Save antigo abre com a tapera e nada perdido. "Liberar tudo" abre o nível 3, as missões e um estoque.

## Economia (medida pelo teste, 9 pés, uma colheita)
Erva de sempre 405 pilas; ramos frescos 450; erva tradicional a granel 704; em pacote 812 (já com lenha e papel descontados).

## Feito
- [x] Tesoura de poda, ramo fresco e rebrota
- [x] Tapera e três níveis por fora e por dentro, com fumaça, fogo, máquinas, sons, luz de noite e estoque de verdade à vista
- [x] Lotes, fila, qualidade, produção em linha, ganchos de ferramenta
- [x] Seis variedades a granel e em pacote, com ícones próprios
- [x] Marca com prévia em 3D
- [x] Chimarrão com a própria erva e mate com os vizinhos
- [x] Dez missões e a cena da avó
- [x] Reputação, encomendas, contratos e prateleira no bolicho
- [x] Festival com concurso, cevadura, roda e feira
- [x] Liberar tudo, save antigo e teste automático

## Falta ou pode melhorar
- [ ] Medir o quadro por segundo em placa de vídeo real, com o nível 3 e o erval cheio
- [ ] Rever preços depois de o Gabriel jogar alguns dias
- [ ] Refazer as fotos do erval quando os modelos novos do pé entrarem
