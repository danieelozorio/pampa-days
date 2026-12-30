# Pampa Days — contexto para o Claude

Jogo de fazenda aconchegante em 3D com tema gaúcho, em Godot 4.8 (o mesmo do site em `.github/workflows/site.yml`; não abra em outra versão). Daniel Ozório (GitHub `danieelozorio`) é o diretor do projeto.
Tudo em português: código (nomes de variáveis e funções), comentários, LEIAME, mensagens de commit.

## Como trabalhamos (duas pessoas ao mesmo tempo)
O Daniel e outro colaborador pedem trabalho ao Claude ao mesmo tempo, cada um na própria sessão na nuvem.
O `main` é o ponto de encontro: o que um faz tem que chegar logo ao `main` para o outro ver.
- **Começo da sessão:** o hook `.claude/hooks/session-start.sh` junta o `origin/main` no branch e lista as
  novidades. Leia a lista: pode ser que o outro mexeu no mesmo lugar.
- **Antes de cada pedido:** `git fetch origin main && git merge origin/main` de novo (a sessão pode estar aberta há horas).
- **Ao terminar cada pedido** (sem esperar o usuário pedir):
  1. `git fetch origin main && git merge origin/main`; em conflito, junte as duas versões (nunca jogue fora
     o trabalho do outro) e conte ao usuário o que juntou.
  2. Rode o teste sem tela da parte que mudou (lista abaixo).
  3. Commit, `git push -u origin <branch>`.
  4. Abra o PR para o `main` (`gh api repos/danieelozorio/pampa-days/pulls -f head=<branch> -f base=main ...`)
     e faça o merge na hora: `gh api -X PUT repos/danieelozorio/pampa-days/pulls/<n>/merge -f merge_method=merge`.
     Os dois combinaram assim: não precisa esperar revisão.
  5. Diga ao usuário o link do PR. O merge no `main` também publica o site
     (https://danieelozorio.github.io/pampa-days/, `.github/workflows/site.yml`).
  Depois continue no mesmo branch; o próximo pedido vira outro PR.
- Se o teste falhar ou o merge der conflito que você não sabe resolver, não faça o merge: explique ao usuário.
- `main.gd` e `hud.gd` são grandes e os dois mexem neles: mudanças pequenas e PRs frequentes evitam conflito.
- Commits com título descritivo em português, dizendo o que mudou no jogo (veja `git log`).
- Ao mudar algo que o LEIAME descreve, atualize `projeto/LEIAME.md` ou `blender/LEIAME.md` no mesmo commit.

## Ferramentas na nuvem
O ambiente instala tudo com `preparar_nuvem.sh` (veja o README). Se faltar algo, rode `bash preparar_nuvem.sh`.
- Godot: `godot --headless --path projeto --script res://ferramentas/teste_<x>.gd` roda os testes sem tela
  (teste_salvar, teste_bichos, teste_limpeza, teste_obras, teste_estacoes, teste_movimento, teste_liberar, teste_colisao, teste_interiores, teste_cuia, teste_tesoura, teste_clique, teste_porta_clique, teste_predios, teste_pesca, teste_lugares, teste_vida, teste_festas, teste_som, teste_cavalo, teste_painel, teste_telas, teste_mina, teste_abelhas, teste_silvestres, teste_gato_patos, teste_pa, teste_regador, teste_acampamento, teste_mocas, teste_proporcao, teste_graficos, teste_relevo, teste_rugosidade, teste_oclusao, teste_luzes, teste_atmosfera, teste_reflexos, teste_particulas, teste_volumetrica, teste_desfoque, teste_cor, teste_erva, teste_ervateira).
  Ao criar algo novo que se destrava no jogo, inclua em `main.liberar_tudo()` (botão Jogo → Liberar tudo, que só aparece no modo de teste: web com ?teste, --teste no Windows, ou o executável do preset "Windows teste").
- Exportar: `godot --headless --path projeto --export-release "Windows" ../build/windows/PampaDays.exe`
  (presets Web, Windows, Linux e "Windows teste", com o modo de teste ligado, em `projeto/export_presets.cfg`). `build/` fica fora do git.
- Se o Godot mudar `.import` ou cenas sem você ter mexido nelas, desfaça antes de commitar
  (`git checkout -- <arquivo>`): costuma ser só o editor regravando.
- Blender: `import bpy` funciona direto no Python (bpy 5.3.1). Scripts em `blender/scripts/`,
  uso `python3 <script>.py -- <pasta_saida>`; detalhes em `blender/LEIAME.md`.
- Modelos brutos do Tripo (100+ MB) não estão no repositório; peça o arquivo quando um script precisar dele.

## Onde está cada coisa
- `projeto/` — jogo Godot (leia `projeto/LEIAME.md`: controles, laço da roça, bichos, consertos).
- `projeto/scripts/graficos/` — um módulo por efeito gráfico (presets em `scripts/graficos.gd`; veja "Gráficos" no LEIAME).
- `projeto/scripts/ervateira/` — expansão "Do Erval ao Chimarrão" (leia `projeto/ERVATEIRA.md`).
- `blender/` — scripts que geram os modelos (.glb) e prévias.
- `sitio/gerar.py` → `kit.json` → `projeto/ferramentas/construir_sitio.gd` monta `cenas/Mundo.tscn`.
- `sitio/lugares.py` → `projeto/dados/lugar_<id>.json`: Vila, CTG, mata, lagoa, Missões e Acampamento Farroupilha (`lugares.gd`, `acampamento.gd`, `atividades.gd`, `paineis.gd`, `salas_lugares.gd`).
- `.claude/agents/mapas.md` — agente só dos mapas: passe a ele os pedidos de mapa (lugar novo, ruas, prédios, relevo, moradores, fotos do mapa).
- `migracao/`, `prototipo-web/` — histórico do protótipo three.js, só referência.
- Créditos e licenças: `CREDITOS.md` (atualize ao trazer modelo novo do Tripo ou de kit).

## Pendências (atualize ao resolver)
- Casa: os três níveis agora são do kit da Vila (`blender/scripts/lugares/casa_vila.py`); os Hunyuan3D antigos saíram do jogo (scripts em `casas_tripo/` ficam só de referência).
- Licença do Hunyuan3D-2 (ver `CREDITOS.md`): conferir antes de publicar o jogo.
- Cavalo: vem de presente do Valdomiro (CTG) depois de consertar o estábulo; outros cavalos além do primeiro ainda não.
