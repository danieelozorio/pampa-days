# Prepara o projeto Godot a partir da cena exportada do protótipo three.js.
# uso: python3 -I prep.py cena.json pasta_do_projeto pasta_src_prototipo
import json, base64, sys, os, shutil
cena, proj, src = sys.argv[1:4]
d = json.load(open(cena))
tdir = os.path.join(proj, 'assets/texturas'); os.makedirs(tdir, exist_ok=True)
# nomes das texturas pintadas em código no protótipo
canvas_names = {'9126c222': 'chao', '24d63a69': 'agua', 'ff1b5a27': 'pintura', 'a26f5595': 'tabuas', 'c63d9f32': 'telhas', 'd1d91d27': 'pedra'}
names = {}
for uid, t in d['texs'].items():
    if t['url']:
        n = canvas_names[uid[:8]] + '.png'
        open(os.path.join(tdir, n), 'wb').write(base64.b64decode(t['url'].split(',', 1)[1]))
    else:
        n = t['file']
        shutil.copy(os.path.join(src, 'models/tex', n), os.path.join(tdir, n))
    names[uid] = n
shutil.copy(os.path.join(src, 'models/tex', d['leafTex']), os.path.join(tdir, d['leafTex']))
# mapa do chão (o mesmo desenho, usado no mapa da tela M)
open(os.path.join(tdir, 'mapa_chao.png'), 'wb').write(base64.b64decode(d['ground'].split(',', 1)[1]))
for t in d['texs'].values():
    t.pop('url', None)
d['texnames'] = names
d.pop('ground')
# dados de jogo (editáveis) em dados/mapa.json
os.makedirs(os.path.join(proj, 'dados'), exist_ok=True)
jogo = {k: d[k] for k in ['zones', 'fields', 'bridges', 'river', 'pond', 'orchardStops', 'leafSpots', 'lamps', 'keys', 'npcs', 'player', 'sunoff', 'animals', 'flies', 'leaves', 'buildings']}
jogo['zones'] = [{'nome': z[0], 'ret': z[1], 'descricao': z[2], 'no_jogo': z[3]} for z in d['zones']]
jogo['buildings'] = [dict({k: v for k, v in b.items() if k != 'mats'}, telhado='#' + d['mats'][b['mats'][1]]['color']) for b in d['buildings']]
jogo['colisao'] = ''.join(str(v) for v in d['sol'])
jogo['mascara'] = ''.join(str(v) for v in d['mask'])
jogo['largura'], jogo['altura'] = 64, 36
json.dump(jogo, open(os.path.join(proj, 'dados/mapa.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
json.dump(d, open(os.path.join(os.path.dirname(cena), 'cena_godot.json'), 'w'))
print('texturas:', sorted(os.listdir(tdir)))
