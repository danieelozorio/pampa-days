# Pampa Days: A Southern Farm Life

Jogo de fazenda aconchegante em 3D com tema gaúcho, feito em Godot 4.8 (renderer Compatibility, roda no navegador).

## Pastas
- `projeto/` — projeto Godot. Veja `projeto/LEIAME.md` para abrir no editor web e jogar.
- `blender/` — scripts que modelam e preparam os modelos no Blender, arquivos .blend/.glb e prévias. Veja `blender/LEIAME.md`.
- `sitio/` — gerador do layout do sítio (`gerar.py` → `kit.json`/cena).
- `migracao/` — scripts usados para migrar do three.js e empacotar a exportação web.
- `prototipo-web/` — protótipos antigos (canvas 2D e three.js), só como referência.

## Abrir sem instalar nada
1. Baixe este repositório como zip (botão **Code → Download ZIP**) ou compacte a pasta `projeto/`.
2. Abra https://editor.godotengine.org/releases/latest/ e importe o zip.
3. F5 para jogar.

## Trabalhar com o Claude Code na nuvem
Cada pessoa cria, na própria conta, um ambiente para este repositório em claude.ai/code:
1. Rede: acesso limitado, com gerenciadores de pacote e mais `github.com`,
   `release-assets.githubusercontent.com` e `objects.githubusercontent.com`.
2. Setup script: cole o conteúdo de [`preparar_nuvem.sh`](preparar_nuvem.sh) (instala o Blender como módulo
   Python e o Godot 4.8 com exportação para Windows, Linux e Web).

O jeito de trabalhar (branches, PRs, testes) está no [CLAUDE.md](CLAUDE.md).

## O que fica fora do repositório
Modelos brutos do Tripo (100+ MB), zips dos kits CC0 e a exportação web são grandes e podem ser gerados ou baixados de novo; estão no `.gitignore`.

Créditos e licenças: [CREDITOS.md](CREDITOS.md).

## Jogar no navegador
O jogo fica em **https://danieelozorio.github.io/pampa-days/**. A cada push na `main`, a automação
`.github/workflows/site.yml` exporta o Godot (web, sem threads) e publica o site sozinha em poucos minutos.

## Versão Windows
O export já funciona (PampaDays.exe, ~190 MB, pck embutido). Na nuvem: `godot --headless --path projeto --export-release "Windows" ../build/windows/PampaDays.exe`. No GitHub: Actions → "Gerar versão Windows" → Run workflow; o zip fica em Artifacts.
Para rodar o .exe sem tocar no save de verdade (testes): `PampaDays.exe -- --save-teste` ou variável `PAMPA_SAVE_TESTE=1` (grava em pampa_days_teste.json).
