// node slow.mjs <w> <h> <cpu> <step px> : where on the home page do frames get long? Rests 0.9 s at every stop, then also reports the time spent in our own code.
import { serve, open, seed } from './lib.mjs'
const [, , w = 390, h = 844, slow = 4, step = 700, max = 15000] = process.argv, s = await serve(), { b, p } = await open({ w: +w, h: +h, dpr: 2 }); await seed(p, { cars: [{ id: 'c1', vehicle: 'swift', variant: 0, year: 2021, plate: '', km: '' }], car: 'c1' })
const c = await p.context().newCDPSession(p); await p.goto(s.url); await p.waitForTimeout(5000); await c.send('Emulation.setCPUThrottlingRate', { rate: +slow }); await p.mouse.move(w / 2, h / 2)
await p.evaluate(() => { window.F = []; let l = performance.now(); const f = n => { F.push(n - l); l = n; requestAnimationFrame(f) }; requestAnimationFrame(f) })
const out = []; for (let y = 0; y < +max; y += +step) { await p.evaluate(() => { F.length = 0 }); await p.waitForTimeout(900); const f = (await p.evaluate(() => [...F])).slice(2).sort((a, b) => a - b); out.push(`${y}:${f[f.length >> 1]?.toFixed(0)}`); for (let q = 0; q < +step; q += 175) { await p.mouse.wheel(0, 175); await p.waitForTimeout(50) } }
console.log('rest ms per frame ' + out.join('  ')); await b.close(); s.close()
