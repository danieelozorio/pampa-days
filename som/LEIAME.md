# Som do Pampa Days
- `gerar.py`: sintetiza todos os sons e músicas (obra própria, CC0). É a base e a reserva.
- `importar_kenney.py`: troca efeitos pelos gravados da Kenney (Impact Sounds, Interface Sounds, RPG Audio; todos CC0). Baixe os três zips em kenney.nl, descompacte em `imp/`, `itf/` e `rpg/` e rode com essa pasta.
- `projeto/assets/som/musica_manha.ogg`: "Apple Cider", de Zane Little Music, CC0 (opengameart.org/content/apple-cider), convertido para mono 32 kHz.
- Ainda sintetizados: músicas da tarde, noite, chuva e casa; ambientes; serra, regador, mate, cama, sino. Para trocar por gravados CC0, ponha o `.ogg` com o mesmo nome em `projeto/assets/som/`.
- Bichos: gravados do pacote `audio/` de github.com/zenagrams/FarmAnimalsELLGame (CC0 no repositório, origem dos sons não informada; ver CREDITOS.md), convertidos para mono 32 kHz e cortados em 2,5 s. Não rode `gerar.py` por cima sem refazer isso: ele reescreve esses nomes.
