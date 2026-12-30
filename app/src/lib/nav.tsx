import { createContext, useCallback, useContext, useEffect, useLayoutEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { animate } from 'motion/react'
import { calm } from './feel'

export type Tab = 'home' | 'shop' | 'orders' | 'account'
export type Box = { x: number; y: number; w: number; h: number; tint?: string; r?: number }
export type Route = { id: number; name: string; arg?: string; from?: Box; leaving?: boolean; how?: 'grow' | 'slide' | 'up' }
type Nav = {
  stack: Route[]; tab: Tab; setTab: (t: Tab) => void
  /** Open a screen. Pass the tapped element and its tile grows into the new screen. */
  go: (name: string, arg?: string, el?: Element | null, tint?: string) => void
  back: () => void; home: (t?: Tab) => void; swap: (name: string, arg?: string) => void
}
const Ctx = createContext<Nav>(null!)
export const useNav = () => useContext(Ctx)
export const RouteCtx = createContext<{ route: Route; top: boolean }>({ route: { id: 0, name: 'root' }, top: true })
export const useTop = () => useContext(RouteCtx).top

const UP = new Set(['search', 'login', 'pay'])
export const boxOf = (el: Element, tint?: string): Box | undefined => {
  const app = document.getElementById('app'); if (!app) return
  const a = app.getBoundingClientRect(), b = el.getBoundingClientRect(), k = a.width / app.offsetWidth || 1
  return { x: (b.left - a.left) / k, y: (b.top - a.top) / k, w: b.width / k, h: b.height / k, tint: tint ?? getComputedStyle(el).backgroundColor, r: parseFloat(getComputedStyle(el).borderTopLeftRadius) || 28 }
}
const parse = (): Route[] => { const m = location.hash.match(/^#\/([a-z]+)(?:\/(.+))?$/); return m && !['home', 'shop', 'orders', 'account'].includes(m[1]) ? [{ id: 1, name: m[1], arg: m[2] && decodeURIComponent(m[2]) }] : [] }
const parseTab = (): Tab => { const m = location.hash.match(/^#\/(home|shop|orders|account)/); return (m?.[1] as Tab) ?? 'home' }

export function NavProvider({ children }: { children: ReactNode }) {
  const [stack, setStack] = useState<Route[]>(parse); const [tab, setTabS] = useState<Tab>(parseTab)
  const ids = useRef(10); const ref = useRef(stack); ref.current = stack; const goTab = useRef<Tab | null>(null); const busy = useRef(0)
  useEffect(() => {
    if (history.state?.d == null) { const n = ref.current.length; if (n) { const h = location.hash; history.replaceState({ d: 0 }, '', '#/home'); history.pushState({ d: 1 }, '', h) } else history.replaceState({ d: 0 }, '') }
    const pop = (e: PopStateEvent) => {
      const d = e.state?.d ?? 0
      setStack(s => { const live = s.filter(r => !r.leaving); if (d >= live.length) return s; let n = 0; return s.map(r => r.leaving ? r : n++ < d ? r : { ...r, leaving: true }) })
      if (goTab.current) { setTabS(goTab.current); goTab.current = null }
    }
    addEventListener('popstate', pop); return () => removeEventListener('popstate', pop)
  }, [])
  const depth = () => ref.current.filter(r => !r.leaving).length
  const go = useCallback<Nav['go']>((name, arg, el, tint) => {
    const now = performance.now(); if (now - busy.current < 260) return; busy.current = now   // a double tap opens one screen, not two
    const from = el ? boxOf(el, tint) : undefined
    const r: Route = { id: ++ids.current, name, arg, from, how: from ? 'grow' : UP.has(name) ? 'up' : 'slide' }
    history.pushState({ d: depth() + 1 }, '', `#/${name}${arg ? '/' + encodeURIComponent(arg) : ''}`); setStack(s => [...s, r])
  }, [])
  const back = useCallback(() => { if (depth()) history.back() }, [])
  const setTab = useCallback((t: Tab) => { setTabS(t); history.replaceState({ d: 0 }, '', `#/${t}`) }, [])
  const home = useCallback((t: Tab = 'home') => { const d = depth(); if (d) { goTab.current = t; history.go(-d) } else setTab(t) }, [setTab])
  const swap = useCallback<Nav['swap']>((name, arg) => {
    history.replaceState({ d: depth() }, '', `#/${name}${arg ? '/' + encodeURIComponent(arg) : ''}`)
    const r: Route = { id: ++ids.current, name, arg, how: 'up' }
    setStack(s => { const i = s.findLastIndex(x => !x.leaving); return i < 0 ? [r] : [...s.map((x, j) => j === i ? { ...x, leaving: true } : x), r] })
  }, [])
  const drop = useCallback((id: number) => setStack(s => s.filter(r => r.id !== id)), [])
  const v = useMemo(() => ({ stack, tab, setTab, go, back, home, swap, drop }), [stack, tab, setTab, go, back, home, swap, drop])
  return <Ctx.Provider value={v}>{children}</Ctx.Provider>
}

/** One screen on the stack. It opens by growing out of the tile that was tapped, and closes back into it. */
export function Layer({ route, top, children }: { route: Route; top: boolean; children: ReactNode }) {
  const ref = useRef<HTMLDivElement>(null), wash = useRef<HTMLDivElement>(null); const { drop } = useContext(Ctx) as Nav & { drop: (id: number) => void }
  const f = route.from; const shut = () => { const a = document.getElementById('app')!; return f ? `inset(${f.y}px ${Math.max(0, a.offsetWidth - f.x - f.w)}px ${Math.max(0, a.offsetHeight - f.y - f.h)}px ${f.x}px round ${f.r}px)` : '' }
  const OPEN = 'inset(0px 0px 0px 0px round 0px)'
  useLayoutEffect(() => {
    const el = ref.current!; const done = () => { el.style.clipPath = ''; el.style.transform = '' }
    if (calm()) { const a = animate(el, { opacity: [0, 1] }, { duration: .15 }); return () => a.stop() }
    if (route.how === 'grow' && f) {
      const a = animate(el, { clipPath: [shut(), OPEN] }, { type: 'spring', duration: .62, bounce: .12 }); a.then(done)
      if (wash.current) animate(wash.current, { opacity: [1, 0] }, { duration: .34, delay: .1, ease: 'easeOut' })
      const body = el.querySelector('.screen'); if (body) animate(body, { y: [26, 0], scale: [.96, 1] }, { type: 'spring', duration: .7, bounce: .18, delay: .06 }).then(() => { (body as HTMLElement).style.transform = '' })
    } else if (route.how) animate(el, route.how === 'up' ? { y: ['100%', '0%'] } : { x: ['100%', '0%'] }, { type: 'spring', duration: .5, bounce: .06 }).then(done)
  }, [])
  useEffect(() => {
    if (!route.leaving) return; const el = ref.current!; const end = () => drop(route.id)
    if (calm()) { animate(el, { opacity: 0 }, { duration: .12 }).then(end); return }
    if (route.how === 'grow' && f) { if (wash.current) animate(wash.current, { opacity: 1 }, { duration: .22, delay: .08 }); animate(el, { clipPath: [OPEN, shut()], opacity: [1, 1, 0] }, { duration: .4, ease: [.5, 0, .1, 1], opacity: { duration: .42, times: [0, .84, 1] } }).then(end) }
    else animate(el, route.how === 'up' ? { y: '100%' } : { x: '100%' }, { duration: .3, ease: [.5, 0, .2, 1] }).then(end)
    const t = setTimeout(end, 700); return () => clearTimeout(t)   // never leave a dead screen behind if the tab was hidden mid-animation
  }, [route.leaving])
  return <div ref={ref} className="layer" inert={!top || !!route.leaving} data-screen={route.name}>
    <RouteCtx.Provider value={{ route, top }}>{children}</RouteCtx.Provider>
    {f && <div ref={wash} className="wash" style={{ background: f.tint }} />}
  </div>
}
