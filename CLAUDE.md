# Pampa Days — contexto para o Claude

Jogo de fazenda aconchegante em 3D com tema gaúcho, em Godot 4.7. Ozório é o diretor do projeto.
Tudo em português: código (nomes de variáveis e funções), comentários, LEIAME, mensagens de commit.

## Como trabalhamos
- Duas pessoas pedem trabalho ao Claude, cada uma na própria sessão na nuvem.
- Cada sessão trabalha num branch `claude/...` e abre PR para o `main`. O merge é feito pelo diretor.
- Antes de começar, traga o `main` mais recente (`git fetch origin main && git merge origin/main`),
  porque a outra pessoa pode ter mudado o mesmo arquivo. `main.gd` e `hud.gd` são grandes e muito mexidos:
  prefira mudanças pequenas e separadas.
- Commits com título descritivo em português, dizendo o que mudou no jogo (veja `git log`).
- Ao mudar algo que o LEIAME descreve, atualize `projeto/LEIAME.md` ou `blender/LEIAME.md` no mesmo commit.

## Ferramentas na nuvem
O ambiente instala tudo com `preparar_nuvem.sh` (veja o README). Se faltar algo, rode `bash preparar_nuvem.sh`.
- Godot: `godot --headless --path projeto --script res://ferramentas/teste_<x>.gd` roda os testes sem tela
  (teste_salvar, teste_bichos, teste_limpeza, teste_obras, teste_estacoes, teste_movimento).
- Exportar: `godot --headless --path projeto --export-release "Windows" ../build/windows/PampaDays.exe`
  (presets Web, Windows e Linux em `projeto/export_presets.cfg`). `build/` fica fora do git.
- Abrir o projeto no Godot 4.7.2 reescreve alguns `.glb.import` (tira uma opção nova); não commite isso
  sem querer: `git checkout -- projeto/assets` se só isso mudou.
- Blender: `import bpy` funciona direto no Python (bpy 5.3.1). Scripts em `blender/scripts/`,
  uso `python3 <script>.py -- <pasta_saida>`; detalhes em `blender/LEIAME.md`.
- Modelos brutos do Tripo (100+ MB) não estão no repositório; peça o arquivo quando um script precisar dele.

## Onde está cada coisa
- `projeto/` — jogo Godot (leia `projeto/LEIAME.md`: controles, laço da roça, bichos, consertos).
- `blender/` — scripts que geram os modelos (.glb) e prévias.
- `sitio/gerar.py` → `kit.json` → `projeto/ferramentas/construir_sitio.gd` monta `cenas/Mundo.tscn`.
- `migracao/`, `prototipo-web/` — histórico do protótipo three.js, só referência.
- Créditos e licenças: `CREDITOS.md` (atualize ao trazer modelo novo do Tripo ou de kit).
