# Créditos e licenças

## Código e modelos próprios
Código, cenas, scripts do Blender e modelos modelados por script: © Ozório. Todos os direitos reservados (a definir).

A Vila, o CTG, a mata, a lagoa, as Missões e os móveis das lojas (blender/scripts/lugares) são modelados por script.
Os 23 moradores usam o corpo e o esqueleto do Juca (ver o Tripo e o KayKit abaixo).

## Modelos gerados no Tripo AI (tripo3d.ai)
Juca (jogador), cavalo, "kit misto" de natureza (árvores, tocos, pedras, arbustos) e o umbu velho
e a borboleta-monarca partiram de modelos gerados no Tripo e foram reduzidos e retexturizados no Blender.
Pelos termos do Tripo, modelos feitos no plano gratuito são públicos e licenciados como CC BY 4.0
(exigem crédito: "Modelo gerado com Tripo AI"); nos planos pagos o uso comercial é privado e não exige crédito.
Confira o plano usado antes de publicar o jogo.

## Modelos gerados no Hunyuan3D-2 (Tencent)
A casa principal (nível 1) foi gerada pelo Daniel com o Hunyuan3D-2 rodando na máquina dele e preparada no Blender.
As casas dos níveis 2 e 3 (puxado e sobrado) e o celeiro vieram do Gabriel no mesmo formato; supomos que também são do Hunyuan3D-2 (a confirmar). O celeiro do nível 2 é um modelo do Tripo que o Gabriel mandou (`red barn 3d model.glb`, a versão com textura do `celeiro novo 2.glb`), recolorido com a prancha do jogo.
A cuia de chimarrão veio do Gabriel como malha branca (`white_mesh`, o formato de saída do Hunyuan3D-2; origem a confirmar) e foi pintada no Blender com cores tiradas de uma foto, sem usar a foto como textura. A tesoura de tosquia veio do mesmo jeito (malha branca do Gabriel) e foi pintada a partir de uma imagem de referência. O balde, a foice e a vara de pesca vieram do Gabriel já com textura (saída de gerador de modelos por IA; origem a confirmar) e foram reduzidos no Blender.
A licença do modelo (Tencent Hunyuan 3D 2.0 Community License) não vale na União Europeia, no Reino Unido e na Coreia do Sul
e pede licença da Tencent acima de 1 milhão de usuários por mês. Confira os termos antes de publicar o jogo.

## Modelos da galeria do Tripo (só uso pessoal, NÃO estão no repositório nem no site)
Baixados em 2026-12-24 por 5 moedas cada, reduzidos no Blender (textura 1K/2K, GLB). Autores de conta paga: a licença do Tripo só dá uso pessoal e não comercial (termos 5.2.3), então ficam apenas na versão local do Daniel (`D:\Pama days\modelos_pessoais\`). O jogo abre normalmente sem eles.
- `arvore_gamebae.glb` — "stylized tree 3d model", autor gamebae (selo Max): https://studio.tripo3d.ai/pt/3d-model/stylized-tree-with-broad-green-leaves-and-textured-brown-trunk-0cbc74f8-713d-454a-9991-901739d476f9
- `mulher_taverneira.glb` — "Tavern Keeper Woman – Free 3D Asset", autor SirFusselius (selo Pro): https://studio.tripo3d.ai/pt/3d-model/a-middle-aged-woman-wearing-historical-peasant-attire-consisting-of-a-1f3c199d-800c-4ecb-bc48-a44206c7b473
- `homem_barbudo.glb` — "man character 3d model", autor dennialdi (selo Starter), reduzido de 4,9 milhões para 16 mil faces: https://studio.tripo3d.ai/pt/3d-model/a-stylized-character-of-a-man-with-short-black-hair-and-a-beard-weari-a7374f92-a898-41e5-8ec0-7efc601e9333
- `arbusto_florido.glb` — "flowering shrub 3d model", autora Amanda (selo Pro), reduzido para 9 mil faces: https://studio.tripo3d.ai/pt/3d-model/flowering-shrub-with-white-petals-and-yellow-centers-green-leaves-mu-74c37b31-caa9-4f8c-b476-3b50e006f56a
O jogo carrega esses arquivos de `modelos_pessoais/` (raiz do repositório, no `.gitignore`) via `projeto/scripts/modelos_pessoais.gd`, se existirem: árvore e dois arbustos perto da casa. Sem a pasta, nada muda.

## Kits CC0 (domínio público, crédito opcional)
- KayKit Character Animations, RPG Tools Bits, Resource Bits e Furniture Bits (móveis dos interiores, projeto/assets/modelos/moveis_kaykit, textura repintada) — Kay Lousberg (kaylousberg.com)
- Kenney Building Kit, Nature Kit, Food Kit e Furniture Kit (móveis dos interiores, projeto/assets/modelos/moveis) — Kenney (kenney.nl)
- Stylized Nature MegaKit — Quaternius (quaternius.com)

## Fonte
Baloo 2 — Ek Type, SIL Open Font License 1.1 (projeto/assets/fontes/OFL.txt).
Rye — Sorkin Type Co, SIL Open Font License 1.1 (projeto/assets/fontes/OFL-Rye.txt); só nos títulos.

## Ícones e logotipo da interface
Os 14 ícones (`projeto/assets/interface/i_*.png`) e o logotipo (`l_pampa_days.png`) foram gerados no Gemini (Google) a pedido do Daniel, para uso neste jogo pessoal, e recortados com fundo transparente. Couro, costura, rebites e a grega são desenhados em código (`projeto/scripts/estilo_ui.gd`).

## Ícones dos itens (`projeto/assets/icones/`)
Pintados com o Gemini (modelo gemini-3-pro-image, "Nano Banana Pro"), gerados via ElevenLabs em 2026-12-24 e recortados do fundo magenta. Segunda leva (2026-12-25, incluindo as sementes e colheitas refeitas no traço realista) feita no app do Gemini (conta Plus do Ozório). Prompt: ícones de jogo de fazenda aconchegante, pintados à mão, contorno marrom, fundo magenta recortado por código. Níveis do machado e da picareta têm ícone próprio (`machado_2`, `picareta_2`, `picareta_3`). Uso no jogo, sem fins comerciais.
## Som e música (projeto/assets/som)
- Efeitos gravados (passos, enxada, machado, martelo, colher, semear, portas, baús, moedas, botões, painéis, erro, comemorar): Kenney (kenney.nl) — Impact Sounds, Interface Sounds e RPG Audio, CC0. Mapa em `som/importar_kenney.py`.
- Música da manhã: "Apple Cider", Zane Little Music, CC0 (opengameart.org/content/apple-cider).
- Bichos (vaca, porco, galinha, galo, ovelha, cachorro): pacote `audio/` de github.com/zenagrams/FarmAnimalsELLGame (repositório com licença CC0-1.0). O autor não diz de onde vieram os sons; o Ozório mandou usar mesmo assim (2026-12-24). Se alguém reclamar, troque esses seis arquivos (`vaca`, `porco`, `galinha_1/2`, `ovelha`, `cachorro`).
- O resto (músicas da tarde, noite, chuva, casa e das festas, ambientes, murmúrio e fogo das festas, serra, regador, mate, cama, sino) é gerado por código em `som/gerar.py`: obra própria do projeto, dedicada ao domínio público (CC0).
