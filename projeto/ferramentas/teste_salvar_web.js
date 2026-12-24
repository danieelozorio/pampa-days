// Teste do save no navegador (localStorage), com o Chromium do Playwright:
//   godot --headless --path projeto --export-release Web /tmp/web/index.html
//   (cd /tmp/web && python3 -m http.server 8765 &) ; NODE_PATH=$(npm root -g) node projeto/ferramentas/teste_salvar_web.js
// Põe um save "mais novo" estragado e uma cópia boa; o jogo tem que abrir sem erro e regravar o bom.
const { chromium } = require('playwright');
const ruins = {
  // o save vale e o Juca vai para a porteira: esperamos dia 8, pilas 123 e jogador em x 53
  'posição absurda': { jogador: [99999, 2, 0], _porteira: true },
  'mochila de tipo errado': { mochila: 'lixo' },
  // um lugar da estrada com posição absurda: o Juca chega pela entrada da vila (x 38.8), o resto do save fica
  'vila com x absurdo': { lugar: ['vila', 99999, 5, 0], _vila: true },
  // este é só saneado (o quadrado some, o resto do save mais novo vale): esperamos dia 8 e sem o quadrado 9999
  'quadrado fora do mapa': { arado: [[9999, 3]], _saneia: true },
};
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] });
  let falhas = 0;
  for (const [nome, estrago] of Object.entries(ruins)) {
    const p = await b.newPage();
    const erros = [];
    p.on('console', m => { if (/SCRIPT ERROR|Parse Error/i.test(m.text())) erros.push(m.text()); });
    p.on('pageerror', e => erros.push('PAGEERR ' + e.message));
    const bom = { versao: 1, seq: 5, salvo_em: 100, dia: 7, minuto: 480, pilas: 123, balde: 0, sel: 0, mochila: [null], materiais: {}, caixa: {}, niveis: {}, jogador: [20, 16, 0], consertos: [], arado: [], molhado: [], plantas: [], removidos: [], golpes: {} };
    const saneia = !!estrago._saneia; delete estrago._saneia;
    const porteira = !!estrago._porteira; delete estrago._porteira;
    const vila = !!estrago._vila; delete estrago._vila;
    const ruim = Object.assign({}, bom, { seq: 9, dia: 8 }, estrago);
    await p.goto('http://localhost:8765/index.html');
    await p.evaluate(([bo, r]) => { localStorage.setItem('pampa_days_save_copia', JSON.stringify(bo)); localStorage.setItem('pampa_days_save', JSON.stringify(r)); }, [bom, ruim]);
    await p.reload();
    await p.waitForTimeout(40000);
    await p.evaluate(() => window.dispatchEvent(new Event('pagehide')));
    await p.waitForTimeout(3000);
    const s = JSON.parse(await p.evaluate(() => localStorage.getItem('pampa_days_save')));
    const ok = (vila ? s.dia === 8 && s.lugar[0] === 'vila' && s.lugar[1] >= 0 && s.lugar[1] <= 78 : porteira ? s.dia === 8 && s.pilas === 123 && Math.abs(s.jogador[0] - 53) < 1 : saneia ? s.dia === 8 && !s.arado.some(a => a[0] >= 9999) : s.dia === 7 && s.pilas === 123) && erros.length === 0;
    console.log((ok ? 'OK    ' : 'FALHA ') + nome + ': dia ' + s.dia + ', erros ' + erros.length);
    if (!ok) falhas++;
    await p.close();
  }
  await b.close();
  process.exit(falhas ? 1 : 0);
})();
