/* Business settings. Every number here is a placeholder the owner must confirm (PDF page 30, open items). */
export const CONFIG = {
  showroom: { name: 'Tyre It Showroom', line: 'Civil Lines, Jhansi 284001', open: '9 AM to 7 PM' },
  delivery: { minPerTyre: 50, slabs: [{ km: 5, perTyre: 50 }, { km: 10, perTyre: 70 }, { km: 20, perTyre: 100 }] },
  pickup: { fee: 299, maxKm: 10 },
  fittingPerTyre: 75,
  holdMinutes: 10,
  maxQty: 5,
  slots: ['9 AM', '10 AM', '11 AM', '12 PM', '2 PM', '3 PM', '4 PM', '5 PM'],
  windows: ['9 AM – 12 PM', '12 – 3 PM', '3 – 6 PM'],
  support: { phone: 'To be confirmed', grievance: 'Grievance officer: to be named by the owner before launch' },
}
export type ServiceId = 'balancing' | 'alignment' | 'nitrogen'
export const SERVICES: { id: ServiceId; name: string; why: string; per: 'tyre' | 'car'; price: number; was: number }[] = [
  { id: 'balancing', name: 'Wheel balancing', why: 'Stops the steering from shaking at speed', per: 'tyre', price: 90, was: 120 },
  { id: 'alignment', name: 'Wheel alignment', why: 'Measured on a machine at the showroom', per: 'car', price: 349, was: 450 },
  { id: 'nitrogen', name: 'Nitrogen fill', why: 'Holds pressure longer than air', per: 'tyre', price: 40, was: 50 },
]
/* PIN code -> distance from showroom in km (sample service zone). */
export const ZONES: Record<string, { area: string; km: number }> = {
  '284001': { area: 'Civil Lines, Jhansi', km: 3 },
  '284002': { area: 'Jhansi City', km: 6 },
  '284003': { area: 'Nagra, Jhansi', km: 9 },
  '284128': { area: 'Raksa, Jhansi', km: 16 },
}
export const zoneOf = (pin: string) => ZONES[pin] ?? null
export const deliveryRate = (pin: string) => {
  const z = zoneOf(pin); if (!z) return null
  return CONFIG.delivery.slabs.find(s => z.km <= s.km)?.perTyre ?? null
}
export const canPickup = (pin: string) => { const z = zoneOf(pin); return !!z && z.km <= CONFIG.pickup.maxKm }
