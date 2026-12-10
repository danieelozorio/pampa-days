# Empacota a exportação web do Godot para o artifact: wasm e pck vão
# comprimidos (gzip) e em base64 dentro de arquivos .json, que o artifact serve;
# a página intercepta o fetch do Godot e entrega os bytes descompactados.
import gzip, base64, json, os, re, shutil, sys
web, out = sys.argv[1:3]
shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
CH = 7_000_000
partes = {}
for nome in ['index.wasm', 'index.pck']:
    raw = open(os.path.join(web, nome), 'rb').read()
    b = base64.b64encode(gzip.compress(raw, 9)).decode()
    lst = []
    for i in range(0, len(b), CH):
        fn = f"{nome.replace('.', '_')}_{i // CH}.json"
        json.dump(b[i:i + CH], open(os.path.join(out, fn), 'w'))
        lst.append(fn)
    partes[nome] = {'arquivos': lst, 'tamanho': len(raw), 'b64': len(b)}
    print(nome, len(raw), '->', len(b), lst)
for f in ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js']:
    shutil.copy(os.path.join(web, f), out)
html = open(os.path.join(web, 'index.html'), encoding='utf-8').read()
cfg = re.search(r'const GODOT_CONFIG = (\{.*?\});', html).group(1)
tpl = open(os.path.join(os.path.dirname(__file__), 'shell.html'), encoding='utf-8').read()
tpl = tpl.replace('/*CONFIG*/', cfg).replace('/*PARTES*/', json.dumps(partes))
open(os.path.join(out, 'index.html'), 'w', encoding='utf-8').write(tpl)
print('total', sum(os.path.getsize(os.path.join(out, f)) for f in os.listdir(out)) / 1e6, 'MB')
