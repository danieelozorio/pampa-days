# Som do Pampa Days
- `gerar.py`: sintetiza todos os sons e músicas (obra própria, CC0). É a base e a reserva.
- `importar_kenney.py`: troca efeitos pelos gravados da Kenney (Impact Sounds, Interface Sounds, RPG Audio; todos CC0). Baixe os três zips em kenney.nl, descompacte em `imp/`, `itf/` e `rpg/` e rode com essa pasta.
- `projeto/assets/som/musica_manha.ogg`: "Apple Cider", de Zane Little Music, CC0 (opengameart.org/content/apple-cider), convertido para mono 32 kHz.
- Ainda sintetizados: músicas da tarde, noite, chuva e casa (violão de milonga por Karplus-Strong, pad e melodia de gaita ou sino); ambientes; serra, regador, mate, cama, sino, splash e peixe. Para trocar por gravados CC0, ponha o `.ogg` com o mesmo nome em `projeto/assets/som/`.
- Bichos: gravados do pacote `audio/` de github.com/zenagrams/FarmAnimalsELLGame (CC0 no repositório, origem dos sons não informada; ver CREDITOS.md), convertidos para mono 32 kHz e cortados em 2,5 s. Não rode `gerar.py` por cima sem refazer isso: ele reescreve esses nomes.
- Bichos: cada um tem 3 variações feitas do mesmo áudio com a altura mudada (ffmpeg `asetrate`), e o jogo ainda varia tom e volume a cada vez.
- `musica_manha.ogg` sai de `costurar_laco.py` (tira o silêncio e emenda o fim no começo). `emenda.py` mede o salto de cada laço (até 4x é inaudível). Depois de `gerar.py`, rode `importar_kenney.py`; `gerar.py` regrava todos os efeitos sintetizados.
- Água: `amb_agua` toca perto do arroio no sítio, da cascata e da lagoa (`Som.atualizar(..., agua)`, `main._agua_perto`).
