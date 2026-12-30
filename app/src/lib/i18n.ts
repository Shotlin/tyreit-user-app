import { get } from './store'
import { HI } from './hi'
/** Strings are written in English where they are used. Hindi lives in hi.ts; anything missing falls back to English and is caught by tests. */
export const missing = new Set<string>()
export const t = (s: string, vars?: Record<string, string | number>) => {
  let out = s; if (get().lang === 'hi') { if (HI[s]) out = HI[s]; else missing.add(s) }
  if (vars) for (const k in vars) out = out.replaceAll(`{${k}}`, String(vars[k])); return out
}
export const dayName = (d: Date, long = false) => d.toLocaleDateString(get().lang === 'hi' ? 'hi-IN' : 'en-IN', { weekday: long ? 'long' : 'short' })
export const dayMonth = (d: Date) => d.toLocaleDateString(get().lang === 'hi' ? 'hi-IN' : 'en-IN', { day: 'numeric', month: 'short' })
