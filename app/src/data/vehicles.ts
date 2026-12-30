export type Variant = { name: string; size: string }
export type Vehicle = { id: string; make: string; model: string; type: 'Hatchback' | 'SUV'; img: string; tint: string; years: [number, number]; variants: Variant[] }
/* Sample fitment table. Must be replaced by maker-approved data before launch (CAT-05). */
export const VEHICLES: Vehicle[] = [
  { id: 'swift', make: 'Maruti', model: 'Swift', type: 'Hatchback', img: 'car-swift', tint: 'red', years: [2018, 2026], variants: [{ name: 'ZXi', size: '185/65 R15' }, { name: 'LXi / VXi', size: '165/80 R14' }] },
  { id: 'baleno', make: 'Maruti', model: 'Baleno', type: 'Hatchback', img: 'car-baleno', tint: 'butter', years: [2019, 2026], variants: [{ name: 'Sigma / Delta', size: '185/65 R15' }, { name: 'Zeta / Alpha', size: '195/55 R16' }] },
  { id: 'wagonr', make: 'Maruti', model: 'WagonR', type: 'Hatchback', img: 'car-wagonr', tint: 'blush', years: [2019, 2026], variants: [{ name: 'LXi / VXi', size: '165/70 R14' }] },
  { id: 'creta', make: 'Hyundai', model: 'Creta', type: 'SUV', img: 'car-creta', tint: 'marigold', years: [2020, 2026], variants: [{ name: 'E / EX / S', size: '205/65 R16' }, { name: 'SX', size: '215/60 R17' }] },
  { id: 'nexon', make: 'Tata', model: 'Nexon', type: 'SUV', img: 'car-nexon', tint: 'butter', years: [2020, 2026], variants: [{ name: 'Smart / Pure', size: '195/60 R16' }, { name: 'Creative / Fearless', size: '215/60 R16' }] },
]
export const vehicleById = (id: string) => VEHICLES.find(v => v.id === id)!
