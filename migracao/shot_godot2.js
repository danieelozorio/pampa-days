// uso: node shot_godot.js <pasta_web> <saida_prefixo> [espera_ms] [acoes_json]
const { chromium } = require('/opt/node22/lib/node_modules/playwright');
const fs = require('fs'), path = require('path'), http = require('http');
const [dir, out, wait = '30000', acts = '[]'] = process.argv.slice(2);
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json' };
const srv = http.createServer((q, r) => { const f = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); r.end(fs.readFileSync(f)); }).listen(8766);
(async () => {
  const b = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { const t = m.text(); if (!/GPU stall|GL Driver/.test(t)) console.log('[page]', t.slice(0, 300)); });
  p.on('pageerror', e => console.log('[err]', e.message));
  await p.goto('http://127.0.0.1:8766/index.html');
  await p.waitForTimeout(+wait);
  await p.screenshot({ path: out + '0.png' });
  let i = 1;
  for (const a of JSON.parse(acts)) {
    if (a.click) { await p.mouse.click(a.click[0], a.click[1]); }
    if (a.focus) { await p.focus("canvas"); console.log("ativo", await p.evaluate(() => document.activeElement && document.activeElement.tagName)); }
    if (a.key) { await p.keyboard.down(a.key); await p.waitForTimeout(a.hold || 100); await p.keyboard.up(a.key); }
    if (a.wait) await p.waitForTimeout(a.wait);
    if (a.shot) { await p.screenshot({ path: out + (i++) + '.png' }); }
  }
  await b.close(); srv.close();
})().catch(e => { console.error(e); process.exit(1); });
