// node flows.mjs <flow> : clicks through the real web build like a customer, by accessible names.
import { serve, open, state } from './lib.mjs'
import assert from 'node:assert/strict'
const which = process.argv[2], SKU = 'amazer-1658014', Q = 'sturdo-1856515'
const addr = { id: 'a1', label: 'Home', name: 'Asha', phone: '9876543210', line: '12 Civil Lines, near Elite Crossing', pin: '284001' }
const car = { id: 'c1', vehicle: 'swift', variant: 1, year: 2021, plate: 'UP93AB1234', km: '42180' }, user = { name: 'Asha', phone: '9876543210' }
const s = await serve(), { b, p } = await open({ w: +(process.env.W ?? 390), h: +(process.env.H ?? 844) })
const down = async (n, k = 14) => { for (let i = 0; i < k && !(await find(n)); i++) { await p.mouse.move(p.viewportSize().width / 2, p.viewportSize().height / 2); await p.mouse.wheel(0, 260); await p.waitForTimeout(260) } }
const at = async (r, st) => { await p.goto(s.url + 'manifest.json'); if (st) await p.evaluate(v => localStorage.setItem('flutter.tyreit.v4', JSON.stringify(v)), state(st)); await p.goto(s.url + '?sem=1#/' + r); await p.waitForSelector('flt-semantics', { state: 'attached', timeout: 20000 }); await p.waitForTimeout(1200) }
const mem = () => p.evaluate(() => { const v = localStorage.getItem('flutter.tyreit.v4'); const x = JSON.parse(v); return typeof x === 'string' ? JSON.parse(x) : x })
const find = async n => { const re = n instanceof RegExp ? n.source : n.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), h = await p.evaluateHandle(([re, flags]) => { const R = new RegExp(re, flags); const l = [...document.querySelectorAll('flt-semantics,flt-semantics input,flt-semantics textarea')].filter(e => R.test(e.getAttribute('aria-label') ?? '') || R.test([...e.childNodes].filter(n => !/^FLT-/.test(n.tagName ?? '')).map(n => n.textContent).join(' ').trim()));  const t = l.filter(e => e.hasAttribute('flt-tappable') || /button|radio|checkbox|link|tab|switch/.test(e.getAttribute('role') ?? '') || /INPUT|TEXTAREA/.test(e.tagName)); return (t[0] ?? l[0]) ?? null }, [re, n instanceof RegExp ? n.flags : 'i']); return h.asElement() }
const wait = async (n, ms = 9000) => { const t = Date.now(); for (;;) { const e = await find(n); if (e) return e; if (Date.now() - t > ms) { await p.screenshot({ path: `${process.env.OUT ?? '.'}/fail-${which}.png` }); throw Error(`not on screen: ${n} at ${p.url()}\n` + (await p.evaluate(() => [...document.querySelectorAll('flt-semantics')].map(e => e.getAttribute('aria-label') ?? (e.children.length ? '' : e.textContent)).filter(Boolean).slice(0, 40).join(' | ')))) } await p.waitForTimeout(150) } }
const still = async n => { let e = await wait(n), a = await e.boundingBox(); for (let i = 0; i < 25; i++) { await p.waitForTimeout(140); e = await wait(n); const c = await e.boundingBox(); if (a && c && Math.abs(a.y - c.y) + Math.abs(a.height - c.height) < 1) return [e, c]; a = c } return [e, a] }
const tap = async n => { let [e, r] = await still(n); const H = p.viewportSize().height, W = p.viewportSize().width; for (let i = 0; i < 25 && r && (r.y + r.height / 2 > H - 95 || r.y + r.height / 2 < 70) && !(r.y > H - 100 && r.y + r.height <= H + 2 && /Next|Pay|Hold|Ask|Log in|Add to cart|Choose how|Save|Follow|Book|Home|Check again|This is my|Send/.test(String(n))); i++) { await p.mouse.move(W / 2, H / 2); await p.mouse.wheel(0, r.y > H / 2 ? 260 : -260); await p.waitForTimeout(120); [e, r] = await still(n) } await p.mouse.click(r.x + r.width / 2, r.y + r.height / 2); await p.waitForTimeout(650) }
const type = async (n, v) => { await tap(n); await p.keyboard.type(v, { delay: 25 }); await p.waitForTimeout(250) }
const url = async (re, ms = 8000) => { const t = Date.now(); while (!re.test(p.url())) { if (Date.now() - t > ms) { await p.screenshot({ path: `${process.env.OUT ?? '.'}/fail-${which}.png` }); throw Error(`expected ${re}, at ${p.url()}`) } await p.waitForTimeout(120) } await p.waitForTimeout(700) }
const slide = async () => { await p.waitForTimeout(700); const [, r] = await still(/Slide to pay/); const y = r.y + r.height / 2; await p.mouse.move(r.x + 36, y); await p.mouse.down(); for (let i = 1; i <= 14; i++) { await p.mouse.move(r.x + 36 + (r.width - 50) * i / 14, y); await p.waitForTimeout(16) } await p.mouse.up() }
const F = {
  // The client's list: a second vehicle, the retread section, modify order, and the menu after a language change
  async client() {
    const next = async () => { await tap(/Add to cart/) }
    await at('tyre/zapper-9010010', { cars: [car], car: 'c1' }); await down(/Add it here/); await tap(/Add it here/); await tap(/Activa/); await p.waitForTimeout(500)
    let m = await mem(); assert.equal(m.cars.length, 2); assert.equal(m.car, 'c1'); await next(); m = await mem(); assert.equal(m.cart[0].car, m.cars[1].id)
    await at('cart'); await wait(/For your Activa/)
    await at('renewed', { cars: [car], car: 'c1' }); await wait(/A second life, clearly marked/); await wait(/Not new/)
    await at('tyre/' + SKU, { cars: [car], car: 'c1', user, cart: [{ sku: SKU, qty: 2, price: 0 }], addresses: [addr] }); await at('checkout'); await tap(/^Next$/); await tap(/ at \d|Today, as soon/); await tap(/No extras, go on/); await tap(/I agree/); await tap(/Hold my tyres/); await url(/pay$/); await slide(); await url(/done/)
    await tap(/Follow my order/); await url(/order/); await down(/^Modify order$/); await tap(/^Modify order$/); await wait(/Change tyre or size/)
    await p.screenshot({ path: `${process.env.OUT ?? '.'}/modify.png` })
    await at('account', { cars: [car], car: 'c1' }); await tap(/Open the menu/); await tap(/^Language/); await p.waitForTimeout(900); await wait(/मेन्यू बंद करें|Close the menu|बंद करें/); assert.equal((await mem()).lang, 'hi'); await p.screenshot({ path: `${process.env.OUT ?? '.'}/menu-hi.png` })
  },
  // Not logged in: product, cart, checkout at the showroom, login on the way, pay, follow
  async showroom() {
    await at('tyre/' + SKU, { cars: [car], car: 'c1' }); await tap(/Add to cart/); await at('cart'); await tap(/Choose how to get it/); await url(/checkout/)
    await tap(/^Next$/); await tap(/ at \d|Today, as soon/); await tap(/No extras, go on/); await tap(/I agree to the terms/); await tap(/Log in to go on/); await url(/login/)
    await type(/Mobile number/, '9876543210'); await tap(/Send code/); const code = (await (await wait(/Demo code: \d{4}/)).evaluate(e => (e.getAttribute('aria-label') ?? e.textContent).match(/Demo code: (\d{4})/)[1])); await p.waitForTimeout(400); await p.keyboard.type(code, { delay: 60 }); await url(/checkout/)
    assert.equal((await mem()).user.phone, '9876543210'); await tap(/Hold my tyres/); await url(/pay$/); await slide(); await url(/done/)
    const o = (await mem()).orders[0]; assert.equal(o.pay, 'paid'); assert.equal(o.bill.fitting, 0); assert.ok(o.bill.fittingFree); await tap(/Follow my order/); await url(/order/); await wait(/Check-in code/)
  },
  async pickup() {
    await at('checkout', { cars: [car], car: 'c1', user, cart: [{ sku: SKU, qty: 2, price: 0 }], addresses: [addr] }); await tap(/Pickup and drop/); await tap(/^Next$/); await wait(/Where is the car/); await tap(/Home, Asha/); await tap(/^Next$/); await tap(/ at \d|Today, as soon/); await tap(/Wheel alignment/); await tap(/^Next$/); await tap(/I agree/); await tap(/Hold my tyres/); await url(/pay$/); await slide(); await url(/done/)
    const o = (await mem()).orders[0]; assert.deepEqual([o.service, o.bill.fee, o.bill.fitting, o.bill.extras], ['pickup', 129, 150, 349])
  },
  async delivery() {
    await at('checkout', { cars: [car], car: 'c1', user, cart: [{ sku: SKU, qty: 2, price: 0 }], addresses: [{ ...addr, pin: '284128' }] }); await tap(/Send me the tyres/); await tap(/^Next$/); await tap(/Home, Asha/); await tap(/^Next$/); await tap(/ at \d|Today, as soon/); await wait(/Check it once/); await tap(/I agree/); await tap(/Hold my tyres/); await url(/pay$/); await slide(); await url(/done/)
    const o = (await mem()).orders[0]; assert.deepEqual([o.service, o.bill.fee, o.bill.fitting], ['delivery', 100, 0])
  },
  // The service partner is asked first: nothing is charged before the answer
  async ask() {
    await at('checkout', { cars: [{ ...car, variant: 0 }], car: 'c1', user, cart: [{ sku: Q, qty: 4, price: 0 }] }); await tap(/^Next$/); await tap(/ at \d|Today, as soon/); await tap(/No extras/); await tap(/I agree/); await tap(/Ask the service partner/); await url(/order/); await wait(/You have paid nothing yet/)
    const o = (await mem()).orders[0]; assert.deepEqual([o.pay, o.ask], ['hold', null])
  },
  async cancel() {
    const o = { id: 'A1', at: Date.now(), subs: [{ seller: 'X', lines: [{ sku: SKU, qty: 2, price: 4199 }], stage: 'reserved', status: 'active' }], service: 'showroom', date: '2027-02-03', slot: '11 AM', address: null, extras: [], bill: { tyres: 8398, fitting: 0, fittingFree: true, extras: 0, fee: 0, total: 8398 }, pay: 'paid', ask: null, helper: null, ref: 'T', method: 'upi', carId: 'c1', otp: '1234', reviewed: 0 }
    await at('order/A1', { cars: [car], car: 'c1', user, orders: [o] }); await down(/^Cancel order$/); await tap(/^Cancel order$/); await wait(/8,398 goes back/); await tap(/Yes, cancel/); await wait(/Refund started/); assert.equal((await mem()).orders[0].subs[0].status, 'refunded')
  },
  async car() {
    await at('add-car', {}); await tap(/^ZXi/); await tap(/This is my Swift/); await p.waitForTimeout(500); assert.equal((await mem()).cars[0].variant, 0)
    await at('service', { user, cars: [car], car: 'c1' }); await tap(/Wheel balancing/); await tap(/Book the visit/); await url(/orders/); assert.equal((await mem()).visits.length, 1); await wait(/Service visit/)
  },
  // Demo controls make the next payment go wrong in each way
  async trouble() {
    const go = async (...chips) => { await at('account', { cars: [car], car: 'c1', user, cart: [{ sku: SKU, qty: 2, price: 0 }] }); await down(/Demo controls/); await tap(/Demo controls/); for (const c of chips) await tap(c); await tap(/^Close$/); await p.evaluate(() => { location.hash = '#/checkout' }); await url(/checkout/); await tap(/^Next$/); await tap(/ at \d|Today, as soon/); await tap(/No extras/); await tap(/I agree/); await tap(/Hold my tyres/) }
    await go(/^Failed$/); await url(/pay$/); await slide(); await wait(/did not go through/); assert.equal((await mem()).orders.length, 0); assert.equal((await mem()).cart.length, 1)
    await go(/^Pending$/); await url(/pay$/); await slide(); await url(/waiting/); await wait(/Please do not pay again/); assert.equal((await mem()).orders[0].pay, 'pending')
    await go(/Last tyre just sold/); await wait(/You have not paid anything/); assert.equal((await mem()).hold, null)
    await go(/^Offline$/); await wait(/Nothing was booked/); assert.equal((await mem()).hold, null)
  },
  async help() {
    await at('help', { user }); await tap(/Start a ticket/); await type(/What happened/, 'The tyre is the wrong one'); await tap(/^Send$/); await wait(/Still open/); assert.equal((await mem()).tickets.length, 1)
    await at('check', { cars: [car], car: 'c1' }); await tap(/Save this check/); assert.equal((await mem()).checks[0].mm.length, 4)
    await at('refer', {}); await wait(/TY[A-Z0-9]{6}/); await at('welcome', { seen: false }); await tap(/हिंदी/); assert.equal((await mem()).lang, 'hi')
  },
}
try { await F[which](); console.log('PASS', which) } catch (e) { console.log('FAIL', which, String(e.message).slice(0, 900)) }
const errs = [...new Set(p.errs)].filter(e => !/404/.test(e)); if (errs.length) console.log('  errors', errs.slice(0, 3)); await b.close(); s.close()
