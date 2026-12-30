// node service.mjs <outPrefix> <stateJson>  Ticks the three jobs one by one and films the lift.
import { serve, open, seed } from './lib.mjs'
const [, , out, st] = process.argv
const s = await serve(), { b, p } = await open({ w: 390, h: 844 }); await seed(p, JSON.parse(st))
await p.goto(s.url + '#/service'); await p.waitForTimeout(4500); let n = 0
for (const [x, y] of [[110, 462], [110, 512], [320, 512]]) { await p.mouse.click(x, y); await p.waitForTimeout(700); await p.screenshot({ path: `${out}-${n++}.png` }); await p.waitForTimeout(1500); await p.screenshot({ path: `${out}-${n++}.png` }) }
console.log(p.errs); await b.close(); s.close()
