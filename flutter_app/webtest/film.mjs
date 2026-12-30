// node film.mjs <outPrefix> <w> <h> <route> <scrollY> <every ms> <count> [stateJson]  -> frames of something that plays by itself
import { serve, open, seed } from './lib.mjs'
const [, , out, w, h, route = '', y0 = '0', every = '700', n = '12', st = '{}'] = process.argv
const s = await serve(), { b, p } = await open({ w: +w, h: +h }); await seed(p, JSON.parse(st))
await p.goto(s.url + '#/' + route); await p.waitForSelector('flt-glass-pane,flutter-view', { state: 'attached' }); await p.waitForTimeout(4200)
await p.mouse.move(w / 2, h / 2); for (let y = 0; y < +y0;) { const d = Math.min(700, y0 - y); await p.mouse.wheel(0, d); y += d; await p.waitForTimeout(90) } if (+y0) await p.waitForTimeout(900)
const t0 = Date.now(); for (let i = 0; i < +n; i++) { const wait = t0 + i * every - Date.now(); if (wait > 0) await p.waitForTimeout(wait); await p.screenshot({ path: `${out}-${String(i).padStart(2, '0')}.jpg`, type: 'jpeg', quality: 80 }) }
console.log(JSON.stringify([...new Set(p.errs)].slice(0, 12), null, 1)); await b.close(); s.close()
