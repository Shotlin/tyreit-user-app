// node look.mjs <outPrefix> <w> <h> <route> [scrollYs,comma] [stateJson]
import { serve, open, seed } from './lib.mjs'
const [, , out, w, h, route = '', ys = '0', st = '{}'] = process.argv
const s = await serve(), { b, p } = await open({ w: +w, h: +h }); await seed(p, JSON.parse(st))
await p.goto(s.url + '#/' + route); await p.waitForSelector('flt-glass-pane,flutter-view', { state: 'attached' }); await p.waitForTimeout(4500)
let y = 0, i = 0; for (const t of ys.split(',').map(Number)) { await p.mouse.move(w / 2, h / 2); while (y < t) { const d = Math.min(700, t - y); await p.mouse.wheel(0, d); y += d; await p.waitForTimeout(90) } await p.waitForTimeout(1100); await p.screenshot({ path: `${out}-${i++}.png` }) }
console.log(JSON.stringify([...new Set(p.errs)].slice(0, 12), null, 1)); await b.close(); s.close()
