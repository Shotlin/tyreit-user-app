// node smooth.mjs <w> <h> <cpu slowdown> : frame times while scrolling the whole home page
import { serve, open, seed } from './lib.mjs'
const [, , w = 390, h = 844, slow = 1] = process.argv, s = await serve(), { b, p } = await open({ w: +w, h: +h, dpr: +w < 900 ? 2 : 1 }); await seed(p, { cars: [{ id: 'c1', vehicle: 'swift', variant: 0, year: 2021, plate: '', km: '' }], car: 'c1' })
const c = await p.context().newCDPSession(p); await p.goto(s.url); await p.waitForTimeout(5000); await c.send('Emulation.setCPUThrottlingRate', { rate: +slow })
await p.evaluate(() => { window.F = []; let l = performance.now(); const f = n => { F.push(n - l); l = n; requestAnimationFrame(f) }; requestAnimationFrame(f) }); await p.mouse.move(w / 2, h / 2)
for (let y = 0; y < 15000; y += 60) { await p.mouse.wheel(0, 60); await p.waitForTimeout(24) }
const f = (await p.evaluate(() => F)).slice(5).sort((a, b) => a - b), q = x => f[Math.floor(f.length * x)].toFixed(1); console.log(`${w}x${h} cpu/${slow}: frames ${f.length}, median ${q(.5)} ms, 95% ${q(.95)}, 99% ${q(.99)}, over 50 ms: ${f.filter(x => x > 50).length}`); await b.close(); s.close()
