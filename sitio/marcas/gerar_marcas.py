"""Símbolos da marca da ervateira (desenho próprio): SVG -> PNG branco com transparência em projeto/assets/interface/marcas.
Uso: python3 gerar_marcas.py <pasta_saida>   (precisa do Chromium do Playwright: node)"""
import math, os, subprocess, sys, tempfile, json

def folha(x, y, a, c=46, l=15):
    return f'<g transform="translate({x} {y}) rotate({a})"><path d="M0 0C{l} {-c*.3} {l} {-c*.75} 0 {-c}C{-l} {-c*.75} {-l} {-c*.3} 0 0Z"/><path d="M0 -6V{-c+8}" stroke="#000" stroke-width="2.6" fill="none"/></g>'

S = {}
S['cuia'] = '''<path d="M74 92C58 116 52 142 62 168C72 196 98 214 126 214C156 214 182 196 190 168C198 142 192 116 178 92Z"/>
<path d="M70 74H182Q190 74 190 82T182 92H70Q62 92 62 82T70 74Z"/><path d="M84 116H168" stroke="#000" stroke-width="6"/><path d="M78 126C100 138 152 138 174 126" stroke="#000" stroke-width="4" fill="none"/>
<path d="M136 72L188 22" stroke="#fff" stroke-width="10" stroke-linecap="round"/><path d="M182 26L206 20" stroke="#fff" stroke-width="13" stroke-linecap="round"/>
<path d="M96 70C100 52 124 48 134 70Z"/><g transform="translate(126 182)">''' + ''.join(folha(0, 6, a, 40, 11).replace('<path d="M0 0', '<path fill="#000" d="M0 0') for a in (-50, 0, 50)) + '</g>'
S['cavalo'] = '''<path d="M84 226C80 196 92 176 100 156C88 160 72 172 62 170C50 168 42 156 46 146C52 128 72 112 84 92C90 78 92 66 104 56L102 34L120 48C150 44 180 58 196 88C214 122 214 176 206 226Z"/>
<path d="M124 52C156 70 172 112 170 226" stroke="#000" stroke-width="7" fill="none"/><path d="M140 58C176 84 188 130 188 224M156 70C192 104 202 150 202 210" stroke="#000" stroke-width="4" fill="none"/>
<circle cx="102" cy="88" r="6" fill="#000"/><circle cx="58" cy="150" r="4" fill="#000"/><path d="M62 124L112 116M96 68L104 154" stroke="#000" stroke-width="5" fill="none"/>'''
S['galpao'] = '''<path d="M20 120L128 44L236 120L224 134L128 68L32 134Z"/><path d="M44 134L128 76L212 134V212H44Z"/><path d="M98 212V146H158V212Z" fill="#000"/><path d="M103 150H153V210H103Z"/>
<path d="M103 150L153 210M153 150L103 210M128 150V210" stroke="#000" stroke-width="5"/><circle cx="128" cy="116" r="13" fill="#000"/><path d="M56 150H86V178H56ZM170 150H200V178H170Z" fill="#000"/><path d="M71 150V178M56 164H86M185 150V178M170 164H200" stroke="#fff" stroke-width="4"/><path d="M178 78V44H198V92Z"/><path d="M188 36C180 26 200 22 192 10" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round"/>'''
S['erveira'] = '<path d="M128 232V88" stroke="#fff" stroke-width="9" stroke-linecap="round"/>' + folha(128, 96, 0, 76, 24) + ''.join(folha(128, y, a, c, l) for y, a, c, l in ((120, -58, 78, 23), (128, 58, 78, 23), (160, -66, 82, 24), (168, 66, 82, 24), (200, -72, 76, 22), (208, 72, 76, 22))) + ''.join(f'<circle cx="{x}" cy="{y}" r="7"/>' for x, y in ((112, 224), (146, 226), (124, 240)))
S['araucaria'] = '<path d="M121 238L125 60H131L136 238Z"/>' + ''.join(f'<path d="M128 {y+16}C{128+s*w*.5} {y+26} {128+s*w*.85} {y+14} {128+s*w} {y-12}" stroke="#fff" stroke-width="6" fill="none"/><ellipse cx="{128+s*w}" cy="{y-14}" rx="{r}" ry="{r*.55}"/><ellipse cx="{128+s*w*.62}" cy="{y-2}" rx="{r*.8}" ry="{r*.45}"/>' for s in (-1, 1) for y, w, r in ((48, 50, 26), (76, 78, 30), (106, 60, 24))) + '<ellipse cx="128" cy="34" rx="40" ry="18"/><path d="M70 238H186" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
S['sol'] = '<path d="M56 164A72 72 0 0 1 200 164Z"/>' + ''.join(f'<path d="M128 164L{128+math.cos(a+.07)*118:.0f} {164-math.sin(a+.07)*118:.0f}L{128+math.cos(a-.07)*118:.0f} {164-math.sin(a-.07)*118:.0f}Z" mask="url(#fora)"/>' for a in (math.pi*k/10 for k in range(11))) + '<path d="M20 176H236M44 194H212M72 212H184" stroke="#fff" stroke-width="8" stroke-linecap="round"/>'
S['chapeu'] = '''<path d="M12 158C40 146 60 148 76 152C78 116 82 84 100 74C112 68 120 80 130 80C140 80 146 68 158 74C176 84 180 116 182 152C198 148 216 146 244 158C222 186 172 198 128 198C84 198 34 186 12 158Z"/>
<path d="M76 136C108 150 150 150 181 136L182 152C150 166 106 166 76 152Z" fill="#000"/><path d="M130 82C126 96 126 108 130 122" stroke="#000" stroke-width="4" fill="none"/><path d="M92 194C96 222 116 236 128 236C140 236 160 222 164 194" stroke="#fff" stroke-width="5" fill="none"/>'''
S['quero_quero'] = '''<path d="M52 84L18 92L52 98C54 124 74 146 98 160C126 176 176 170 236 150L196 142C182 112 144 98 112 96C106 84 104 70 88 62C70 54 54 66 52 84Z"/>
<path d="M88 62C102 48 120 42 140 44C122 50 108 60 100 72Z"/><circle cx="72" cy="82" r="6" fill="#000"/><path d="M62 100C70 116 86 122 104 116" stroke="#000" stroke-width="8" fill="none"/><path d="M110 116C140 118 168 128 196 146C168 158 132 154 110 116Z" fill="none" stroke="#000" stroke-width="5"/>
<path d="M126 170L122 228M150 170L156 228" stroke="#fff" stroke-width="6"/><path d="M106 228H136M142 228H172" stroke="#fff" stroke-width="6" stroke-linecap="round"/>'''
S['pampa'] = '''<circle cx="172" cy="84" r="30"/><path d="M14 150C60 116 100 120 136 142C172 160 206 140 242 132V168C190 170 150 190 96 176C62 168 36 164 14 170Z"/><path d="M14 184C60 178 90 196 140 194C180 192 214 178 242 180V206C190 222 70 224 14 206Z"/>
<path d="M66 134V104" stroke="#fff" stroke-width="7"/><path d="M34 104C30 84 48 72 66 72C86 72 102 86 98 104C84 112 48 112 34 104Z"/><path d="M116 68q8 -9 16 0q8 -9 16 0M96 48q6 -7 12 0q6 -7 12 0" stroke="#fff" stroke-width="4" fill="none"/>'''
S['ferradura'] = '''<path d="M66 224L46 214C22 150 30 40 128 34C226 40 234 150 210 214L190 224L172 214C194 160 192 88 128 84C64 88 62 160 84 214Z"/>''' + ''.join(f'<rect x="{x-5}" y="{y-9}" width="10" height="18" rx="3" fill="#000" transform="rotate({r} {x} {y})"/>' for x, y, r in ((56, 176, -8), (52, 138, 2), (62, 100, 24), (88, 70, 50), (168, 70, -50), (194, 100, -24), (204, 138, -2), (200, 176, 8))) + '<g transform="translate(128 190)">' + ''.join(folha(0, 0, a, 58, 15) for a in (-38, 0, 38)) + '</g>'

if __name__ == '__main__':
    saida = os.path.abspath(sys.argv[1]); os.makedirs(saida, exist_ok=True)
    itens = {}
    for k, corpo in S.items():
        # o preto da arte é recorte: vira transparência pela máscara de luminância
        itens[k] = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"><defs><mask id="fora"><rect width="256" height="256" fill="#fff"/><path d="M42 164A86 86 0 0 1 214 164Z" fill="#000"/></mask>
<mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256"><g fill="#fff">{corpo}</g></mask></defs><rect width="256" height="256" fill="#fff" mask="url(#m)"/></svg>'''
    js = '''const {chromium}=require('playwright');const it=JSON.parse(require('fs').readFileSync(process.argv[2]));(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:256,height:256}});
for(const k in it){await p.setContent('<style>*{margin:0}body{background:transparent}</style>'+it[k]);await p.screenshot({path:process.argv[3]+'/'+k+'.png',omitBackground:true});}await b.close()})()'''
    d = tempfile.mkdtemp(); open(d + '/a.js', 'w').write(js); json.dump(itens, open(d + '/i.json', 'w'))
    subprocess.run(['node', d + '/a.js', d + '/i.json', saida], check=True)
