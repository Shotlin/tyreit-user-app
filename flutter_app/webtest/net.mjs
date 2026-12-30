// Lists anything the site asks from other servers, and the size and time of a first visit.
import { serve, open, state } from './lib.mjs'
const s = await serve(), { b, p } = await open(), out = new Set(); let bytes = 0; p.on('request', r => { if (!r.url().startsWith(s.url) && !/^(data|blob|about)/.test(r.url())) out.add(r.url()) }); p.on('response', async r => { try { bytes += (await r.body()).length } catch { } })
const t = Date.now(); await p.goto(s.url); await p.waitForFunction(() => !document.getElementById('load')); console.log('first frame ms', Date.now() - t); await p.waitForTimeout(3500); console.log('MB loaded', (bytes / 1e6).toFixed(1), 'outside:', [...out]); await b.close(); s.close()
