# Deixa as texturas do jogo mais nítidas: madeira, pedra, plantas, bichos e as casas.
#   python3 ferramentas/nitidez.py              (de dentro de projeto/) aplica em tudo da lista RECEITAS
#   python3 ferramentas/nitidez.py --forca 1.5  mais forte (1 = padrão, 0,5 = metade)
#   python3 ferramentas/nitidez.py --so tabuas,Leaves   só os arquivos cujo nome tem um desses pedaços
#   python3 ferramentas/nitidez.py --desfazer   volta as imagens originais
#   python3 ferramentas/nitidez.py --ver        só lista o que faria
#
# Pode rodar quantas vezes quiser: o script parte sempre da imagem ORIGINAL, que ele busca no git
# (o hash do original fica em ferramentas/nitidez.json). Se alguém regerar uma textura
# (outro script, Blender), a nova vira o original da próxima vez.
#
# O que cada receita faz na imagem:
#   ladrilho  texturas pequenas que repetem (128 px): aumenta 4x sem borrar as linhas retas.
#   foto      pedra, casca, cogumelo, chão: afia o detalhe fino e realça o contraste local.
#   casa      texturas grandes das casas (Hunyuan3D, vêm borradas): afia mais forte.
#   folhagem  folhas e flores com transparência: afia a cor e "vaza" a cor da folha para o fundo
#             transparente (sem isso as bordas ficam escuras/rosadas de longe, nos mipmaps).
#   bicho     pelagem e penas dos bichos: afia de leve (não pode virar ruído).
# E no .import de cada uma: liga os mipmaps (sem eles a textura "chia" e pisca de longe) e,
# nas folhagens, guarda a cobertura do recorte (a folha não some/afina de longe). Casa, bicho e foto
# passam a WebP com perda (q 0,9) no .pck, para o site não ficar mais pesado.
# O filtro anisotrópico (nitidez do chão e das paredes vistas de lado) é ligado em tempo de jogo
# por scripts/nitidez.gd e nos shaders (filter_linear_mipmap_anisotropic).
import argparse, hashlib, io, json, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
PROJETO = os.path.dirname(AQUI)
MANIFESTO = os.path.join(AQUI, 'nitidez.json')

T = 'assets/texturas/'
A = 'assets/modelos/animais/'
RECEITAS = {
    # madeira, tijolo, telha e pintura (pequenas, repetem)
    T + 'tabuas.png': 'ladrilho', T + 'telhas.png': 'ladrilho',
    T + 'pedra.png': 'ladrilho', T + 'pintura.png': 'ladrilho',
    # pedras, casca de árvore, cogumelos
    T + 'Rocks_Diffuse.png': 'foto', T + 'PathRocks_Diffuse.png': 'foto',
    T + 'Bark_NormalTree.png': 'foto', T + 'Mushrooms.png': 'foto',
    T + 'natureza_misto.png': 'foto', T + 'natureza_umbu.png': 'foto',
    # plantas com recorte
    T + 'Leaves.png': 'folhagem', T + 'Leaves_NormalTree_C.png': 'folhagem',
    T + 'Leaf_Pine_C.png': 'folhagem', T + 'Grass.png': 'folhagem',
    T + 'Flowers.png': 'folhagem', T + 'leaf_atlas.png': 'folhagem',
    A + 'borboleta_asa.png': 'folhagem',
    # casas (o celeiro tem script próprio: blender/scripts/celeiro_*.py)
    'assets/modelos/sitio/casa_Image_0.jpg': 'casa',
    'assets/modelos/sitio/casa_n2_Image_0.jpg': 'casa',
    'assets/modelos/sitio/casa_n3_Image_0.jpg': 'casa',
}
for b in ['cao_filhote', 'cao_pastor', 'cao_pingo', 'porco_rosa'] + \
         ['galinha_' + c for c in ['amarela', 'branca', 'carijo', 'pintada', 'preta', 'ruiva']] + \
         ['ovelha_' + c for c in ['branca', 'marrom', 'preta']] + \
         ['vaca_' + c for c in ['avermelhada', 'caramelo', 'marrom', 'preta']]:
    RECEITAS[A + b + '.png'] = 'bicho'

# Só liga os mipmaps (são dados para o shader, a imagem fica como está).
# (grama_detalhe e terra_detalhe ficam SEM mipmap de propósito: o terreno.gdshader tira o relevo das
# folhas pela diferença entre pixels vizinhos, e o mipmap apaga esse relevo.)
SO_MIPMAPS = [
    'assets/modelos/sitio/relevo/chiqueiro_n2_relevo.png',
    'assets/modelos/sitio/relevo/estabulo_n2_relevo.png',
    'assets/modelos/sitio/relevo/galinheiro_n2_relevo.png',
]
LIMIAR_RECORTE = 0.2   # alpha_scissor_threshold dos materiais de planta (mat_arvores_*, mat_vegetacao_*)


# ---------- git: guardar e achar o original ----------
def git(*args, entrada=None):
    return subprocess.run(['git', *args], cwd=PROJETO, input=entrada, capture_output=True, check=True).stdout

def hash_git(dados):
    return git('hash-object', '-w', '--stdin', entrada=dados).decode().strip()

def ler_manifesto():
    if os.path.exists(MANIFESTO):
        with open(MANIFESTO) as f:
            return json.load(f)
    return {}


# ---------- filtros ----------
def com_volta(img, borda, repete, fn):
    """Aplica fn com uma margem em volta: dando a volta (textura que repete, sem emenda) ou esticando a borda."""
    a = np.asarray(img)
    modo = 'wrap' if repete else 'edge'
    pad = ((borda, borda), (borda, borda)) + (((0, 0),) if a.ndim == 3 else ())
    g = fn(Image.fromarray(np.pad(a, pad, mode=modo)))
    return g.crop((borda, borda, borda + img.width, borda + img.height))

def afiar(img, raio, quanto, limiar, repete):
    return com_volta(img, int(raio * 3) + 2, repete,
                     lambda i: i.filter(ImageFilter.UnsharpMask(raio, int(quanto), limiar)))

def contraste_local(img, quanto, repete):
    # "clarity": afia com raio grande e pouca força, dá volume sem estourar as cores
    return afiar(img, max(img.width, img.height) / 80, quanto, 2, repete)

def aumentar(img, vezes, repete):
    borda = 4
    a = np.asarray(img)
    pad = ((borda, borda), (borda, borda)) + (((0, 0),) if a.ndim == 3 else ())
    p = Image.fromarray(np.pad(a, pad, mode='wrap' if repete else 'edge'))
    # as linhas dessas texturas são retas e duras: cresce sem misturar (vizinho mais próximo) e só
    # arredonda o degrau com um borrão de 1 px; Lanczos aqui deixaria a tábua embaçada
    p = p.resize((p.width * vezes, p.height * vezes), Image.NEAREST).filter(ImageFilter.GaussianBlur(vezes * 0.3))
    b = borda * vezes
    return p.crop((b, b, b + img.width * vezes, b + img.height * vezes))

def vazar_cor(rgba, passos=48):
    """Pinta o fundo transparente com a cor da folha mais próxima (alpha fica igual)."""
    a = np.asarray(rgba).astype(np.float32)
    cor, alfa = a[..., :3].copy(), a[..., 3]
    cheio = alfa > 8
    if cheio.all() or not cheio.any():
        return rgba
    for _ in range(passos):
        soma = np.zeros_like(cor); n = np.zeros(alfa.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            m = np.roll(cheio, (dy, dx), (0, 1))
            soma += np.roll(cor, (dy, dx), (0, 1)) * m[..., None]; n += m
        novo = (~cheio) & (n > 0)
        if not novo.any():
            break
        cor[novo] = soma[novo] / n[novo][:, None]
        cheio = cheio | novo
    cor[~cheio] = cor[cheio].mean(0)
    return Image.fromarray(np.dstack([cor, alfa]).clip(0, 255).astype(np.uint8), 'RGBA')

def so_cor(img, fn):
    """Aplica fn só no RGB e devolve o alpha original."""
    if img.mode != 'RGBA':
        return fn(img.convert('RGB'))
    r, g, b, a = img.split()
    return Image.merge('RGBA', (*fn(Image.merge('RGB', (r, g, b))).split(), a))

def melhorar(img, receita, repete, f):
    if receita == 'ladrilho':
        img = aumentar(img, 4, repete)
        return so_cor(img, lambda c: afiar(c, 1.5, 60 * f, 1, repete))
    if receita == 'foto':
        return so_cor(img, lambda c: contraste_local(afiar(c, 1.0, 70 * f, 2, repete), 18 * f, repete))
    if receita == 'casa':
        return so_cor(img, lambda c: contraste_local(afiar(c, 1.6, 110 * f, 2, repete), 20 * f, repete))
    if receita == 'folhagem':
        img = vazar_cor(img.convert('RGBA'))
        return so_cor(img, lambda c: afiar(c, 1.0, 60 * f, 2, repete))
    if receita == 'bicho':
        return so_cor(img, lambda c: afiar(c, 0.8, 45 * f, 6, repete))
    raise ValueError(receita)


# ---------- .import ----------
def ajustar_import(caminho, folhagem, compacta=False):
    imp = os.path.join(PROJETO, caminho + '.import')
    if not os.path.exists(imp):
        return False
    txt = antes = open(imp).read()
    def por(chave, valor):
        nonlocal txt
        if re.search(rf'^{re.escape(chave)}=', txt, re.M):
            txt = re.sub(rf'^{re.escape(chave)}=.*$', f'{chave}={valor}', txt, flags=re.M)
        else:
            txt = re.sub(r'^(mipmaps/limit=.*)$', rf'\1\n{chave}={valor}', txt, flags=re.M)
    por('mipmaps/generate', 'true')
    if compacta and re.search(r'^compress/mode=0$', txt, re.M):   # só as "sem perda"; VRAM fica
        # WebP com perda (qualidade 0,9): imagem de pintura/foto não mostra diferença, e o build web
        # fica bem menor (sem perda, cada textura afiada de 1024 pesava até 4x mais no .pck)
        por('compress/mode', '1')
        por('compress/lossy_quality', '0.9')
    if folhagem:
        por('mipmaps/preserve_alpha_test_coverage', 'true')
        por('mipmaps/alpha_test_threshold', LIMIAR_RECORTE)
    if txt != antes:
        open(imp, 'w').write(txt)
    return txt != antes


def gravar(img, caminho):
    buf = io.BytesIO()
    if caminho.lower().endswith('.jpg'):
        img.convert('RGB').save(buf, 'JPEG', quality=88, subsampling=0)
    else:
        img.save(buf, 'PNG', optimize=True)
    return buf.getvalue()

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--forca', type=float, default=1.0)
    ap.add_argument('--so', default='')
    ap.add_argument('--desfazer', action='store_true')
    ap.add_argument('--ver', action='store_true')
    o = ap.parse_args()
    filtro = [s for s in o.so.split(',') if s]
    man = ler_manifesto()
    for caminho, receita in RECEITAS.items():
        if filtro and not any(s in caminho for s in filtro):
            continue
        cheio = os.path.join(PROJETO, caminho)
        atual = open(cheio, 'rb').read()
        h_atual = hash_git(atual)
        reg = man.get(caminho)
        original = None
        if reg and reg['saida'] == h_atual:
            try:
                original = git('cat-file', 'blob', reg['original'])
            except subprocess.CalledProcessError:
                print('  original não está no git, uso a atual:', caminho)
        if original is None:
            original = atual          # nunca passou pelo script, ou foi regerada depois
            reg = {'original': h_atual}
        if o.ver:
            print(f'{receita:9s} {caminho}  ({"já afiada" if reg.get("saida") == h_atual else "original"})')
            continue
        if o.desfazer:
            open(cheio, 'wb').write(original)
            man.pop(caminho, None)
            print('desfeito', caminho)
            continue
        img = Image.open(io.BytesIO(original))
        tem_alfa = 'A' in img.getbands() or 'transparency' in img.info
        img = img.convert('RGBA' if tem_alfa else 'RGB')
        repete = caminho.startswith(T)
        dados = gravar(melhorar(img, receita, repete, o.forca), caminho)
        open(cheio, 'wb').write(dados)
        man[caminho] = {'receita': receita, 'forca': o.forca, 'original': reg['original'], 'saida': hash_git(dados)}
        ajustar_import(caminho, receita == 'folhagem', receita in ('casa', 'bicho', 'foto'))
        print(f'{receita:9s} {caminho}  {len(original) // 1024} KB -> {len(dados) // 1024} KB')
    if not o.ver and not o.desfazer:
        for caminho in SO_MIPMAPS:
            if (not filtro or any(s in caminho for s in filtro)) and ajustar_import(caminho, False):
                print('mipmaps ', caminho)
    if not o.ver:
        with open(MANIFESTO, 'w') as f:
            json.dump(dict(sorted(man.items())), f, indent=1, ensure_ascii=False)
            f.write('\n')

if __name__ == '__main__':
    main()
