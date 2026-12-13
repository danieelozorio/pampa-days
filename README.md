# Pampa Days: A Southern Farm Life

Jogo de fazenda aconchegante em 3D com tema gaúcho, feito em Godot 4.7 (renderer Compatibility, roda no navegador).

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

## O que fica fora do repositório
Modelos brutos do Tripo (100+ MB), zips dos kits CC0 e a exportação web são grandes e podem ser gerados ou baixados de novo; estão no `.gitignore`.

Créditos e licenças: [CREDITOS.md](CREDITOS.md).

## Jogar no navegador
O jogo fica em **https://danieelozorio.github.io/pampa-days/**. A cada push na `main`, a automação
`.github/workflows/site.yml` exporta o Godot (web, sem threads) e publica o site sozinha em poucos minutos.
