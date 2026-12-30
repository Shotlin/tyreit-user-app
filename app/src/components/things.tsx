import { animate, AnimatePresence, motion, useMotionValue, useMotionValueEvent, useTransform, type MotionValue } from 'motion/react'
import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties, type ReactNode } from 'react'
import W from '../data/wheels.json'
import { LOAD_KG, SPEED_KMH, brandById, type BrandId, type Tyre } from '../data/catalog'
import { bolt, calm, play, S, thud, tick } from '../lib/feel'
import { t } from '../lib/i18n'
import { useTop, useNav } from '../lib/nav'
import { activeCar, fit, rupee } from '../lib/rules'
import { toggleWish, useStore } from '../lib/store'
import type { TyreScene, View } from '../lib/tyre3d'
import { Icon, Num, Tap, Tick } from './ui'

export const Img = ({ n, alt = '', ...p }: { n: string; alt?: string; style?: CSSProperties; className?: string; onLoad?: () => void }) => <img src={`/img/${n}.webp`} alt={alt} draggable={false} decoding="async" {...p} />

/* ------------------------------------------------------------------ Car with wheels that really turn */
type WD = Record<string, { ar: number; w: number[][] }>
export function Car({ img, drive, style }: { img: string; drive?: MotionValue<number>; style?: CSSProperties }) {
  const box = useRef<HTMLDivElement>(null); const zero = useMotionValue(0); const d = (W as WD)[img]; const width = useRef(300)
  useLayoutEffect(() => { const m = () => { if (box.current) width.current = box.current.clientWidth || 300 }; m(); const r = new ResizeObserver(m); r.observe(box.current!); return () => r.disconnect() }, [])
  const rot = useTransform(drive ?? zero, v => v / (width.current * (d?.w[0][2] ?? .08)) * 57.3)
  return <div ref={box} className="car" style={style}><Img n={img} style={{ width: '100%' }} />
    {drive && d && d.w.map(([x, y, r], i) => { const rr = r * .97; return <motion.i key={i} className="wh" style={{ rotate: rot, width: `${rr * 200}%`, height: `${rr * 200 * d.ar}%`, left: `${(x - rr) * 100}%`, top: `${(y - rr * d.ar) * 100}%`, backgroundImage: `url(/img/${img}.webp)`, backgroundSize: `${100 / (rr * 2)}% auto`, backgroundPosition: `${(x - rr) / (1 - rr * 2) * 100}% ${(y - rr * d.ar) / (1 - rr * 2 * d.ar) * 100}%` }} /> })}
  </div>
}
/** The car drives in, wheels turning exactly as far as it travels, and rocks on its springs when it stops. */
export function CarIn({ img, from = -340, style, delay = .15 }: { img: string; from?: number; style?: CSSProperties; delay?: number }) {
  const x = useMotionValue(calm() ? 0 : from), tilt = useMotionValue(0)
  useEffect(() => { if (calm()) { x.set(0); return } x.set(from); const a = animate(x, 0, { type: 'spring', stiffness: 62, damping: 14, delay }); const b = animate(tilt, [0, -1.6, 1.5, -.5, 0], { duration: 1.3, delay: delay + .1, times: [0, .2, .62, .82, 1] }); return () => { a.stop(); b.stop() } }, [img])
  return <motion.div style={{ x, rotate: tilt, originX: '80%', originY: '100%', ...style }}><Car img={img} drive={x} /></motion.div>
}

/* ------------------------------------------------------------------ Tyre dial: turn the tyre to choose */
export function Dial<T extends string>({ items, value, onChange, size, label, arc, children, ring = 'currentColor', pointer = 'currentColor' }: {
  items: { id: T; label: string }[]; value: T; onChange: (v: T) => void; size: number; label: string; arc?: number; children?: ReactNode; ring?: string; pointer?: string
}) {
  const step = arc ?? 360 / items.length, idx = Math.max(0, items.findIndex(i => i.id === value))
  const rot = useMotionValue(-idx * step); const ref = useRef<HTMLDivElement>(null); const live = useRef(idx); const drag = useRef<{ a: number; last: number; v: number; t: number; moved: number } | null>(null)
  const N = items.length, norm = (i: number) => arc ? Math.min(N - 1, Math.max(0, i)) : ((i % N) + N) % N; const [near, setNear] = useState(idx)
  useMotionValueEvent(rot, 'change', r => { const i = norm(Math.round(-r / step)); if (i !== live.current) { live.current = i; setNear(i); tick() } })
  const goal = useRef(idx)   // where the dial is heading, so quick key presses add up
  const settle = (target: number) => { goal.current = arc ? Math.min(N - 1, Math.max(0, target)) : target; const r = -(arc ? Math.min(N - 1, Math.max(0, target)) : target) * step; animate(rot, r, calm() ? { duration: 0 } : { type: 'spring', stiffness: 170, damping: 17 }); onChange(items[norm(target)].id) }
  useEffect(() => { if (drag.current) return; if (norm(goal.current) === idx) return; const cur = Math.round(-rot.get() / step); let d = idx - norm(cur); if (!arc) { if (d > N / 2) d -= N; if (d < -N / 2) d += N } goal.current = cur + d; animate(rot, -(cur + d) * step, calm() ? { duration: 0 } : { type: 'spring', stiffness: 170, damping: 17 }) }, [idx])
  const ang = (e: React.PointerEvent) => { const b = ref.current!.getBoundingClientRect(); return Math.atan2(e.clientY - b.top - b.height / 2, e.clientX - b.left - b.width / 2) * 57.2958 }
  return <div ref={ref} className="dial" style={{ width: size }} role="slider" tabIndex={0} aria-label={label} aria-valuemin={1} aria-valuemax={N} aria-valuenow={idx + 1} aria-valuetext={items[idx].label}
    onKeyDown={e => { const d = e.key === 'ArrowRight' || e.key === 'ArrowUp' ? 1 : e.key === 'ArrowLeft' || e.key === 'ArrowDown' ? -1 : 0; if (d) { e.preventDefault(); settle(goal.current + d) } }}
    onPointerDown={e => { if (e.button) return; rot.stop(); drag.current = { a: ang(e), last: performance.now(), v: 0, t: rot.get(), moved: 0 } }}
    onPointerMove={e => { const d = drag.current; if (!d) return; let da = ang(e) - d.a; if (da > 180) da -= 360; if (da < -180) da += 360; d.a = ang(e); d.moved += Math.abs(da); if (d.moved > 3) ref.current!.setPointerCapture(e.pointerId); const now = performance.now(), dt = Math.max(1, now - d.last); d.v = d.v * .7 + da / dt * .3; d.last = now; let r = rot.get() + da; if (arc) { const lo = -(N - 1) * step; if (r > 0 || r < lo) r = rot.get() + da * .35 } rot.set(r) }}
    onPointerUp={() => { const d = drag.current; drag.current = null; if (!d || d.moved <= 3) return; const v = performance.now() - d.last > 80 ? 0 : d.v; settle(Math.round(-(rot.get() + v * 190) / step)) }}
    onPointerCancel={() => { drag.current = null; settle(Math.round(-rot.get() / step)) }}>
    <motion.svg viewBox="-100 -100 200 200" style={{ position: 'absolute', inset: 0, rotate: rot }} aria-hidden>{Array.from({ length: 90 }, (_, i) => <line key={i} y1={-77.5} y2={i % 5 ? -80 : -82.500} transform={`rotate(${i * 4})`} stroke={ring} strokeWidth={i % 5 ? .7 : 1.300} strokeLinecap="round" opacity={i % 5 ? .5 : .9} />)}</motion.svg>
    <motion.div className="t" style={{ rotate: rot }}><Img n="tyre-side" style={{ width: '100%' }} /></motion.div>
    <motion.div style={{ rotate: rot, position: 'absolute', inset: 0 }}>{items.map((it, i) => <div key={it.id} className="stop" style={{ transform: `rotate(${i * step}deg) translateY(${-size * .462}px)` }}><motion.button type="button" tabIndex={-1} animate={{ scale: near === i ? 1.32 : .92, opacity: 1 }} transition={S.snap} style={{ x: '-50%', y: '-50%', transform: 'none' }} onClick={() => { if ((drag.current?.moved ?? 0) > 3) return; const cur = Math.round(-rot.get() / step); let d = i - norm(cur); if (!arc) { if (d > N / 2) d -= N; if (d < -N / 2) d += N } settle(cur + d) }}>{it.label}</motion.button></div>)}</motion.div>
    <svg viewBox="0 0 20 14" width={18} aria-hidden style={{ position: 'absolute', left: '50%', marginLeft: -9, top: size * .089 }}><path d="M2 1h16q1.500 0 .7 1.300l-7.500 10q-1.200 1.500-2.400 0l-7.500-10Q.5 1 2 1z" fill={pointer} /></svg>
    <div style={{ position: 'absolute', inset: '31%', display: 'grid', placeItems: 'center', textAlign: 'center', pointerEvents: 'none' }}>{children}</div>
  </div>
}

/* ------------------------------------------------------------------ Live 3D tyre */
export function Tyre3D({ brand, w, p, r, text, view, drag = true, absolute, entry = true, idle = 0, onFrame, style, label }: { brand: BrandId; w: number; p: number; r: number; text: string; view: View; drag?: boolean; absolute?: boolean; entry?: boolean; idle?: number; onFrame?: (s: TyreScene) => void; style?: CSSProperties; label: string }) {
  const cv = useRef<HTMLCanvasElement>(null), sc = useRef<TyreScene | null>(null), [ok, setOk] = useState<'wait' | 'on' | 'flat'>('wait'); const top = useTop(); const pt = useRef<{ x: number; y: number; go: boolean; t: number } | null>(null)
  const live = useRef({ brand, text, view, dim: { w, p, r } }); live.current = { brand, text, view, dim: { w, p, r } }   // what is chosen by the time the tyre is ready
  useEffect(() => {
    let dead = false, ro: ResizeObserver | undefined
    Promise.all([import('../lib/tyre3d'), new Promise(r => setTimeout(r, calm() ? 0 : 430)), document.fonts.load("800 118px 'Anek Latin Variable'").catch(() => null)]).then(async ([m]) => {
      if (dead || !cv.current) return
      try {
        const s = await m.TyreScene.make(cv.current, brand, text, { w, p, r }, !!absolute, () => dead); if (!s) return; const L = live.current; s.setBrand(L.brand, L.text); s.setDim(L.dim); s.setView(L.view); s.onFrame = onFrame
        if (entry && !calm()) { s.yaw = view.yaw - 2.2; s.tilt = view.tilt; s.zoom = view.zoom * .72; s.vSpin = 15 } else Object.assign(s, { yaw: view.yaw, tilt: view.tilt, zoom: view.zoom })
        s.idle = calm() ? 0 : idle; const b = cv.current.parentElement!; s.resize(b.clientWidth, b.clientHeight); ro = new ResizeObserver(() => s.resize(b.clientWidth, b.clientHeight)); ro.observe(b); sc.current = s; setOk('on')
      } catch { setOk('flat') }   // no WebGL: the photo below stays
    }).catch(() => setOk('flat'))
    return () => { dead = true; ro?.disconnect(); sc.current?.dispose(); sc.current = null }
  }, [])
  useEffect(() => { sc.current?.setBrand(brand, text) }, [brand, text]); useEffect(() => { sc.current?.setDim({ w, p, r }) }, [w, p, r]); useEffect(() => { sc.current?.setView(view) }, [view]); useEffect(() => { sc.current?.pause(!top) }, [top, ok])
  return <div style={{ position: 'relative', touchAction: 'pan-y', cursor: drag ? 'grab' : undefined, ...style }} role="img" aria-label={label}
    onPointerDown={e => { if (drag) pt.current = { x: e.clientX, y: e.clientY, go: false, t: performance.now() } }}
    onPointerMove={e => { const q = pt.current, s = sc.current; if (!q || !s) return; const dx = e.clientX - q.x, dy = e.clientY - q.y; if (!q.go) { if (Math.abs(dx) < 6) return; q.go = true; s.dragging = true; (e.currentTarget as HTMLElement).setPointerCapture(e.pointerId) } s.yaw += dx * .011; s.spin += dy * .008; const now = performance.now(); s.vYaw = dx * .011 / Math.max(.008, (now - q.t) / 1000); q.t = now; q.x = e.clientX; q.y = e.clientY; s.kick() }}
    onPointerUp={() => { const s = sc.current; if (pt.current?.go && s) { s.dragging = false; s.vYaw = Math.max(-14, Math.min(14, s.vYaw)); s.setView({ ...view }) } pt.current = null }} onPointerCancel={() => { const s = sc.current; if (s) { s.dragging = false; s.setView({ ...view }) } pt.current = null }}>
    {ok === 'flat' && <Img n={`tyre-${brand}`} style={{ position: 'absolute', inset: 0, margin: 'auto', height: '88%' }} />}
    <motion.canvas ref={cv} initial={{ opacity: 0 }} animate={{ opacity: ok === 'on' ? 1 : 0 }} transition={{ duration: .1 }} style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', display: 'block' }} />
  </div>
}

/* ------------------------------------------------------------------ Tap the wheels you want to change */
export const POS = ['fl', 'fr', 'rl', 'rr'] as const
export function WheelPicker({ qty, setQty, brand }: { qty: number; setQty: (n: number) => void; brand: BrandId }) {
  const ORDER: Record<number, string[]> = { 0: [], 1: ['fl'], 2: ['fl', 'fr'], 3: ['fl', 'fr', 'rl'], 4: ['fl', 'fr', 'rl', 'rr'], 5: ['fl', 'fr', 'rl', 'rr'] }
  const [on, setOn] = useState<string[]>(ORDER[Math.min(qty, 5)]); const spare = qty > on.length
  useEffect(() => { if (qty !== on.length + (spare ? 1 : 0) || Math.min(4, qty) !== on.length) setOn(ORDER[Math.min(5, qty)]) }, [qty])
  const NAMES: Record<string, string> = { fl: t('Front left'), fr: t('Front right'), rl: t('Rear left'), rr: t('Rear right') }
  const flip = (p: string) => { const n = on.includes(p) ? on.filter(x => x !== p) : [...on, p]; if (!n.length) return; if (n.length > on.length) bolt(); else tick(); setOn(n); setQty(n.length + (spare && n.length === 4 ? 1 : 0)) }
  const preset = (p: string[]) => { bolt(); setOn(p); setQty(p.length) }
  return <div className="row g12" style={{ alignItems: 'stretch' }}>
    <div style={{ position: 'relative', width: 158, height: 214, flex: 'none' }}>
      {POS.map((p, i) => { const act = on.includes(p); return <button key={p} type="button" aria-pressed={act} aria-label={NAMES[p]} onClick={() => flip(p)} style={{ position: 'absolute', width: 62, height: 84, left: i % 2 ? 96 : 0, top: i < 2 ? 14 : 124, zIndex: 2, display: 'grid', placeItems: 'center' }}>
        <span style={{ position: 'absolute', width: 26, height: 56, borderRadius: 8, border: '2.5px dashed currentColor', opacity: act ? 0 : .5 }} />
        <AnimatePresence>{act && <motion.span initial={calm() ? false : { x: i % 2 ? 70 : -70, rotate: i % 2 ? 40 : -40, opacity: 0 }} animate={{ x: 0, rotate: 0, opacity: 1 }} exit={{ x: i % 2 ? 60 : -60, rotate: i % 2 ? 50 : -50, opacity: 0 }} transition={{ ...S.drop, delay: calm() ? 0 : i * .05 }} style={{ position: 'absolute', width: 28, height: 58, borderRadius: 8, background: 'repeating-linear-gradient(0deg,#3a3330 0 3px,#15110f 3px 7px)', boxShadow: 'inset 5px 0 5px -3px #000,inset -5px 0 5px -3px #000,inset 0 7px 6px -4px #000,inset 0 -7px 6px -4px #000' }} />}</AnimatePresence></button> })}
      <motion.div key={qty} initial={calm() ? false : { y: -5 }} animate={{ y: 0 }} transition={S.pop} style={{ position: 'absolute', left: 29, top: 0, width: 100, pointerEvents: 'none' }}><Img n="car-top" style={{ height: 214, width: 100, objectFit: 'contain' }} /></motion.div>
    </div>
    <div className="col g6 f1" style={{ justifyContent: 'center' }}>
      {([[['fl', 'fr', 'rl', 'rr'], t('All four')], [['fl', 'fr'], t('Front pair')], [['rl', 'rr'], t('Rear pair')]] as [string[], string][]).map(([p, n]) => { const a = p.length === on.length && p.every(x => on.includes(x)) && !spare; return <Tap key={n} className={`chip ${a ? 'on' : 'ghost'}`} aria-pressed={a} onClick={() => preset(p)}>{n}</Tap> })}
      <Tap className={`chip ${spare ? 'on' : 'ghost'}`} aria-pressed={spare} onClick={() => { bolt(); if (spare) setQty(on.length); else { setOn(ORDER[4]); setQty(5) } }}>{t('+ spare')}</Tap>
      <span className="s b" style={{ padding: '4px 4px 0' }} aria-live="polite">{qty === 1 ? t('1 tyre') : t('{n} tyres', { n: qty })}</span>
    </div><span className="sr">{brandById(brand).name}</span></div>
}

/* ------------------------------------------------------------------ Product tile */
export const PC_TINT: Record<BrandId, string> = { ceat: 't-red', apollo: 't-marigold', mrf: 't-rubber', jk: 't-blush', bridgestone: 't-maroon' }
export const stockText = (x: Tyre) => x.stock === 'in' ? t('Available') : x.stock === 'confirm' ? t('Stock check needed') : t('Not available now')
export function TyreCard({ x, i = 0, wide }: { x: Tyre; i?: number; wide?: boolean }) {
  const nav = useNav(); const wish = useStore(s => s.wish.includes(x.sku)); const car = useStore(activeCar); const f = fit(x, car)
  return <motion.article className={`pc ${PC_TINT[x.brand]}`} style={{ width: wide ? 172 : undefined, ...(x.brand === 'mrf' ? { '--bg': 'var(--mint)', '--fg': 'var(--maroon)' } as CSSProperties : {}) }} initial={calm() ? false : { y: 50, opacity: 0 }} whileInView={{ y: 0, opacity: 1 }} viewport={{ once: true, margin: '80px' }} transition={{ ...S.soft, delay: i % 2 * .06 }}>
    <Tap squash={.97} className="open" aria-label={`${brandById(x.brand).name} ${x.name}, ${x.size}, ${rupee(x.price)}`} onClick={el => nav.go('product', x.sku, el.closest('.pc'))}>
      <span className="s b">{brandById(x.brand).name}</span>
      <motion.span className="im" whileInView={calm() ? undefined : { rotate: [-14, 0] }} viewport={{ once: true }} transition={{ ...S.pop, delay: .1 }}><Img n={x.img} style={{ opacity: x.stock === 'out' ? .45 : 1 }} /></motion.span>
      <span className="b" style={{ fontSize: 18, letterSpacing: '-.02em' }}>{x.name}</span><span className="xs">{x.size}</span>
      <span className="row between" style={{ marginTop: 'auto', paddingTop: 8 }}><span className="b" style={{ fontSize: 22, fontWeight: 800, letterSpacing: '-.03em' }}>{rupee(x.price)}</span>{f === 'fits' && x.stock !== 'out' && <Tick s={24} />}</span>
      {x.stock !== 'in' && <span className="xs b">{stockText(x)}</span>}{f === 'no' && <span className="xs b">{t('Not your size')}</span>}
    </Tap>
    <Tap className="wishb" aria-pressed={wish} aria-label={wish ? t('Remove from saved') : t('Save this tyre')} onClick={() => toggleWish(x.sku)}><motion.span animate={{ scale: wish ? [1, 1.5, 1] : 1 }}><Icon n="heart" s={23} style={{ fill: wish ? 'currentColor' : 'none' }} /></motion.span></Tap>
  </motion.article>
}
export const loadText = (x: Tyre) => t('{n} kg on each tyre', { n: LOAD_KG[x.load] ?? '—' }); export const speedText = (x: Tyre) => t('Up to {n} km/h', { n: SPEED_KMH[x.speed] ?? '—' })

/* ------------------------------------------------------------------ Tyres roll onto a road, one per tyre bought */
export function TyreRoad({ n, h = 150, color = 'currentColor' }: { n: number; h?: number; color?: string }) {
  const show = Math.min(n, 9), size = Math.min(92, 330 / Math.max(4, show * .92)); const was = useRef(0); const base = was.current; useEffect(() => { if (n > was.current) play('roll', .3); if (n < was.current) thud(); was.current = n }, [n])
  return <div aria-hidden style={{ position: 'relative', height: h, overflow: 'hidden' }}><div style={{ position: 'absolute', left: -20, right: -20, bottom: 13, height: 4, borderRadius: 2, background: color }} /><div style={{ position: 'absolute', left: 0, right: 0, bottom: 3, height: 3, background: `repeating-linear-gradient(90deg,${color} 0 22px,transparent 22px 40px)`, opacity: .5 }} />
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 17, height: size, display: 'flex', justifyContent: 'center' }}><AnimatePresence>{Array.from({ length: show }, (_, i) => { const d = 420, turn = d / (size / 2) * 57.3; return <motion.div layout={!calm()} key={i} style={{ width: size * .92, height: size, flex: 'none' }} initial={calm() ? false : { x: d }} animate={{ x: 0 }} exit={{ x: d }} transition={{ type: 'spring', stiffness: 60, damping: 13, delay: i >= base ? (i - base) * .07 : 0 }}><motion.img src="/img/tyre-side.webp" alt="" style={{ width: size, height: size, maxWidth: 'none' }} initial={calm() ? false : { rotate: turn }} animate={{ rotate: 0 }} exit={{ rotate: turn }} transition={{ type: 'spring', stiffness: 60, damping: 13, delay: i >= base ? (i - base) * .07 : 0 }} /></motion.div> })}</AnimatePresence></div></div>
}
export const Price = ({ v, size = 34 }: { v: number; size?: number }) => <span className="big" style={{ fontSize: size }}><Num v={v} /></span>
/** Spinner: the brand tyre, always rolling. */
export const Rolling = ({ s = 72 }: { s?: number }) => <motion.img src="/img/tyre-side.webp" alt="" style={{ width: s, height: s }} animate={{ rotate: 360 }} transition={{ repeat: Infinity, duration: 1.1, ease: 'linear' }} />
