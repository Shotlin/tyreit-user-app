import { createRequire } from 'module'; import fs from 'fs'
const { chromium } = createRequire(process.cwd() + '/app/package.json')('playwright')
const b = await chromium.launch({ channel: 'chrome' }), p = await b.newPage(); const D = 'app/public/img/'
for (const f of fs.readdirSync(D).filter(f => f.endsWith('.svg'))) { const s = fs.readFileSync(D + f, 'utf8'), v = s.match(/viewBox="0 0 (\d+) (\d+)"/), k = f.startsWith('pattern') ? 1.2 : 1.7; await p.setViewportSize({ width: Math.round(v[1] * k), height: Math.round(v[2] * k) }); await p.setContent(`<style>body{margin:0;color:#fff;background:transparent}svg{width:100vw;height:100vh;display:block}</style>` + s); await p.screenshot({ path: `flutter_app/assets/img/${f.replace('.svg', '.png')}`, omitBackground: true }) }
await b.close()
