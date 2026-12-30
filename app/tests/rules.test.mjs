// Business rules, straight from the client PDF. Run: node tests/rules.test.mjs
import { createServer } from 'vite'
import assert from 'node:assert/strict'
globalThis.localStorage = { getItem: () => null, setItem() { }, removeItem() { } }
const v = await createServer({ server: { middlewareMode: true, hmr: false, ws: false }, appType: 'custom', logLevel: 'error', optimizeDeps: { noDiscovery: true } })
const [R, C, G, S, A, H, F] = await Promise.all(['rules', '../data/catalog', '../data/config', 'store', 'actions', 'hi', 'shop'].map(m => v.ssrLoadModule(m.startsWith('..') ? '/src/' + m.slice(3) + '.ts' : `/src/lib/${m}.ts`)))
let n = 0, bad = 0; const T = (name, f) => { n++; try { f() } catch (e) { bad++; console.log('FAIL', name, '\n    ', e.message.split('\n').slice(0, 6).join(' ')) } }
const swift = { id: 'c', vehicle: 'swift', variant: 0, year: 2022 }, four = [{ sku: 'milaze-1856515', qty: 4 }]
for (const q of ['185/65R15', '185 65 15', '1856515', '185-65-r15', '185/65 R15 88H']) T('size typed as ' + q, () => assert.equal(C.normaliseSize(q), '185/65 R15'))
T('short number is not a size', () => assert.equal(C.normaliseSize('18565'), null))
T('fit needs the exact size, never the rim alone', () => { for (const t of C.TYRES) assert.equal(R.fit(t, swift), t.size === '185/65 R15' ? 'fits' : 'no', t.sku); assert.equal(R.fit(C.TYRES[0], null), 'unknown') })
T('every price ends in 99 and is positive', () => C.TYRES.forEach(t => assert.ok(t.price > 1000 && t.price % 100 === 99, t.sku + t.price)))
T('sku is unique', () => assert.equal(new Set(C.TYRES.map(t => t.sku)).size, C.TYRES.length))
T('first showroom fitting free, only fitting', () => { const b = R.bill(four, 'showroom', '284001', ['alignment', 'balancing'], false); assert.equal(b.fitting, 0); assert.ok(b.fittingFree); assert.equal(b.extras, 349 + 360); assert.equal(b.total, 18396 + 709) })
T('second time fitting is charged', () => assert.equal(R.bill(four, 'showroom', '284001', [], true).fitting, 300))
T('pickup is never free and adds its fee', () => { const b = R.bill(four, 'pickup', '284001', [], false); assert.equal(b.fitting, 300); assert.equal(b.fee, 299) })
for (const [pin, r] of [['284001', 50], ['284002', 70], ['284003', 70], ['284128', 100]]) T('delivery slab ' + pin, () => assert.equal(C.deliveryFee(4, pin), r * 4))
T('minimum delivery fee is 50 a tyre', () => assert.ok(Object.keys(G.ZONES).every(p => G.deliveryRate(p) >= 50)))
T('unknown PIN: no delivery, no pickup, showroom ok', () => { assert.equal(C.deliveryFee(1, '110001'), null); assert.ok(!R.serviceOk('pickup', 1, '110001') && !R.serviceOk('delivery', 1, '110001') && R.serviceOk('showroom', 1, '110001')) })
T('delivery never bills fitting or extras', () => { const b = R.bill(four, 'delivery', '284001', ['alignment'], false); assert.equal(b.fitting + b.extras, 0) })
T('warnings: mixed size, mixed model, wrong fit, stock', () => { const st = c => R.cartWarnings({ cart: c.map(s => ({ sku: s, qty: 2 })), cars: [swift], car: 'c' }).map(w => w.id); assert.deepEqual(st(['milaze-1856515']), []); assert.deepEqual(st(['milaze-1856515', 'amazer-1856515']), ['mix']); assert.deepEqual(st(['milaze-1856515', 'milaze-1955516']), ['size', 'fit']); assert.deepEqual(st(['sturdo-1856515']), ['stock']) })
T('one sub-order per seller', () => assert.equal(R.bySeller([{ sku: 'milaze-1856515', qty: 2 }, { sku: 'ecotred-1856515', qty: 2 }]).length, 2))
const user = { user: { name: 'A', phone: '9' }, cars: [swift], car: 'c', cart: four }
T('paid order: reserved, cart emptied, offer used once', () => { S.reset(); S.set(user); S.set({ draft: A.makeDraft(S.get()) }); const o = A.place('paid', 'upi'); assert.equal(A.stageOf(o), 'reserved'); assert.equal(S.get().cart.length, 0); assert.ok(S.get().firstUsed) })
T('pending order keeps the free fitting until the bank pays', () => { S.reset(); S.set(user); S.set({ draft: A.makeDraft(S.get()) }); const o = A.place('pending', 'upi'); assert.ok(!S.get().firstUsed); assert.equal(A.stageOf(o), 'confirmed'); A.settle(o.id, true); assert.ok(S.get().firstUsed); assert.equal(S.get().orders[0].pay, 'paid') })
T('cancel one seller refunds only its tyres, last one refunds the rest', () => { S.reset(); S.set({ ...user, cart: [{ sku: 'milaze-1856515', qty: 2 }, { sku: 'ecotred-1856515', qty: 2 }] }); S.set({ draft: { ...A.makeDraft(S.get()), extras: ['alignment'] } }); const o = A.place('paid', 'upi'); const first = A.refundOf(o, 0); assert.equal(first, 9198); A.cancel(o.id, 0); const o2 = S.get().orders[0]; assert.equal(first + A.refundOf(o2, 1), o.bill.total); A.cancel(o.id, 1); assert.equal(A.stageOf(S.get().orders[0]), null) })
T('cannot change an order once the tyres are ready', () => { const o = S.get().orders[0]; const at = s => ({ ...o, subs: [{ ...o.subs[0], status: 'active', stage: s }] }); assert.ok(A.canChange(at('transit'))); assert.ok(!A.canChange(at('ready')) && !A.canChange(at('done'))) })
T('stock-check order starts later', () => { S.reset(); S.set({ ...user, cart: [{ sku: 'sturdo-1856515', qty: 4 }] }); assert.ok(A.needsCheck(S.get())); assert.equal(A.firstDay(S.get()), 3) })
T('every day has a free slot and the first free one is offered', () => { S.set(user); A.days(S.get()).forEach(d => assert.ok(G.CONFIG.slots.some((_, i) => !A.slotFull(R.dayKey(d), i)))); const d = A.makeDraft(S.get()); assert.ok(!A.slotFull(d.date, G.CONFIG.slots.indexOf(d.slot))) })
T('search finds size, car, brand, model; junk finds nothing', () => { assert.equal(F.searchAll('1856515').tyres.length, 5); assert.equal(F.searchAll('swift').cars.length, 1); assert.equal(F.searchAll('mrf').brands.length, 1); assert.ok(F.searchAll('milaze').tyres.length); const z = F.searchAll('qqqq'); assert.equal(z.tyres.length + z.cars.length + z.brands.length, 0); assert.equal(F.searchAll('999 99 99').stocked, false) })
T('shop sorts what fits and is available first', () => { const l = F.runFilter({ ...F.NONE, mine: false }, swift); assert.equal(R.fit(l[0], swift), 'fits'); const lo = F.runFilter({ ...F.NONE, sort: 'low', mine: false }, null); assert.ok(lo.every((t, i) => !i || lo[i - 1].price <= t.price)) })
T('no dealer secrets on a tyre', () => C.TYRES.forEach(t => Object.keys(t).forEach(k => assert.ok(!/net|commission|cost|count|qty|dealer/i.test(k), k))))
T('Hindi keeps every placeholder', () => { for (const [k, x] of Object.entries(H.HI)) assert.deepEqual((x.match(/{\w+}/g) ?? []).sort(), (k.match(/{\w+}/g) ?? []).sort(), k) })
console.log(`${n - bad}/${n} rules pass`); await v.close(); process.exit(bad ? 1 : 0)
