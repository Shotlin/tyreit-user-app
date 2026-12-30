// node dock.mjs <outPrefix> <w> <h> <stateJson> : taps the four icons and films the tyre on its way
import { serve, open, seed } from './lib.mjs'
const [, , out, w, h, st] = process.argv, s = await serve(), { b, p } = await open({ w: +w, h: +h, dpr: 2 }); await seed(p, JSON.parse(st)); let n = 0
const shot = async () => p.screenshot({ path: `${out}-${String(n++).padStart(2, '0')}.png` }), cell = (w - 20) / 4, tap = i => p.mouse.click(10 + cell * (i + .5), h - 34), ok = (a, m) => console.log(a ? 'OK' : 'FAIL', m, p.url().split('#')[1])
await p.goto(s.url); await p.waitForTimeout(5500); await shot()
await tap(2); for (let i = 0; i < 3; i++) { await p.waitForTimeout(60); await shot() } await p.waitForTimeout(1100); await shot(); ok(/orders/.test(p.url()), 'orders')
await tap(1); await p.waitForTimeout(1300); await shot(); ok(/shop/.test(p.url()), 'shop')
await p.mouse.click(w / 4, 420); await p.waitForTimeout(1800); await shot(); ok(/tyre\//.test(p.url()), 'a tyre')
await p.evaluate(() => { location.hash = '#/care' }); await p.waitForTimeout(1800); await shot(); await tap(3); await p.waitForTimeout(1300); await shot(); ok(/account/.test(p.url()), 'account')
await p.evaluate(() => { location.hash = '#/cart' }); await p.waitForTimeout(1500); await shot(); await tap(0); await p.waitForTimeout(1300); ok(/(#\/|\/)$/.test(p.url()), 'home')
await p.mouse.move(w / 2, h / 2); for (let i = 0; i < 8; i++) { await p.mouse.wheel(0, 300); await p.waitForTimeout(60) } await p.waitForTimeout(800); await shot(); await tap(0); await p.waitForTimeout(1200); await shot()
console.log(p.errs); await b.close(); s.close()
