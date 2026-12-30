import { CONFIG, SERVICES, canPickup, type ServiceId } from '../data/config'
import { brandById, deliveryFee, tyreBySku, type Tyre } from '../data/catalog'
import { vehicleById } from '../data/vehicles'
import type { Bill, CartLine, MyCar, Service, State } from './store'

export const activeCar = (s: State) => s.cars.find(c => c.id === s.car) ?? null
export const carSize = (c: MyCar | null) => c ? vehicleById(c.vehicle).variants[c.variant].size : null
export const carName = (c: MyCar) => { const v = vehicleById(c.vehicle); return `${v.make} ${v.model}` }
/** 'fits' only on an exact size match with the car's own spec. Never on rim alone (PDF page 8, safety rule). */
export const fit = (t: Tyre, c: MyCar | null): 'fits' | 'no' | 'unknown' => !c ? 'unknown' : carSize(c) === t.size ? 'fits' : 'no'

export const bill = (cart: CartLine[], service: Service, pin: string, extras: ServiceId[], firstUsed: boolean): Bill => {
  const qty = cart.reduce((n, l) => n + l.qty, 0)
  const tyres = cart.reduce((n, l) => n + l.qty * tyreBySku(l.sku).price, 0)
  const fits = service !== 'delivery'
  const fittingFree = service === 'showroom' && !firstUsed
  const fitting = !fits || fittingFree ? 0 : qty * CONFIG.fittingPerTyre
  const ex = fits ? SERVICES.filter(x => extras.includes(x.id)).reduce((n, x) => n + x.price * (x.per === 'tyre' ? qty : 1), 0) : 0
  const fee = service === 'delivery' ? deliveryFee(qty, pin) ?? 0 : service === 'pickup' ? CONFIG.pickup.fee : 0
  return { tyres, fitting, fittingFree, extras: ex, fee, total: tyres + fitting + ex + fee }
}
export const serviceOk = (service: Service, qty: number, pin: string) =>
  service === 'showroom' || (service === 'pickup' ? canPickup(pin) : deliveryFee(qty, pin) != null)

/** Everything that should make a customer stop and look before paying (CUS-06). */
export const cartWarnings = (s: State) => {
  const lines = s.cart.map(l => ({ ...l, t: tyreBySku(l.sku) })); const car = activeCar(s); const w: { id: string; text: string; vars?: Record<string, string> }[] = []
  if (lines.length > 1) {
    if (new Set(lines.map(l => l.t.size)).size > 1) w.push({ id: 'size', text: 'These tyres are different sizes. They cannot go on the same car together.' })
    else w.push({ id: 'mix', text: 'You are mixing different tyres. Keep the same tyre on both wheels of an axle.' })
  }
  if (car && lines.some(l => fit(l.t, car) === 'no')) w.push({ id: 'fit', text: 'Some tyres are not the listed size for your {car}.', vars: { car: vehicleById(car.vehicle).model } })
  if (lines.some(l => l.t.stock === 'confirm')) w.push({ id: 'stock', text: 'One tyre needs a stock check. You pay only after the seller confirms.' })
  return w
}
export const bySeller = (cart: CartLine[]) => {
  const m = new Map<string, CartLine[]>()
  cart.forEach(l => { const k = brandById(tyreBySku(l.sku).brand).seller; m.set(k, [...(m.get(k) ?? []), l]) })
  return [...m].map(([seller, lines]) => ({ seller, lines }))
}
export const rupee = (n: number) => '₹' + n.toLocaleString('en-IN')
export const nextDays = (n: number, from = 1) => Array.from({ length: n }, (_, i) => { const d = new Date(); d.setHours(0, 0, 0, 0); d.setDate(d.getDate() + from + i); return d })
export const dayKey = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
export const fromKey = (k: string) => { const [y, m, d] = k.split('-').map(Number); return new Date(y, m - 1, d) }
