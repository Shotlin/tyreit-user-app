// node places.mjs <outPrefix> <w> <h> <route or "home"> <"y:count:every,y:count:every"> [stateJson] [calm]  -> frames at several scroll places in one browser
import { serve, open, seed } from './lib.mjs'
const [, , out, w, h, route = 'home', spots = '0:1:0', st = '{}', calm] = process.argv
const s = await serve(), { b, p } = await open({ w: +w, h: +h, calm: !!calm }); await seed(p, JSON.parse(st || '{}'))
await p.goto(s.url + '#/' + (route === 'home' ? '' : route)); await p.waitForSelector('flt-glass-pane,flutter-view', { state: 'attached' }); await p.waitForTimeout(3800); await p.mouse.move(w * .6, h / 2)
let y = 0, i = 0
for (const q of spots.split(',')) {
  const [to, n = 1, every = 500] = q.split(':').map(Number)
  while (y < to) { const d = Math.min(500, to - y); await p.mouse.wheel(0, d); y += d; await p.waitForTimeout(70) }
  await p.waitForTimeout(700)
  const t0 = Date.now(); for (let k = 0; k < n; k++) { const wait = t0 + k * every - Date.now(); if (wait > 0) await p.waitForTimeout(wait); await p.screenshot({ path: `${out}-${String(i++).padStart(3, '0')}.jpg`, type: 'jpeg', quality: 82 }) }
}
console.log(out.split('/').pop(), JSON.stringify([...new Set(p.errs)].slice(0, 8))); await b.close(); s.close()
