import { useSyncExternalStore } from 'react'
import { BRANDS, TYRES, normaliseSize, type BrandId, type Tyre } from '../data/catalog'
import { VEHICLES } from '../data/vehicles'
import { carSize, fit } from './rules'
import type { MyCar } from './store'
/** Shop filters live outside the page so any tile in the app can open the shop already set up. */
export type Filter = { brands: BrandId[]; uses: string[]; size: string | null; mine: boolean; stock: boolean; sort: 'fit' | 'low' | 'high' }
export const NONE: Filter = { brands: [], uses: [], size: null, mine: true, stock: false, sort: 'fit' }
let f = NONE; const subs = new Set<() => void>()
export const setFilter = (p: Partial<Filter>) => { f = { ...f, ...p }; subs.forEach(s => s()) }
export const useFilter = () => useSyncExternalStore(s => (subs.add(s), () => subs.delete(s)), () => f)
export const runFilter = (x: Filter, car: MyCar | null): Tyre[] => {
  const size = x.size ?? (x.mine && car ? carSize(car) : null)
  const rank = (t: Tyre) => (fit(t, car) === 'fits' ? 0 : 2) + (t.stock === 'in' ? 0 : t.stock === 'confirm' ? 1 : 4)
  return TYRES.filter(t => (!x.brands.length || x.brands.includes(t.brand)) && (!x.uses.length || x.uses.includes(t.use)) && (!size || t.size === size) && (!x.stock || t.stock === 'in'))
    .sort((a, b) => x.sort === 'low' ? a.price - b.price : x.sort === 'high' ? b.price - a.price : rank(a) - rank(b) || a.price - b.price)
}
/** One box that understands a size typed any way, a brand, a model or a car. */
export const searchAll = (q: string) => {
  const s = q.trim().toLowerCase(); if (!s) return { size: null as string | null, stocked: false, brands: [], cars: [], tyres: [] as Tyre[] }
  const size = normaliseSize(s); const words = s.split(/\s+/)
  const has = (h: string) => words.every(w => h.toLowerCase().includes(w))
  const tyres = size ? TYRES.filter(t => t.size === size) : TYRES.filter(t => has(`${BRANDS.find(b => b.id === t.brand)!.name} ${t.name} ${t.pattern} ${t.use} ${t.size} ${t.w} r${t.r}`))
  return { size, stocked: !!size && tyres.length > 0, brands: size ? [] : BRANDS.filter(b => has(b.name)), cars: size ? [] : VEHICLES.filter(v => has(`${v.make} ${v.model}`)), tyres }
}
