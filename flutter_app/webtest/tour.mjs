// node tour.mjs <outPrefix> <w> <h> <group> : photographs a set of screens in one browser. Groups: find, buy, orders, more
import { serve, open, state } from './lib.mjs'
const [, , out, w = 390, h = 844, group = 'find', lang = 'en'] = process.argv
const day = n => { const d = new Date(Date.now() + n * 864e5); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}` }
const car = { id: 'c1', vehicle: 'swift', variant: 1, year: 2021, plate: 'UP93AB1234', km: '42180' }
export const line = (sku, qty, price) => ({ sku, qty, price })
const addr = { id: 'a1', label: 'Home', name: 'Asha', phone: '9876543210', line: '12 Civil Lines, near Elite Crossing', pin: '284001' }
const order = (id, service, stage, o = {}) => ({ id, at: Date.now() - 864e5, subs: [{ seller: 'Bundelkhand Tyres', lines: [line(SKU, 2, 4299)], stage, status: 'active' }], service, date: day(1), slot: service === 'delivery' ? '10 am to 1 pm' : '11:00 am', address: service === 'showroom' ? null : addr, extras: ['balancing'], bill: { tyres: 8598, fitting: 0, fittingFree: true, extras: 180, fee: 0, total: 8778 }, pay: 'paid', ask: null, helper: null, ref: 'TXN123', method: 'upi', carId: 'c1', otp: '4821', reviewed: 0, ...o })
const s = await serve(), { b, p } = await open({ w: +w, h: +h })
await p.goto(s.url + 'assets/AssetManifest.bin.json').catch(() => {})
const SKU = process.env.SKU
const base = { lang, cars: [car], car: 'c1', user: { name: 'Asha', phone: '9876543210' }, addresses: [addr] }
const cart = [line(SKU, 2, 0)], hold = { hold: null }
const G = {
  find: [['shop'], ['tyre/' + SKU, 0], ['tyre/' + SKU, 700], ['tyre/' + SKU, 1500], ['search'], ['brands'], ['size'], ['add-car'], ['garage'], ['choose'], ['size-lab'], ['scan'], ['compare', 0, { compare: [SKU, process.env.SKU2] }], ['saved', 0, { wish: [SKU, process.env.SKU2] }]],
  buy: [['cart', 0, { cart: [] }], ['cart', 0, { cart }], ['checkout', 0, { cart }], ['login', 0, { user: null }], ['done/A1', 0, { orders: [order('A1', 'showroom', 'confirmed')] }], ['waiting/A1', 0, { orders: [order('A1', 'showroom', 'confirmed', { pay: 'pending' })] }], ['pay/A1', 0, { orders: [order('A1', 'showroom', 'confirmed', { pay: 'hold', ask: true })] }], ['welcome']],
  orders: [['orders', 0, { orders: [] }], ['orders', 0, { orders: [order('A1', 'pickup', 'transit'), order('A2', 'showroom', 'confirmed'), order('A3', 'delivery', 'completed')] }], ['order/A1', 0, { orders: [order('A1', 'pickup', 'transit')] }], ['order/A1', 700, {}], ['order/A1', 1500, {}], ['order/A3', 0, { orders: [order('A3', 'delivery', 'completed')] }], ['order/A3', 1400, {}], ['track/A1', 0, { orders: [order('A1', 'pickup', 'transit')] }]],
  more: [['account'], ['account', 700], ['help'], ['privacy'], ['addresses'], ['check'], ['check', 800], ['service'], ['service', 500], ['care', 0, { orders: [order('A3', 'delivery', 'completed')], remind: { pressure: Date.now() - 40 * 864e5 } }], ['care', 700, {}], ['refer'], ['nowhere']],
}
let i = 0
for (const [r, y = 0, st] of G[group]) {
  // An empty state object means: stay on the page and only scroll on.
  if (!(st && !Object.keys(st).length)) {
    await p.goto('about:blank'); await p.goto(s.url + 'manifest.json'); await p.evaluate(v => localStorage.setItem('flutter.tyreit.v4', JSON.stringify(v)), state({ ...base, ...(st ?? {}) }))
    await p.goto(s.url + '?sem=1#/' + r); await p.waitForSelector('flutter-view', { state: 'attached' }); await p.waitForTimeout(3000)
  }
  if (y) { await p.mouse.move(w / 2, h / 2); for (let k = 0; k < y; k += 500) { await p.mouse.wheel(0, Math.min(500, y - k)); await p.waitForTimeout(70) } await p.waitForTimeout(900) }
  await p.screenshot({ path: `${out}-${String(i++).padStart(2, '0')}.png` }); if (p.errs.length) { console.log(r, [...new Set(p.errs)].slice(0, 3)); p.errs.length = 0 }
}
await b.close(); s.close()
