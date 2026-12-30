import { animate, motion, useMotionValue } from 'motion/react'
import { useEffect, useRef, useState } from 'react'
import { Logo } from '../components/Logo'
import { Img } from '../components/things'
import { Btn, Pattern, Pen, Say, Tap, useAppSize } from '../components/ui'
import { buzz, calm, S, tick, unlock } from '../lib/feel'
import { t } from '../lib/i18n'
import { useNav } from '../lib/nav'
import { set, useStore } from '../lib/store'

/** The tyre rolls across the letters and lands as the dot. Under two seconds, any touch skips it. */
export function Splash({ onDone }: { onDone: () => void }) {
  const [out, setOut] = useState(false); const fin = useRef(false); const done = () => { if (!fin.current) { fin.current = true; onDone() } }
  useEffect(() => { const a = setTimeout(() => setOut(true), calm() ? 500 : 1950), b = setTimeout(done, calm() ? 700 : 2450); return () => { clearTimeout(a); clearTimeout(b) } }, [])
  return <motion.div role="presentation" onPointerDown={() => { setOut(true); setTimeout(done, 260) }} style={{ position: 'absolute', inset: 0, background: 'var(--red)', zIndex: 100, display: 'grid', placeItems: 'center' }}
    initial={{ clipPath: 'circle(150% at 50% 50%)' }} animate={{ clipPath: out ? 'circle(0% at 61% 47%)' : 'circle(150% at 50% 50%)' }} transition={{ duration: calm() ? .1 : .5, ease: [.6, 0, .2, 1] }}>
    <Logo h={104} intro={!calm()} color="var(--butter)" dotColor="var(--rubber)" />
  </motion.div>
}

export function Welcome() {
  const { H } = useAppSize(), small = H < 720, T = Math.min(560, Math.max(330, H * .665))
  const nav = useNav(); const lang = useStore(s => s.lang); const rot = useMotionValue(0); const last = useRef<{ x: number; t: number; v: number } | null>(null); const [spun, setSpun] = useState(false)
  const words = [t('Find it.'), t('Fit it.'), t('Tyre it.')]
  useEffect(() => { if (calm()) return; const a = animate(rot, [-300, 0], { type: 'spring', stiffness: 26, damping: 9, delay: .1 }); return () => a.stop() }, [])
  const enter = (login: boolean) => { unlock(); set({ seen: true }); if (login) nav.go('login') }
  return <div className="screen on-dark" style={{ '--bg': 'var(--red)', '--fg': 'var(--butter)', overflow: 'hidden' } as React.CSSProperties}>
    <Pattern o={.13} color="var(--maroon)" /><header className="top" style={{ justifyContent: 'space-between' }}><Logo h={34} color="var(--butter)" dotColor="var(--rubber)" />
      <div className="row" role="radiogroup" aria-label={t('Language')} style={{ background: 'rgba(43,6,11,.28)', borderRadius: 17, padding: 4 }}>{([['en', 'English'], ['hi', 'हिंदी']] as const).map(([k, n]) => <Tap key={k} role="radio" aria-checked={lang === k} onClick={() => set({ lang: k })} style={{ position: 'relative', minHeight: 44, padding: '0 14px', fontWeight: 700, fontSize: 16, color: lang === k ? 'var(--maroon)' : '#fff' }}>{lang === k && <motion.i layoutId="lang" transition={S.snap} style={{ position: 'absolute', inset: 0, background: 'var(--butter)', borderRadius: 14 }} />}<span style={{ position: 'relative' }}>{n}</span></Tap>)}</div>
    </header>
    <div style={{ padding: '8px 20px 0', position: 'relative', zIndex: 2 }}>
      <h1 aria-label={words.join(' ')} style={{ fontSize: small ? 'clamp(42px,8.6vh,58px)' : 'clamp(54px,18.500vw,80px)', lineHeight: lang === 'hi' ? 1.12 : .87, letterSpacing: '-.045em' }}>{words.map((w, i) => <motion.span key={lang + i} aria-hidden style={{ display: 'block', originX: 0, color: i === 2 ? 'var(--maroon)' : undefined }} initial={calm() ? false : { x: -420, skewX: 22, fontStretch: '75%' }} animate={{ x: 0, skewX: 0, fontStretch: '112%' }} transition={{ type: 'spring', stiffness: 170, damping: 17, delay: .12 + i * .14 }}>{w}</motion.span>)}</h1>
      <p style={{ marginTop: small ? 8 : 14, maxWidth: 290, fontWeight: 550, fontSize: 18, color: '#fff' }}>{t('Real tyres from Jhansi’s dealers. We fit them, or bring them home.')}</p>
    </div>
    <div aria-hidden style={{ position: 'absolute', left: '50%', bottom: -T * .27, width: T, height: T, marginLeft: -T * .384, touchAction: 'none', cursor: 'grab', borderRadius: '50%' }}
      onPointerDown={e => { rot.stop(); last.current = { x: e.clientX, t: performance.now(), v: 0 }; e.currentTarget.setPointerCapture(e.pointerId) }}
      onPointerMove={e => { const l = last.current; if (!l) return; const dx = e.clientX - l.x, now = performance.now(); const before = Math.floor(rot.get() / 18); rot.set(rot.get() + dx * .3); if (Math.floor(rot.get() / 18) !== before) tick(); l.v = l.v * .6 + dx * .3 / Math.max(1, now - l.t) * .4; l.x = e.clientX; l.t = now; setSpun(true) }}
      onPointerUp={() => { const v = last.current?.v ?? 0; last.current = null; buzz(); animate(rot, rot.get() + v * 900, { duration: 2, ease: [.1, .7, .2, 1] }) }}>
      <motion.div initial={calm() ? false : { x: 560 }} animate={{ x: 0 }} transition={{ type: 'spring', stiffness: 26, damping: 9, delay: .1 }}><motion.div style={{ rotate: rot }}><Img n="tyre-side" /></motion.div></motion.div>
    </div>
    {!spun && !small && <div aria-hidden style={{ position: 'absolute', left: 22, bottom: lang === 'hi' ? 300 : 322, color: 'var(--butter)', pointerEvents: 'none' }}><Say size={30} rot={-8} delay={1.5}>{t('spin me!')}</Say><Pen n="arrow" w={62} delay={1.7} style={{ display: 'block', marginLeft: 26, marginTop: 2 }} /></div>}
    <div style={{ marginTop: 'auto', padding: '0 14px calc(16px + var(--sab))', position: 'relative', zIndex: 3 }} className="col g8">
      <motion.div initial={calm() ? false : { y: 120 }} animate={{ y: 0 }} transition={{ ...S.soft, delay: .5 }} className="col g8">
        <Btn full kind="cream" onClick={() => enter(false)}>{t('Start shopping')}</Btn>
        <Btn full kind="dark" onClick={() => enter(true)}>{t('Log in with mobile number')}</Btn>
        <p className="xs c" style={{ background: 'rgba(43,6,11,.82)', borderRadius: 14, padding: '9px 12px' }}>{t('We use your number and address only for your orders. Nothing is shared for ads.')}</p>
      </motion.div>
    </div>
  </div>
}
