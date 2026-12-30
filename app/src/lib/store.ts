import { useSyncExternalStore } from 'react'
import type { ServiceId } from '../data/config'
export type Service = 'showroom' | 'pickup' | 'delivery'
export type MyCar = { id: string; vehicle: string; variant: number; year: number; plate?: string; km?: string }
export type Address = { id: string; label: string; name: string; phone: string; line: string; pin: string }
export type CartLine = { sku: string; qty: number }
export type Stage = 'confirmed' | 'reserved' | 'transit' | 'ready' | 'done' | 'completed'
export type SubOrder = { seller: string; lines: { sku: string; qty: number; price: number }[]; stage: Stage; status: 'active' | 'cancelled' | 'refunded' }
export type Order = {
  id: string; at: number; subs: SubOrder[]; service: Service; date: string; slot: string; address?: Address
  extras: ServiceId[]; bill: Bill; pay: 'paid' | 'pending' | 'failed' | 'hold' /* hold = nothing charged, seller is checking stock */; ask?: 'ok' | 'no'; helper?: Helper; ref: string; method: string; carId?: string; otp: string; reviewed?: number
}
/** Someone else brings or hands over the car (pickup authority, ORD-08). */
export type Helper = { name: string; phone: string }
/** The basket as it goes through checkout; survives a refresh. */
export type Draft = { service: Service; date: string; slot: string; address: string | null; extras: ServiceId[]; agree: boolean; helper?: Helper }
export type Hold = { until: number; key: string }
export type Bill = { tyres: number; fitting: number; fittingFree: boolean; extras: number; fee: number; total: number }
export type Ticket = { id: string; order?: string; topic: string; note: string; at: number; status: 'Open' | 'We are on it' | 'Closed' }
export type Bench = { pay: 'success' | 'pending' | 'failed'; race: boolean; offline: boolean; slow: boolean; calm: boolean }
export type State = {
  v: 3; lang: 'en' | 'hi'; seen: boolean; user: { name: string; phone: string } | null; pin: string
  cars: MyCar[]; car: string | null; wish: string[]; compare: string[]; cart: CartLine[]; addresses: Address[]; orders: Order[]; tickets: Ticket[]
  draft: Draft | null; hold: Hold | null; firstUsed: boolean; push: boolean; whatsapp: boolean; sound: boolean; bench: Bench
}
const fresh = (): State => ({
  v: 3, lang: 'en', seen: false, user: null, pin: '284001', cars: [], car: null, wish: [], compare: [], cart: [], addresses: [], orders: [], tickets: [], draft: null, hold: null,
  firstUsed: false, push: false, whatsapp: false, sound: true, bench: { pay: 'success', race: false, offline: false, slow: false, calm: false },
})
const KEY = 'tyreit'
let state: State = (() => { try { const s = JSON.parse(localStorage.getItem(KEY) || ''); return s?.v === 3 ? { ...fresh(), ...s } : fresh() } catch { return fresh() } })()
const subs = new Set<() => void>()
export const get = () => state
export const set = (p: Partial<State> | ((s: State) => Partial<State>)) => {
  state = { ...state, ...(typeof p === 'function' ? p(state) : p) }
  try { localStorage.setItem(KEY, JSON.stringify(state)) } catch { /* private mode: keep going in memory */ }
  subs.forEach(f => f())
}
export const reset = () => { state = fresh(); try { localStorage.removeItem(KEY) } catch { /* ignore */ } subs.forEach(f => f()) }
export const useStore = <T,>(sel: (s: State) => T): T => useSyncExternalStore(f => (subs.add(f), () => subs.delete(f)), () => sel(state))
export const uid = (p = '') => p + Math.random().toString(36).slice(2, 8).toUpperCase()

export const setQty = (sku: string, qty: number) => set(s => ({
  cart: qty <= 0 ? s.cart.filter(l => l.sku !== sku) : s.cart.some(l => l.sku === sku) ? s.cart.map(l => l.sku === sku ? { ...l, qty } : l) : [...s.cart, { sku, qty }],
}))
export const toggleWish = (sku: string) => set(s => ({ wish: s.wish.includes(sku) ? s.wish.filter(x => x !== sku) : [...s.wish, sku] }))
export const setBench = (b: Partial<Bench>) => set(s => ({ bench: { ...s.bench, ...b } }))
export const cartCount = (s: State) => s.cart.reduce((n, l) => n + l.qty, 0)
