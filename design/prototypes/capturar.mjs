// Confere e fotografa o protótipo: node design/prototypes/capturar.mjs PASTA
// Todo estado em 16:9 e 4:3, com texto a 100% e a 150%. Sai com erro se algo cortar.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
const out = path.resolve(process.argv[2] ?? 'capturas');
const only = process.argv[3] ?? '';
const page = new URL('telas.html', import.meta.url).href;
const port = 9444, profile = fs.mkdtempSync(path.join(os.tmpdir(), 'telas-'));
const chrome = spawn(process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  ['--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, '--hide-scrollbars', '--allow-file-access-from-files', page + '#bare'], { stdio: 'ignore' });
const nap = ms => new Promise(r => setTimeout(r, ms));
let target;
for (let i = 0; i < 60 && !target; i++) { await nap(250); try { target = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page'); } catch {} }
const ws = new WebSocket(target.webSocketDebuggerUrl), pending = {}, errors = [];
await new Promise(r => (ws.onopen = r));
let id = 0;
ws.onmessage = e => { const m = JSON.parse(e.data); pending[m.id]?.(m.result ?? m); if (m.method === 'Runtime.exceptionThrown') errors.push(m.params.exceptionDetails.exception?.description); };
const send = (method, params = {}) => new Promise(r => { pending[++id] = r; ws.send(JSON.stringify({ id, method, params })); });
const run = async code => (await send('Runtime.evaluate', { expression: code, awaitPromise: true, returnByValue: true })).result?.value;
await send('Runtime.enable');
await run('document.fonts.ready.then(() => 1)');
const ids = (await run('IDS')).filter(i => i.startsWith(only));
let bad = 0, shots = 0;
for (const [w, h] of [[1920, 1080], [1440, 1080]]) {
  await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 0.5, mobile: false });
  for (const text of [100, 150]) {
    const folder = path.join(out, `${w}x${h}-${text}`);
    fs.mkdirSync(folder, { recursive: true });
    for (const s of ids) {
      const found = await run(`S.text = ${text}; S.bare = true; fit(); go("${s}", false); Promise.all([...stage.querySelectorAll('img')].map(i => i.decode().catch(() => {}))).then(audit)`);
      for (const f of found ?? ['não rodou']) { bad++; console.log(`${w}x${h} ${text}% ${s}: ${f}`); }
      const shot = await send('Page.captureScreenshot', { format: 'png' });
      fs.writeFileSync(path.join(folder, s + '.png'), Buffer.from(shot.data, 'base64'));
      shots++;
    }
  }
}
for (const e of errors) { bad++; console.log('erro na página:', e); }
console.log(`${ids.length} estados, ${shots} capturas, ${bad} problemas`);
ws.close(); chrome.kill(); await nap(500); fs.rmSync(profile, { recursive: true, force: true });
process.exit(bad ? 1 : 0);
