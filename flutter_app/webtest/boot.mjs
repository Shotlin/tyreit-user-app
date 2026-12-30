// node boot.mjs <times> : how long until the first frame, for several fresh visits
import { serve, open, state } from './lib.mjs'
const s = await serve(), T = []
for (let i = 0; i < +(process.argv[2] ?? 6); i++) { const { b, p } = await open(); const log = []; p.on('console', m => log.push(m.text().slice(0, 200))); p.on('requestfailed', r => log.push('failed ' + r.url())); p.on('response', r => { if (r.status() >= 400) log.push(r.status() + ' ' + r.url()) }); await p.goto(s.url + 'manifest.json'); await p.evaluate(v => localStorage.setItem('flutter.tyreit.v4', JSON.stringify(v)), state({})); const t = Date.now(); await p.goto(s.url + (i % 2 ? '?sem=1#/refer' : '#/refer')); try { await p.waitForFunction(() => !document.getElementById('load'), { timeout: 9000 }); T.push(Date.now() - t); if (log.length && !i) console.log(log.slice(0, 5)) } catch { T.push('STUCK'); console.log(log.slice(0, 6)) } await b.close() }
console.log(T.join(' ')); s.close()
