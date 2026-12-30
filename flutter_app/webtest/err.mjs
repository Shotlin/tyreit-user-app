import { serve, open, seed } from './lib.mjs'
const s = await serve(), { b, p } = await open({ w: 1366, h: 800 }); await seed(p, {})
p.on('pageerror', e => console.log('PAGE', e.message, (e.stack ?? '').slice(0, 900))); p.on('console', async m => { if (m.type() === 'error') console.log('CON', m.text().slice(0, 300), JSON.stringify(m.location()), (await Promise.all(m.args().map(a => a.evaluate(x => x?.stack ?? String(x)).catch(() => '')))).join(' ').slice(0, 900)) })
await p.goto(s.url + '#/saved'); await p.waitForTimeout(6000); await b.close(); s.close()
