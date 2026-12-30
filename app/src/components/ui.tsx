import { animate, AnimatePresence, motion, useMotionValue, useTransform, type HTMLMotionProps } from 'motion/react'
import { useLayoutEffect, createContext, useCallback, useContext, useEffect, useRef, useState, type CSSProperties, type ReactNode } from 'react'
import { buzz, calm, S } from '../lib/feel'
import { t } from '../lib/i18n'
import { useNav } from '../lib/nav'

const P: Record<string, ReactNode> = {
  home: <path d="M3.5 11 12 3.8l8.500 7.200v8a1.800 1.800 0 0 1-1.800 1.800h-4V15h-5.400v5.800h-4A1.800 1.800 0 0 1 3.500 19z" fill="currentColor" stroke="none" />,
  shop: <><circle cx="12" cy="12" r="9" /><circle cx="12" cy="12" r="4" /><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.600 5.600l2.200 2.200M16.200 16.200l2.200 2.200M18.400 5.600l-2.200 2.200M7.800 16.200l-2.200 2.200" /></>,
  box: <path d="m12 3 8 4.200v9.600L12 21l-8-4.200V7.200zM4.300 7.300 12 11.300l7.700-4M12 11.500V21" />,
  user: <><circle cx="12" cy="8" r="4" fill="currentColor" stroke="none" /><path d="M4 20.500c.6-4.200 4-6.300 8-6.300s7.400 2.100 8 6.300z" fill="currentColor" stroke="none" /></>,
  cart: <><path d="M3 4h2.500l2.300 11h10l2.200-8H6.300" /><circle cx="9.500" cy="19.300" r="1.700" fill="currentColor" stroke="none" /><circle cx="16.800" cy="19.300" r="1.700" fill="currentColor" stroke="none" /></>,
  back: <path d="M14.500 5 7.500 12l7 7" />, next: <path d="m9.500 5 7 7-7 7" />, down: <path d="m5 9.500 7 7 7-7" />, x: <path d="m6 6 12 12M18 6 6 18" />, tick: <path d="m5 12.500 4.700 4.700L19 7.500" />, plus: <path d="M12 5v14M5 12h14" />, minus: <path d="M5 12h14" />,
  search: <><circle cx="10.800" cy="10.800" r="6.300" /><path d="m15.700 15.700 4.600 4.600" /></>, heart: <path d="M12 20S3.500 15 3.500 8.900A4.600 4.600 0 0 1 12 6.500a4.600 4.600 0 0 1 8.500 2.400C20.500 15 12 20 12 20z" />,
  pin: <path d="M12 21.500S5 15 5 9.700a7 7 0 0 1 14 0C19 15 12 21.500 12 21.500zm0-9.300a2.600 2.600 0 1 0 0-5.200 2.600 2.600 0 0 0 0 5.200z" fill="currentColor" fillRule="evenodd" stroke="none" />,
  scan: <path d="M4 8.500V6a2 2 0 0 1 2-2h2.500M15.500 4H18a2 2 0 0 1 2 2v2.500M20 15.500V18a2 2 0 0 1-2 2h-2.500M8.500 20H6a2 2 0 0 1-2-2v-2.500M4 12h16" />,
  spanner: <path d="M20.300 6.900 17 10.200l-3.200-3.200 3.300-3.300a5.200 5.200 0 0 0-6.700 6.700l-6.800 6.800a2.260 2.260 0 0 0 3.200 3.200l6.800-6.800a5.200 5.200 0 0 0 6.700-6.700z" fill="currentColor" stroke="none" />,
  key: <><circle cx="8" cy="15.500" r="4.500" /><path d="m11.500 12.500 8-8M16 8l3 3" /></>, filter: <path d="M4 7h9M19 7h1M4 17h1M11 17h9M16 4.500v5M8 14.500v5" />, compare: <path d="M8 4v16M8 4 4.500 7.500M8 4l3.500 3.500M16 20V4M16 20l-3.500-3.500M16 20l3.500-3.500" />,
  bin: <path d="M4.500 7h15M9.500 7V4.500h5V7M6.500 7l1 13h9l1-13" />, globe: <><circle cx="12" cy="12" r="8.500" /><path d="M3.500 12h17M12 3.500c5 5.500 5 11.500 0 17M12 3.500c-5 5.500-5 11.500 0 17" /></>, bell: <path d="M6 16.500V11a6 6 0 0 1 12 0v5.500l1.500 2h-15zM10 21h4" />, sound: <path d="M4 9.500v5h3.500L12 18.500v-13L7.500 9.500zM15.500 9a4.200 4.200 0 0 1 0 6M18 6.500a8 8 0 0 1 0 11" />, doc: <path d="M6 3.500h8l4.500 4.500v12.500H6zM9 12h6M9 16h6" />, help: <><circle cx="12" cy="12" r="8.500" /><path d="M9.700 9.700A2.500 2.500 0 1 1 12 13v1.200M12 17v.1" /></>, lock: <path d="M6 10.500h12v10H6zM8.500 10.500V8a3.500 3.500 0 0 1 7 0v2.500" />, car: <path d="M4 16.500v-4l2-5.500h12l2 5.500v4zM4 12.500h16M6.500 16.500V19M17.500 16.500V19" />, flask: <path d="M9 3.500h6M10 3.500v6L5 19a1.500 1.500 0 0 0 1.300 2h11.400a1.500 1.500 0 0 0 1.300-2l-5-9.500v-6M7.500 15h9" />, cam: <><path d="M4 8h3.500L9 5.500h6L16.500 8H20v11H4z" /><circle cx="12" cy="13" r="3.300" /></>, clock: <><circle cx="12" cy="12" r="8.500" /><path d="M12 7v5.300l3.500 2" /></>,
}
export const Icon = ({ n, s = 24, w = 2.4, style }: { n: keyof typeof P | string; s?: number; w?: number; style?: CSSProperties }) => <svg width={s} height={s} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={w} strokeLinecap="round" strokeLinejoin="round" aria-hidden style={{ flex: 'none', display: 'block', ...style }}>{P[n]}</svg>

/** Every pressable thing. Squashes like rubber under the thumb. */
export function Tap({ onClick, buzzMs = 8, squash = .96, ...p }: Omit<HTMLMotionProps<'button'>, 'onClick'> & { onClick?: (el: HTMLButtonElement) => void; buzzMs?: number; squash?: number }) {
  return <motion.button type="button" whileTap={calm() ? undefined : { scale: squash }} transition={S.pop} onClick={e => { buzz(buzzMs); onClick?.(e.currentTarget) }} {...p} />
}
export const Btn = ({ kind = '', full, sm, className = '', ...p }: Parameters<typeof Tap>[0] & { kind?: string; full?: boolean; sm?: boolean }) => <Tap className={`btn ${kind} ${full ? 'full' : ''} ${sm ? 'sm' : ''} ${className}`} {...p} />
export const BackBtn = ({ n = 'back' }: { n?: string }) => { const nav = useNav(); return <Tap className="ico" aria-label={t('Go back')} onClick={nav.back}><Icon n={n} /></Tap> }
export function Top({ title, children }: { title?: string; children?: ReactNode }) { return <header className="top"><BackBtn /><h3 className="grow">{title}</h3>{children}</header> }

/** Numbers roll like an odometer. Screen readers get the plain value. */
export function Num({ v, pre = '₹' }: { v: number; pre?: string }) {
  const s = pre ? v.toLocaleString('en-IN') : String(v)
  return <span className="num"><span className="sr">{pre + s}</span><i aria-hidden>{pre}</i>{[...s].map((c, i) => { const k = s.length - i; return /\d/.test(c) ? <Digit key={k} d={+c} i={k} /> : <i key={'c' + k} aria-hidden>{c}</i> })}</span>
}
const Digit = ({ d, i }: { d: number; i: number }) => <i aria-hidden><span style={{ visibility: 'hidden' }}>0</span><motion.span className="reel" style={{ position: 'absolute', top: 0, left: 0 }} initial={false} animate={{ y: `${-d * 10}%` }} transition={calm() ? { duration: 0 } : { type: 'spring', stiffness: 130, damping: 17, delay: i * .025 }}>{Array.from({ length: 10 }, (_, n) => <b key={n}>{n}</b>)}</motion.span></i>

/** Headline whose letters arrive wide and settle, using the font's real width axis. */
export function Shout({ children, as: As = 'h1', style, delay = 0 }: { children: string; as?: 'h1' | 'h2'; style?: CSSProperties; delay?: number }) {
  const words = children.split(' ')
  if (calm()) return <As style={style}>{children}</As>
  return <As style={style} aria-label={children}>{words.map((w, i) => <span key={i} aria-hidden style={{ display: 'inline-block', overflow: 'clip', overflowClipMargin: '.12em', paddingBottom: '.06em', marginBottom: '-.06em' }}><motion.span style={{ display: 'inline-block' }} initial={{ y: '105%', fontStretch: '125%' }} animate={{ y: 0, fontStretch: '104%' }} transition={{ type: 'spring', stiffness: 240, damping: 21, delay: delay + i * .055 }}>{w}{i < words.length - 1 ? '\u00a0' : ''}</motion.span></span>)}</As>
}
/** Handwritten aside. */
export const Say = ({ children, style, rot = -5, delay = .5, size = 24 }: { children: ReactNode; style?: CSSProperties; rot?: number; delay?: number; size?: number }) => <motion.span className="kalam" style={{ display: 'inline-block', fontSize: size, lineHeight: 1.05, ...style }} initial={calm() ? false : { scale: 0, rotate: rot - 18 }} animate={{ scale: 1, rotate: rot }} transition={{ ...S.pop, delay }}>{children}</motion.span>

const D = {
  ring: ['M92 20C60 6 14 18 9 46c-4 24 40 36 84 30 46-6 66-26 58-45C143 11 96 7 58 17', '0 0 160 86'], under: ['M4 13C50 5 104 4 156 9M22 21c40-5 74-6 112-3', '0 0 160 28'], arrow: ['M6 8c34-8 58 6 52 28-4 16-28 14-26-2 3-20 44-22 58 24M76 46l15 14 10-19', '0 0 106 66'], burst: ['M40 14 34 2M56 16 64 3M69 28l13-7M26 27 12 20M71 44l15 2M24 43 9 46', '0 0 95 50'], tick: ['M6 28c8 6 13 13 18 22C34 28 50 14 74 4', '0 0 80 56'], loop: ['M4 40C40 8 74 60 96 38s-22-42-30-18c-8 26 36 46 78 14', '0 0 150 66'],
} as const
/** Pen strokes that draw themselves. */
export function Pen({ n, w = 90, style, delay = .4, stroke = 5, color = 'currentColor', show = true }: { n: keyof typeof D; w?: number; style?: CSSProperties; delay?: number; stroke?: number; color?: string; show?: boolean }) {
  const [d, vb] = D[n]; const [, , vw] = vb.split(' ').map(Number)
  return <svg viewBox={vb} width={w} aria-hidden style={{ overflow: 'visible', pointerEvents: 'none', ...style }}><motion.path d={d} fill="none" stroke={color} strokeWidth={stroke * vw / w} strokeLinecap="round" strokeLinejoin="round" initial={calm() ? false : { pathLength: 0, opacity: 0 }} animate={show ? { pathLength: 1, opacity: 1 } : { pathLength: 0, opacity: 0 }} transition={{ pathLength: { duration: .62, delay, ease: [.5, .1, .2, 1] }, opacity: { duration: .01, delay } }} /></svg>
}
export const Doodle = ({ n, w, h = w, style, delay = .3 }: { n: string; w: number; h?: number; style?: CSSProperties; delay?: number }) => <motion.i className="dood" aria-hidden style={{ '--m': `url(/img/d-${n}.svg)`, width: w, height: h, ...style } as CSSProperties} initial={calm() ? false : { scale: .3, rotate: -20, opacity: 0 }} animate={{ scale: 1, rotate: 0, opacity: 1 }} transition={{ ...S.pop, delay }} />
export const Pattern = ({ o = .1, color }: { o?: number; color?: string }) => <i className="patt" aria-hidden style={{ '--m': 'url(/img/pattern.svg)', opacity: o, color } as CSSProperties} />

export function Sheet({ open, onClose, title, children }: { open: boolean; onClose: () => void; title: string; children: ReactNode }) {
  const ref = useRef<HTMLDivElement>(null)
  useEffect(() => { if (!open) return; const was = document.activeElement as HTMLElement | null; ref.current?.focus({ preventScroll: true }); const k = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); if (e.key === 'Tab') { const f = ref.current!.querySelectorAll<HTMLElement>('button:not(:disabled),input,textarea,select'); if (!f.length) return; const a = f[0], z = f[f.length - 1]; if (e.shiftKey && document.activeElement === a) { z.focus(); e.preventDefault() } else if (!e.shiftKey && document.activeElement === z) { a.focus(); e.preventDefault() } } }; addEventListener('keydown', k); return () => { removeEventListener('keydown', k); was?.focus?.({ preventScroll: true }) } }, [open])
  return <AnimatePresence>{open && <>
    <motion.div key="b" className="sheetbg" onClick={onClose} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} />
    <motion.div key="s" ref={ref} tabIndex={-1} role="dialog" aria-modal aria-label={title} className="sheet" initial={{ y: '100%' }} animate={{ y: 0 }} exit={{ y: '100%' }} transition={calm() ? { duration: .1 } : { type: 'spring', stiffness: 330, damping: 33 }} drag={calm() ? false : 'y'} dragConstraints={{ top: 0, bottom: 0 }} dragElastic={{ top: .04, bottom: .6 }} dragSnapToOrigin onDragEnd={(_, i) => { if (i.offset.y > 110 || i.velocity.y > 600) onClose() }}>
      <div className="grab" /><div className="row between" style={{ marginBottom: 14 }}><h2>{title}</h2><Tap className="ico" aria-label={t('Close')} onClick={onClose}><Icon n="x" /></Tap></div>{children}
    </motion.div></>}</AnimatePresence>
}
type Toast = { id: number; text: string; act?: string; fn?: () => void }
const ToastCtx = createContext<(text: string, act?: string, fn?: () => void) => void>(() => { })
export const useToast = () => useContext(ToastCtx)
export function Toasts({ children }: { children: ReactNode }) {
  const [q, setQ] = useState<Toast | null>(null); const tm = useRef(0)
  const show = useCallback((text: string, act?: string, fn?: () => void) => { clearTimeout(tm.current); setQ({ id: Math.random(), text, act, fn }); tm.current = window.setTimeout(() => setQ(null), act ? 5200 : 2800) }, [])
  return <ToastCtx.Provider value={show}>{children}<div role="status" aria-live="polite"><AnimatePresence>{q && <motion.div key={q.id} className="toast" initial={{ y: 60, opacity: 0, scale: .9 }} animate={{ y: 0, opacity: 1, scale: 1 }} exit={{ y: 40, opacity: 0 }} transition={S.snap}><span className="f1">{q.text}</span>{q.act && <button onClick={() => { q.fn?.(); setQ(null) }}>{q.act}</button>}</motion.div>}</AnimatePresence></div></ToastCtx.Provider>
}
export const Switch = ({ on, set, label }: { on: boolean; set: (b: boolean) => void; label: string }) => <button role="switch" aria-checked={on} aria-label={label} className={`switch ${on ? 'on' : ''}`} onClick={() => { buzz(); set(!on) }}><motion.i layout transition={S.snap} /></button>
export const Tick = ({ kind = '', s = 26 }: { kind?: '' | 'no' | 'q'; s?: number }) => <span className={`tickdot ${kind}`} style={{ width: s, height: s }}><Icon n={kind === 'no' ? 'x' : kind === 'q' ? 'clock' : 'tick'} s={s * .64} w={3.2} /></span>

/** Slide the tyre along the road to pay. Also works with the keyboard and with a plain press for assistive tech. */
export function RoadSlide({ label, onDone, disabled }: { label: string; onDone: () => void; disabled?: boolean }) {
  const box = useRef<HTMLDivElement>(null); const x = useMotionValue(0); const [max, setMax] = useState(260); const [gone, setGone] = useState(false)
  useEffect(() => { const m = () => box.current && setMax(box.current.clientWidth - 72); m(); const r = new ResizeObserver(m); box.current && r.observe(box.current); return () => r.disconnect() }, [])
  const rot = useTransform(x, v => v / 32 * 57.3), op = useTransform(x, [0, max * .5], [1, 0]), fill = useTransform(x, v => v + 72)
  const finish = () => { if (gone || disabled) return; setGone(true); buzz([10, 30, 30]); animate(x, max, { duration: calm() ? 0 : .25 }).then(onDone) }
  return <div ref={box} style={{ position: 'relative', height: 76, borderRadius: 26, background: 'var(--rubber)', overflow: 'hidden', opacity: disabled ? .5 : 1 }}>
    <motion.div aria-hidden style={{ position: 'absolute', inset: 0, right: 'auto', width: fill, background: 'var(--red)', borderRadius: 26 }} />
    <div aria-hidden style={{ position: 'absolute', left: 86, right: 14, top: '50%', height: 5, marginTop: 23, background: 'repeating-linear-gradient(90deg,var(--butter) 0 20px,transparent 20px 36px)', opacity: .28 }} />
    <motion.span aria-hidden style={{ position: 'absolute', inset: 0, display: 'grid', placeItems: 'center', paddingLeft: 60, paddingBottom: 6, color: 'var(--butter)', fontWeight: 750, fontSize: 18, opacity: op }}>{label}</motion.span>
    <motion.button type="button" aria-label={label} disabled={disabled} onKeyDown={e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); finish() } }} onClick={e => { if (e.detail === 0) finish() }}
      drag={disabled || gone ? false : 'x'} dragConstraints={{ left: 0, right: max }} dragElastic={0} dragMomentum={false} onDragEnd={() => { if (x.get() > max * .82) finish(); else animate(x, 0, S.soft) }}
      style={{ x, position: 'absolute', left: 4, top: 4, width: 68, height: 68, touchAction: 'none', cursor: 'grab', borderRadius: '50%' }}><motion.img src="/img/tyre-side.webp" alt="" style={{ rotate: rot, width: '100%', filter: 'brightness(1.9)' }} draggable={false} /><span style={{ position: 'absolute', inset: 0, display: 'grid', placeItems: 'center', color: 'var(--butter)' }}><Icon n="next" s={26} w={3.4} /></span></motion.button>
  </div>
}

/** Size of the app frame itself (not the window: on a desktop the app sits in a phone frame). Follows rotation and resizing. */
export function useAppSize() {
  const read = () => { const a = document.getElementById('app'); return { W: a?.offsetWidth || Math.min(innerWidth, 430), H: a?.offsetHeight || innerHeight } }
  const [v, setV] = useState(read)
  useLayoutEffect(() => { const f = () => setV(o => { const n = read(); return n.W === o.W && n.H === o.H ? o : n }); f(); addEventListener('resize', f); return () => removeEventListener('resize', f) }, [])
  return v
}
