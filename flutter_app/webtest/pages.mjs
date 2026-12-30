// node pages.mjs <outPrefix> <w> <h> <stateJson> <route:y,y,...> [route:...]  One browser, several pages. Second pictures of a place show the motion: use y*ms (e.g. 0*900).
import { serve, open, seed } from './lib.mjs'
const [, , out, w, h, st, ...routes] = process.argv
const s = await serve(), { b, p } = await open({ w: +w, h: +h }); await seed(p, JSON.parse(st)); let n = 0
for (const r of routes) {
  const [route, ys = '0'] = r.split(':'); p.errs.length = 0
  await p.goto('about:blank'); await p.goto(s.url + '#/' + (route === 'home' ? '' : route)); await p.waitForSelector('flt-glass-pane,flutter-view', { state: 'attached' }); await p.waitForTimeout(3900)
  let y = 0; for (const q of ys.split(',')) { const [t, ms] = q.split('*').map(Number); await p.mouse.move(w / 2, h / 2); while (y < t) { const d = Math.min(700, t - y); await p.mouse.wheel(0, d); y += d; await p.waitForTimeout(80) } await p.waitForTimeout(ms || 1000); await p.screenshot({ path: `${out}-${String(n++).padStart(2, '0')}.png` }) }
  if (p.errs.length) console.log(route, JSON.stringify([...new Set(p.errs)].slice(0, 4)))
}
await b.close(); s.close()
