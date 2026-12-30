import { animate, AnimatePresence, motion, useMotionValue, useScroll, useTransform } from 'motion/react'
import { useEffect, useRef, useState } from 'react'
import { CartBtn, PinSheet } from '../components/common'
import { Logo } from '../components/Logo'
import { Car, Img, TyreCard, PC_TINT } from '../components/things'
import { Btn, Doodle, Icon, Pattern, Pen, Say, Shout, Tap } from '../components/ui'
import { BRANDS, TYRES } from '../data/catalog'
import { CONFIG, zoneOf } from '../data/config'
import { VEHICLES, vehicleById } from '../data/vehicles'
import { calm, S } from '../lib/feel'
import { t } from '../lib/i18n'
import { useNav, useTop } from '../lib/nav'
import { activeCar, carSize, rupee } from '../lib/rules'
import { NONE, setFilter } from '../lib/shop'
import { useStore } from '../lib/store'

/** The road: a car drives through, stops, and the next one follows. Yours stays. */
function RoadCar({ img }: { img: string }) {
  const x = useMotionValue(calm() ? 0 : -430), tilt = useMotionValue(0)
  useEffect(() => { if (calm()) return; const a = animate(x, 0, { type: 'spring', stiffness: 55, damping: 13.500 }); const b = animate(tilt, [0, -1.800, 1.700, -.5, 0], { duration: 1.400, times: [0, .2, .6, .82, 1] }); return () => { a.stop(); b.stop() } }, [])
  return <motion.div style={{ x, rotate: tilt, originX: .82, originY: 1, position: 'absolute', left: '4%', right: '2%', bottom: 11 }} exit={calm() ? { opacity: 0 } : { x: 460, transition: { duration: .55, ease: [.6, 0, .9, .5] } }}><Car img={img} drive={x} /></motion.div>
}
function Hero() {
  const nav = useNav(); const car = useStore(activeCar); const top = useTop(); const [i, setI] = useState(0); const n = TYRES.filter(x => x.size === carSize(car) && x.stock !== 'out').length
  useEffect(() => { if (car || !top || calm()) return; const id = setInterval(() => { if (!document.hidden) setI(k => (k + 1) % VEHICLES.length) }, 4200); return () => clearInterval(id) }, [car, top])
  const v = car ? vehicleById(car.vehicle) : VEHICLES[i]
  return <section className="tile t-marigold" style={{ padding: '20px 0 0', height: 408 }}><Pattern o={.09} />
    <div style={{ padding: '0 20px' }}>{car ? <Shout key={car.id}>{t('Your {car} wears', { car: v.model })}</Shout> : <Shout>{t('Tyres that fit your car.')}</Shout>}
      {car ? <motion.div key={'s' + car.id} initial={calm() ? false : { scale: .6, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} transition={{ ...S.pop, delay: .3 }} style={{ originX: 0, fontWeight: 800, fontSize: 50, letterSpacing: '-.045em', lineHeight: 1.050, color: 'var(--red-deep)' }}>{carSize(car)}</motion.div> : <p style={{ marginTop: 9, fontWeight: 550, maxWidth: 270 }}>{t('Tell us what you drive. We hide everything that does not fit.')}</p>}</div>
    <div aria-hidden style={{ position: 'absolute', left: 0, right: 0, bottom: 78, height: 190, overflow: 'hidden' }}><div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: 28, background: 'var(--maroon)' }}><i style={{ position: 'absolute', left: 0, right: 0, top: 12, height: 4, background: 'repeating-linear-gradient(90deg,var(--marigold) 0 26px,transparent 26px 48px)' }} /></div><AnimatePresence mode="popLayout"><RoadCar key={v.id} img={v.img} /></AnimatePresence></div>
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, background: 'var(--maroon)', padding: '4px 14px 14px' }}>
      {car ? <div className="row g8"><Btn className="f1" onClick={() => { setFilter({ ...NONE }); nav.setTab('shop') }}>{t('See {n} tyres that fit', { n })}</Btn><Btn kind="cream" onClick={el => nav.go('garage', undefined, el)} aria-label={t('Change car')}><Icon n="car" /></Btn></div> : <Btn full onClick={el => nav.go('addcar', v.id, el)}>{t('Pick my car')}</Btn>}
    </div></section>
}
function RollingSize() {
  const L = ['165/80 R14', '185/65 R15', '195/55 R16', '215/60 R17']; const [i, setI] = useState(1); const top = useTop()
  useEffect(() => { if (calm() || !top) return; const id = setInterval(() => setI(k => (k + 1) % 4), 2600); return () => clearInterval(id) }, [top])
  return <span aria-hidden style={{ display: 'block', height: 34, overflow: 'hidden', fontWeight: 800, fontSize: 27, letterSpacing: '-.04em', position: 'relative' }}><AnimatePresence initial={false}><motion.span key={i} style={{ position: 'absolute', whiteSpace: 'nowrap' }} initial={{ y: 34 }} animate={{ y: 0 }} exit={{ y: -34 }} transition={S.soft}>{L[i]}</motion.span></AnimatePresence></span>
}
/** Three ways to get it: one opens, the others fold down to their names. */
export function Ways({ start = 0 }: { start?: number }) {
  const [on, setOn] = useState(start)
  const W = [
    { k: 'showroom', c: 't-red', img: 'scene-showroom', h: t('Come to us'), p: t('Book a time. We fit all four while you have chai.'), d: 'chai', price: t('First fitting free') },
    { k: 'pickup', c: 't-blush', img: 'scene-pickup', h: t('We collect your car'), p: t('Our driver picks it up, we fit the tyres and drive it back.'), d: 'thumb', price: t('{p} both ways', { p: rupee(CONFIG.pickup.fee) }) },
    { k: 'delivery', c: 't-mint', img: 'scene-delivery', h: t('Tyres to your door'), p: t('Unfitted, with invoice and warranty card.'), d: 'auto', price: t('From {p} a tyre', { p: rupee(CONFIG.delivery.minPerTyre) }) },
  ]
  return <div className="col g6">{W.map((w, i) => { const o = on === i; return <motion.section key={w.k} className={`tile ${w.c}`} animate={{ height: o ? 322 : 76 }} initial={false} transition={calm() ? { duration: 0 } : { type: 'spring', stiffness: 210, damping: 24 }} style={{ padding: 0 }}>
    <button aria-expanded={o} onClick={() => setOn(i)} style={{ width: '100%', height: 76, padding: '0 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}><h2 style={{ fontSize: 26 }}>{w.h}</h2><motion.span animate={{ rotate: o ? 180 : 0 }}><Icon n="down" /></motion.span></button>
    <motion.div animate={{ opacity: o ? 1 : 0 }} inert={!o} style={{ padding: '0 20px' }}><p style={{ maxWidth: 235, fontWeight: 550 }}>{w.p}</p><p className="b" style={{ marginTop: 8, fontSize: 20 }}>{w.price}</p></motion.div>
    <motion.div aria-hidden animate={{ x: o ? 0 : 160, opacity: o ? 1 : 0 }} transition={S.soft} style={{ position: 'absolute', right: i ? 6 : -18, bottom: 0, width: i === 2 ? 190 : 245 }}><Img n={w.img} /></motion.div>
    {o && <Doodle n={w.d} w={64} style={{ left: 20, bottom: 18 }} delay={.35} />}
  </motion.section> })}</div>
}
export default function Home() {
  const nav = useNav(); const pin = useStore(s => s.pin), car = useStore(activeCar), first = useStore(s => !s.firstUsed); const [pinOpen, setPin] = useState(false); const z = zoneOf(pin)
  const sc = useRef<HTMLDivElement>(null); const { scrollY } = useScroll({ container: sc }); const rollX = useTransform(scrollY, [120, 900], [-70, 330]), rollR = useTransform(rollX, v => v / 26 * 57.3)
  const picks = TYRES.filter(x => x.size === (carSize(car) ?? '185/65 R15') && x.stock !== 'out')
  return <div className="screen"><header className="top"><Logo h={36} /><Tap className="row g6 grow" style={{ justifyContent: 'flex-end', minHeight: 48, fontWeight: 650, fontSize: 15 }} onClick={() => setPin(true)} aria-label={t('Change delivery area, now {pin}', { pin })}><Icon n="pin" s={20} style={{ color: 'var(--red)' }} /><span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{z ? t(z.area).split(',')[0] : pin}</span></Tap><CartBtn /></header>
    <div className="scroll withnav" ref={sc}>
      <Tap className="field" squash={.98} style={{ marginBottom: 6 }} onClick={() => nav.go('search')}><Icon n="search" /><span className="f1" style={{ color: '#8A5F5A' }}>{t('Size, brand or car')}</span><Icon n="scan" style={{ color: 'var(--red)' }} /></Tap>
      <Hero />
      <div className="grid2 mt">
        <Tap className="tile t-red" style={{ height: 176, padding: 18 }} onClick={el => nav.go('size', undefined, el)}><h3>{t('I know my size')}</h3><div style={{ position: 'absolute', left: 18, bottom: 16, right: 0 }}><RollingSize /><Pen n="under" w={116} stroke={4} delay={.8} color="var(--butter)" style={{ marginTop: -2, display: 'block' }} /></div></Tap>
        <Tap className="tile t-maroon" style={{ height: 176, padding: 18 }} onClick={el => nav.go('brands', undefined, el)}><h3>{t('Spin for a brand')}</h3><motion.div aria-hidden style={{ position: 'absolute', width: 178, right: -46, bottom: -62, filter: 'brightness(1.500)' }} animate={calm() ? {} : { rotate: [0, 72, 72, 144, 144, 216, 216, 288, 288, 360] }} transition={{ duration: 9, repeat: Infinity, times: [0, .1, .2, .3, .4, .5, .6, .7, .8, .9], ease: 'easeInOut' }}><Img n="tyre-side" /></motion.div><Say size={23} rot={-10} style={{ position: 'absolute', left: 16, bottom: 20, color: 'var(--marigold)' }}>{t('spin me!')}</Say></Tap>
      </div>
      {first && <section className="tile t-blush mt" style={{ height: 214 }}><h2 style={{ maxWidth: 200 }}>{t('Your first fitting is free')}</h2><p className="s" style={{ maxWidth: 158, marginTop: 9, fontWeight: 550 }}>{t('At our showroom. Balancing and alignment stay optional.')}</p><div aria-hidden style={{ position: 'absolute', right: -34, bottom: 0, width: 236 }}><Img n="scene-showroom" /></div><Say size={31} rot={-9} delay={.7} style={{ position: 'absolute', left: 20, bottom: 17, color: 'var(--red-deep)' }}>{t('free!')}</Say></section>}
      <div aria-hidden style={{ position: 'relative', height: 74, margin: '8px -14px 0', overflow: 'hidden' }}><i style={{ position: 'absolute', left: 0, right: 0, bottom: 10, height: 4, background: 'repeating-linear-gradient(90deg,var(--maroon) 0 24px,transparent 24px 42px)' }} />{!calm() && <motion.img src="/img/tyre-side.webp" alt="" style={{ position: 'absolute', bottom: 14, left: 0, width: 52, x: rollX, rotate: rollR }} />}</div>
      <h2 style={{ margin: '6px 4px 14px' }}>{t('Five brands, side by side')}</h2>
      <div className="grid2">{BRANDS.map((b, i) => <Tap key={b.id} className={`tile ${PC_TINT[b.id]}`} style={{ height: i === 0 ? 168 : 148, gridColumn: i === 0 ? '1/-1' : undefined, padding: 18 }} onClick={() => { setFilter({ ...NONE, brands: [b.id] }); nav.setTab('shop') }}><h3 style={{ fontSize: i ? 22 : 38 }}>{b.name}</h3><p className="s" style={{ marginTop: 5, maxWidth: i ? 92 : 170 }}>{t(b.line)}</p><motion.div aria-hidden style={{ position: 'absolute', right: i ? (i === 4 ? -36 : -26) : 14, bottom: i ? (i === 4 ? -62 : -44) : -52, width: i ? 116 : 166 }} initial={calm() ? false : { x: 64, rotate: 70 }} whileInView={{ x: 0, rotate: i % 2 ? 8 : -10 }} viewport={{ once: true }} transition={{ ...S.soft, delay: .1 }}><Img n={`tyre-${b.id}`} style={b.id === 'mrf' ? { filter: 'brightness(1.450)' } : undefined} /></motion.div></Tap>)}</div>
      <div className="row between" style={{ margin: '30px 4px 14px' }}><h2>{car ? t('Picked for your {car}', { car: vehicleById(car.vehicle).model }) : t('Most asked size, {s}', { s: '185/65 R15' })}</h2></div>
      <div className="hscroll">{picks.map((x, i) => <TyreCard key={x.sku} x={x} i={i} wide />)}</div>
      <h2 style={{ margin: '32px 4px 14px' }}>{t('Three ways to get it')}</h2><Ways />
      <section className="tile t-maroon mt28" style={{ padding: '22px 20px 0' }}><Pattern o={.08} /><h2>{t('Come say hello')}</h2><p style={{ marginTop: 9, fontWeight: 550 }}>{t(CONFIG.showroom.line)}<br />{t(CONFIG.showroom.open)}</p><div className="row g8" style={{ margin: '16px 0 4px' }}><Btn sm kind="cream" onClick={el => nav.go('help', undefined, el)}>{t('Get help')}</Btn></div><div aria-hidden style={{ margin: '0 -20px' }}><Img n="showroom" style={{ width: '100%' }} /></div></section>
      <div style={{ padding: '34px 6px 4px', display: 'flex', justifyContent: 'center' }}><Logo h={84} /></div>
    </div><PinSheet open={pinOpen} onClose={() => setPin(false)} /></div>
}
