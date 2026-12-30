import { deliveryRate, zoneOf } from './config'
export type BrandId = 'mrf' | 'ceat' | 'apollo' | 'jk' | 'bridgestone'
export type Stock = 'in' | 'confirm' | 'out'
export type Brand = { id: BrandId; name: string; seller: string; bg: string; fg: string; line: string }
export const BRANDS: Brand[] = [
  { id: 'ceat', name: 'CEAT', seller: 'Authorised CEAT partner, Jhansi', bg: 'var(--red)', fg: 'var(--butter)', line: 'Calm in the city' },
  { id: 'apollo', name: 'Apollo', seller: 'Authorised Apollo partner, Jhansi', bg: 'var(--marigold)', fg: 'var(--maroon)', line: 'Soft on bad roads' },
  { id: 'mrf', name: 'MRF', seller: 'MRF showroom, Jhansi', bg: 'var(--rubber)', fg: 'var(--butter)', line: 'Built to last' },
  { id: 'jk', name: 'JK Tyre', seller: 'Authorised JK Tyre partner, Jhansi', bg: 'var(--blush)', fg: 'var(--maroon)', line: 'Easy on the pocket' },
  { id: 'bridgestone', name: 'Bridgestone', seller: 'Authorised Bridgestone partner, Jhansi', bg: 'var(--maroon)', fg: 'var(--butter)', line: 'Quiet on the highway' },
]
export const brandById = (id: BrandId) => BRANDS.find(b => b.id === id)!
type Model = { id: string; brand: BrandId; name: string; pattern: string; use: 'City' | 'Highway' | 'Rain'; factor: number; warranty: number; sizes: string[] }
const ALL = ['185/65 R15', '165/80 R14', '165/70 R14', '195/55 R16', '205/65 R16', '215/60 R17', '195/60 R16', '215/60 R16']
const MODELS: Model[] = [
  { id: 'milaze', brand: 'ceat', name: 'Milaze X3', pattern: 'Four-rib touring', use: 'City', factor: 1, warranty: 5, sizes: ALL },
  { id: 'amazer', brand: 'apollo', name: 'Amazer 4G', pattern: 'Asymmetric comfort', use: 'Highway', factor: 1.065, warranty: 5, sizes: ALL },
  { id: 'ultima', brand: 'jk', name: 'Ultima', pattern: 'Directional V', use: 'Rain', factor: .913, warranty: 5, sizes: ALL },
  { id: 'ecotred', brand: 'mrf', name: 'Ecotred', pattern: 'Zig-zag block', use: 'City', factor: 1.13, warranty: 6, sizes: ALL },
  { id: 'sturdo', brand: 'bridgestone', name: 'Sturdo', pattern: 'S-groove highway', use: 'Highway', factor: 1.24, warranty: 5, sizes: ALL },
]
const BASE: Record<string, [number, string]> = {
  '185/65 R15': [4599, '88H'], '165/80 R14': [3899, '85T'], '165/70 R14': [3699, '81T'], '195/55 R16': [5799, '87H'],
  '205/65 R16': [6699, '95H'], '215/60 R17': [8299, '96H'], '195/60 R16': [6199, '89H'], '215/60 R16': [6899, '95H'],
}
/* Charm pricing to x99, same rule for every SKU (PRI-02). */
const charm = (n: number) => Math.round((n + 1) / 100) * 100 - 1
const STOCK: Record<string, Stock> = { 'sturdo|185/65 R15': 'confirm', 'ecotred|205/65 R16': 'out', 'ultima|215/60 R17': 'confirm', 'amazer|165/70 R14': 'out' }
export type Tyre = {
  sku: string; brand: BrandId; name: string; pattern: string; use: Model['use']; size: string; w: number; p: number; r: number
  load: string; speed: string; price: number; stock: Stock; warranty: number; img: string; made: string; tubeless: true; condition: 'New'
}
export const parseSize = (s: string) => { const m = s.match(/(\d{3})\D+(\d{2})\D+(\d{2})/); return m ? { w: +m[1], p: +m[2], r: +m[3] } : null }
/** Accepts 185/65R15, 185 65 15, 1856515, 185-65-r15 and returns "185/65 R15". */
export const normaliseSize = (q: string) => {
  const d = q.replace(/[^\d]/g, ''); if (d.length < 7) return null
  return `${d.slice(0, 3)}/${d.slice(3, 5)} R${d.slice(5, 7)}`
}
export const TYRES: Tyre[] = MODELS.flatMap(m => m.sizes.map(size => {
  const [base, ls] = BASE[size]; const { w, p, r } = parseSize(size)!
  return { sku: `${m.id}-${w}${p}${r}`, brand: m.brand, name: m.name, pattern: m.pattern, use: m.use, size, w, p, r, load: ls.slice(0, 2), speed: ls.slice(2),
    price: charm(base * m.factor), stock: STOCK[`${m.id}|${size}`] ?? 'in', warranty: m.warranty, img: `tyre-${m.brand}`, made: 'Week 44, 2026', tubeless: true as const, condition: 'New' as const }
}))
export const tyreBySku = (sku: string) => TYRES.find(t => t.sku === sku)!
export const SIZES = ALL
export const LOAD_KG: Record<string, number> = { '81': 462, '85': 515, '87': 545, '88': 560, '89': 580, '95': 690, '96': 710 }
export const SPEED_KMH: Record<string, number> = { T: 190, H: 210, V: 240 }
export const deliveryDays = (t: Tyre, pin: string) => !zoneOf(pin) ? null : t.stock === 'in' ? 1 : t.stock === 'confirm' ? 3 : null
export const deliveryFee = (qty: number, pin: string) => { const r = deliveryRate(pin); return r == null ? null : r * qty }
