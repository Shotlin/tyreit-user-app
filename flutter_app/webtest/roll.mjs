// node roll.mjs <outDir> <stateJson> : every painted frame while the tyre rolls from Home to Account
import { serve, open, seed } from './lib.mjs'; import fs from 'node:fs'
const [, , out, st] = process.argv, s = await serve(), { b, p } = await open({ w: 390, h: 844, dpr: 2 }); await seed(p, JSON.parse(st)); fs.mkdirSync(out, { recursive: true })
await p.goto(s.url); await p.waitForTimeout(5500); const c = await p.context().newCDPSession(p); let n = 0
c.on('Page.screencastFrame', async f => { fs.writeFileSync(`${out}/${String(n++).padStart(3, '0')}.png`, Buffer.from(f.data, 'base64')); await c.send('Page.screencastFrameAck', { sessionId: f.sessionId }).catch(() => { }) })
await c.send('Page.startScreencast', { format: 'png', everyNthFrame: 1 }); await p.mouse.click(343, 810); await p.waitForTimeout(1100); await c.send('Page.stopScreencast'); console.log(n, p.errs); await b.close(); s.close()
