// node prof.mjs <y,y,...> : CPU profile while resting at a place on the home page. Inclusive time of our paint/build code by name.
import { serve, open, seed } from './lib.mjs'
const ys = process.argv[2].split(',').map(Number), s = await serve(), { b, p } = await open({ w: 390, h: 844, dpr: 2 }); await seed(p, { cars: [{ id: 'c1', vehicle: 'swift', variant: 0, year: 2021, plate: '', km: '' }], car: 'c1' })
const c = await p.context().newCDPSession(p); await p.goto(s.url); await p.waitForTimeout(6500); await p.mouse.move(195, 422); await c.send('Profiler.enable'); let at = 0
for (const y of ys) {
  while (at < y) { const d = Math.min(300, y - at); await p.mouse.wheel(0, d); at += d; await p.waitForTimeout(60) } await p.waitForTimeout(2500)
  await c.send('Profiler.start'); await p.waitForTimeout(3000); const { profile: P } = await c.send('Profiler.stop')
  const N = new Map(P.nodes.map(n => [n.id, n])), self = new Map(), dt = P.timeDeltas; P.samples.forEach((id, i) => self.set(id, (self.get(id) ?? 0) + dt[i]))
  const par = new Map(); P.nodes.forEach(n => (n.children ?? []).forEach(k => par.set(k, n.id))); const inc = {}, sf = {}; let idle = 0, tot = 0
  for (const [id, t] of self) { const n = N.get(id), nm = n.callFrame.functionName || 'anon'; tot += t; if (nm === '(idle)') { idle += t; continue } sf[nm + ':' + n.callFrame.lineNumber] = (sf[nm + ':' + n.callFrame.lineNumber] ?? 0) + t; const seen = new Set(); for (let q = id; q; q = par.get(q)) { const f = N.get(q).callFrame, k = f.functionName + ':' + f.lineNumber; if (!seen.has(k) && f.url.includes('main.dart')) { seen.add(k); inc[k] = (inc[k] ?? 0) + t } } }
  const top = (o, n) => Object.entries(o).sort((a, b) => b[1] - a[1]).slice(0, n).map(([k, v]) => `${k} ${(v / 3e4).toFixed(1)}%`).join(' | ')
  console.log(`\n== ${y}: busy ${(100 - idle / tot * 100).toFixed(0)}%\nSELF ${top(sf, 14)}\nPAINT ${top(Object.fromEntries(Object.entries(inc).filter(([k]) => /^(aB|b2|paint|aE|ak|bu|M|N|b_|K)/.test(k))), 26)}`)
}
await b.close(); s.close()
