import { createRequire } from 'module'; import fs from 'fs'
const req = createRequire(process.cwd() + '/app/package.json'), { chromium } = req('playwright'); const out = process.argv[2], what = process.argv[3]; fs.mkdirSync(out, { recursive: true })
const b = await chromium.launch({ channel: 'chrome' }), p = await b.newPage(); p.on('pageerror', e => console.log('ERR', e.message)); p.on('console', m => m.type() === 'error' && console.log(m.text())); await p.goto('http://localhost:5180/frames.html'); await p.waitForFunction(() => window.ready)
const save = (n, u) => fs.writeFileSync(`${out}/${n}.png`, Buffer.from(u.split(',')[1], 'base64'))
if (what === 'explode') { await p.evaluate(() => explodeInit(760, 1086)); const N = +(process.argv[4] ?? 48); for (let i = 0; i < N; i++) save('ex-' + String(i).padStart(2, '0'), await p.evaluate(x => explode(x), i / (N - 1))) }
else if (what === 'wear') { await p.evaluate(() => wearInit(900, 860)); const N = +(process.argv[4] ?? 28); for (let i = 0; i < N; i++) save('wear-' + String(i).padStart(2, '0'), await p.evaluate(x => wear(x), 1 - i / (N - 1) * .96)) }
else for (const [id, t] of [['ceat', 'CEAT|MILAZE X3'], ['apollo', 'APOLLO|AMAZER 4G'], ['mrf', 'MRF|ECOTRED'], ['jk', 'JK TYRE|ULTIMA'], ['bridgestone', 'BRIDGESTONE|STURDO']]) { if (what && what !== 'all' && what !== id) continue; await p.evaluate(([i, t]) => brand(i, t, 720), [id, t]); const N = +(process.argv[4] ?? 40); for (let i = 0; i < N; i++) save(`${id}-${String(i).padStart(2, '0')}`, await p.evaluate(a => yaw(a), -Math.PI / 2 + i / N * Math.PI)) }
await b.close()
