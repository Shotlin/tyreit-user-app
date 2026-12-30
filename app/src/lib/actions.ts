import { CONFIG, type ServiceId } from '../data/config'
import { tyreBySku } from '../data/catalog'
import { bill, bySeller, dayKey, fromKey, nextDays } from './rules'
import { get, set, uid, type Order, type Service, type Stage, type State, type SubOrder } from './store'

export const wait = (ms: number) => new Promise<void>(r => setTimeout(r, ms))
/** Every simulated server call goes through here so slow and offline states can be tested. */
export const server = async (ms = 700) => { await wait(get().bench.slow ? ms * 4 : ms); if (get().bench.offline || !navigator.onLine) throw new Error('offline') }
export const needsCheck = (s: State) => s.cart.some(l => tyreBySku(l.sku).stock === 'confirm')
export const soldOut = (s: State) => s.cart.filter(l => tyreBySku(l.sku).stock === 'out')
export const cartKey = (s: State) => s.cart.map(l => l.sku + l.qty).join('|')
/** Showroom and pickup need the tyres in the shop first: tomorrow if in stock, three days if the seller must confirm. */
export const firstDay = (s: State) => needsCheck(s) ? 3 : 1
export const days = (s: State) => nextDays(7, firstDay(s))
/* Same slot is full for everyone: a stable pattern from the date, so it never flickers between visits. */
export const slotFull = (day: string, i: number) => { const d = fromKey(day); return (d.getDate() * 7 + i * 5) % 9 === 0 || (d.getDay() === 0 && i > 4) }
export const makeDraft = (s: State) => { const d = days(s)[0]; const k = dayKey(d); const i = CONFIG.slots.findIndex((_, n) => !slotFull(k, n)); return { service: 'showroom' as Service, date: k, slot: CONFIG.slots[i], address: s.addresses[0]?.id ?? null, extras: [] as ServiceId[], agree: false } }
export const draftBill = (s: State) => { const d = s.draft!; const a = s.addresses.find(x => x.id === d.address); return bill(s.cart, d.service, d.service === 'showroom' ? s.pin : a?.pin ?? s.pin, d.extras, s.firstUsed) }

/** Hold the exact tyres before any money moves. Fails when someone else took the last one. */
export const reserve = async () => {
  await server(900); if (get().bench.race) { set(s => ({ bench: { ...s.bench, race: false } })); throw new Error('race') }
  const hold = { until: Date.now() + CONFIG.holdMinutes * 60e3, key: cartKey(get()) }; set({ hold }); return hold
}
const otp = () => String(1000 + Math.floor(Math.random() * 9000))
export const place = (pay: Order['pay'], method: string) => {
  const s = get(), d = s.draft!, b = draftBill(s); const confirm = pay === 'paid'
  const o: Order = {
    id: 'TI' + uid(), at: Date.now(), service: d.service, date: d.date, slot: d.slot, address: d.service === 'showroom' ? undefined : s.addresses.find(a => a.id === d.address), extras: d.service === 'delivery' ? [] : d.extras, bill: b, pay, ref: pay === 'hold' ? '' : 'PAY' + uid(), method, carId: s.car ?? undefined, otp: otp(), helper: d.helper,
    subs: bySeller(s.cart).map(g => ({ seller: g.seller, stage: confirm ? 'reserved' : 'confirmed', status: 'active', lines: g.lines.map(l => ({ ...l, price: tyreBySku(l.sku).price })) } as SubOrder)),
  }
  set({ orders: [o, ...s.orders], cart: [], draft: null, hold: null, firstUsed: s.firstUsed || (confirm && b.fittingFree) }); return o
}
export const patch = (id: string, f: (o: Order) => Partial<Order>) => set(s => ({ orders: s.orders.map(o => o.id === id ? { ...o, ...f(o) } : o) }))
export const settle = (id: string, ok: boolean) => { patch(id, o => ({ pay: ok ? 'paid' : 'failed', subs: o.subs.map(x => ({ ...x, stage: ok && x.stage === 'confirmed' ? 'reserved' : x.stage })) })); if (ok && get().orders.find(o => o.id === id)?.bill.fittingFree) set({ firstUsed: true }) }
export const STAGES: Stage[] = ['confirmed', 'reserved', 'transit', 'ready', 'done', 'completed']
export const advance = (id: string) => patch(id, o => ({ subs: o.subs.map(x => x.status !== 'active' ? x : { ...x, stage: STAGES[Math.min(5, STAGES.indexOf(x.stage) + 1)] }) }))
export const live = (o: Order) => o.subs.filter(x => x.status === 'active')
export const stageOf = (o: Order) => { const l = live(o); return l.length ? STAGES[Math.min(...l.map(x => STAGES.indexOf(x.stage)))] : null }
export const canChange = (o: Order) => { const s = stageOf(o); return !!s && STAGES.indexOf(s) < 3 && o.pay !== 'failed' }
/** Refund = the tyres of that seller; fees come back only when the whole order is cancelled. */
export const refundOf = (o: Order, i: number) => { const x = o.subs[i]; return live(o).length <= 1 ? o.bill.total - o.subs.filter((y, k) => k !== i && y.status !== 'active').reduce((n, y) => n + sum(y), 0) : sum(x) }
export const sum = (x: SubOrder) => x.lines.reduce((n, l) => n + l.price * l.qty, 0)
export const cancel = (id: string, i: number) => patch(id, o => ({ subs: o.subs.map((x, k) => k === i ? { ...x, status: o.pay === 'paid' ? 'refunded' : 'cancelled' } : x) }))
