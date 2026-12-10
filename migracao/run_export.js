// uso: node run_export.js <pasta_src> <saida.json> <captura.png>
const { chromium } = require('/opt/node22/lib/node_modules/playwright');
const fs = require('fs'), path = require('path'), http = require('http');
const [src, out, shot] = process.argv.slice(2);
const three = fs.readFileSync('/tmp/work/three/package/build/three.module.min.js');
const types = { '.html': 'text/html', '.json': 'application/json', '.png': 'image/png', '.js': 'text/javascript' };
const srv = http.createServer((q, r) => { const f = path.join(src, decodeURIComponent(q.url.split('?')[0])); if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); r.end(fs.readFileSync(f)); }).listen(8765);
(async () => {
  const b = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => console.log('[page]', m.text()));
  p.on('pageerror', e => console.log('[err]', e.message));
  await p.route('**/*', r => { const u = r.request().url(); if (u.includes('three.module')) return r.fulfill({ body: three, contentType: 'text/javascript' }); if (u.startsWith('http://127.0.0.1:8765') ) return r.continue(); return r.abort(); });
  await p.goto('http://127.0.0.1:8765/index.html');
  await p.waitForFunction(() => window.__ok, null, { timeout: 120000 });
  const code = fs.readFileSync(path.join(__dirname, 'exporter.js'), 'utf8');
  const data = await p.evaluate('(' + code + ')()');
  fs.writeFileSync(out, JSON.stringify(data));
  console.log('json', (fs.statSync(out).size / 1e6).toFixed(1), 'MB', Object.keys(data.geos).length, 'geos', Object.keys(data.mats).length, 'mats', Object.keys(data.texs).length, 'texs');
  if (shot) { await p.waitForTimeout(1500); await p.screenshot({ path: shot }); }
  await b.close(); srv.close();
})().catch(e => { console.error(e); process.exit(1); });
