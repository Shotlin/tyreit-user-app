// node still.mjs <out> <w> <h> <stateJson> <route> <waitMs>
import { serve, open, seed } from './lib.mjs'
const [, , out, w, h, st, route, ms] = process.argv, s = await serve(), { b, p } = await open({ w: +w, h: +h, dpr: 1 }); await seed(p, JSON.parse(st))
await p.goto(`${s.url}#/${route}`); for (let i = 0; i < 3; i++) { await p.waitForTimeout(+ms); await p.screenshot({ path: `${out}-${i}.png` }) }
console.log(p.errs); await b.close(); s.close()
